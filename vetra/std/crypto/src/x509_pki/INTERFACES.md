# x509_pki: interfaces and conventions

Facade `../x509_pki.vtra`, parts in this folder. Import `$import: $cr::x509_pki;` (compile with `--root cr=<vetra>/std/crypto/src --root sc=<vetra>/std/core/src`); parts import alone. Level `$lang: 1;`. Built on `crypto_core` (status codes, base64 codec) and `dh_ecc` (Ed25519 verification). Everything here handles public data.

## Conventions of the concrete subset

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, X509PkiError]` | `int64` status: 0 or the band number `X509_E_*` (E7400 .. E7413 of the document, plus `X509_E_BAD_SIGNATURE` 7420 and `X509_E_BUFFER_TOO_SMALL` 7421 local to this module) | payload enums, generics |
| `Certificate`, `CertificateRevocationList`, `PublicKey` classes | records of offsets into the caller's DER buffer: `X509Cert`, `X509Crl` (the buffer must outlive the record and must not change) | classes, slices in structs |
| `Store`, verification builders | the `anchors` argument of `x509_chain_verify` (concatenated DER certificates) | classes |
| `validation_time` | `uint64` seconds since 1970-01-01 UTC | time types |
| `$buf[u8]` results | caller output slices | allocator at this rung |

## Names

`errors`: `X509_OK X509_E_* x509_error_name`.
`der_codec`: `DER_* tag constants der_header der_next der_child der_len_size der_put_header der_put_tlv der_uint_valid der_time_parse der_days_from_civil der_oid_eq der_bytes_eq der_hexval`.
`pem`: `pem_encode pem_decode`.
`certificate`: `X509_KEY_ED25519 X509_KEY_X25519 X509_KU_* X509Cert x509_parse x509_cert_pubkey x509_verify_signature x509_is_self_issued x509_check_basic x509_check_ca x509_chain_verify X509Crl x509_crl_parse x509_crl_verify x509_crl_revoked spki_encode_ed25519 spki_encode_x25519 pkcs8_encode_ed25519 pkcs8_encode_x25519 spki_decode pkcs8_decode`.

## Rules for consumers

* DER is read strictly: single byte tags, definite minimal lengths, the element must lie inside the buffer, certificates and keys must consume the whole buffer. Positive serial numbers of at most 21 bytes; times in `YYMMDDHHMMSSZ` or `YYYYMMDDHHMMSSZ` only, from 1970.
* `x509_chain_verify(chain, anchors, now, &depth)`: chain is the leaf then its intermediates in order; the anchors are trusted as given. Order of the checks per certificate: validity period, unknown critical extensions, issuer found (next chain element or an anchor, Name bytes equal), issuer is a CA (basicConstraints cA, keyUsage keyCertSign when present, pathLenConstraint), Ed25519 signature.
* Signatures other than Ed25519 (RSA, ECDSA) are parsed (the certificate is accepted by `x509_parse`) and refused with `X509_E_UNSUPPORTED_SIGNATURE_ALGORITHM` at verification.
* Revocation is explicit: `x509_crl_parse`, `x509_crl_verify` with the issuer key, `x509_crl_revoked`; the chain verifier does not consult CRLs.
* Nothing allocates and nothing calls the operating system. Names that contain digits keep the standard spelling in code only (`RENAMES.md`).
