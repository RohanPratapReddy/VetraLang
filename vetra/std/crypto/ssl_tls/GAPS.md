# ssl_tls: status of the document sections

Status words: `done`, `subset`, `blocked`. Rigorous tests still to write: every error code, boundary values of each table, doc worked examples, comparison with the reference implementation named in the doc.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 Python ssl parity | subset | context configuration check, alert table, hostname matching; sockets, BIO, SSLContext objects blocked |
| 3 pyOpenSSL parity | blocked | stubs |
| 4 async TLS transport | blocked | needs sockets, async; stubs |
| 5 code point tables | done | cipher suites, groups, signature schemes, alerts, record header check |
| 6 handshake machines | subset | ssl_fsm_next for the client machine; DTLS machine not built |
| 8 error taxonomy | done | ERR_SSL_ and ERR_TLS_ codes from the doc band |
| 8.3 edge cases | subset | key update flood, check_hostname rule, minimum version rule |

| constant tables (ssl_constants:ssl) | vars | built | data tables added by the constants pass |
