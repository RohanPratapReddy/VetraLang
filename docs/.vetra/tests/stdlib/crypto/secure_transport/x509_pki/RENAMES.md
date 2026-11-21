# Renames in tests/stdlib/crypto/x509_pki and std/crypto/secure_transport

File and folder names carry no digits or hyphens. Code identifiers keep the standard spelling.

| Document name | File name | Code names |
| :--- | :--- | :--- |
| `std-crypto-secure-transport-library.md` module | `x509_pki.vtra`, parts in `x509_pki/` | |
| `X509PkiError` | `errors.vtra` | `X509_E_*` |
| ASN.1 DER | `der_codec.vtra` | `der_*` |
| PEM | `pem.vtra` | `pem_*` |
| X.509, CRL, chain validation, SPKI, PKCS#8 | `certificate.vtra` | `x509_*`, `spki_*`, `pkcs8_*`, `X509Cert`, `X509Crl` |
| test units | `cert_table`, `chain_table`, `keys_table`, `malformed_table`, `der_vectors` | |
x509: token added to tests/tools/layout_digit_names.table (the scaffolding module name x509_pki is spec-mandated)
