# secure_transport: gaps

## transport layer security (parts `transport_core`, `transport_errors`, `transport_ssl_constants`, `transport_stubs`)

Status words: `done`, `subset`, `blocked`. Rigorous tests still to write: every error code, boundary values of each table, doc worked examples, comparison with the reference implementation named in the doc.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 Python ssl parity | subset | context configuration check, alert table, hostname matching; sockets, BIO and context objects built over the session engine |
| 3 pyOpenSSL parity | subset | connection object over the session engine (ssl_openssl_connection_new); tested against openssl s_server and s_client on loopback |
| 4 async TLS transport | subset | nonblocking stream read and write over loopback sockets; async runtime integration not built |
| 5 code point tables | done | cipher suites, groups, signature schemes, alerts, record header check |
| 6 handshake machines | subset | client and server machines of the session engine, ssl_fsm_next; DTLS machine, 0-RTT early data and the QUIC handshake hook are not built (no function exists): they need a datagram record layer or a QUIC transport, which is not in this library |
| 8 error taxonomy | done | ERR_SSL_ and ERR_TLS_ codes from the doc band |
| 8.3 edge cases | subset | key update flood, check_hostname rule, minimum version rule |

| constant tables (ssl_constants:ssl) | vars | built | data tables added by the constants pass |

## certificates and public key infrastructure (parts `certificate_validation`, `certificate_der_codec`, `certificate_errors`, `certificate_pem`)

Status words as in `std/core/hash/GAPS.md`.

| Section id | Topic | Status | Notes |
| :--- | :--- | :--- | :--- |
| std-crypto-secure-transport-library#10 | key and parameter serialization | subset | PEM armor (encode, decode; certificates up to about 2300 bytes per block), SPKI and PKCS#8 (RFC 8410) for Ed25519 and X25519, checked against `openssl pkey`. Not built: encrypted PKCS#8, OpenSSH keys, PKCS#12, PKCS#7/CMS, RSA, EC and DSA key formats (no such keys exist in this library yet), loaders that sniff PEM or DER |
| std-crypto-secure-transport-library#11 | core types, OID catalogs, names, general names | subset | DER reader and writer, `X509Cert` offsets record (serial, issuer, subject, validity, subject key, signature, basicConstraints, keyUsage, critical flags). Not built: Name decoding to attributes, general names and SAN matching, OID catalog beyond the OIDs used |
| std-crypto-secure-transport-library#12 | extensions, certificates, CSRs, CRLs, OCSP, CT, verification | subset | certificate parsing, signature verification (Ed25519, ECDSA P-256 and P-384, RSA 2048 to 4096), CRL parsing, signature check and revoked serial lookup, chain validation. Not built: certificate and CSR builders (only the DER writer primitives, SPKI and PKCS#8 encoders exist), OCSP, Certificate Transparency, name constraints, policies, EKU, AKI/SKI matching, delta CRLs, CRL extensions beyond skipping them |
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

## Container adapters (part `container`)

The crypto facing side of the unified value container (docs/conventions/unified-value-container-format.md, section 11) lives in the part `container`. The envelope itself is built in `std/core/value_container` (it uses the crypto primitives, so these names are here and not in `primitives`, which would be a dependency cycle). Keys never appear in a container: 16 byte key reference, 32 byte key, 12 byte nonce chosen by the caller and never reused with a key. Layouts bytes or mapped. Statuses are `ERR_VALUE_CONTAINER_*` (band E14900 to E14929).

| Function | Purpose |
| :--- | :--- |
| `seal_value` | seal the value at a bit offset: HMAC-SHA-256 trailer under a per seal key derived from the key and the key reference |
| `open_value` | verify the trailer in constant time and every container rule; no value is released on failure |
| `sealed_key_reference` | read the 16 byte key reference of a sealed value, to look the key up before `open_value` |
| `encrypt_value` | ChaCha20-Poly1305 wrapper over complete container bytes; header, count, key reference and nonce are associated data |
| `decrypt_value` | verify the tag before any plaintext byte is written, then return the inner container bytes (decode them with the limits of the receiver) |

| Record (schema name) | Functions | Fields after the schema name and version |
| :--- | :--- | :--- |
| `tls_record` | `tls_record_container_encode` / `_decode` | content type (uint), version (uint), fragment (bytes) |
| `tls_alert` | `tls_alert_container_encode` / `_decode` | level (uint), description (uint) |
| `x509` | `x509_container_encode` / `_decode` | kind (uint, 0 certificate, 1 CRL), DER bytes (kept in their own format, wrapped not replaced) |

| Status | Notes |
| :--- | :--- |
| done | tests `x509_pki/container_envelope` (round trip, wrong key, wrong schema, hostile count, truncation, every bit flip refused through seal and encryption) |
| subset | public key signature trailers and AES-GCM wrappers are not offered (see value_container GAPS); `primitives` has no container API by design (cycle) |
