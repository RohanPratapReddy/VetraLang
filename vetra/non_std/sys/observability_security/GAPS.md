# sys_observability_security: status

Rigorous tests still to write: W3C traceparent corpus, tracestate and baggage, certificate chain corpus, audit chain tamper table, triage machine exhaustive transitions.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 metrics, tracing, OTLP export | subset | trace context parse and format, cardinality guard; metrics registry, spans, exporters blocked (floats, sockets, async) |
| 3 logging, PKI | subset | certificate time window check only; chain building, signatures, OCSP, SPIFFE, rotation blocked (crypto and network) |
| 4 triage and gates | subset | state table; quarantine actions blocked |
| 5A telemetry and audit sealing | subset | hash link is FNV-1a, not the sealed digest; ring buffers, pipelines blocked |
| 8 error model | done | codes as status constants; messages blocked (strings) |

Added in `rich.vtra` (`$lang: 9`): typed results, histogram observe and quantile (floats), `SecExporter` trait with `SecMemExporter` and `sec_export_checked`, `sec_triage_next_o`. Still blocked: sockets for OTLP, PKI chain and signatures, quarantine actions, sealed digest. Stubs removed: 3 (floats metrics, exporter interface, typed results).
