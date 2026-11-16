# vc_format: open points against the library document

Status words: done, subset (works for the stated subset), open (not built, rigorous test needed), blocked (needs another library, service or hardware).

| Document section | Status |
| :--- | :--- |
| 12 sections 1, 2, 5 layout and canonical rules | done: strict parse (magic, major, exact length, ascending unique tags, critical tags, exact field lengths, UTF-8 without NUL, times, scopes, `path_len` iff `org-ca`, constraints, key validity); the crl_points and contact ignorable tags are checked and skipped |
| 12 section 6 derived values | done: key id, fingerprint (hex), cert id |
| 12 section 7 armor | subset: reuses the PEM codec of x509_pki, limit 2300 bytes per armored file (larger files are `VC_E_MALFORMED`); several blocks per file not iterated |
| 12 section 5 limits | subset: signing and verification buffer the body, so a body above `VC_MSG_MAX` (8192 bytes) is `VC_E_MALFORMED`; files up to 64 KiB parse |
| 12 section 8 embedding in containers | blocked: needs `platform/seal` |
| 20 vectors | done: three certificates, armor of the holder certificate, tampering (tests/platform/vc/format_vectors) |
| rigorous tests | open: fuzz of the parser, every canonical rule negative, every tag length negative |
