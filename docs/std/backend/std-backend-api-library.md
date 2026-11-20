# STANDARD API SERVER, FASTAPI EXTRACTORS, OPENAPI, GRAPHQL & gRPC LIBRARY ($std::backend::api)

- **NOTE**: This specification defines **`$std::backend::api`** (a member module of the [`std-backend`](std-backend-library.md) package, registered in **`$default`** via `at $env:$path::$default <- "std.backend.api" get .`).
- **NOTE**: Provides Python FastAPI / Axum / Spring-class typed API engineering: declarative route decorators (`$@Get`, `$@Post`, `$@Put`, `$@Patch`, `$@Delete`, `$@Head`, `$@Options`, `$@WebSocket`), zero-boilerplate extractors (`Path[T]`, `Query[T]`, `Header[T]`, `Cookie[T]`, `JsonBody[T]`, `FormBody[T]`, `MultipartUpload`, `Depends[T]`), Pydantic-grade `$@Schema` validator emitting **RFC 9457 `ProblemDetails`**, automatic **OpenAPI 3.1 JSON/YAML + Swagger UI / ReDoc / Scalar** docs, radix router, `BackgroundTasks`, **GraphQL + `DataLoader` + Subscriptions**, **gRPC HTTP/2 + Reflection + gRPC-Web + Health**, **WebSocket Rooms (`WsHub`)**, **Server-Sent Events (`SseStream`)**, HMAC-signed **Webhook Dispatcher**, content negotiation, ETag/conditional requests, idempotency keys, pagination helpers, versioning and API-level rate-limit headers.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden in user-facing code and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*` (E4001).
- **NOTE (round 2)**: Types are spelled in the conventions form: `str` (UTF-8 string), `u8..u64`, `f64`, `$void`, `Option[T]`, `Result[T, E]`, `$list[T]`/`$map[K, V]`. Methods take no explicit receiver (owner rule R3-1; bodies reach the instance through `$cslf`). All operations that can wait (network, body streaming, DI factories, DataLoader batches, webhook delivery) are `ASYNC` and return `$handle[T]`; they are written below in their awaited result type when they appear inside a handler body. There is **no** `SYNC-GATE` in this module: the only gates it relies on are the TLS/crypto constant-time gate of [`std-crypto-library.md`](../crypto/std-crypto-library.md) (HMAC compare) and the event-loop atomic `__pipeline__` slot commit used by the scheduler, neither of which this module implements.
- **NOTE (round 2)**: Handler functions are scheduled as `$routine`s by [`$std::backend::http`](std-backend-library.md); a handler declared `-> HttpResponse` may `await` inside its body (the runtime wraps it as `$handle[HttpResponse]`). An explicit async-handler type notation is not yet defined by the conventions: **PENDING CONVENTION (R2-G1-01)** — see Section 14.

## Table of contents

1. Typed extractors, `$@Schema` validation & RFC 9457 `ProblemDetails`
2. Route decorators and the radix router (`api::rest`)
3. OpenAPI 3.1 generator and documentation UIs (`api::openapi`)
4. Content negotiation, conditional requests, idempotency, pagination, versioning (`api::http_semantics`)
5. GraphQL engine (`api::graphql`)
6. gRPC HTTP/2 server (`api::grpc`)
7. WebSockets (`WsHub`), SSE (`SseStream`) and HMAC webhooks (`api::realtime`)
8. Request pipeline state machine (`$stmac`) and the authoritative `$export` manifest
9. Typed error model (`ApiError`, `E10410..E10429`) and ProblemDetails mapping
10. Thread-safety, ownership and complexity summary
11. Equivalent features in other standard libraries and migration table
12. Performance and platform notes
13. Testing and benchmark guidance
14. Worked examples
15. Addendum `$export` declarations and open conventions

---

# 1. TYPED EXTRACTORS, `$@Schema` VALIDATION & RFC 9457 `ProblemDetails` (`api::schema`)

Extractors are zero-cost parameter types: the router inspects the handler signature at compile time (`$@Get`/`$@Post`... decorators run at `$compile` time over `$meta` reflection) and generates the code that pulls each argument from the request. Extraction is `ASYNC` only for body-reading extractors (`JsonBody`, `FormBody`, `MultipartUpload`), because the body may still be streaming; every other extractor reads data already parsed in the request head and is `COMPUTE`.

```vetra
$struct: Path[T]       { T value; }                     # path parameter(s): T = scalar or $struct with one field per :param
$struct: Query[T]      { T params; }                    # query string: repeated keys -> $list[..] fields, `?a[b]=1` not supported (use JSON)
$struct: Header[T]     { T value; }                     # one typed header (name from the parameter attribute or snake->kebab case)
$struct: Cookie[T]     { str raw_value; T value; }      # raw Cookie: pair + parsed value (T = str or typed via $@Schema)
$struct: JsonBody[T]   { T data; }                      # application/json | application/*+json
$struct: FormBody[T]   { T data; }                      # application/x-www-form-urlencoded
$struct: Depends[T]    { T instance; }                  # DI-resolved dependency (DiContainer, $std::backend::http)

$struct: MultipartPart { str field_name; Option[str] filename; str content_type; $buf[u8] bytes; }
$struct: MultipartUpload { $list[MultipartPart] parts; u64 total_bytes; }

$struct: MultipartLimits {
    u64 max_total_bytes   <- 64 * 1024 * 1024;   # 413 when exceeded
    u32 max_parts         <- 128;
    u64 max_part_bytes    <- 16 * 1024 * 1024;
    u64 spill_to_disk_over <- 1 * 1024 * 1024;   # parts above this go to $std::fs::temp (tier5) instead of tier2 memory
}

$struct: ValidationIssue {
    str json_pointer; # e.g., "/body/items/0/quantity" (RFC 6901); "/query/limit", "/path/id", "/header/x-request-id"
    str constraint;   # "ge(1)", "email", "min_len(3)"
    str message;
}

