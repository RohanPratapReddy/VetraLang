# backend_api: status of the document sections

Status words: `done`, `subset`, `blocked`. Rigorous tests still to write: every error code, boundary values of each table, doc worked examples, comparison with the reference implementation named in the doc.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 extractors, $@Schema, ProblemDetails | blocked | needs generics, records with strings, reflection; error codes and status table done |
| 2 routes, radix router | subset | bapi_segment_kind, bapi_route_match (static, {param}, {*rest}); no decorators, no BackgroundTasks |
| 3 OpenAPI 3.1 | blocked | needs maps, JSON builder over generics; stubs |
| 4 negotiation, idempotency, pagination, versioning | blocked | needs HTTP records; stubs |
| 5 GraphQL, DataLoader | blocked | needs closures, async; stubs |
| 6 gRPC | subset | status mapping bapi_grpc_to_http; server blocked (HTTP/2) |
| 7 WebSocket, SSE, webhooks | subset | replay window bapi_webhook_skew_ok; HMAC via crypto module still to wire |
| 8 validation machine | blocked | needs $stmac |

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
