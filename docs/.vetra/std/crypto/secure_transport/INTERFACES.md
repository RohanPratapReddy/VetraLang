# secure_transport: interfaces

## transport layer security (parts `transport_core`, `transport_errors`, `transport_ssl_constants`, `transport_stubs`)

Import `$import: $cr::secure_transport;` (compile with `--root cr=<vetra>/std/crypto`). Nothing allocates and nothing calls the operating system: every buffer is the caller's. Status is an `int64` (0 success, else a band code from `errors.vtra`); `Result[T, E]`, enums with payloads, classes and floats of the doc become status codes, out parameters, `uint64` records and functions `ssl_*`.

Functions (core): ssl_suite_known ssl_suite_key_len ssl_suite_tag_len ssl_suite_default ssl_group_known ssl_group_hybrid ssl_sigalg_known ssl_alert_known ssl_alert_fatal ssl_context_check ssl_keyupdate_flood ssl_lower ssl_hostname_match ssl_record_header_check ssl_fsm_next 

Session API (real, in `session/api.vtra`, over the TLS 1.3 engine in `session/`): ssl_context_new context_load_cert context_wrap_socket object_do_handshake object_read object_write bio_read bio_write session_resume channel_binding connector_connect acceptor_accept stream_read stream_write key_update ticket_rotate ech_config keylog_open trust_store_load certifi_where openssl_connection_new. Not built (no function exists): early_data (0-RTT), dtls_handshake, quic_tls_step; see GAPS.md.

## certificates and public key infrastructure (parts `certificate_validation`, `certificate_der_codec`, `certificate_errors`, `certificate_pem`)

Import `$import: $cr::secure_transport;` (compile with `--root cr=<vetra>/std/crypto --root sc=<vetra>/std/core`); parts import alone. Level `$lang: 1;`. Built on `crypto_core` (status codes, base64 codec) and `dh_ecc` (Ed25519 verification). Everything here handles public data.

### Conventions of the concrete subset

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, X509PkiError]` | `int64` status: 0 or the band number `X509_E_*` (E7400 .. E7413 of the document, plus `X509_E_BAD_SIGNATURE` 7420 and `X509_E_BUFFER_TOO_SMALL` 7421 local to this module) | payload enums, generics |
| `Certificate`, `CertificateRevocationList`, `PublicKey` classes | records of offsets into the caller's DER buffer: `X509Cert`, `X509Crl` (the buffer must outlive the record and must not change) | classes, slices in structs |
| `Store`, verification builders | the `anchors` argument of `x509_chain_verify` (concatenated DER certificates) | classes |
| `validation_time` | `uint64` seconds since 1970-01-01 UTC | time types |
| `$buf[u8]` results | caller output slices | allocator at this rung |

### Names

`errors`: `X509_OK X509_E_* x509_error_name`.
`der_codec`: `DER_* tag constants der_header der_next der_child der_len_size der_put_header der_put_tlv der_uint_valid der_time_parse der_days_from_civil der_oid_eq der_bytes_eq der_hexval`.
`pem`: `pem_encode pem_decode`.
`certificate`: `X509_KEY_ED25519 X509_KEY_X25519 X509_KU_* X509Cert x509_parse x509_cert_pubkey x509_verify_signature x509_verify_issued x509_is_self_issued x509_check_basic x509_check_ca x509_chain_verify X509Crl x509_crl_parse x509_crl_verify x509_crl_verify_issued x509_crl_revoked spki_encode_ed25519 spki_encode_x25519 pkcs8_encode_ed25519 pkcs8_encode_x25519 spki_decode pkcs8_decode`.

### Rules for consumers

* DER is read strictly: single byte tags, definite minimal lengths, the element must lie inside the buffer, certificates and keys must consume the whole buffer. Positive serial numbers of at most 21 bytes; times in `YYMMDDHHMMSSZ` or `YYYYMMDDHHMMSSZ` only, from 1970.
* `x509_chain_verify(chain, anchors, now, &depth)`: chain is the leaf then its intermediates in order; the anchors are trusted as given. Order of the checks per certificate: validity period, unknown critical extensions, issuer found (next chain element or an anchor, Name bytes equal), issuer is a CA (basicConstraints cA, keyUsage keyCertSign when present, pathLenConstraint), signature.
* Chain and issuer verification (`x509_verify_issued`, `x509_crl_verify_issued`) take Ed25519, ECDSA over P-256 and P-384 with SHA-256 or SHA-384, and RSA of 2048 to 4096 bits (PKCS#1 v1.5 or PSS with a salt as long as the digest). `x509_verify_signature` and `x509_crl_verify`, which take a bare 32 byte key, are Ed25519 only. Anything else is refused with `X509_E_UNSUPPORTED_SIGNATURE_ALGORITHM`.
* Revocation is explicit: `x509_crl_parse`, `x509_crl_verify` with the issuer key, `x509_crl_revoked`; the chain verifier does not consult CRLs.
* Nothing allocates and nothing calls the operating system. Names that contain digits keep the standard spelling in code only (`RENAMES.md`).

## Container adapters (part `container`)

Imports `$sc::value_container::base::errors`, `::limits`, `$sc::value_container::sealed::envelope`, `::record` (compile with `--root cr=<vetra>/std/crypto --root sc=<vetra>/std/core`). Names: `seal_value open_value sealed_key_reference encrypt_value decrypt_value tls_record_container_encode/decode tls_alert_container_encode/decode x509_container_encode/decode`.
