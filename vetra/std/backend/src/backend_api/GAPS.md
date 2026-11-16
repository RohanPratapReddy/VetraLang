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
