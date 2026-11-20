# backend_workers: status of the document sections

Status words: `done`, `subset`, `blocked`. Rigorous tests still to write: every error code, boundary values of each table, doc worked examples, comparison with the reference implementation named in the doc.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 task queue, brokers, DLQ | subset | backoff arithmetic (integer multiplier, no jitter), DLQ decision; brokers blocked |
| 3 canvas DAGs | subset | chain, map, chord, chunks over closures done (canvas_search part, level eight); group with a broker, signatures with options blocked |
| 4 worker pool | blocked | needs threads; stubs |
| 5 durable workflows | blocked | needs replay engine, $stmac; stubs |
| 6 cron, locks, rate limiter | subset | cron field/term matching, token bucket; scheduler and locks blocked |
| 7 outbox, inbox | blocked | needs database; stubs |
| 8 cache, BM25, mail | subset | BM25 idf, term score and a single term scan over LF separated documents (cap 64) done; index segments, cache, mail blocked |
| 10 test client, OTel, probes | blocked | stubs |

## Container adapters (part `container`)

Each record is one sequential struct of the unified value container (docs/conventions/unified-value-container-format.md): first child the schema name (text), second the version (uint 1), then the fields in the order shown. Statuses are the container statuses (ERR_VALUE_CONTAINER_*). Seal or encrypt the written bytes with the envelope (seal_value, encrypt_value of secure_transport, or the value_container envelope).

| Record (schema name) | Functions | Fields after the schema name and version |
| :--- | :--- | :--- |
| `job_payload` | `backend_workers_container_job_payload_encode` / `_decode` | task (text), job (text), args (bytes), attempt (uint), eta (uint), priority (uint) |
| `job_result` | `backend_workers_container_job_result_encode` / `_decode` | job (text), status (uint), value (bytes), error_code (int) |

| Status | Notes |
| :--- | :--- |
| done | adapters and tests `container_workers` (round trip, wrong schema, truncation, hostile count, seal and encryption bit flips) |
| subset | the record shapes are defined by this part from the documented concepts (the module has no record types of its own yet); compression and key lookup are the caller's |
