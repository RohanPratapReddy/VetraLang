# backend_workers: status of the document sections

Status words: `done`, `subset`, `blocked`. Rigorous tests still to write: every error code, boundary values of each table, doc worked examples, comparison with the reference implementation named in the doc.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 task queue, brokers, DLQ | subset | backoff arithmetic (integer multiplier, no jitter), DLQ decision; brokers blocked |
| 3 canvas DAGs | blocked | needs closures; stubs |
| 4 worker pool | blocked | needs threads; stubs |
| 5 durable workflows | blocked | needs replay engine, $stmac; stubs |
| 6 cron, locks, rate limiter | subset | cron field/term matching, token bucket; scheduler and locks blocked |
| 7 outbox, inbox | blocked | needs database; stubs |
| 8 cache, BM25, mail | blocked | BM25 needs floats; stubs |
| 10 test client, OTel, probes | blocked | stubs |