# RFC 9457 Standardized HTTP Error Response (obsoletes RFC 7807)
$struct: ProblemDetails {
    str type_uri;     # "https://errors.internal/validation"; "about:blank" when status text is the whole story
    str title;
    u16 status;
    str detail;
    str instance;
    $list[ValidationIssue] errors;
    $map[str, str] extensions;      # RFC 9457 extension members (e.g. "trace_id", "retry_after_ms")

    $fn:"new"(u16 status, str title, str detail) -> ProblemDetails;                 # COMPUTE
    $fn:"unprocessable_entity"($list[ValidationIssue] issues) -> ProblemDetails;    # COMPUTE
    $fn:"with_extension"(str key, str value) -> $void;                   # COMPUTE
    $fn:"to_http_response"() -> HttpResponse; # application/problem+json; COMPUTE
}
```

## 1.1 Extractor semantics

| Extractor | Source | Class | Failure -> `ApiError` -> HTTP | Notes |
| :--- | :--- | :-: | :--- | :--- |
| `Path[T]` | `HttpRequest.path_params` (set by the router) | COMPUTE | `ErrValidationFailed` -> 422 (type conversion error; a path that matched the trie but fails `T` conversion is 422, not 404) | percent-decoding is done once by the router; `%2F` stays `/` inside one segment and never splits segments |
| `Query[T]` | `raw_query` | COMPUTE | `ErrValidationFailed` -> 422 | unknown keys are rejected when `T` is `$@Schema(deny_unknown <- true)`, ignored otherwise; absent `Option[..]` fields are `None` |
| `Header[T]` | `headers` (case-insensitive lookup) | COMPUTE | `ErrValidationFailed` -> 422 (`/header/<name>`) | multiple same-name headers join with `, ` except `Set-Cookie` (never extracted) |
| `Cookie[T]` | `Cookie:` request header | COMPUTE | `ErrValidationFailed` -> 422 | cookie values are not trusted; signed/encrypted cookies are in [`std-backend-orm-auth-library.md`](std-backend-orm-auth-library.md) |
| `JsonBody[T]` | body, streamed into a `$buf[u8]` then parsed by [`$std::file::json`](../file/std-file-json-jsonl-library.md) | ASYNC | `ErrUnsupportedMediaType` -> 415, `ErrPayloadTooLarge` -> 413, `ErrValidationFailed` -> 422 | a syntactically invalid JSON body is 400 (`ErrMalformedBody`), a well-formed body violating `$@Schema` is 422 |
| `FormBody[T]` | urlencoded body | ASYNC | as `JsonBody[T]` | duplicates -> `$list[..]` fields |
| `MultipartUpload` | `multipart/form-data` (RFC 7578), boundary from `Content-Type` | ASYNC | 415 / 413 / `ErrMalformedBody` 400 | parts are streamed to tier2 until `MultipartLimits.spill_to_disk_over`, then to `$std::fs::temp` (tier5); limits enforced while streaming, never after buffering |
| `Depends[T]` | `DiContainer.resolve[T]()` | ASYNC (factories may await) | `ErrDependencyFailed` -> 500 / mapped to the error returned by the factory | request-scoped instances are dropped after the response flush |

Body size is enforced against `ServerLimits.max_body_bytes` of the HTTP layer *and* the per-route `$@Post(max_body <- N)` override (the smaller wins); the connection is not read beyond the limit.

## 1.2 `$@Schema` and `$@Field` constraints

`$@Schema` marks a `$struct` as a validated model; `$@Field(...)` attaches constraints to one field. The decorator expands at compile time into a generated `validate() -> Result[$void, $list[ValidationIssue]]` method and into the JSON Schema fragment used by OpenAPI (Section 3). Constraint names are the ones already used by [`std-backend-library.md`](std-backend-library.md) Section 4 (`min_len`, `max_len`, `ge`, `le`) extended below; the extensions are logged in **PENDING CONVENTION (R2-G1-02)** (Section 15).

| Constraint | Applies to | JSON Schema keyword | Issue `constraint` text |
| :--- | :--- | :--- | :--- |
| `min_len <- n`, `max_len <- n` | `str`, `$list[T]`, `$buf[u8]` | `minLength`/`maxLength`, `minItems`/`maxItems` | `min_len(3)` |
| `ge <- n`, `gt <- n`, `le <- n`, `lt <- n` | integers, floats | `minimum`, `exclusiveMinimum`, `maximum`, `exclusiveMaximum` | `ge(1)` |
| `multiple_of <- n` | numbers | `multipleOf` | `multiple_of(5)` |
| `regex <- "..."` | `str` | `pattern` (ECMA-262 subset of the [`std-regex-library.md`](../core/std-regex-library.md) linear-time engine; no backreferences) | `regex(^[a-z]+$)` |
| `email`, `uri`, `uuid`, `date`, `date_time`, `ipv4`, `ipv6`, `hostname` | `str` | `format` | `email` |
| `one_of <- [..]` | scalars | `enum` | `one_of(a,b)` |
| `unique_items` | `$list[T]` | `uniqueItems` | `unique_items` |
| `deny_unknown <- true` (on the struct) | `$struct` | `additionalProperties: false` | `deny_unknown` |
| `default <- v`, `alias <- "x"`, `deprecated`, `description <- ".."`, `example <- ..` | any | `default`, property rename, `deprecated`, `description`, `examples` | n/a |
| `discriminator <- "kind"` (on a tagged `$enum`) | `$enum` with payloads | `oneOf` + `discriminator` | `discriminator(kind)` |

Validation collects **all** issues of one request (not first-fail) up to `MAX_ISSUES = 100`, then truncates and adds extension `truncated: "true"`. Validation is `COMPUTE`, `O(F)` over field count.

## 1.3 Error-to-response mapping

| `ApiError` variant | Status | `type_uri` | Extra headers |
| :--- | :-: | :--- | :--- |
| `ErrValidationFailed(pd)` | 422 | `.../validation` | |
| `ErrMalformedBody` | 400 | `.../malformed-body` | |
| `ErrUnsupportedMediaType` | 415 | `.../unsupported-media-type` | `Accept-Post` / `Accept-Patch` |
| `ErrNotAcceptable` | 406 | `.../not-acceptable` | |
| `ErrPayloadTooLarge` | 413 | `.../payload-too-large` | |
| `ErrRouteNotFound` | 404 | `about:blank` | |
| `ErrMethodNotAllowed` | 405 | `about:blank` | `Allow` |
| `ErrPreconditionFailed` | 412 | `.../precondition-failed` | |
| `ErrIdempotencyConflict` | 409 / 422 | `.../idempotency` | |
| `ErrRateLimited` (from `BackendError`) | 429 | `.../rate-limited` | `Retry-After`, `RateLimit` |
| `ErrGraphQlDepthExceeded`, `ErrGraphQlComplexityExceeded` | 200 (GraphQL-over-HTTP errors body) or 400 for `application/graphql-response+json` | n/a | |
| `ErrWebhookSignatureInvalid`, `ErrWebhookReplayTimestampSkew` | 401 | `.../webhook` | |

---

# 2. ROUTE DECORATORS, RADIX ROUTER & BACKGROUND TASKS (`api::rest`)

## 2.1 Route decorators

```vetra
$@Get(path <- "/orders/{id}", tags <- ["Orders"], summary <- "Fetch one order")
$fn:"get_order"(Path[OrderId] id, Depends[OrderService] svc) -> Result[HttpResponse, ProblemDetails] {
    $ret Ok(HttpResponse::ok_json(&await svc.instance.find(id.value)?));
}
```

| Decorator | Meaning | Parameters (`$@X(k <- v)`) |
| :--- | :--- | :--- |
| `$@Get`, `$@Head`, `$@Options`, `$@Post`, `$@Put`, `$@Patch`, `$@Delete` | register `HttpMethod` + path | `path` (required), `status` (default 200; 201 for `$@Post` when body returns created), `tags`, `summary`, `description`, `operation_id`, `deprecated`, `response_model` (type, filters outgoing fields), `responses <- { 404: ProblemDetails }`, `security <- ["bearer"]`, `max_body`, `timeout_ms`, `version`, `include_in_schema` |
| `$@WebSocket` | upgrade handler (`path`), handler receives `WsConn` (Section 7) | `path`, `subprotocols`, `max_message_bytes`, `ping_interval_ms` |
| `$@Sse` | text/event-stream handler returning `SseStream` | `path` |
| `$@GraphQl` | binds a `GraphQlEngine` at a path | `path`, `subscriptions_path` |
| `$@Grpc` | binds a `GrpcRouter` service | `service` (FQN) |

Path syntax: `/users/{id}` (typed by the extractor), `/files/{*rest}` (greedy tail, one per route, last segment only), `/static/{name:regex}` (restricted regex segment, linear-time). Conflicting routes (same method and an ambiguous shape such as `/a/{x}` vs `/a/{y}`) are a **compile-time diagnostic** from the decorator (`ERR_API_ROUTE_CONFLICT`, symbolic, tied to `ApiError::ErrRouteConflict`). Static segments win over `{param}` which wins over `{*rest}` (priority order `O(L)` independent of registration order).

## 2.2 `ApiRouter`, `BackgroundTasks`

```vetra
$class: "BackgroundTasks" {
    # Enqueues work that executes asynchronously immediately after HTTP response bytes flush.
    $fn:"spawn"(str task_label, $fn() -> $void work_fn) -> $void;                  # COMPUTE (enqueue only)
    $fn:"spawn_async"(str task_label, $fn() -> $handle[Result[$void, str]] work_fn) -> $void;   # COMPUTE (enqueue only); work awaits freely
    $fn:"pending"() -> u32;                                                               # COMPUTE
}

