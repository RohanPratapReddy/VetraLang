# secure_transport: gaps

## transport layer security (parts `transport_core`, `transport_errors`, `transport_ssl_constants`, `transport_stubs`)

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

## certificates and public key infrastructure (parts `certificate_validation`, `certificate_der_codec`, `certificate_errors`, `certificate_pem`)

Status words as in `std/core/hash/GAPS.md`.

| Section id | Topic | Status | Notes |
| :--- | :--- | :--- | :--- |
| std-crypto-secure-transport-library#10 | key and parameter serialization | subset | PEM armor (encode, decode; certificates up to about 2300 bytes per block), SPKI and PKCS#8 (RFC 8410) for Ed25519 and X25519, checked against `openssl pkey`. Not built: encrypted PKCS#8, OpenSSH keys, PKCS#12, PKCS#7/CMS, RSA, EC and DSA key formats (no such keys exist in this library yet), loaders that sniff PEM or DER |
| std-crypto-secure-transport-library#11 | core types, OID catalogs, names, general names | subset | DER reader and writer, `X509Cert` offsets record (serial, issuer, subject, validity, subject key, signature, basicConstraints, keyUsage, critical flags). Not built: Name decoding to attributes, general names and SAN matching, OID catalog beyond the OIDs used |
| std-crypto-secure-transport-library#12 | extensions, certificates, CSRs, CRLs, OCSP, CT, verification | subset | certificate parsing, Ed25519 signature verification, CRL parsing, signature check and revoked serial lookup, chain validation. Not built: certificate and CSR builders (only the DER writer primitives, SPKI and PKCS#8 encoders exist), OCSP, Certificate Transparency, name constraints, policies, EKU, AKI/SKI matching, delta CRLs, CRL extensions beyond skipping them |
| std-crypto-secure-transport-library#13 | path validation state machine | blocked-by-rung | `$stmac`; the validator is a plain loop |
| std-crypto-secure-transport-library#14 | trust stores, algorithm policy, profiles | not built | the `anchors` buffer is the whole store |
| std-crypto-secure-transport-library#15, 7 | SSH certificates, CMS, RFC 3161 | not built | |
| std-crypto-secure-transport-library#17 | OpenSSL error mapping | informative | |
| std-crypto-secure-transport-library#18 | errors | subset | the `X509PkiError` numbers as constants; `X509_E_BAD_SIGNATURE` (7420) and `X509_E_BUFFER_TOO_SMALL` (7421) are local additions outside the band |
| std-crypto-secure-transport-library#19 to 12 | edge cases, examples, mapping | informative | |

### Limits stated plainly

* Only Ed25519 is verified, because only Ed25519 exists in `dh_ecc`; RSA and ECDSA chains fail with the unsupported algorithm status. Names are compared by their DER bytes (no case folding or whitespace matching of RFC 5280 7.1). Validity times before 1970 are refused. Duplicate extensions are refused for basicConstraints only.
* The chain validator trusts the order of the chain given by the caller and does not search for alternative paths.
* Nothing here is secret dependent, so no constant time claim is made; Ed25519 verification is in `dh_ecc`.

### Rigorous tests still to write (separate pass)

Large generated chains (RSA-free: many Ed25519 paths, depth up to 8, pathLen edge cases, v1 roots, keyUsage without keyCertSign), fuzzed DER mutations of every certificate byte (parse must refuse or verify must fail), CRL with many entries and extensions, PEM with CRLF and long lines, selftest and mutation table growth, differential runs against `openssl verify` over generated paths.
