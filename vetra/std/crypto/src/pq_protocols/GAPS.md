# pq_protocols: status of the document sections

Status words: `done`, `subset`, `blocked`. Rigorous tests still to write: every error code, boundary values of each table, doc worked examples, comparison with the reference implementation named in the doc.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 inventory, categories | done | tables as functions |
| 3 ML-KEM | subset | sizes by formula (ek, dk, ct, ss), size check; NTT, sampling, keygen, encapsulate blocked until keccak and constant-time lanes are wired |
| 4 ML-DSA | subset | sizes and context rule; signing blocked |
| 5 SLH-DSA | subset | twelve-set table by shape (six shapes), pk, sk, sig by formula; hash-based signing blocked |
| 6 FN-DSA | subset | sizes; Falcon needs floats |
| 7 hybrid KEMs | subset | code points, share sizes, component order; combiner blocked |
| 8 PQ HPKE | blocked | codepoints pending in the doc |
| 9 RSA | subset | key size floor only; bignum arithmetic blocked |
| 10 DSA | blocked | verify needs bignum |
| 11 ASN.1, X.509 entry | blocked | lives in x509_pki |
| 12 Noise | blocked | needs dh_ecc and symmetric wiring; stubs |
| 13 Double Ratchet, PQXDH | blocked | stubs |
| 14 TLS 1.3 sessions, age | blocked | stubs; see ssl_tls |