$class: "ApiRouter" {
    $fn:"new"() -> ApiRouter;
    $fn:"nest"(str prefix, ApiRouter child) -> ApiRouter; # e.g., "/api/v1"
    $fn:"route"(HttpMethod method, str path, $fn(HttpRequest) -> HttpResponse handler) -> ApiRouter;
    $fn:"merge"(ApiRouter other) -> Result[$void, ApiError];          # ErrRouteConflict on ambiguity
    $fn:"layer"(Middleware mw) -> ApiRouter;                               # applies to every route registered so far in this router
    $fn:"route_layer"(Middleware mw) -> ApiRouter;                         # applies only to matched routes (not 404/405 fallbacks)
    $fn:"fallback"($fn(HttpRequest) -> HttpResponse handler) -> ApiRouter; # custom 404
    $fn:"serve_static_dir"(str url_prefix, str local_dir, bool support_range_206) -> ApiRouter;
    $fn:"dispatch"(HttpRequest req) -> $handle[HttpResponse];             # ASYNC
    $fn:"routes"() -> $list[RouteInfo];                                     # COMPUTE; used by OpenApiBuilder and `vetra api routes`
}

$struct: RouteInfo { HttpMethod method; str path_template; str operation_id; $list[str] tags; bool deprecated; }
```

Matching: the router is built into a compressed radix trie at `finalize()` (implicitly on first `dispatch`); it is then immutable, so `dispatch` is lock-free and `Sync`. `HEAD` falls back to `GET` with the body dropped; `OPTIONS` is auto-answered with `Allow:` when no explicit handler exists (CORS preflight is answered earlier by `Middleware::cors`). Trailing-slash policy: `redirect_308` (default) | `strict` | `ignore`, set with `ApiRouterConfig`.

`serve_static_dir` resolves paths with `$std::fs::path` lexical normalisation and rejects `..`, absolute segments, NUL and Windows-reserved names (`ErrRouteNotFound`, never a 403 disclosing existence); with `support_range_206` it honours single and multi `Range:` (RFC 9110 14), `If-Range`, strong `ETag`/`Last-Modified`, and uses zero-copy `sendfile`/`splice` from [`std-backend-library.md`](std-backend-library.md) Section 6.2.

---

# 3. OPENAPI 3.1 GENERATOR & DOCUMENTATION UIs (`api::openapi`)

```vetra
$struct: OpenApiInfo {
    str title;
    str version;
    str description;
    $list[str] servers;
    Option[str] terms_of_service;
    Option[str] contact_email;
    Option[str] license_spdx;     # SPDX identifier (OpenAPI 3.1 `license.identifier`)
}

$class: "OpenApiBuilder" {
    $fn:"from_router"(OpenApiInfo info, &ApiRouter router) -> OpenApiBuilder;   # COMPUTE: reflection over RouteInfo + $@Schema types
    $fn:"add_bearer_jwt_security"(str scheme_name) -> $void;
    $fn:"to_openapi_3_1_json"() -> str;
    $fn:"to_openapi_3_1_yaml"() -> str;
    $fn:"mount_swagger_ui"(&mut ApiRouter router, str docs_path) -> $void; # e.g., "/docs"
    $fn:"mount_redoc"(&mut ApiRouter router, str redoc_path) -> $void;     # e.g., "/redoc"
}
```

Note on the receivers above: the previous revision wrote `&mut $router`; the doc/UI mount methods need the target router as an explicit argument, so the signatures now pass it (the mutation of the *builder* is only its cached document).

## 3.1 Generated document structure

| OpenAPI element | Source in Vetra |
| :--- | :--- |
| `openapi: "3.1.0"` + `jsonSchemaDialect: https://spec.openapis.org/oas/3.1/dialect/base` | constant |
| `info`, `servers` | `OpenApiInfo` |
| `paths` / operations | `RouteInfo` + decorator parameters (`operation_id` defaults to the handler symbol) |
| `parameters` (`in: path|query|header|cookie`) | `Path`/`Query`/`Header`/`Cookie` extractor types, struct fields = parameters, `Option[..]` = not required |
| `requestBody` | `JsonBody`/`FormBody`/`MultipartUpload`; `content` keyed by media type |
| `responses` | `response_model`, `responses <- {...}`, plus the automatic `422` (`ProblemDetails`) when any validated extractor is present and `400/401/403` when `security` is set |
| `components.schemas` | `$@Schema` structs / enums, de-duplicated by `$typeid`; recursive types use `$ref` |
| `components.securitySchemes` | `add_bearer_jwt_security`, `add_api_key_header`, `add_oauth2_pkce`, `add_mutual_tls`, `add_openid_connect` |
| `webhooks` (3.1) | `OpenApiBuilder::add_webhook(name, &RouteInfoLike)` for outgoing `WebhookDispatcher` events |
| `callbacks`, `links` | `add_callback`, `add_link` (optional, advanced) |

Nullable is expressed the 3.1 way: `type: ["string","null"]` for `Option[str]` (never the 3.0 `nullable: true`). Integer widths map to `format: int32|int64|uint8..` and `minimum/maximum` bounds; `u64` is emitted as `{type: integer, format: int64-unsigned}` plus a documentation note (JSON numbers above 2^53 lose precision; use `str` on the wire for such ids).

Determinism: output is canonical (paths sorted lexicographically, schemas by name, keys in a fixed order) so the generated JSON is byte-stable and suitable for `$test` golden files and `oasdiff`-style breaking-change gates.

`mount_swagger_ui`, `mount_redoc`, `mount_scalar_ui` serve a *vendored* static bundle (no CDN) and `/openapi.json`; they are `ASYNC` handlers returning cached bytes and are disabled automatically under `$release` unless `$docs_in_release` is configured (see [`directives-and-build-profiles.md`](../../conventions/directives-and-build-profiles.md)).

---

# 4. CONTENT NEGOTIATION, CONDITIONAL REQUESTS, IDEMPOTENCY, PAGINATION & VERSIONING (`api::http_semantics`)

This section adds the REST-semantics layer that FastAPI leaves to middleware, Spring provides as `ResponseEntity`/`ShallowEtagHeaderFilter`, and Axum as `tower-http`.

```vetra
$enum: Representation { Json, Yaml, MsgPack, Cbor, Xml, Html, Text, ProblemJson, EventStream, NdJson }

$struct: AcceptEntry { str media_range; f32 q; }               # parsed `Accept:` (RFC 9110 12.5.1)

$class: "Negotiator" {
    $fn:"parse_accept"(str header_value) -> $list[AcceptEntry];                                   # COMPUTE, sorted by q then specificity
    $fn:"choose"(&$list[AcceptEntry] accept, &$list[Representation] offered) -> Option[Representation];   # COMPUTE
    $fn:"choose_language"(str accept_language, &$list[str] offered) -> Option[str];               # COMPUTE, BCP 47 lookup
    $fn:"vary_headers"() -> $list[str];                                                      # COMPUTE: adds `Vary:` entries for every header consulted
}

$struct: ETag { str opaque; bool weak; }

$class: "Conditional" {
    $fn:"etag_of"(&$buf[u8] body) -> ETag;                                                         # COMPUTE: xxh3-128 base64url, strong
    $fn:"evaluate"(&HttpRequest req, Option[ETag] current, Option[u64] last_modified_unix) -> ConditionalOutcome;   # COMPUTE; RFC 9110 13.2.2 order
}

$enum: ConditionalOutcome { Proceed, NotModified304, PreconditionFailed412 }

$struct: IdempotencyKeyConfig {
    str header_name <- "Idempotency-Key";
    u64 ttl_secs    <- 86400;
    u32 max_key_len <- 255;
    bool require_for_post <- false;
}

$class: "IdempotencyStore" {
    $fn:"begin"(str key, u64 request_fingerprint) -> $handle[Result[IdempotencyState, ApiError]];   # ASYNC (backing store: $std::redis / $std::psycopg)
    $fn:"complete"(str key, &HttpResponse stored) -> $handle[Result[$void, ApiError]];              # ASYNC
}

$enum: IdempotencyState { FirstSeen, InProgress, Replayed(HttpResponse), FingerprintMismatch }

$struct: Page[T] { $list[T] items; Option[str] next_cursor; Option[str] prev_cursor; Option[u64] total; }
$struct: PageRequest { Option[str] cursor; u32 limit; u32 offset; }              # `limit` clamped to [1, max_limit]

$class: "Pagination" {
    $fn:"encode_cursor"(&$buf[u8] last_key_bytes, &$buf[u8] hmac_key) -> str;                      # COMPUTE; opaque, HMAC-SHA-256 signed, URL-safe base64
    $fn:"decode_cursor"(str cursor, &$buf[u8] hmac_key) -> Result[$buf[u8], ApiError];             # COMPUTE; constant-time verify (SYNC-GATE only inside the crypto primitive)
    $fn:"link_header"(&str base_url, &PageRequest cur, &Page[$void] meta) -> str;                  # COMPUTE; RFC 8288 `Link: <..>; rel="next"`
}

$enum: VersionScheme { UrlPrefix, HeaderAccept, HeaderCustom(str), QueryParam(str) }
```

