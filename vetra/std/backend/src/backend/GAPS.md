# backend: status of the document sections

Status words: `done`, `subset`, `blocked`. Rigorous tests still to write: every error code, boundary values of each table, doc worked examples, comparison with the reference implementation named in the doc.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 package manifest, $pkg | subset | member list only as facade; no $pkg registration |
| 2.1 HTTP server, TLS, HTTP/2/3 | blocked | needs sockets, TLS, QUIC; stubs |
| 2.2 middleware, DI | blocked | needs closures, generics; stubs; CORS rules as pure checks |
| 3 lifecycle $stmac | done | bke_fsm_next transition table (seven states) |
| 5.1 ACME, adaptive limiter | subset | poll backoff, Little's law limit, hysteresis; no JWS, no network |
| 6.1 BackendError | done | codes and bke_error_http_status, bke_error_closes; message and problem mapping blocked (strings, records) |
| 6.2 proxy, sendfile, static | blocked | needs OS and sockets; stubs |
