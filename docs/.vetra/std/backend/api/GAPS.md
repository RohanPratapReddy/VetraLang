# backend_api: status of the document sections

Status words: `done`, `subset`, `blocked`. Rigorous tests still to write: every error code, boundary values of each table, doc worked examples, comparison with the reference implementation named in the doc.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 extractors, $@Schema, ProblemDetails | done as data | `bapi_schema`: runtime schema tables (type, min/max length, ge/gt/le/lt/multiple_of, regex, formats email/uri/uuid/date/date_time/ipv4/ipv6/hostname, one_of, unique_items, deny_unknown, nested objects and lists), all issues up to 100 with JSON pointers, RFC 9457 body; extractors for path, query (typed), header, cookie, JSON body (415/413/400/422). Not built: `$@Schema` decorators and reflection (compile-time sugar over the same tables), Depends, multipart, FormBody beyond urlencoded |
| 2 routes, router | done as data | `bapi_router`: GET..DELETE, `{param}`, `{name:regex}`, `{*rest}`, static > regex > param > rest, HEAD to GET, OPTIONS, 405 with Allow, 308/strict/ignore trailing slash, percent-decode per segment, nest, merge, conflicts; `BackgroundTasks` queue in `bapi_realtime`. Not built: handlers/middleware/layers, `serve_static_dir` (they are the server's) |
| 3 OpenAPI 3.1 | done | `bapi_openapi`: canonical JSON for routes, path/query parameters, request body, responses, ProblemDetails, security schemes. Not built: YAML text, Swagger UI/ReDoc/Scalar pages, webhooks section |
| 4 negotiation, idempotency, pagination, versioning | done | `http_semantics`, `signed_tokens` |
| 5 GraphQL, DataLoader | subset | `bapi_graphql`: parse, depth/cost limits, fragments, directives, variables, execution over JSON data; `bapi_realtime`: two-phase DataLoader. Not built: resolver callbacks, introspection, argument-driven resolution, subscriptions transport |
| 6 gRPC | subset | frames, timeout, trailers (percent-encoded message), gRPC-Web trailer frame, HTTP/gRPC status maps, health response, reflection list_services. Server needs HTTP/2 (blocked); file-descriptor reflection requests other than list_services are not built |
| 7 WebSocket, SSE, webhooks | subset | hub rooms with bounded queues (1013), RFC 6455 frames both ways, accept key (SHA-1), SSE events/comments/retry/replay; webhooks signed and verified. Not built: permessage-deflate, the socket loop, `deliver_with_retry` (needs the HTTP client) |
| 8 validation machine | done as table | `bapi_pipeline_step` is the transition table of the machine |

## Container adapters (part `container`)

Each record is one sequential struct of the unified value container (docs/conventions/unified-value-container-format.md): first child the schema name (text), second the version (uint 1), then the fields in the order shown. Statuses are the container statuses (ERR_VALUE_CONTAINER_*). Seal or encrypt the written bytes with the envelope (seal_value, encrypt_value of secure_transport, or the value_container envelope).

| Record (schema name) | Functions | Fields after the schema name and version |
| :--- | :--- | :--- |
| `request` | `backend_api_container_request_encode` / `_decode` | method (text), path (text), headers (bytes), body (bytes), idempotency (text) |
| `response` | `backend_api_container_response_encode` / `_decode` | status (uint), headers (bytes), body (bytes), error_code (int) |
| `webhook_event` | `backend_api_container_webhook_event_encode` / `_decode` | event (text), timestamp (uint), signature (bytes), body (bytes) |

| Status | Notes |
| :--- | :--- |
| done | adapters and tests `container_api` (round trip, wrong schema, truncation, hostile count, seal and encryption bit flips) |
| subset | the record shapes are defined by this part from the documented concepts (the module has no record types of its own yet); compression and key lookup are the caller's |