Rules:
- `Negotiator::choose` picks the highest-`q` offered type; ties prefer the earlier entry in `offered`; `q=0` excludes; `*/*` matches everything. No match -> `ErrNotAcceptable` (406) except when the route is declared `lenient_accept` (then the first offered type wins).
- `Conditional::evaluate` follows RFC 9110 13.2.2: `If-Match` -> `If-Unmodified-Since` -> `If-None-Match` -> `If-Modified-Since`; weak comparison for `If-None-Match`, strong for `If-Match`. `NotModified304` responses carry the `ETag`, `Cache-Control`, `Vary` headers and no body.
- Idempotency: the key is bound to a fingerprint (`xxh3-128` of method + path + canonical body). Same key + different fingerprint = `FingerprintMismatch` -> `ErrIdempotencyConflict` (422); same key while the first request is running = `InProgress` -> 409 with `Retry-After: 1`; completed = the stored response is replayed with header `Idempotent-Replayed: true`. The store write of `complete` is atomic with the response commit when the store is the same SQL transaction as the handler (documented pattern in [`std-backend-orm-auth-library.md`](std-backend-orm-auth-library.md) Section 2).
- Cursors are opaque and tamper-evident; offset pagination is allowed but `total` is `None` unless `$@Get(count_total <- true)` (a `COUNT(*)` can be `O(N)`).
- Versioning: `VersionScheme::UrlPrefix` is just `ApiRouter::nest("/v1", ...)`; `HeaderAccept` routes on `Accept: application/vnd.example.v2+json` and adds `Vary: Accept`. Deprecated operations emit `Deprecation: @<unix>` (RFC 9745) and `Sunset:` (RFC 8594) headers via the `deprecated` decorator parameter.

Rate-limit disclosure follows the IETF `RateLimit`/`RateLimit-Policy` header draft: `Middleware::rate_limit_token_bucket` already knows the bucket state; this module only formats the headers (`RateLimit: limit=100, remaining=40, reset=12`).

---

# 5. GRAPHQL ENGINE (`api::graphql`)

## 5.1 Query/Mutation/Subscription & `DataLoader` batching

```vetra
$struct: GraphQlRequest {
    str query;
    Option[str] operation_name;
    Option[str] variables_json;
    Option[str] extensions_json;     # persisted queries: {"persistedQuery":{"version":1,"sha256Hash":".."}}
}

$struct: GraphQlBudget {
    u16 max_depth;       # Guards against deeply nested DoS queries
    u32 max_complexity;
    bool introspection_enabled;
    u32 max_aliases      <- 15;      # alias-overload attack guard
    u32 max_tokens       <- 15000;   # lexer budget before parsing
    u64 execution_timeout_ms <- 10000;
}

$class: "DataLoader[K, V]" {
    $fn:"new"($fn($list[K] keys) -> $handle[$map[K, V]] batch_fn) -> DataLoader[K, V];
    $fn:"load"(K key) -> $handle[Option[V]]; # ASYNC: coalesces per-request keys into single IN(...) query
    $fn:"load_many"($list[K] keys) -> $handle[$list[Option[V]]];   # ASYNC
    $fn:"prime"(K key, V value) -> $void;                          # COMPUTE: seed the memo map
    $fn:"clear"(K key) -> $void;                                   # COMPUTE
}

$class: "GraphQlEngine" {
    $fn:"from_sdl"(str schema_graphql, GraphQlBudget budget) -> Result[GraphQlEngine, $list[Diagnostic]];   # COMPUTE
    $fn:"execute"(GraphQlRequest req) -> $handle[HttpResponse];        # ASYNC
    $fn:"mount_subscription_ws"(&mut ApiRouter router, str ws_path) -> $void; # graphql-transport-ws
    $fn:"resolver"(str type_name, str field_name, $fn(&GraphQlContext) -> $handle[Result[GraphQlValue, ApiError]] f) -> $void;
    $fn:"directive"(str name, GraphQlDirectiveHandler h) -> $void; # @auth, @cacheControl, @deprecated is built in
    $fn:"print_sdl"() -> str;                                            # COMPUTE; canonical SDL
}
```

Semantics (GraphQL spec, October 2021 edition + `@defer`/`@stream` as incremental delivery over `multipart/mixed` when `Accept` allows it):
- Query and subscription root fields execute their selection set **in parallel** as `$routine`s (fields of one object are independent); mutation root fields execute **serially in document order**.
- `DataLoader` batches are dispatched at the end of the current *execution tick* (the engine awaits all ready resolvers, then flushes every loader once) -- this is the same effect as Node's `process.nextTick` batching, without a timer. Memoization is per-request.
- Depth/complexity/alias/token budgets are checked **before** execution on the validated document; introspection (`__schema`, `__type`) is a plain field on the engine, disabled when `introspection_enabled = false`. (Spec-defined double-underscore field names are GraphQL syntax, not Vetra dunders.)
- `execute` returns HTTP 200 with `{"data":..,"errors":[..]}` per spec; with `Accept: application/graphql-response+json` validation errors return 400. Errors carry `extensions.code` (symbolic `ERR_API_*`) and `extensions.trace_id`.
- Subscriptions run over `graphql-transport-ws` (WebSocket subprotocol) with `ping/pong`, `connection_init` payload auth and per-subscription backpressure from `WsHub`/`SseStream`; SSE transport is the `graphql-sse` distinct-connections mode.
- Federation: `from_sdl` accepts `@key`/`@external`/`@requires` (Apollo Federation v2 subgraph) and serves `_service { sdl }` and `_entities`; supergraph composition is out of scope.

---

# 6. gRPC HTTP/2 SERVER (`api::grpc`)

## 6.1 Streaming & reflection

```vetra
# classification enum — exempt from @error_band (registry §8.13)
$enum: GrpcStatusCode {
    Ok <- 0, Cancelled <- 1, Unknown <- 2, InvalidArgument <- 3, DeadlineExceeded <- 4, NotFound <- 5,
    AlreadyExists <- 6, PermissionDenied <- 7, ResourceExhausted <- 8, FailedPrecondition <- 9, Aborted <- 10,
    OutOfRange <- 11, Unimplemented <- 12, Internal <- 13, Unavailable <- 14, DataLoss <- 15, Unauthenticated <- 16
}

$enum: GrpcMethodMode { Unary, ServerStreaming, ClientStreaming, BidiStreaming }

$struct: GrpcMetadata { $map[str, str] ascii; $map[str, $buf[u8]] binary; }   # `-bin` suffixed keys carry base64 binary values

$struct: GrpcContext { GrpcMetadata incoming; Option[u64] deadline_unix_ns; str peer; Option[str] authority; }

$class: "GrpcRouter" {
    $fn:"new"(bool enable_reflection, bool enable_grpc_web) -> GrpcRouter;
    $fn:"register_service"(str proto_service_fqn, GrpcMethodMode mode, $fn($buf[u8]) -> $handle[Result[$buf[u8], GrpcStatusCode]] handler) -> $void;
    $fn:"register_stream_service"(str fqn, GrpcMethodMode mode, $fn(GrpcContext, $stream[$buf[u8]]) -> $handle[Result[$stream[$buf[u8]], GrpcStatusCode]] handler) -> $void;
    $fn:"mount_health_service"() -> $void; # grpc.health.v1.Health (Check + Watch)
    $fn:"add_interceptor"(GrpcInterceptor icpt) -> $void;       # deadline, auth, logging; runs in registration order
    $fn:"set_max_message_bytes"(u32 recv_bytes, u32 send_bytes) -> $void;   # default 4 MiB / unlimited
    $fn:"mount"(&mut HttpServer server) -> $void;
}
```

| Element | Behaviour |
| :--- | :--- |
| Framing | 5-byte message prefix (1 compressed-flag + 4 length big-endian) per message over HTTP/2 `DATA`; `grpc-encoding` `identity`/`gzip`/`zstd` negotiated via `grpc-accept-encoding` |
| Status trailers | `grpc-status`, `grpc-message` (percent-encoded), optional `grpc-status-details-bin` (`google.rpc.Status`); a trailers-only response when no message was sent |
| Deadlines | `grpc-timeout` header (`1H 2M 3S 4m 5u 6n`) becomes a `$tc` deadline on the handler routine; expiry -> `DeadlineExceeded`, handler cancelled by dropping its handle |
| Flow control | HTTP/2 stream/connection windows are the backpressure; a slow reader parks the producing routine (no unbounded buffering) |
| Reflection | `grpc.reflection.v1.ServerReflection` serves file descriptors derived from the compiled `.proto` set of the package (see [`std-serialization-and-marshal-library.md`](../core/std-serialization-and-marshal-library.md)) |
| gRPC-Web | `application/grpc-web` (binary) and `application/grpc-web-text` (base64) translation over HTTP/1.1 and HTTP/2; trailers are encoded as a final length-prefixed frame with MSB flag `0x80` |
| Keepalive | server `PING` interval and `GOAWAY` with `max_connection_age` + grace for graceful shutdown |
| Status mapping | HTTP status -> gRPC: 400 `Internal`, 401 `Unauthenticated`, 403 `PermissionDenied`, 404 `Unimplemented`, 429/502/503/504 `Unavailable`; reverse mapping for gRPC-JSON transcoding |

`GrpcStatusCode` is a classification enum exempt from `@error_band` (registry §8.13; protocol numbers, `https://grpc.github.io/grpc/core/md_doc_statuscodes.html`); it is not a registry error code.

---

# 7. WEBSOCKETS (`WsHub`), SSE (`SseStream`) & HMAC WEBHOOKS (`api::realtime`)

```vetra
$struct: WsMessage { bool is_binary; $buf[u8] payload; }

$class: "WsConn" {
    $fn:"id"() -> u64;                                                              # COMPUTE
    $fn:"recv"() -> $handle[Result[Option[WsMessage], ApiError]];                # ASYNC; None = closed by peer
    $fn:"send_text"(str text) -> $handle[Result[$void, ApiError]];             # ASYNC (resolves when queued; the bounded outbound queue parks the routine when full)
    $fn:"send_binary"(&$buf[u8] data) -> $handle[Result[$void, ApiError]];
    $fn:"close"(u16 code, str reason) -> $handle[Result[$void, ApiError]];     # RFC 6455 close codes 1000..1015, 4000..4999 application
}

$class: "WsHub" {
    $fn:"new"() -> WsHub;
    $fn:"join_room"(u64 conn_id, str room_name) -> $void;
    $fn:"leave_room"(u64 conn_id, str room_name) -> $void;
    $fn:"broadcast_room"(str room_name, str text_or_json) -> u32;
    $fn:"broadcast_room_binary"(str room_name, &$buf[u8] data) -> u32;
    $fn:"members"(str room_name) -> u32;
    $fn:"send_to"(u64 conn_id, str text) -> bool;
    $fn:"disconnect_all"(u16 code, str reason) -> u32;                         # graceful drain at shutdown
}

$class: "SseStream" {
    $fn:"new"(Option[str] last_event_id) -> SseStream;
    $fn:"send_event"(str event_id, str event_type, str data_json) -> $handle[Result[$void, ApiError]];
    $fn:"send_comment"(str text) -> $handle[Result[$void, ApiError]];          # keep-alive `: ping`
    $fn:"set_retry_ms"(u32 ms) -> $void;
    $fn:"close"() -> $void;
}

$class: "WebhookDispatcher" {
    $fn:"sign_hmac_sha256"(str secret, u64 timestamp_unix, &$buf[u8] body) -> str;
    $fn:"verify_incoming"(str secret, str header_sig, u64 timestamp_unix, &$buf[u8] body, u64 max_skew_secs) -> bool;
    $fn:"deliver_with_retry"(str target_url, str idempotency_key, str payload_json, u8 max_attempts) -> $handle[Result[u16, ApiError]];   # ASYNC
}
```

Details:
- `WsHub` is a sharded room map (`RwLock` per shard, shard = `hash(room) % 64`). `broadcast_room` snapshots the member list and enqueues one frame per member; it returns the number of connections it enqueued to (not the number delivered). A member whose outbound queue exceeds `max_queue_bytes` (default 1 MiB) is disconnected with close code 1013 ("try again later"), so one slow consumer can never stall the broadcast.
- WebSocket handshake validates `Sec-WebSocket-Key`, `Sec-WebSocket-Version: 13`, `Origin` against the server's allow-list (cross-site WebSocket hijacking guard), and negotiates `permessage-deflate` (RFC 7692) when enabled. Frames larger than `max_message_bytes` (default 1 MiB) close with 1009.
- `SseStream` sets `Cache-Control: no-cache`, `Content-Type: text/event-stream`, `X-Accel-Buffering: no`, and honours `Last-Event-ID` on reconnect (the handler reads `last_event_id` and replays from its own store). A `: keepalive` comment is sent every 15 s by default so proxies do not idle-timeout.
- Webhook signing scheme (Stripe/GitHub-style): `signature = hex(HMAC-SHA-256(secret, "{timestamp}." + body))`, header `Vetra-Signature: t=<unix>,v1=<hex>`. `verify_incoming` rejects `abs(now - timestamp) > max_skew_secs` first, then compares in **constant time** (the `SYNC-GATE` is the crypto primitive's constant-time compare in [`std-crypto-library.md`](../crypto/std-crypto-library.md)); secret rotation supports several simultaneous `v1=` values.
- `deliver_with_retry`: exponential backoff 1 s, 2 s, 4 s, ... capped at 1 h with full jitter, treating `2xx` as success, `410 Gone` as permanent failure (subscription should be disabled), `408/425/429/5xx`/network errors as retryable honouring `Retry-After`; every attempt carries the same `Idempotency-Key` header. Returns `Ok(last_status)` or `Err(ErrWebhookDeliveryFailed)` after `max_attempts` (max 20).

```vetra
$test: "api_openapi_and_hmac_webhook_smoke" {
    $var: ApiRouter r <- ApiRouter::new().route(HttpMethod::GET, "/ping", $lambda(req): HttpResponse::text("pong"));
    $var: OpenApiBuilder spec <- OpenApiBuilder::from_router(OpenApiInfo { title: "Demo", version: "1.0.0", .. }, &r);
    assert_true(spec.to_openapi_3_1_json().contains("/ping"));

    $var: str sig <- WebhookDispatcher::sign_hmac_sha256("sec", 1700000000u64, b"{\"ok\":true}");
    assert_true(WebhookDispatcher::verify_incoming("sec", sig, 1700000000u64, b"{\"ok\":true}", 300u64));
}
```

---

# 8. API REQUEST EXTRACTION & VALIDATION STATE MACHINE (`$stmac`) & `$export` MANIFEST

```vetra
$struct: $state_api_route_matching {
    HttpMethod method;
    str raw_path;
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
    str handler_symbol;
    u64 start_timestamp_ns;
}

$struct: $state_api_response_serializing {
    u16 status_code;
    u32 background_tasks_queued;
}

$struct: $state_api_problem_422_rejected {
    ProblemDetails rfc9457_problem;
}

$struct: $state_api_conditional_checking {
    ConditionalOutcome outcome;
}

$struct: $state_api_idempotency_checking {
    str key;
    bool replayed;
}

$stmac: ($name <- "ApiRequestPipelineStateMachine"; $model <- deterministic-finite-automaton) {
    $states: [
        $struct:$state_api_route_matching,
        $struct:$state_api_extractor_validating,
        $struct:$state_api_idempotency_checking,
        $struct:$state_api_depends_resolving,
        $struct:$state_api_conditional_checking,
        $struct:$state_api_handler_executing,
        $struct:$state_api_response_serializing,
        $struct:$state_api_problem_422_rejected
    ];
    $init: $struct:$state_api_route_matching;
    $transition: (from: $state_api_route_matching,        to: $state_api_extractor_validating, on: radix_route_matched);
    $transition: (from: $state_api_extractor_validating,  to: $state_api_problem_422_rejected, on: schema_constraint_failed);
    $transition: (from: $state_api_extractor_validating,  to: $state_api_idempotency_checking, on: payload_valid);
    $transition: (from: $state_api_idempotency_checking,  to: $state_api_response_serializing, on: idempotent_replay);
    $transition: (from: $state_api_idempotency_checking,  to: $state_api_depends_resolving,    on: first_seen);
    $transition: (from: $state_api_depends_resolving,     to: $state_api_conditional_checking, on: di_graph_injected);
    $transition: (from: $state_api_conditional_checking,  to: $state_api_response_serializing, on: precondition_short_circuit);
    $transition: (from: $state_api_conditional_checking,  to: $state_api_handler_executing,    on: proceed);
    $transition: (from: $state_api_handler_executing,     to: $state_api_response_serializing, on: handler_returned_ok);
}

$export: {
    Path, Query, Header, Cookie, JsonBody, FormBody, Depends,
    MultipartPart, MultipartUpload, MultipartLimits, ValidationIssue, ProblemDetails,
    OpenApiInfo, OpenApiBuilder, BackgroundTasks, ApiRouter, RouteInfo,
    GraphQlRequest, GraphQlBudget, DataLoader, GraphQlEngine,
    GrpcStatusCode, GrpcMethodMode, GrpcMetadata, GrpcContext, GrpcRouter,
    WsMessage, WsConn, WsHub, SseStream, WebhookDispatcher,
    Representation, AcceptEntry, Negotiator, ETag, Conditional, ConditionalOutcome,
    IdempotencyKeyConfig, IdempotencyStore, IdempotencyState, Page, PageRequest, Pagination, VersionScheme,
    ApiRequestPipelineStateMachine,
    $state_api_route_matching, $state_api_extractor_validating,
    $state_api_depends_resolving, $state_api_handler_executing,
    $state_api_response_serializing, $state_api_problem_422_rejected,
    $state_api_conditional_checking, $state_api_idempotency_checking
};
```

---

# 9. TYPED ERROR MODEL, OPENAPI SCHEMA EXTENSIONS & EDGE CASES (`$std::backend::api`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `ApiError` -> `@error_band("E10410..E10429")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
$struct: GrpcStatusInfo { GrpcStatusCode code; str message; }

@error_band("E10410..E10429")
$enum: ApiError {
    ErrValidationFailed(ProblemDetails) <- 10410, # HTTP 422 RFC 9457
    ErrUnsupportedMediaType             <- 10411, # HTTP 415 (non-JSON/multipart)
    ErrPayloadTooLarge                  <- 10412, # HTTP 413
    ErrGraphQlDepthExceeded(u16)        <- 10413, # Query exceeded GraphQlBudget.max_depth
    ErrGraphQlComplexityExceeded(u32)   <- 10414, # Query exceeded GraphQlBudget.max_complexity
    ErrGrpcStatus(GrpcStatusInfo)       <- 10415, # payload struct: (code, message)
    ErrWebhookSignatureInvalid          <- 10416,
    ErrWebhookReplayTimestampSkew       <- 10417, # Timestamp outside max_skew_secs
    ErrRouteNotFound                    <- 10418, # HTTP 404
    ErrMalformedBody(str)               <- 10419, # HTTP 400 (syntactically invalid JSON/form/multipart)
    ErrNotAcceptable                    <- 10420, # HTTP 406
    ErrMethodNotAllowed($list[HttpMethod]) <- 10421, # HTTP 405 + Allow
    ErrPreconditionFailed               <- 10422, # HTTP 412
    ErrIdempotencyConflict              <- 10423, # key reuse with different fingerprint / in progress
    ErrRouteConflict(str)               <- 10424, # ambiguous route registration (compile/startup time)
    ErrDependencyFailed(str)            <- 10425, # Depends[T] factory failed
    ErrWebhookDeliveryFailed(u16)       <- 10426, # all attempts exhausted (last status, 0 = network error)
    ErrWebSocketProtocol(u16)           <- 10427, # RFC 6455 violation; carries close code
    ErrGraphQlParse(str)                <- 10428, # SDL / query parse failure
    ErrCursorInvalid                    <- 10429  # tampered / expired pagination cursor
}

$class: "OpenApiBuilderExt" {
    $fn:"add_api_key_header"(str scheme_name, str header_name) -> $void;
    $fn:"add_oauth2_pkce"(str scheme_name, str auth_url, str token_url) -> $void;
    $fn:"mount_scalar_ui"(&mut ApiRouter router, str scalar_path) -> $void;
    $fn:"add_mutual_tls"(str scheme_name) -> $void;
    $fn:"add_openid_connect"(str scheme_name, str discovery_url) -> $void;
    $fn:"add_webhook"(str name, str event_schema_ref) -> $void;
}

$fn:"api_error_to_problem"(ApiError err) -> ProblemDetails;
```

The band `E10410..E10429` is now fully allocated (20 of 20 codes). Any future variant requires a registry band extension (`ERR_BAND_EXHAUSTED`, `E1107`); GraphQL field errors that are application-level are *not* `ApiError`s -- they are returned as `GraphQlValue` errors with `extensions.code`.

**Edge cases**:
- `JsonBody[T]` requires `Content-Type: application/json` (or `+json` suffix); missing/mismatched `Content-Type` returns `415 Unsupported Media Type` before parsing. A `charset` parameter other than UTF-8 is 415 as well.
- Empty body for a required `JsonBody[T]` is `ErrMalformedBody("empty body")` (400), for `Option[T]` bodies it yields `None`.
- `DataLoader[K, V].load(key)` coalesces keys within a single GraphQL execution tick and preserves 1-to-1 ordering; missing keys from `batch_fn` resolve to `None` rather than failing the entire batch; duplicate keys in one tick call `batch_fn` once per distinct key.
- `WebhookDispatcher.verify_incoming` checks `abs(now - timestamp_unix) <= max_skew_secs` *before* verifying HMAC-SHA256 in constant time, preventing replay attacks.
- `SseStream` sets `Cache-Control: no-cache` and `Content-Type: text/event-stream` and honours `Last-Event-ID` on reconnect.
- A request whose body is partially read when the handler returns early has the rest of the body drained up to 64 KiB, then the HTTP/1.1 connection is closed (HTTP/2: `RST_STREAM(NO_ERROR)`), never left desynchronised.
- A panic in a handler is caught at the routine boundary and becomes 500 `ProblemDetails` with no internal text in release builds (the `trace_id` extension links to the log).
- HTTP/2 rapid-reset (CVE-2023-44487) and header-compression bombs are handled in `$std::backend::http` (stream creation rate limit); the API layer additionally bounds GraphQL token count to stop parser amplification.

---

# 10. THREAD-SAFETY, OWNERSHIP & COMPLEXITY SUMMARY

| Type | Send | Sync | Ownership | Time Complexity |
| :--- | :-: | :-: | :--- | :--- |
| `ApiRouter` | yes | yes (immutable radix trie post-build) | Owns route tree | `O(L)` path match (`L` = URL length) |
| `OpenApiBuilder` | yes | no | Owns OpenAPI AST | `O(R)` where `R` = registered routes |
| `DataLoader[K, V]` | yes | no (per-request batcher) | Owns per-request memo map | `O(1)` amortized per `load()` |
| `GraphQlEngine` | yes | yes (immutable parsed SDL) | Owns executable schema | `O(Q)` query AST walk |
| `GrpcRouter` | yes | yes | Owns service dispatch map | `O(1)` method lookup |
| `WsHub` | yes | yes (sharded RwLock room map) | Owns active room memberships | `O(M)` broadcast (`M` = room members) |
| `WsConn` | yes | no | Owns one socket + bounded queues | `O(1)` per frame |
| `SseStream` | yes | no | Owns one response stream | `O(1)` per event |
| `Negotiator` | yes | yes (stateless) | none | `O(A * O)` accept entries x offered |
| `IdempotencyStore` | yes | yes (store is the arbiter) | Owns store handle | `O(1)` backing-store round trip |
| `Pagination` cursor | yes | yes | none | `O(K)` HMAC over key bytes |

Memory tiers: request/response buffers and the route trie live in `$vmem.$tier2_dram`; multipart spill goes to `$tier5_storage` via `$std::fs::temp`; static-file bodies are never copied through user memory (kernel `sendfile`). On GPU/accelerator targets the API layer is not offloaded (it is control-plane code); `$tier0_cache` is used only transiently by the radix matcher's hot nodes.

---

# 11. EQUIVALENT FEATURES IN OTHER STANDARD LIBRARIES

| Capability | C / C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Typed extractors + OpenAPI | `oatpp` / `drogon` | `FastAPI` + `Pydantic` | `axum` + `utoipa` | Spring Boot + SpringDoc | `ApiRouter`, `$@Schema`, `OpenApiBuilder` |
| RFC 9457 ProblemDetails | custom | `fastapi-problem` | `problem_details` | `ProblemDetail` (Spring 6) | `ProblemDetails` |
| GraphQL + DataLoader | `cppgraphqlgen` | `Strawberry` / `Ariadne` | `async-graphql` | `graphql-java` | `GraphQlEngine`, `DataLoader[K, V]` |
| gRPC HTTP/2 | `grpc` C++ | `grpcio` | `tonic` | `grpc-java` | `GrpcRouter` |
| Content negotiation | custom | `Starlette` `Request.accept` / DRF negotiation | `axum` `Accept` extractors, `mime` | `ContentNegotiationManager` | `Negotiator` |
| ETag / conditional | custom | `Starlette` `ConditionalGetMiddleware` (Django) | `tower-http` | `ShallowEtagHeaderFilter` | `Conditional` |
| Idempotency keys | custom | `django-idempotency-key` | `axum-idempotent` | Spring Retry + custom | `IdempotencyStore` |
| Pagination | custom | `fastapi-pagination`, DRF paginators | `axum-pagination` crates | Spring Data `Pageable` | `Page[T]`, `PageRequest`, `Pagination` |
| WebSocket rooms | `uWebSockets` topics | `Channels`, `python-socketio` rooms | `axum` + `tokio-tungstenite` + `broadcast` | Spring `STOMP` | `WsHub`, `WsConn` |
| Server-Sent Events | custom | `sse-starlette` | `axum::response::Sse` | `SseEmitter` | `SseStream` |
| Webhook signing | custom | `stripe` helpers | `hmac` + `sha2` | `Mac` | `WebhookDispatcher` |
| Background tasks | `std::async` | `BackgroundTasks` (Starlette), Celery | `tokio::spawn` | `@Async` | `BackgroundTasks` (+ [`std-backend-workers-library.md`](std-backend-workers-library.md) for durable) |
| Request validation | `valijson` | `Pydantic` v2 | `validator`, `garde` | Bean Validation (Jakarta) | `$@Schema` / `$@Field` |
| Not provided | -- | `GIL`-bound sync endpoints, `def` handlers on a threadpool | `Tower` generic `Service` stacking (replaced by `Middleware`) | servlet container/classloader model | -- |

---

# 12. PERFORMANCE & PLATFORM NOTES

- **Radix Router**: `ApiRouter` compiles static and `{param}` routes into a compressed radix trie with zero heap allocations on route match; parameter values are slices of the request path buffer (no copy).
- **gRPC & HTTP/2**: `GrpcRouter` streams length-prefixed 5-byte Protobuf frames directly over `HttpServer` HTTP/2 `DATA` frames with optional `application/grpc-web` base64 translation for browsers.
- **JSON**: request bodies are parsed with the SIMD scanner of [`std-simd-library.md`](../systems/std-simd-library.md) (structural-character classification, AVX2/AVX-512 on x86-64, NEON/SVE2 on ARM64); the generated `$@Schema` decoder validates while parsing, so there is no second pass over the document.
- **OpenAPI**: the document is built once at startup (`O(R)`), cached as `str`, and served with a strong `ETag`.
- **Backpressure**: all fan-out structures (`WsHub`, `SseStream`, `BackgroundTasks`) have bounded queues; defaults are documented with each type and are visible in `$tc` metrics (`api.ws.queue_bytes`, `api.bg.pending`).
- **Platform**: no platform specific code in this module; TLS/HTTP-3 are in the HTTP layer; Windows/macOS/Linux behave identically. Under `$baremetal` the module compiles but `serve_static_dir` is unavailable (requires `$std::fs`).

---

# 13. TESTING & BENCHMARK GUIDANCE

- Validate generated OpenAPI 3.1 JSON against the OpenAPI 3.1 JSON Schema in CI; assert every `$@Schema` constraint (`min_len`, `ge`, `regex`) produces a `422` `ProblemDetails` with accurate `json_pointer`.
- Test `DataLoader` N+1 batching by asserting `batch_fn` is called exactly once for 50 nested GraphQL items.
- Benchmark `ApiRouter.dispatch` throughput (req/s) and `GraphQlEngine.execute` p99 latency under `BackendTestClient`.

```vetra
$test: "api_content_negotiation_and_conditional" {
    $var: $list[AcceptEntry] acc <- Negotiator::parse_accept("text/html;q=0.5, application/json, */*;q=0.1");
    $var: Option[Representation] pick <- Negotiator::choose(&acc, &[Representation::Xml, Representation::Json]);
    assert_eq(pick, Some(Representation::Json));
    $var: ETag tag <- Conditional::etag_of(b"hello");
    $var: HttpRequest req <- HttpRequest::for_test(HttpMethod::GET, "/x").with_header("If-None-Match", tag.opaque);
    assert_eq(Conditional::evaluate(&req, Some(tag), None), ConditionalOutcome::NotModified304);
}

$test: "api_cursor_roundtrip_and_tamper" {
    $var: $buf[u8] key <- b"0123456789abcdef0123456789abcdef";
    $var: str c <- Pagination::encode_cursor(b"user:42", &key);
    assert_eq(Pagination::decode_cursor(c, &key)?, b"user:42");
    $var: str bad <- c.with_last_char_flipped();
    assert_true(Pagination::decode_cursor(bad, &key).is_err());     # ErrCursorInvalid
}

$bench: "api_router_dispatch_1k_routes" {
    $var: ApiRouter r <- ApiRouter::generated_for_bench(1000);
    $var: HttpRequest req <- HttpRequest::for_test(HttpMethod::GET, "/api/v1/r500/items/42");
    bench_iter($lambda: await r.dispatch(req.clone()));               # target: < 150 ns per match on one core
}
```

Fuzzing targets: `Negotiator::parse_accept`, multipart boundary parser, the GraphQL lexer/parser, RFC 9110 range parser, the WebSocket frame decoder (all must be total: no panics, bounded memory).

---

# 14. WORKED EXAMPLES

## 14.1 Typed REST + OpenAPI + background task

```vetra
at $env:$path::$default <- "std.backend.api" get {
    "ApiRouter", "OpenApiBuilder", "OpenApiInfo", "BackgroundTasks", "ProblemDetails"
}

$fn:"mount_orders_api"() -> ApiRouter {
    $var: ApiRouter api <- ApiRouter::new()
        .route(HttpMethod::POST, "/orders", $lambda(HttpRequest req): BackgroundTasks().spawn("send_receipt_email", $lambda: $void); $ret HttpResponse::status(202, "{\"queued\":true}"));
    $var: OpenApiBuilder spec <- OpenApiBuilder::from_router(
        OpenApiInfo(title: "Orders", version: "1.0.0", description: "Order API", servers: ["/"]),
        &api
    );
    spec.mount_swagger_ui(&mut api, "/docs");
    $ret api;
}
```

## 14.2 Validated create + idempotency + conditional GET

```vetra
$@Schema(deny_unknown <- true)
$struct: NewOrder {
    $@Field(min_len <- 3, max_len <- 40) str sku;
    $@Field(ge <- 1, le <- 1000) u32 quantity;
    $@Field(email) str notify_email;
}

$@Post(path <- "/v1/orders", status <- 201, tags <- ["Orders"], max_body <- 65536)
$fn:"create_order"(JsonBody[NewOrder] body, Header[Option[str]] idempotency_key, Depends[OrderService] svc, Depends[IdempotencyStore] idem) -> Result[HttpResponse, ProblemDetails] {
    $var: str key <- idempotency_key.value.unwrap_or_else($lambda: generate_uuid_v7());
    $var: u64 fp <- fingerprint(HttpMethod::POST, "/v1/orders", &body.data);
    $match (await idem.instance.begin(key, fp)) {
        Ok(IdempotencyState::Replayed(resp))      => { $ret Ok(resp); },
        Ok(IdempotencyState::InProgress)          => { $ret Err(api_error_to_problem(ApiError::ErrIdempotencyConflict)); },
        Ok(IdempotencyState::FingerprintMismatch) => { $ret Err(api_error_to_problem(ApiError::ErrIdempotencyConflict)); },
        Ok(IdempotencyState::FirstSeen)           => { },
        Err(e)                                    => { $ret Err(api_error_to_problem(e)); }
    }
    $var: Order order <- await svc.instance.place(&body.data)?;
    $var: HttpResponse resp <- HttpResponse::ok_json(&order);
    resp.status_code <- 201;
    await idem.instance.complete(key, &resp)?;
    $ret Ok(resp);
}

$@Get(path <- "/v1/orders/{id}", tags <- ["Orders"], responses <- { 404: ProblemDetails })
$fn:"get_order"(Path[u64] id, Depends[OrderService] svc, HttpRequest req) -> Result[HttpResponse, ProblemDetails] {
    $var: Order o <- await svc.instance.find(id.value)?;
    $var: HttpResponse resp <- HttpResponse::ok_json(&o);
    $var: ETag tag <- Conditional::etag_of(&resp.body);
    $match (Conditional::evaluate(&req, Some(tag), Some(o.updated_unix))) {
        ConditionalOutcome::NotModified304        => { $ret Ok(HttpResponse::status(304, "")); },
        ConditionalOutcome::PreconditionFailed412 => { $ret Err(api_error_to_problem(ApiError::ErrPreconditionFailed)); },
        ConditionalOutcome::Proceed               => { $ret Ok(resp); }
    }
}
```

## 14.3 GraphQL with DataLoader and a WebSocket room

```vetra
$fn:"mount_graph"(ApiRouter router) -> Result[GraphQlEngine, $list[Diagnostic]] {
    $var: GraphQlBudget budget <- GraphQlBudget { max_depth: 10u16, max_complexity: 2000u32, introspection_enabled: false, .. };
    $var: GraphQlEngine eng <- GraphQlEngine::from_sdl("type Query { user(id: ID!): User } type User { id: ID! name: String! posts: [Post!]! } type Post { id: ID! title: String! }", budget)?;
    $var: DataLoader[u64, User] users <- DataLoader::new($lambda(keys): load_users_in(keys));
    eng.resolver("Query", "user", $lambda(ctx): users.load(ctx.arg_u64("id")?));
    eng.mount_subscription_ws(&mut router, "/graphql/ws");
    $ret Ok(eng);
}

$@WebSocket(path <- "/chat/{room}")
$fn:"chat"(Path[str] room, WsConn conn, Depends[WsHub] hub) -> $handle[$void] {
    hub.instance.join_room(conn.id(), room.value);
    while ($true) {
        $match (await conn.recv()) {
            Ok(Some(msg)) => { hub.instance.broadcast_room(room.value, msg.payload.as_text_lossy()); },
            _             => { break; }
        }
    }
    hub.instance.leave_room(conn.id(), room.value);
}
```

---

# 15. ADDENDUM EXPORT DECLARATIONS ($export) & OPEN CONVENTIONS

> **Convention (`GAP-EXPORT-002`)**: Additive `$export: { ... }` blocks per module are normatively permitted under [`imports-and-exports.md`](../../conventions/imports-and-exports.md); duplicate symbol exports trigger `ERR_MOD_501`.

```vetra
$export: {
    $enum: { ApiError };
    $struct: { GrpcStatusInfo };
    $obj: { OpenApiBuilderExt };
    $fn: { api_error_to_problem }
}
```

> **PENDING CONVENTION (R2-G1-01)**: async handler type notation. Python `async def`, Rust `async fn`, Java virtual threads and C++20 coroutines mark async functions in the signature; Vetra's conventions define `$handle[T]` return types but no `$async $fn` form (followup A5). This module writes handlers as `-> HttpResponse` (implicitly scheduled as a `$routine`) or `-> $handle[T]` (explicit).
>
> **PENDING CONVENTION (R2-G1-02)**: `$@Schema`/`$@Field` constraint vocabulary (`multiple_of`, `format` names, `one_of`, `deny_unknown`, `discriminator`, `alias`, `example`) and the route decorator parameter set (Section 2.1) are only partly defined in the existing std-backend docs; Pydantic `Field(...)`, Bean Validation annotations, Rust `validator` derive and C++ none. Proposed form is the one in Sections 1.2 and 2.1.
>
> **PENDING CONVENTION (R2-G1-03)**: `$stream[T]` as the async-stream type used by `GrpcRouter::register_stream_service`. Rust `futures::Stream`, Java `Flow.Publisher`/reactive streams, Python `AsyncIterator`, C++ none (`std::generator` is synchronous). `std-streams-library.md` covers iostream-style byte streams only. Proposed: `$stream[T]` = an async sequence whose `next()` returns `$handle[Option[T]]` (the async twin of `$iter[T]`).


## Additional source libraries: web server (add-only mapping rows)

Libraries of the same function that were not yet named in this document. Each maps to the existing public names of this module family; no new module is created.

| Source library | What it does | Vetra equivalent |
| :--- | :--- | :--- |
| `gunicorn` | process manager for python web servers | http servers module worker processes |
| `litestar` | asgi framework | backend api module routing |
| `tornado` | async web framework | http servers module plus async rung |
| `sanic` | async web framework | backend api module routing |
| `werkzeug` | wsgi utilities (routing, request objects) | http servers module request and routing helpers |
| `poem` | web framework for Rust | backend api module routing |
| `Vert.x` | reactive toolkit for Java | http servers module with async rung |
| `fastify` | web framework for Node | backend api module routing and schemas |
| `nestjs` | modular server framework | backend api module controllers and modules |
| `trpc` | typed remote procedure calls | backend api module typed routes |
| `elysia` | web framework for Bun | backend api module routing |
| `nuxt` | full stack vue framework | backend fullstack module |
| `sveltekit` | full stack svelte framework | backend fullstack module |

## Container adapters

Each record is one sequential struct of the unified value container (docs/conventions/unified-value-container-format.md): first child the schema name (text), second the version (uint 1), then the fields in the order shown. Statuses are the container statuses (ERR_VALUE_CONTAINER_*). Seal or encrypt the written bytes with the envelope (seal_value, encrypt_value of secure_transport, or the value_container envelope).

| Record (schema name) | Functions | Fields after the schema name and version |
| :--- | :--- | :--- |
| `request` | `backend_api_container_request_encode` / `_decode` | method (text), path (text), headers (bytes), body (bytes), idempotency (text) |
| `response` | `backend_api_container_response_encode` / `_decode` | status (uint), headers (bytes), body (bytes), error_code (int) |
| `webhook_event` | `backend_api_container_webhook_event_encode` / `_decode` | event (text), timestamp (uint), signature (bytes), body (bytes) |
