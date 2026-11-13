# STANDARD X.509 PKI, OCSP, CT & KEY SERIALIZATION LIBRARY ($std::crypto::x509, serialization)

- **NOTE**: This specification defines **`$std::crypto::x509`**, **`$std::crypto::pki`**, **`$std::crypto::serialization`**, **`$std::crypto::pkcs12`**, and **`$std::crypto::pkcs7`** (member module `#8` of the [`std-crypto`](std-crypto-library.md) package, registered in **`$default`**).
- **NOTE**: Delivers complete parity with Python's `cryptography.hazmat.primitives.serialization` (PEM, DER, OpenSSH, PKCS#8, SubjectPublicKeyInfo, PKCS#1, `SSHCertificate`, `pkcs12`, `pkcs7`) and `cryptography.x509` (all Certificates, Builders, CSRs, CRLs, `ObjectIdentifier`, `Name`/`RelativeDistinguishedName`/`NameAttribute`, all OID catalogs, all 8 `GeneralName` variants, all 25+ X.509 & CRL extensions, Certificate Transparency SCTs, `x509.ocsp`, and RFC 5280 `x509.verification` `PolicyBuilder` / `ServerVerifier` / `ClientVerifier`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$const_time`, `$secure_zero`). Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE (execution model, Hyper-Async)**: parsing, encoding, signing, signature verification and RFC 5280 path validation over a preloaded `Store` are `COMPUTE` (bounded CPU work, never parks). Everything that touches the network or OS trust stores - OCSP/CRL fetch, AIA `caIssuers` chasing, CT log inclusion proofs, TSA requests, system store loading, bulk bundle parsing above 1 MiB, password-based key derivation on UI routines - is `ASYNC` (`*_async` twin returning `$handle[Result[T, X509PkiError]]`, completing via `$intr_cycle`). The library contains **no `SYNC-GATE`** except constant-time zeroization of decrypted private keys and passwords on `$drop` (`Zeroizing[T]`). Private keys live in `$tier1_secure_sram`/mlock-ed `$tier2_dram`; parsed certificates and the revocation cache are ordinary `$tier2_dram`.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

## TABLE OF CONTENTS

1. Key & parameter serialization (PEM, DER, OpenSSH, PKCS#8/#12, PKCS#7) - 1.1 format and encryption tables
2. X.509 core types, OID catalogs, names & general names - 2.1 OID values, 2.2 name rules
3. Extensions, certificates, CSRs, CRLs, OCSP, CT & verification - 3.1 extension semantics, 3.2 `Certificate` API
4. Path validation state machine (`$stmac`)
5. Trust stores, algorithm policy, verification profiles, async revocation, Certificate Transparency
6. SSH certificates and OpenSSH key format
7. CMS / PKCS#7 and RFC 3161 timestamps
8. OpenSSL `X509_V_ERR_*` mapping
9. Errors (`X509PkiError`) and PyCA mapping
10. Ownership, thread-safety, complexity, edge cases
11. Worked examples
12. Cross-language mapping, tests, benchmarks; `$export`

---

# 1. KEY & PARAMETER SERIALIZATION (`PEM`, `DER`, `OpenSSH`, `PKCS#12`, `PKCS#7`) (`$std::crypto::serialization`)

```vetra
$enum: Encoding { PEM, DER, OpenSSH, Raw, X962, SMIME }
$enum: PrivateFormat { PKCS8, TraditionalOpenSSL, Raw, OpenSSH, PKCS12 }
$enum: PublicFormat { SubjectPublicKeyInfo, PKCS1, OpenSSH, Raw, CompressedPoint, UncompressedPoint }
$enum: ParameterFormat { PKCS3 }

$trait: KeySerializationEncryption {
    $fn:"encryption_name"($self_ref) -> str;
}

$cls: "NoEncryption" {
    $mtd: "new"() -> NoEncryption;
}

$cls: "BestAvailableEncryption" {
    $field: Zeroizing[$buf[u8]] password;
    $mtd: "new"(&$buf[u8] password) -> Result[BestAvailableEncryption, CryptoError];
}

$cls: "KeySerializationEncryptionBuilder" {
    $mtd: "new"() -> KeySerializationEncryptionBuilder;
    $mtd: "private_format"($self_ref, PrivateFormat fmt) -> &Self;
    $mtd: "kdf_hmac"($self_ref, HashAlgorithm hmac_hash) -> &Self;
    $mtd: "build"($self_ref, &$buf[u8] password) -> KeySerializationEncryption;
}

# Universal Key & Parameter Loaders (auto-dispatches RSA, DSA, EC, Ed25519, Ed448, X25519, X448, DH, ML-KEM, ML-DSA)
$fn:"load_pem_private_key"(&$buf[u8] data, Option[&$buf[u8]] password <- None, bool unsafe_skip_rsa_key_validation <- false) -> Result[PrivateKeyTypes, CryptoError];
$fn:"load_pem_public_key"(&$buf[u8] data) -> Result[PublicKeyTypes, CryptoError];
$fn:"load_pem_parameters"(&$buf[u8] data) -> Result[DHParameters, CryptoError];
$fn:"load_der_private_key"(&$buf[u8] data, Option[&$buf[u8]] password <- None, bool unsafe_skip_rsa_key_validation <- false) -> Result[PrivateKeyTypes, CryptoError];
$fn:"load_der_public_key"(&$buf[u8] data) -> Result[PublicKeyTypes, CryptoError];
$fn:"load_der_parameters"(&$buf[u8] data) -> Result[DHParameters, CryptoError];

# OpenSSH Key & Certificate APIs
$enum: SSHCertificateType { USER, HOST }

$fn:"load_ssh_public_key"(&$buf[u8] data) -> Result[PublicKeyTypes, CryptoError];
$fn:"load_ssh_private_key"(&$buf[u8] data, Option[&$buf[u8]] password <- None) -> Result[PrivateKeyTypes, CryptoError];
$fn:"load_ssh_public_identity"(&$buf[u8] data) -> Result[Any, CryptoError];

$cls: "SSHCertificate" {
    $mtd: "serial"($self_ref) -> u64;
    $mtd: "key_id"($self_ref) -> str;
    $mtd: "nonce"($self_ref) -> $buf[u8];
    $mtd: "valid_after"($self_ref) -> u64;
    $mtd: "valid_before"($self_ref) -> u64;
    $mtd: "cert_type"($self_ref) -> SSHCertificateType;
    $mtd: "valid_principals"($self_ref) -> $list[str];
    $mtd: "critical_options"($self_ref) -> $dict[str, str];
    $mtd: "extensions"($self_ref) -> $dict[str, str];
    $mtd: "public_key"($self_ref) -> PublicKeyTypes;
    $mtd: "signature_key"($self_ref) -> PublicKeyTypes;
    $mtd: "verify_cert_signature"($self_ref) -> Result[void, InvalidSignature];
    $mtd: "public_bytes"($self_ref) -> $buf[u8];
    $static $method: "from_bytes"(&$buf[u8] data) -> Result[SSHCertificate, CryptoError];
}

$cls: "SSHCertificateBuilder" {
    $mtd: "new"() -> SSHCertificateBuilder;
    $mtd: "serial"($mut self, u64 serial) -> Self;
    $mtd: "type"($mut self, SSHCertificateType cert_type) -> Self;
    $mtd: "key_id"($mut self, str key_id) -> Self;
    $mtd: "valid_after"($mut self, u64 unix_secs) -> Self;
    $mtd: "valid_before"($mut self, u64 unix_secs) -> Self;
    $mtd: "valid_principals"($mut self, &$list[str] principals) -> Self;
    $mtd: "add_critical_option"($mut self, str name, str value) -> Self;
    $mtd: "add_extension"($mut self, str name, str value) -> Self;
    $mtd: "public_key"($mut self, &PublicKeyTypes public_key) -> Self;
    $mtd: "valid_for_all_principals"($mut self) -> Self;
    $mtd: "sign"($self_ref, &PrivateKeyTypes ca_private_key) -> Result[SSHCertificate, CryptoError];
}

# PKCS#12 (.p12 / .pfx) & PKCS#7 / CMS Signing
$cls: "PKCS12Certificate" {
    $field: Certificate cert;
    $field: Option[$buf[u8]] friendly_name;
    $mtd: "new"(Certificate cert, Option[$buf[u8]] friendly_name <- None) -> PKCS12Certificate;
}

$cls: "PKCS12Bundle" {
    $field: Option[PrivateKeyTypes] key;
    $field: Option[PKCS12Certificate] cert;
    $field: $list[PKCS12Certificate] additional_certs;
}

$fn:"load_key_and_certificates"(&$buf[u8] data, Option[&$buf[u8]] password <- None) -> Result[(Option[PrivateKeyTypes], Option[Certificate], $list[Certificate]), CryptoError];
$fn:"load_pkcs12"(&$buf[u8] data, Option[&$buf[u8]] password <- None) -> Result[PKCS12Bundle, CryptoError];
$fn:"serialize_key_and_certificates"(Option[&$buf[u8]] name, Option[&PrivateKeyTypes] key, Option[&Certificate] cert, Option[&$list[Certificate]] cas, &KeySerializationEncryption encryption_algorithm) -> Result[$buf[u8], CryptoError];

$enum: PKCS7Options { Text, Binary, DetachedSignature, NoCapabilities, NoAttributes, NoCerts }
$enum: PBES { PBESv1SHA1And3KeyTripleDESCBC, PBESv2SHA256AndAES256CBC }

$cls: "PKCS7SignatureBuilder" {
    $mtd: "new"(Option[&$buf[u8]] data <- None, &$list[(Certificate, PrivateKeyTypes, HashAlgorithm)] signers <- [], &$list[Certificate] additional_certs <- []) -> PKCS7SignatureBuilder;
    $mtd: "set_data"($mut self, &$buf[u8] data) -> Self;
    $mtd: "add_signer"($mut self, &Certificate cert, &PrivateKeyTypes private_key, &HashAlgorithm hash_algorithm, Option[AsymmetricPadding] rsa_padding <- None) -> Self;
    $mtd: "add_certificate"($mut self, &Certificate certificate) -> Self;
    $mtd: "sign"($self_ref, Encoding encoding, &$list[PKCS7Options] options <- []) -> Result[$buf[u8], CryptoError];
}

$cls: "PKCS7EnvelopeBuilder" {
    $mtd: "new"() -> PKCS7EnvelopeBuilder;
    $mtd: "set_data"($mut self, &$buf[u8] data) -> Self;
    $mtd: "add_recipient"($mut self, &Certificate certificate) -> Self;
    $mtd: "encrypt"($self_ref, Encoding encoding, &$list[PKCS7Options] options <- []) -> Result[$buf[u8], CryptoError];
}

$fn:"load_pem_pkcs7_certificates"(&$buf[u8] data) -> Result[$list[Certificate], CryptoError];
$fn:"load_der_pkcs7_certificates"(&$buf[u8] data) -> Result[$list[Certificate], CryptoError];
```

### 1.1 Serialization formats, defaults and algorithm tables

| Format | `Encoding` / `PrivateFormat` / `PublicFormat` | Armor / label | Standard | Notes |
| :--- | :--- | :--- | :--- | :--- |
| PKCS#8 private key | `PEM`/`DER` + `PKCS8` | `PRIVATE KEY`, `ENCRYPTED PRIVATE KEY` | RFC 5958 | default for every algorithm incl. Ed25519, X25519, ML-DSA, ML-KEM; encrypted form is PBES2 |
| Traditional OpenSSL | `TraditionalOpenSSL` | `RSA PRIVATE KEY`, `EC PRIVATE KEY`, `DSA PRIVATE KEY` | PKCS#1 RFC 8017 / SEC1 RFC 5915 | legacy `Proc-Type: 4,ENCRYPTED` + `DEK-Info` PEM encryption uses an MD5-based KDF and is **read-only**, gated by `@cfg(feature = "crypto_legacy")` (gap R2-F2-01) |
| SubjectPublicKeyInfo | `SubjectPublicKeyInfo` | `PUBLIC KEY` | RFC 5280 / 5480 | |
| PKCS#1 public | `PKCS1` | `RSA PUBLIC KEY` | RFC 8017 | RSA only |
| Raw | `Raw` | none | RFC 7748/8032 | Ed25519/Ed448/X25519/X448 32/57/32/56 B; ML-DSA/ML-KEM raw seeds |
| X9.62 point | `X962` with `CompressedPoint` / `UncompressedPoint` | none | SEC1 2.3.3 | `02/03||X` (33 B P-256) or `04||X||Y` (65 B) |
| OpenSSH | `OpenSSH` | `OPENSSH PRIVATE KEY`, `ssh-ed25519 AAAA...` | PROTOCOL.key, RFC 4253 | bcrypt-KDF + aes256-ctr / chacha20-poly1305@openssh.com for encrypted private keys |
| PKCS#12 | `PKCS12` | binary | RFC 7292 | HMAC-SHA-256 / PBMAC1 (RFC 9579) MAC; PBES2-AES-256-CBC for key bags; legacy 3DES/RC2 read-only under `crypto_legacy` |
| PKCS#7 / CMS | `DER`, `PEM`, `SMIME` | `PKCS7`, `CMS` | RFC 2315 / 5652 | see section 7 |
| DH parameters | `ParameterFormat::PKCS3` | `DH PARAMETERS` | PKCS#3 | RFC 7919 named groups are preferred |

> **PENDING CONVENTION (R2-F2-01)**: `@cfg(feature = "crypto_legacy")` is used as the gate for weak/legacy algorithms (replacing the undefined `$unsafe_legacy` flag of the earlier draft); the conventions define `@cfg(feature = "...")` predicates but no registry of crypto feature names. Proposed: package feature `crypto_legacy` of `std-crypto`, off by default, never enabled by any profile.

**Encryption defaults.** `BestAvailableEncryption` uses PBES2 with PBKDF2-HMAC-SHA-256 (600 000 iterations, the OWASP 2023 value; 16-byte random salt) + AES-256-CBC for PKCS#8, and the PKCS#12 profile `PBES::PBESv2SHA256AndAES256CBC` for `.p12`. Argon2id wrapping (RFC 9106 parameters in a Vetra-private PBES3 OID) is available as `KeySerializationEncryptionBuilder::kdf_argon2id(...)` but produces a file other toolkits cannot read; it is tagged `$nonportable`. `NoEncryption` writes an unprotected key and emits a `$lint` warning when the target path is world-readable. Password buffers are `Zeroizing[$buf[u8]]`; passwords are never logged and `BadPassword` is returned for both a wrong password and a corrupted MAC (no oracle).

**Execution class**: all load/serialize functions are `COMPUTE` (bounded by input size; password-based key derivation is `O(iterations)` of constant-time hashing and yields to `$tc` every 4096 iterations). Parsing a certificate bundle larger than 1 MiB has an `*_async` twin (`load_pem_x509_certificates_async`) that streams blocks through `$tier2_dram` and returns `$handle[Result[$list[Certificate], X509PkiError]]`.

```vetra
$enum: SecretEncoding { Utf8, Bmp }                         # PKCS#12 passwords are BMPString (UTF-16BE + 00 00) in the legacy KDF

# Encoding-sniffing loaders: PEM or DER, any key type, any supported password-protection scheme
$fn:"load_private_key_auto"(&$buf[u8] data, Option[&$buf[u8]] password <- None) -> Result[PrivateKeyTypes, X509PkiError];
$fn:"load_public_key_auto"(&$buf[u8] data) -> Result[PublicKeyTypes, X509PkiError];
$fn:"serialize_private_key"(&PrivateKeyTypes key, Encoding enc, PrivateFormat fmt, &KeySerializationEncryption protection) -> Result[$buf[u8], X509PkiError];
$fn:"serialize_public_key"(&PublicKeyTypes key, Encoding enc, PublicFormat fmt) -> Result[$buf[u8], X509PkiError];
$fn:"serialize_parameters"(&DHParameters p, Encoding enc, ParameterFormat fmt) -> $buf[u8];
$fn:"spki_fingerprint"(&PublicKeyTypes key, &HashAlgorithm h) -> $buf[u8];       # pinning digest of the DER SubjectPublicKeyInfo
```

Note: `load_pem_private_key`'s `unsafe_skip_rsa_key_validation` skips the `p*q == n`, `d*e == 1 mod lcm(p-1,q-1)` and `dp/dq/qinv` consistency checks (PyCA parity); it exists for hot-path loaders of already-trusted keys and sets a `$lint` warning. Loaders reject DER with indefinite lengths, non-minimal length encodings and trailing bytes (`DerParseError`) because DER is canonical by definition.


---

# 2. X.509 CORE TYPES, OID CATALOGS, NAMES & GENERAL NAMES (`$std::crypto::x509`)

```vetra
$enum: X509Version { v1, v3 }
$enum: TLSFeatureType { status_request, status_request_v2 }
@error_band("E13580..E13599", discr: "external")
$enum: ReasonFlags : u8 { unspecified = 0, key_compromise = 1, ca_compromise = 2, affiliation_changed = 3, superseded = 4, cessation_of_operation = 5, certificate_hold = 6, remove_from_crl = 8, privilege_withdrawn = 9, aa_compromise = 10 }   # RFC 5280 CRLReason values (7 unused); discr external

$cls: "ObjectIdentifier" {
    $field: str dotted_string;
    $mtd: "new"(str oid) -> Result[ObjectIdentifier, CryptoError];
}

$cls: "NameOID" {
    $static $field: ObjectIdentifier COMMON_NAME;
    $static $field: ObjectIdentifier COUNTRY_NAME;
    $static $field: ObjectIdentifier LOCALITY_NAME;
    $static $field: ObjectIdentifier STATE_OR_PROVINCE_NAME;
    $static $field: ObjectIdentifier STREET_ADDRESS;
    $static $field: ObjectIdentifier ORGANIZATION_NAME;
    $static $field: ObjectIdentifier ORGANIZATIONAL_UNIT_NAME;
    $static $field: ObjectIdentifier SERIAL_NUMBER;
    $static $field: ObjectIdentifier SURNAME;
    $static $field: ObjectIdentifier GIVEN_NAME;
    $static $field: ObjectIdentifier TITLE;
    $static $field: ObjectIdentifier EMAIL_ADDRESS;
    $static $field: ObjectIdentifier DOMAIN_COMPONENT;
    $static $field: ObjectIdentifier USER_ID;
    $static $field: ObjectIdentifier JURISDICTION_COUNTRY_NAME;
    $static $field: ObjectIdentifier JURISDICTION_LOCALITY_NAME;
    $static $field: ObjectIdentifier JURISDICTION_STATE_OR_PROVINCE_NAME;
    $static $field: ObjectIdentifier BUSINESS_CATEGORY;
    $static $field: ObjectIdentifier POSTAL_ADDRESS;
    $static $field: ObjectIdentifier POSTAL_CODE;
    $static $field: ObjectIdentifier GENERATION_QUALIFIER;
    $static $field: ObjectIdentifier DN_QUALIFIER;
    $static $field: ObjectIdentifier PSEUDONYM;
    $static $field: ObjectIdentifier INN;
    $static $field: ObjectIdentifier OGRN;
    $static $field: ObjectIdentifier SNILS;
    $static $field: ObjectIdentifier UNSTRUCTURED_NAME;
    $static $field: ObjectIdentifier X500_UNIQUE_IDENTIFIER;
    $static $field: ObjectIdentifier INITIALS;
    $static $field: ObjectIdentifier ORGANIZATION_IDENTIFIER;
}

$cls: "ExtensionOID" {
    $static $field: ObjectIdentifier SUBJECT_DIRECTORY_ATTRIBUTES;
    $static $field: ObjectIdentifier SUBJECT_KEY_IDENTIFIER;
    $static $field: ObjectIdentifier KEY_USAGE;
    $static $field: ObjectIdentifier SUBJECT_ALTERNATIVE_NAME;
    $static $field: ObjectIdentifier ISSUER_ALTERNATIVE_NAME;
    $static $field: ObjectIdentifier BASIC_CONSTRAINTS;
    $static $field: ObjectIdentifier NAME_CONSTRAINTS;
    $static $field: ObjectIdentifier CRL_DISTRIBUTION_POINTS;
    $static $field: ObjectIdentifier CERTIFICATE_POLICIES;
    $static $field: ObjectIdentifier POLICY_MAPPINGS;
    $static $field: ObjectIdentifier AUTHORITY_KEY_IDENTIFIER;
    $static $field: ObjectIdentifier POLICY_CONSTRAINTS;
    $static $field: ObjectIdentifier EXTENDED_KEY_USAGE;
    $static $field: ObjectIdentifier FRESHEST_CRL;
    $static $field: ObjectIdentifier INHIBIT_ANY_POLICY;
    $static $field: ObjectIdentifier ISSUING_DISTRIBUTION_POINT;
    $static $field: ObjectIdentifier AUTHORITY_INFORMATION_ACCESS;
    $static $field: ObjectIdentifier SUBJECT_INFORMATION_ACCESS;
    $static $field: ObjectIdentifier OCSP_NO_CHECK;
    $static $field: ObjectIdentifier TLS_FEATURE;
    $static $field: ObjectIdentifier CRL_NUMBER;
    $static $field: ObjectIdentifier DELTA_CRL_INDICATOR;
    $static $field: ObjectIdentifier PRECERT_SIGNED_CERTIFICATE_TIMESTAMPS;
    $static $field: ObjectIdentifier PRECERT_POISON;
    $static $field: ObjectIdentifier SIGNED_CERTIFICATE_TIMESTAMPS;
    $static $field: ObjectIdentifier MS_CERTIFICATE_TEMPLATE;
    $static $field: ObjectIdentifier ADMISSIONS;
    $static $field: ObjectIdentifier PRIVATE_KEY_USAGE_PERIOD;
}

$cls: "ExtendedKeyUsageOID" {
    $static $field: ObjectIdentifier SERVER_AUTH;
    $static $field: ObjectIdentifier CLIENT_AUTH;
    $static $field: ObjectIdentifier CODE_SIGNING;
    $static $field: ObjectIdentifier EMAIL_PROTECTION;
    $static $field: ObjectIdentifier TIME_STAMPING;
    $static $field: ObjectIdentifier OCSP_SIGNING;
    $static $field: ObjectIdentifier ANY_EXTENDED_KEY_USAGE;
    $static $field: ObjectIdentifier SMARTCARD_LOGON;
    $static $field: ObjectIdentifier KERBEROS_PKINIT_KDC;
    $static $field: ObjectIdentifier IPSEC_IKE;
    $static $field: ObjectIdentifier CERTIFICATE_TRANSPARENCY;
    $static $field: ObjectIdentifier BUNDLE_SECURITY;
}

$cls: "SignatureAlgorithmOID" {
    $static $field: ObjectIdentifier RSA_WITH_MD5;
    $static $field: ObjectIdentifier RSA_WITH_SHA1;
    $static $field: ObjectIdentifier RSA_WITH_SHA224;
    $static $field: ObjectIdentifier RSA_WITH_SHA256;
    $static $field: ObjectIdentifier RSA_WITH_SHA384;
    $static $field: ObjectIdentifier RSA_WITH_SHA512;
    $static $field: ObjectIdentifier RSA_WITH_SHA3_224;
    $static $field: ObjectIdentifier RSA_WITH_SHA3_256;
    $static $field: ObjectIdentifier RSA_WITH_SHA3_384;
    $static $field: ObjectIdentifier RSA_WITH_SHA3_512;
    $static $field: ObjectIdentifier RSASSA_PSS;
    $static $field: ObjectIdentifier ECDSA_WITH_SHA1;
    $static $field: ObjectIdentifier ECDSA_WITH_SHA224;
    $static $field: ObjectIdentifier ECDSA_WITH_SHA256;
    $static $field: ObjectIdentifier ECDSA_WITH_SHA384;
    $static $field: ObjectIdentifier ECDSA_WITH_SHA512;
    $static $field: ObjectIdentifier ECDSA_WITH_SHA3_224;
    $static $field: ObjectIdentifier ECDSA_WITH_SHA3_256;
    $static $field: ObjectIdentifier ECDSA_WITH_SHA3_384;
    $static $field: ObjectIdentifier ECDSA_WITH_SHA3_512;
    $static $field: ObjectIdentifier DSA_WITH_SHA1;
    $static $field: ObjectIdentifier DSA_WITH_SHA224;
    $static $field: ObjectIdentifier DSA_WITH_SHA256;
    $static $field: ObjectIdentifier DSA_WITH_SHA384;
    $static $field: ObjectIdentifier DSA_WITH_SHA512;
    $static $field: ObjectIdentifier ED25519;
    $static $field: ObjectIdentifier ED448;
}

$cls: "PublicKeyAlgorithmOID" {
    $static $field: ObjectIdentifier RSAES_PKCS1_v1_5;
    $static $field: ObjectIdentifier RSASSA_PSS;
    $static $field: ObjectIdentifier EC_PUBLIC_KEY;
    $static $field: ObjectIdentifier DSA;
    $static $field: ObjectIdentifier ED25519;
    $static $field: ObjectIdentifier ED448;
    $static $field: ObjectIdentifier X25519;
    $static $field: ObjectIdentifier X448;
}

$cls: "OtherNameFormOID" {
    $static $field: ObjectIdentifier PERMANENT_IDENTIFIER;
    $static $field: ObjectIdentifier HARDWARE_MODULE_NAME;
    $static $field: ObjectIdentifier UPN;
    $static $field: ObjectIdentifier SRV_NAME;
}

$cls: "AuthorityInformationAccessOID" {
    $static $field: ObjectIdentifier CA_ISSUERS;
    $static $field: ObjectIdentifier OCSP;
}

$cls: "CertificatePoliciesOID" {
    $static $field: ObjectIdentifier CPS_QUALIFIER;
    $static $field: ObjectIdentifier CPS_USER_NOTICE;
    $static $field: ObjectIdentifier ANY_POLICY;
}

$cls: "CRLEntryExtensionOID" {
    $static $field: ObjectIdentifier CERTIFICATE_ISSUER;
    $static $field: ObjectIdentifier CRL_REASON;
    $static $field: ObjectIdentifier INVALIDITY_DATE;
}

$cls: "OCSPExtensionOID" {
    $static $field: ObjectIdentifier NONCE;
    $static $field: ObjectIdentifier ACCEPTABLE_RESPONSES;
}

$cls: "AttributeOID" {
    $static $field: ObjectIdentifier CHALLENGE_PASSWORD;
    $static $field: ObjectIdentifier UNSTRUCTURED_NAME;
    $static $field: ObjectIdentifier EXT_CERT_ATTRS;
}

$cls: "NameAttribute" {
    $field: ObjectIdentifier oid;
    $field: str value;
    $mtd: "new"(ObjectIdentifier oid, str value) -> NameAttribute;
    $mtd: "rfc4514_string"($self_ref) -> str;
}

$cls: "RelativeDistinguishedName" {
    $mtd: "new"(&$list[NameAttribute] attributes) -> RelativeDistinguishedName;
    $mtd: "get_attributes_for_oid"($self_ref, &ObjectIdentifier oid) -> $list[NameAttribute];
    $mtd: "rfc4514_string"($self_ref) -> str;
}

$cls: "Name" {
    $field: $list[RelativeDistinguishedName] rdns;
    $mtd: "new"(&$list[NameAttribute] attributes) -> Name;
    $mtd: "from_rdns"(&$list[RelativeDistinguishedName] rdns) -> Name;
    $static $method: "from_rfc4514_string"(str data) -> Result[Name, CryptoError];
    $mtd: "get_attributes_for_oid"($self_ref, &ObjectIdentifier oid) -> $list[NameAttribute];
    $mtd: "rfc4514_string"($self_ref, Option[$dict[ObjectIdentifier, str]] attr_name_overrides <- None) -> str;
    $mtd: "public_bytes"($self_ref) -> $buf[u8];
}

# GeneralName Hierarchy
$trait: GeneralName { $fn:"value_str"($self_ref) -> str; }
$cls: "DNSName"                    { $field: str value; $mtd: "new"(str value) -> DNSName; }
$cls: "RFC822Name"                 { $field: str value; $mtd: "new"(str value) -> RFC822Name; }
$cls: "DirectoryName"              { $field: Name value; $mtd: "new"(Name value) -> DirectoryName; }
$cls: "UniformResourceIdentifier"  { $field: str value; $mtd: "new"(str value) -> UniformResourceIdentifier; }
$cls: "IPAddress"                  { $field: str value; $mtd: "new"(str ip_or_cidr) -> IPAddress; }
$cls: "RegisteredID"               { $field: ObjectIdentifier value; $mtd: "new"(ObjectIdentifier value) -> RegisteredID; }
$cls: "OtherName"                  { $field: ObjectIdentifier type_id; $field: $buf[u8] value; $mtd: "new"(ObjectIdentifier type_id, $buf[u8] value) -> OtherName; }
```

### 2.1 OID value table (normative values)

Every `$static $field: ObjectIdentifier` of the OID catalogs above has the dotted value below (the full catalogs follow PyCA `cryptography.x509.oid`; additional rows are Vetra additions for post-quantum and CT).

| Class | Name | Dotted OID |
| :--- | :--- | :--- |
| `NameOID` | `COMMON_NAME` / `COUNTRY_NAME` / `LOCALITY_NAME` / `STATE_OR_PROVINCE_NAME` | `2.5.4.3` / `2.5.4.6` / `2.5.4.7` / `2.5.4.8` |
| `NameOID` | `ORGANIZATION_NAME` / `ORGANIZATIONAL_UNIT_NAME` / `SERIAL_NUMBER` / `EMAIL_ADDRESS` | `2.5.4.10` / `2.5.4.11` / `2.5.4.5` / `1.2.840.113549.1.9.1` |
| `NameOID` | `DOMAIN_COMPONENT` / `USER_ID` / `ORGANIZATION_IDENTIFIER` | `0.9.2342.19200300.100.1.25` / `0.9.2342.19200300.100.1.1` / `2.5.4.97` |
| `ExtensionOID` | `SUBJECT_KEY_IDENTIFIER` / `KEY_USAGE` / `SUBJECT_ALTERNATIVE_NAME` / `BASIC_CONSTRAINTS` | `2.5.29.14` / `2.5.29.15` / `2.5.29.17` / `2.5.29.19` |
| `ExtensionOID` | `NAME_CONSTRAINTS` / `CRL_DISTRIBUTION_POINTS` / `CERTIFICATE_POLICIES` / `AUTHORITY_KEY_IDENTIFIER` / `EXTENDED_KEY_USAGE` | `2.5.29.30` / `2.5.29.31` / `2.5.29.32` / `2.5.29.35` / `2.5.29.37` |
| `ExtensionOID` | `AUTHORITY_INFORMATION_ACCESS` / `SIGNED_CERTIFICATE_TIMESTAMPS` / `PRECERT_POISON` | `1.3.6.1.5.5.7.1.1` / `1.3.6.1.4.1.11129.2.4.2` / `1.3.6.1.4.1.11129.2.4.3` |
| `ExtendedKeyUsageOID` | `SERVER_AUTH` / `CLIENT_AUTH` / `CODE_SIGNING` / `EMAIL_PROTECTION` / `TIME_STAMPING` / `OCSP_SIGNING` | `1.3.6.1.5.5.7.3.1` / `.2` / `.3` / `.4` / `.8` / `.9` |
| `SignatureAlgorithmOID` | `RSA_WITH_SHA256` / `RSASSA_PSS` / `ECDSA_WITH_SHA256` / `ECDSA_WITH_SHA384` | `1.2.840.113549.1.1.11` / `1.2.840.113549.1.1.10` / `1.2.840.10045.4.3.2` / `1.2.840.10045.4.3.3` |
| `SignatureAlgorithmOID` | `ED25519` / `ED448` | `1.3.101.112` / `1.3.101.113` |
| `PublicKeyAlgorithmOID` | `X25519` / `X448` / `EC_PUBLIC_KEY` / `RSAES_PKCS1_v1_5` | `1.3.101.110` / `1.3.101.111` / `1.2.840.10045.2.1` / `1.2.840.113549.1.1.1` |
| `SignatureAlgorithmOID` (Vetra) | `ML_DSA_44` / `ML_DSA_65` / `ML_DSA_87` (FIPS 204) | `2.16.840.1.101.3.4.3.17` / `.18` / `.19` |
| `PublicKeyAlgorithmOID` (Vetra) | `ML_KEM_512` / `ML_KEM_768` / `ML_KEM_1024` (FIPS 203) | `2.16.840.1.101.3.4.4.1` / `.2` / `.3` |

Rows marked (Vetra) are static fields added to the classes (`SignatureAlgorithmOID::ML_DSA_44`, ...); SLH-DSA (FIPS 205) OIDs live under `2.16.840.1.101.3.4.3.20..31` and are exposed as `SLH_DSA_SHA2_128S` ... `SLH_DSA_SHAKE_256F`. Unknown OIDs round-trip through `UnrecognizedExtension`/`OtherName` without loss.

### 2.2 Name handling rules

- `Name::rfc4514_string` emits RDNs in reverse (most-specific-first) order and escapes `, + " \ < > ;` and leading `#`/space and trailing space; `from_rfc4514_string` is its exact inverse (round-trip property test in section 12).
- `DirectoryName` comparison follows RFC 5280 section 7.1: attribute-value strings are compared after case folding and internal-whitespace compression (the simplified RFC 5280 section 7.1 profile), but `public_bytes` always preserves the original encoding (`PrintableString`, `UTF8String`, ...).
- `DNSName`/`RFC822Name` accept A-labels only on the wire; the constructor converts U-labels with IDNA 2008 (strict) and rejects mixed forms; `IPAddress::new("10.0.0.0/8")` is a CIDR constraint (valid only inside `NameConstraints`), a bare address is a SAN entry (4 or 16 octets).
- Maximum limits (DoS guards, all configurable on `Policy`): 128 RDNs per `Name`, 2^16 extensions per certificate, 1 MiB per extension value, ASN.1 nesting depth 64.


---

# 3. COMPLETE X.509 EXTENSIONS, CERTIFICATES, CSRs, CRLs, OCSP, CT & VERIFICATION

```vetra
$trait: ExtensionType {
    $fn:"oid"($self_ref) -> ObjectIdentifier;
    $fn:"public_bytes"($self_ref) -> $buf[u8];
}

$cls: "Extension"[T: ExtensionType] {
    $field: ObjectIdentifier oid;
    $field: bool critical;
    $field: T value;
}

$cls: "Extensions" {
    $mtd: "get_extension_for_oid"($self_ref, &ObjectIdentifier oid) -> Result[Extension[Any], ExtensionNotFound];
    $mtd: "get_extension_for_class"($self_ref, str ext_class_name) -> Result[Extension[Any], ExtensionNotFound];
}

$cls: "BasicConstraints"     { $field: bool ca; $field: Option[u32] path_length; $mtd: "new"(bool ca, Option[u32] path_length <- None) -> BasicConstraints; }
$cls: "KeyUsage"             { $field: bool digital_signature; $field: bool content_commitment; $field: bool key_encipherment; $field: bool data_encipherment; $field: bool key_agreement; $field: bool key_cert_sign; $field: bool crl_sign; $field: bool encipher_only; $field: bool decipher_only; $mtd: "new"(bool digital_signature, bool content_commitment, bool key_encipherment, bool data_encipherment, bool key_agreement, bool key_cert_sign, bool crl_sign, bool encipher_only, bool decipher_only) -> KeyUsage; }
$cls: "ExtendedKeyUsage"     { $field: $list[ObjectIdentifier] usages; $mtd: "new"(&$list[ObjectIdentifier] usages) -> ExtendedKeyUsage; }
$cls: "SubjectAlternativeName" { $mtd: "new"(&$list[GeneralName] general_names) -> SubjectAlternativeName; $mtd: "get_values_for_type"($self_ref, str kind) -> $list[Any]; }
$cls: "IssuerAlternativeName"  { $mtd: "new"(&$list[GeneralName] general_names) -> IssuerAlternativeName; $mtd: "get_values_for_type"($self_ref, str kind) -> $list[Any]; }
$cls: "SubjectKeyIdentifier" { $field: $buf[u8] digest; $static $method: "from_public_key"(&PublicKeyTypes public_key) -> SubjectKeyIdentifier; }
$cls: "AuthorityKeyIdentifier" { $field: Option[$buf[u8]] key_identifier; $field: Option[$list[GeneralName]] authority_cert_issuer; $field: Option[u128] authority_cert_serial_number; $static $method: "from_issuer_public_key"(&PublicKeyTypes public_key) -> AuthorityKeyIdentifier; $static $method: "from_issuer_subject_key_identifier"(&SubjectKeyIdentifier ski) -> AuthorityKeyIdentifier; }
$cls: "AccessDescription"    { $field: ObjectIdentifier access_method; $field: GeneralName access_location; $mtd: "new"(ObjectIdentifier method, GeneralName location) -> AccessDescription; }
$cls: "AuthorityInformationAccess" { $mtd: "new"(&$list[AccessDescription] descriptions) -> AuthorityInformationAccess; }
$cls: "SubjectInformationAccess"   { $mtd: "new"(&$list[AccessDescription] descriptions) -> SubjectInformationAccess; }
$cls: "DistributionPoint"    { $mtd: "new"(Option[&$list[GeneralName]] full_name, Option[&RelativeDistinguishedName] relative_name, Option[&$list[ReasonFlags]] reasons, Option[&$list[GeneralName]] crl_issuer) -> DistributionPoint; }
$cls: "CRLDistributionPoints"{ $mtd: "new"(&$list[DistributionPoint] distribution_points) -> CRLDistributionPoints; }
$cls: "FreshestCRL"          { $mtd: "new"(&$list[DistributionPoint] distribution_points) -> FreshestCRL; }
$cls: "IssuingDistributionPoint" { $mtd: "new"(Option[&$list[GeneralName]] full_name, Option[&RelativeDistinguishedName] relative_name, bool only_contains_user_certs, bool only_contains_ca_certs, Option[&$list[ReasonFlags]] only_some_reasons, bool indirect_crl, bool only_contains_attribute_certs) -> IssuingDistributionPoint; }
$cls: "NoticeReference"      { $field: Option[str] organization; $field: $list[u32] notice_numbers; $mtd: "new"(Option[str] org, &$list[u32] numbers) -> NoticeReference; }
$cls: "UserNotice"           { $field: Option[NoticeReference] notice_reference; $field: Option[str] explicit_text; $mtd: "new"(Option[NoticeReference] ref, Option[str] text) -> UserNotice; }
$cls: "PolicyInformation"    { $field: ObjectIdentifier policy_identifier; $mtd: "new"(ObjectIdentifier oid, Option[&$list[Any]] policy_qualifiers) -> PolicyInformation; }
$cls: "CertificatePolicies"  { $mtd: "new"(&$list[PolicyInformation] policies) -> CertificatePolicies; }
$cls: "PolicyConstraints"    { $field: Option[u32] require_explicit_policy; $field: Option[u32] inhibit_policy_mapping; $mtd: "new"(Option[u32] req, Option[u32] inhibit) -> PolicyConstraints; }
$cls: "NameConstraints"      { $mtd: "new"(Option[&$list[GeneralName]] permitted_subtrees, Option[&$list[GeneralName]] excluded_subtrees) -> NameConstraints; }
$cls: "InhibitAnyPolicy"     { $field: u32 skip_certs; $mtd: "new"(u32 skip_certs) -> InhibitAnyPolicy; }
$cls: "OCSPNoCheck"          { $mtd: "new"() -> OCSPNoCheck; }
$cls: "TLSFeature"           { $mtd: "new"(&$list[TLSFeatureType] features) -> TLSFeature; }
$cls: "PrecertPoison"        { $mtd: "new"() -> PrecertPoison; }
$cls: "MSCertificateTemplate"{ $field: ObjectIdentifier template_id; $field: Option[u32] major_version; $field: Option[u32] minor_version; $mtd: "new"(ObjectIdentifier template_id, Option[u32] major <- None, Option[u32] minor <- None) -> MSCertificateTemplate; }
$cls: "UnrecognizedExtension"{ $field: ObjectIdentifier oid; $field: $buf[u8] value; $mtd: "new"(ObjectIdentifier oid, $buf[u8] value) -> UnrecognizedExtension; }
$cls: "CRLReason"            { $field: ReasonFlags reason; $mtd: "new"(ReasonFlags reason) -> CRLReason; }
$cls: "CertificateIssuer"    { $mtd: "new"(&$list[GeneralName] general_names) -> CertificateIssuer; }
$cls: "InvalidityDate"       { $field: u64 invalidity_date_unix; $mtd: "new"(u64 date_unix) -> InvalidityDate; }
$cls: "CRLNumber"            { $field: u128 crl_number; $mtd: "new"(u128 crl_number) -> CRLNumber; }
$cls: "DeltaCRLIndicator"    { $field: u128 crl_number; $mtd: "new"(u128 crl_number) -> DeltaCRLIndicator; }
$cls: "GeneralNames"         { $mtd: "new"(&$list[GeneralName] general_names) -> GeneralNames; $mtd: "get_values_for_type"($self_ref, str kind) -> $list[Any]; }
$cls: "SubjectDirectoryAttributes" { $mtd: "new"(&$list[Attribute] attributes) -> SubjectDirectoryAttributes; }
$cls: "PolicyMapping"        { $field: ObjectIdentifier issuer_domain_policy; $field: ObjectIdentifier subject_domain_policy; $mtd: "new"(ObjectIdentifier issuer_policy, ObjectIdentifier subject_policy) -> PolicyMapping; }
$cls: "PolicyMappings"       { $mtd: "new"(&$list[PolicyMapping] mappings) -> PolicyMappings; }
$cls: "NamingAuthority"      { $field: Option[ObjectIdentifier] id; $field: Option[str] url; $field: Option[str] text; $mtd: "new"(Option[ObjectIdentifier] id, Option[str] url, Option[str] text) -> NamingAuthority; }
$cls: "ProfessionInfo"       { $field: Option[NamingAuthority] naming_authority; $field: $list[str] profession_items; $field: Option[$list[ObjectIdentifier]] profession_oids; $field: Option[str] registration_number; $field: Option[$buf[u8]] add_profession_info; $mtd: "new"(Option[NamingAuthority] na, &$list[str] items, Option[&$list[ObjectIdentifier]] oids, Option[str] reg_num, Option[$buf[u8]] add_info) -> ProfessionInfo; }
$cls: "Admission"            { $field: GeneralName admission_authority; $field: Option[NamingAuthority] naming_authority; $field: $list[ProfessionInfo] profession_infos; $mtd: "new"(GeneralName authority, Option[NamingAuthority] na, &$list[ProfessionInfo] infos) -> Admission; }
$cls: "Admissions"           { $field: Option[GeneralName] authority; $field: $list[Admission] admissions; $mtd: "new"(Option[GeneralName] authority, &$list[Admission] admissions) -> Admissions; }
$cls: "PrivateKeyUsagePeriod" { $field: Option[u64] not_before; $field: Option[u64] not_after; $mtd: "new"(Option[u64] not_before, Option[u64] not_after) -> PrivateKeyUsagePeriod; }
$cls: "ExemptFromOCSP"       { $mtd: "new"() -> ExemptFromOCSP; }

# Certificate Transparency (RFC 6962 SCT)
$enum: LogEntryType { X509_CERTIFICATE, PRE_CERTIFICATE }
$enum: CtVersion { v1 }
$cls: "SignedCertificateTimestamp" {
    $mtd: "version"($self_ref) -> CtVersion;
    $mtd: "log_id"($self_ref) -> $buf[u8];
    $mtd: "timestamp"($self_ref) -> u64;
    $mtd: "entry_type"($self_ref) -> LogEntryType;
}
$cls: "SignedCertificateTimestamps" {
    $mtd: "new"(&$list[SignedCertificateTimestamp] scts) -> SignedCertificateTimestamps;
}
$cls: "PrecertificateSignedCertificateTimestamps" {
    $mtd: "new"(&$list[SignedCertificateTimestamp] scts) -> PrecertificateSignedCertificateTimestamps;
}

# CSR Attributes
$cls: "Attribute" { $field: ObjectIdentifier oid; $field: $buf[u8] value; $field: u32 tag; }
$cls: "Attributes" { $mtd: "get_attribute_for_oid"($self_ref, &ObjectIdentifier oid) -> Result[Attribute, AttributeNotFound]; }

# Core X.509 Certificate, CSR, CRL & Builders
$cls: "PublicKeyInfo" { $field: ObjectIdentifier algorithm_oid; $mtd: "fingerprint"($self_ref, &HashAlgorithm hash_alg) -> $buf[u8]; }

$cls: "Certificate" {
    $mtd: "fingerprint"($self_ref, &HashAlgorithm algorithm) -> $buf[u8];
    $mtd: "serial_number"($self_ref) -> u128;
    $mtd: "version"($self_ref) -> X509Version;
    $mtd: "public_key"($self_ref) -> PublicKeyTypes;
    $mtd: "public_key_algorithm_oid"($self_ref) -> ObjectIdentifier;
    $mtd: "not_valid_before_utc"($self_ref) -> u64;
    $mtd: "not_valid_after_utc"($self_ref) -> u64;
    $mtd: "issuer"($self_ref) -> Name;
    $mtd: "subject"($self_ref) -> Name;
    $mtd: "signature_hash_algorithm"($self_ref) -> Option[HashAlgorithm];
    $mtd: "signature_algorithm_oid"($self_ref) -> ObjectIdentifier;
    $mtd: "signature_algorithm_parameters"($self_ref) -> Option[AsymmetricPadding];
    $mtd: "extensions"($self_ref) -> Extensions;
    $mtd: "signature"($self_ref) -> $buf[u8];
    $mtd: "tbs_certificate_bytes"($self_ref) -> $buf[u8];
    $mtd: "tbs_precertificate_bytes"($self_ref) -> Result[$buf[u8], CryptoError];
    $mtd: "verify_directly_issued_by"($self_ref, &Certificate issuer) -> Result[void, CryptoError];
    $mtd: "public_bytes"($self_ref, Encoding encoding) -> $buf[u8];
}

$cls: "CertificateBuilder" {
    $mtd: "new"() -> CertificateBuilder;
    $mtd: "issuer_name"($mut self, Name name) -> Self;
    $mtd: "subject_name"($mut self, Name name) -> Self;
    $mtd: "public_key"($mut self, &PublicKeyTypes key) -> Self;
    $mtd: "serial_number"($mut self, u128 number) -> Self;
    $mtd: "not_valid_before"($mut self, u64 time_utc) -> Self;
    $mtd: "not_valid_after"($mut self, u64 time_utc) -> Self;
    $mtd: "add_extension"($mut self, &ExtensionType extval, bool critical) -> Self;
    $mtd: "sign"($self_ref, &PrivateKeyTypes private_key, Option[&HashAlgorithm] algorithm <- None, Option[AsymmetricPadding] rsa_padding <- None) -> Result[Certificate, CryptoError];
}

$cls: "CertificateSigningRequest" {
    $mtd: "public_key"($self_ref) -> PublicKeyTypes;
    $mtd: "subject"($self_ref) -> Name;
    $mtd: "signature_hash_algorithm"($self_ref) -> Option[HashAlgorithm];
    $mtd: "signature_algorithm_oid"($self_ref) -> ObjectIdentifier;
    $mtd: "signature_algorithm_parameters"($self_ref) -> Option[AsymmetricPadding];
    $mtd: "extensions"($self_ref) -> Extensions;
    $mtd: "attributes"($self_ref) -> Attributes;
    $mtd: "signature"($self_ref) -> $buf[u8];
    $mtd: "tbs_certrequest_bytes"($self_ref) -> $buf[u8];
    $mtd: "is_signature_valid"($self_ref) -> bool;
    $mtd: "public_bytes"($self_ref, Encoding encoding) -> $buf[u8];
}

$cls: "CertificateSigningRequestBuilder" {
    $mtd: "new"() -> CertificateSigningRequestBuilder;
    $mtd: "subject_name"($mut self, Name name) -> Self;
    $mtd: "add_extension"($mut self, &ExtensionType extval, bool critical) -> Self;
    $mtd: "add_attribute"($mut self, ObjectIdentifier oid, &$buf[u8] value) -> Self;
    $mtd: "sign"($self_ref, &PrivateKeyTypes private_key, Option[&HashAlgorithm] algorithm <- None, Option[AsymmetricPadding] rsa_padding <- None) -> Result[CertificateSigningRequest, CryptoError];
}

$cls: "RevokedCertificate" {
    $mtd: "serial_number"($self_ref) -> u128;
    $mtd: "revocation_date_utc"($self_ref) -> u64;
    $mtd: "extensions"($self_ref) -> Extensions;
}

$cls: "RevokedCertificateBuilder" {
    $mtd: "new"() -> RevokedCertificateBuilder;
    $mtd: "serial_number"($mut self, u128 number) -> Self;
    $mtd: "revocation_date"($mut self, u64 time_utc) -> Self;
    $mtd: "add_extension"($mut self, &ExtensionType extval, bool critical) -> Self;
    $mtd: "build"($self_ref) -> RevokedCertificate;
}

$cls: "CertificateRevocationList" {
    $mtd: "issuer"($self_ref) -> Name;
    $mtd: "last_update_utc"($self_ref) -> u64;
    $mtd: "next_update_utc"($self_ref) -> Option[u64];
    $mtd: "extensions"($self_ref) -> Extensions;
    $mtd: "signature_hash_algorithm"($self_ref) -> Option[HashAlgorithm];
    $mtd: "signature_algorithm_oid"($self_ref) -> ObjectIdentifier;
    $mtd: "signature_algorithm_parameters"($self_ref) -> Option[AsymmetricPadding];
    $mtd: "signature"($self_ref) -> $buf[u8];
    $mtd: "tbs_certlist_bytes"($self_ref) -> $buf[u8];
    $mtd: "revoked_certificates"($self_ref) -> $list[RevokedCertificate];
    $mtd: "is_signature_valid"($self_ref, &PublicKeyTypes public_key) -> bool;
    $mtd: "get_revoked_certificate_by_serial_number"($self_ref, u128 serial_number) -> Option[RevokedCertificate];
    $mtd: "public_bytes"($self_ref, Encoding encoding) -> $buf[u8];
}

$cls: "CertificateRevocationListBuilder" {
    $mtd: "new"() -> CertificateRevocationListBuilder;
    $mtd: "issuer_name"($mut self, Name issuer_name) -> Self;
    $mtd: "last_update"($mut self, u64 last_update_utc) -> Self;
    $mtd: "next_update"($mut self, u64 next_update_utc) -> Self;
    $mtd: "add_extension"($mut self, &ExtensionType extval, bool critical) -> Self;
    $mtd: "add_revoked_certificate"($mut self, RevokedCertificate revoked_certificate) -> Self;
    $mtd: "sign"($self_ref, &PrivateKeyTypes private_key, Option[&HashAlgorithm] algorithm <- None, Option[AsymmetricPadding] rsa_padding <- None) -> Result[CertificateRevocationList, CryptoError];
}

$fn:"random_serial_number"() -> u128;
$fn:"load_pem_x509_certificate"(&$buf[u8] data) -> Result[Certificate, CryptoError];
$fn:"load_pem_x509_certificates"(&$buf[u8] data) -> Result[$list[Certificate], CryptoError];
$fn:"load_der_x509_certificate"(&$buf[u8] data) -> Result[Certificate, CryptoError];
$fn:"load_pem_x509_csr"(&$buf[u8] data) -> Result[CertificateSigningRequest, CryptoError];
$fn:"load_der_x509_csr"(&$buf[u8] data) -> Result[CertificateSigningRequest, CryptoError];
$fn:"load_pem_x509_crl"(&$buf[u8] data) -> Result[CertificateRevocationList, CryptoError];
$fn:"load_der_x509_crl"(&$buf[u8] data) -> Result[CertificateRevocationList, CryptoError];

# OCSP (RFC 6960)
@error_band("E13600..E13619", discr: "external")
$enum: OCSPResponseStatus : u8 { SUCCESSFUL = 0, MALFORMED_REQUEST = 1, INTERNAL_ERROR = 2, TRY_LATER = 3, SIG_REQUIRED = 5, UNAUTHORIZED = 6 }   # RFC 6960 wire values; discr external
$enum: OCSPCertStatus { GOOD, REVOKED, UNKNOWN }

$cls: "SingleResponse" {
    $field: u128 serial_number;
    $field: OCSPCertStatus certificate_status;
    $field: u64 this_update_utc;
    $field: Option[u64] next_update_utc;
    $field: Option[u64] revocation_time_utc;
    $field: Option[ReasonFlags] revocation_reason;
}

$cls: "OCSPRequest" {
    $mtd: "issuer_name_hash"($self_ref) -> $buf[u8];
    $mtd: "issuer_key_hash"($self_ref) -> $buf[u8];
    $mtd: "hash_algorithm"($self_ref) -> HashAlgorithm;
    $mtd: "serial_number"($self_ref) -> u128;
    $mtd: "extensions"($self_ref) -> Extensions;
    $mtd: "public_bytes"($self_ref, Encoding encoding) -> $buf[u8];
}

$cls: "OCSPRequestBuilder" {
    $mtd: "new"() -> OCSPRequestBuilder;
    $mtd: "add_certificate"($mut self, &Certificate cert, &Certificate issuer, &HashAlgorithm algorithm) -> Self;
    $mtd: "add_extension"($mut self, &ExtensionType extval, bool critical) -> Self;
    $mtd: "build"($self_ref) -> OCSPRequest;
}

$cls: "OCSPResponse" {
    $mtd: "response_status"($self_ref) -> OCSPResponseStatus;
    $mtd: "certificate_status"($self_ref) -> OCSPCertStatus;
    $mtd: "serial_number"($self_ref) -> u128;
    $mtd: "this_update_utc"($self_ref) -> u64;
    $mtd: "next_update_utc"($self_ref) -> Option[u64];
    $mtd: "produced_at_utc"($self_ref) -> u64;
    $mtd: "responder_key_hash"($self_ref) -> Option[$buf[u8]];
    $mtd: "responder_name"($self_ref) -> Option[Name];
    $mtd: "signature_hash_algorithm"($self_ref) -> Option[HashAlgorithm];
    $mtd: "signature_algorithm_oid"($self_ref) -> ObjectIdentifier;
    $mtd: "signature"($self_ref) -> $buf[u8];
    $mtd: "tbs_response_bytes"($self_ref) -> $buf[u8];
    $mtd: "single_extensions"($self_ref) -> Extensions;
    $mtd: "responses"($self_ref) -> $list[SingleResponse];
    $mtd: "certificates"($self_ref) -> $list[Certificate];
    $mtd: "public_bytes"($self_ref, Encoding encoding) -> $buf[u8];
}

$cls: "OCSPResponseBuilder" {
    $mtd: "new"() -> OCSPResponseBuilder;
    $mtd: "add_response"($mut self, &Certificate cert, &Certificate issuer, &HashAlgorithm algorithm, OCSPCertStatus cert_status, u64 this_update_utc, Option[u64] next_update_utc, Option[u64] revocation_time_utc, Option[ReasonFlags] revocation_reason) -> Self;
    $mtd: "responder_id"($mut self, str encoding_kind, &Certificate responder_cert) -> Self;
    $mtd: "certificates"($mut self, &$list[Certificate] certs) -> Self;
    $mtd: "sign"($self_ref, &PrivateKeyTypes private_key, Option[&HashAlgorithm] algorithm <- None) -> Result[OCSPResponse, CryptoError];
    $static $method: "build_unsuccessful"(OCSPResponseStatus response_status) -> OCSPResponse;
}

$fn:"load_der_ocsp_request"(&$buf[u8] data) -> Result[OCSPRequest, CryptoError];
$fn:"load_der_ocsp_response"(&$buf[u8] data) -> Result[OCSPResponse, CryptoError];

# RFC 5280 Path Validation Engine (cryptography.x509.verification)
$enum: Criticality { CRITICAL, AGNOSTIC, NON_CRITICAL }

$cls: "ExtensionValidator" {
    $static $method: "new"(ObjectIdentifier oid, Criticality criticality, Option[fn(&Policy, &Certificate, Option[Extension[Any]]) -> void] validator <- None) -> ExtensionValidator;
}

$cls: "Store"       { $mtd: "new"(&$list[Certificate] certs) -> Store; }
$cls: "VerifiedClient" { $field: $list[GeneralName] subjects; $field: $list[Certificate] chain; }
$cls: "Subject"     { $mtd: "from_dns"(str dns_name) -> GeneralName; $mtd: "from_ip"(str ip_addr) -> GeneralName; }

$cls: "Policy" { $field: u32 max_chain_depth; $field: bool require_dns_san; $field: Option[ObjectIdentifier] extended_key_usage; $field: u32 minimum_rsa_modulus; }
$cls: "ExtensionPolicy" {
    $static $method: "permit_all"() -> ExtensionPolicy;
    $static $method: "webpki_defaults_ca"() -> ExtensionPolicy;
    $static $method: "webpki_defaults_ee"() -> ExtensionPolicy;
    $mtd: "require_present"(&mut self, ObjectIdentifier oid, Criticality criticality, Option[ExtensionValidator] validator <- None) -> Self;
    $mtd: "may_be_present"(&mut self, ObjectIdentifier oid, Criticality criticality, Option[ExtensionValidator] validator <- None) -> Self;
    $mtd: "require_not_present"(&mut self, ObjectIdentifier oid) -> Self;
}
$cls: "CriticalityWarningPolicy" { $static $method: "strict"() -> CriticalityWarningPolicy; }

$struct: VerificationError {
    Option[Certificate] certificate;
    str reason;
    u32 error_code;
}

$struct: VerificationResult {
    $list[Certificate] chain;
    Option[VerifiedClient] client;
    u64 verified_at_unix;
}

$cls: "ServerVerifier" {
    $mtd: "policy"($self_ref) -> Policy;
    $mtd: "store"($self_ref) -> Store;
    $mtd: "verify"($self_ref, &Certificate leaf, &$list[Certificate] intermediates) -> Result[$list[Certificate], VerificationError];
    $mtd: "verify_detailed"($self_ref, &Certificate leaf, &$list[Certificate] intermediates) -> Result[VerificationResult, VerificationError];
}

$cls: "ClientVerifier" {
    $mtd: "policy"($self_ref) -> Policy;
    $mtd: "store"($self_ref) -> Store;
    $mtd: "verify"($self_ref, &Certificate leaf, &$list[Certificate] intermediates) -> Result[VerifiedClient, VerificationError];
}

$cls: "PolicyBuilder" {
    $mtd: "new"() -> PolicyBuilder;
    $mtd: "time"($mut self, u64 validation_time_utc) -> Self;
    $mtd: "store"($mut self, Store new_store) -> Self;
    $mtd: "max_chain_depth"($mut self, u32 max_depth) -> Self;
    $mtd: "extension_policies"($mut self, Option[ExtensionPolicy] ca_ext_policy, Option[ExtensionPolicy] ee_ext_policy) -> Self;
    $mtd: "enable_profile"($mut self, str profile_name) -> Self;
    $mtd: "build_server_verifier"($self_ref, &GeneralName subject) -> ServerVerifier;
    $mtd: "build_client_verifier"($self_ref) -> ClientVerifier;
}

# Backward-compatible ASN.1 & X.509 helper classes
$cls: "Asn1DerCodec" {
    $mtd: "encode_sequence"(&$list[$buf[u8]] elements) -> $buf[u8];
    $mtd: "decode_tlv"(&$buf[u8] der) -> Result[(u8, $buf[u8], $buf[u8]), CryptoError];
}

$struct: X509CertSpec {
    str common_name;
    $list[str] san_dns_names;
    $list[str] san_ip_addrs;
    bool is_ca;
    u32 validity_days;
}

$cls: "X509CertTool" {
    $mtd: "create_self_signed_ed25519"(X509CertSpec spec) -> Result[(str, Zeroizing[str]), CryptoError];
    $mtd: "verify_chain"(str leaf_pem, &$list[str] intermediates_pem, str trust_root_pem, str dns_hostname, u64 now_unix) -> Result[void, VerificationError];
    $mtd: "verify_ocsp_staple"(&$buf[u8] ocsp_der, str issuer_pem, u64 now_unix) -> Result[void, CryptoError];
}
```

### 3.1 Extension semantics and builder rules

| Extension | Critical? (RFC 5280 / CA-B Forum) | Builder validation (`add_extension` / `sign`) |
| :--- | :--- | :--- |
| `BasicConstraints` | MUST be critical in CA certs | `path_length` only when `ca == true`; `ca == false` with `KeyUsage.key_cert_sign` -> `ConstraintViolation` |
| `KeyUsage` | SHOULD be critical | `encipher_only`/`decipher_only` only with `key_agreement`; at least one bit set |
| `ExtendedKeyUsage` | non-critical (critical allowed) | `ANY_EXTENDED_KEY_USAGE` combined with others warns |
| `SubjectAlternativeName` | non-critical, **critical if Subject is empty** | empty subject without SAN -> `ConstraintViolation` |
| `NameConstraints` | MUST be critical | CA certs only; DNS constraints begin with `.` or a label, IP as CIDR |
| `AuthorityKeyIdentifier` / `SubjectKeyIdentifier` | non-critical | SKI default = SHA-1 of the BIT STRING of `subjectPublicKey` (RFC 5280 method 1); `SubjectKeyIdentifier::from_public_key_sha256` yields the truncated 160-bit SHA-256 form (RFC 7093 method 1) |
| `CRLDistributionPoints`, `AuthorityInformationAccess` | non-critical | URIs must be `http`/`ldap`; `https` rejected for OCSP/CRL (bootstrap loop) unless `allow_https_aia` |
| `CertificatePolicies`, `PolicyMappings`, `PolicyConstraints`, `InhibitAnyPolicy` | policies non-critical; constraints critical | `ANY_POLICY` mapping forbidden (RFC 5280 6.1.4) |
| `TLSFeature` (`status_request`, `status_request_v2`) | non-critical | "OCSP Must-Staple" = `TLSFeatureType::status_request` |
| `PrecertPoison` / `SignedCertificateTimestamps` | poison MUST be critical | a certificate carrying poison is never accepted by a verifier |
| `OCSPNoCheck` | non-critical | OCSP responder certificates only |
| `PrivateKeyUsagePeriod`, `Admissions`, `MSCertificateTemplate`, `SubjectDirectoryAttributes` | non-critical | pass-through |

A certificate with more than one extension of the same OID is rejected at parse time with `DerParseError` (PyCA `DuplicateExtension`); `Extensions::get_extension_for_oid` returns `ExtensionNotFound` (PyCA struct, `E7101`-series band of the TLS doc) for a missing one. Builders are **functional**: every method consumes the builder (`$mut self` denotes the owned receiver) and returns the updated builder, so a partially-built builder can be cloned; `sign` is `COMPUTE` (one signature, dominated by RSA/ECDSA/ML-DSA signing time) and `random_serial_number()` yields 159 random bits (positive, `< 2^159`, RFC 5280 20-octet limit).

Signature-algorithm selection in `sign`: `algorithm <- None` selects the key's natural hash (SHA-256 for P-256/RSA, SHA-384 for P-384, SHA-512 for P-521, none for Ed25519/Ed448/ML-DSA); passing a hash with an EdDSA or ML-DSA key is `UnsupportedSignatureAlgorithm`. RSA keys default to PKCS#1 v1.5; `rsa_padding <- Some(PSS(...))` emits RSASSA-PSS with explicit parameters (hash = MGF1 hash, salt length = hash length, trailer 1). SHA-1/MD5 signatures are refused for new certificates and flagged `WeakKeyOrSignature` on validation under `webpki`.

### 3.2 `Certificate` convenience API

```vetra
$impl: Certificate {                                       # additive inherent methods of Certificate
    $fn: "not_valid_before"(&self) -> u64;            # alias of not_valid_before_utc, unix seconds
    $fn: "is_valid_at"(&self, u64 unix_secs) -> bool;
    $fn: "is_self_issued"(&self) -> bool;             # subject == issuer (byte-wise DER Name compare)
    $fn: "is_ca"(&self) -> bool;
    $fn: "key_usage_allows"(&self, str usage) -> bool;     # "digital_signature", "key_cert_sign", ...
    $fn: "san_dns_names"(&self) -> $list[str];
    $fn: "san_ip_addresses"(&self) -> $list[str];
    $fn: "ocsp_urls"(&self) -> $list[str];            # from AIA
    $fn: "ca_issuer_urls"(&self) -> $list[str];
    $fn: "crl_urls"(&self) -> $list[str];
    $fn: "embedded_scts"(&self) -> Result[$list[SignedCertificateTimestamp], X509PkiError];
    $fn: "spki_sha256"(&self) -> $buf[u8, 32];
    $fn: "to_text"(&self) -> str;                     # `openssl x509 -text` style dump, for diagnostics only (not parseable)
}
```

The methods extend `Certificate` through an inherent `$impl` block (no second type is exported). Likewise `CertificateSigningRequest` gains `public_key_algorithm_oid()` and `CertificateRevocationList` gains `fingerprint(&HashAlgorithm)`, `is_delta()`, and iteration (`$for r in crl.revoked_certificates()`).


---

# 4. X.509 PATH VALIDATION STATE MACHINE (`$stmac`)

```vetra
$struct: $state_x509_chain_building     { u32 candidate_paths; bool anchors_loaded; }
$struct: $state_x509_signature_checked  { u32 verified_links; ObjectIdentifier sig_oid; }
$struct: $state_x509_constraints_ok     { bool basic_constraints_ca; bool name_constraints_ok; }
$struct: $state_x509_revocation_checked { OCSPResponseStatus ocsp_status; bool crl_checked; }
$struct: $state_x509_verified_trusted   { u32 chain_depth; str matched_subject; }
$struct: $state_x509_rejected_fault     { u32 error_code; str reason; }

$stmac: ($name <- "X509PathValidationStateMachine"; $model <- "finite-state-machines") {
    $current_state: &$state_x509_chain_building;
    $transition: ($from <- &$state_x509_chain_building, $to <- &$state_x509_signature_checked, $guard <- (chain_found == true)) { $current_state <- &$state_x509_signature_checked; }
    $transition: ($from <- &$state_x509_signature_checked, $to <- &$state_x509_constraints_ok, $guard <- (signatures_valid == true)) { $current_state <- &$state_x509_constraints_ok; }
    $transition: ($from <- &$state_x509_constraints_ok, $to <- &$state_x509_revocation_checked, $guard <- (constraints_passed == true)) { $current_state <- &$state_x509_revocation_checked; }
    $transition: ($from <- &$state_x509_revocation_checked, $to <- &$state_x509_verified_trusted, $guard <- (not_revoked == true)) { $current_state <- &$state_x509_verified_trusted; }
    $transition: ($from <- &$state_x509_chain_building, $to <- &$state_x509_rejected_fault, $guard <- (chain_found == false)) { $current_state <- &$state_x509_rejected_fault; }
    $transition: ($from <- &$state_x509_signature_checked, $to <- &$state_x509_rejected_fault, $guard <- (signatures_valid == false)) { $current_state <- &$state_x509_rejected_fault; }
    $transition: ($from <- &$state_x509_constraints_ok, $to <- &$state_x509_rejected_fault, $guard <- (constraints_passed == false)) { $current_state <- &$state_x509_rejected_fault; }
    $transition: ($from <- &$state_x509_revocation_checked, $to <- &$state_x509_rejected_fault, $guard <- (not_revoked == false)) { $current_state <- &$state_x509_rejected_fault; }
}

```

---

# 5. TRUST STORES, ALGORITHM POLICY & VERIFICATION PROFILES

```vetra
$impl: Store {                                             # additive members (constructor `new` is in section 3)
    $static $fn:"from_pem_bundle"(&$buf[u8] pem) -> Result[Store, X509PkiError];
    $static $fn:"system_async"() -> $handle[Result[Store, X509PkiError]];           # ASYNC: reads OS stores (Linux /etc/ssl/certs, Windows ROOT, macOS Keychain) via $std::fs / platform APIs
    $static $fn:"mozilla_bundle"() -> Store;                                        # embedded Mozilla/CCADB root list shipped with the toolchain (certifi parity)
    $fn:"len"(&self) -> usize;
    $fn:"find_by_subject"(&self, &Name subject) -> $list[Certificate];
    $fn:"find_by_ski"(&self, &$buf[u8] ski) -> $list[Certificate];
    $fn:"with_added"(&self, &Certificate anchor) -> Store;                          # persistent (copy-on-write) update; stores are immutable
    $fn:"contains"(&self, &Certificate cert) -> bool;
}

$enum: RevocationMode { Off, OcspOnly, CrlOnly, PreferOcsp, PreferCrl, RequireStaple }

$struct: RevocationPolicy {
    RevocationMode mode;
    bool soft_fail;                 # responder unreachable => accept (browser behaviour); default false for servers/PKI tooling
    bool only_end_entity;           # Java PKIXRevocationChecker.Option.ONLY_END_ENTITY
    u32 max_response_age_secs;      # reject OCSP responses older than this even if nextUpdate is later (default 7 days)
    u32 clock_skew_secs;            # tolerated skew for thisUpdate/nextUpdate (default 300)
    u32 fetch_timeout_ms;           # per fetch (default 3000)
    Option[$buf[u8]] stapled_ocsp;  # DER OCSP response from the TLS handshake
    bool use_delta_crls;
}

$struct: AlgorithmPolicy {
    u32 min_rsa_bits;               # 2048
    $list[u16] allowed_curves;      # P-256, P-384, P-521, Ed25519, Ed448
    bool allow_sha1_signatures;     # false (true only for roots that are self-signed: SHA-1 on a trust anchor is irrelevant)
    bool allow_md5;                 # false
    bool allow_pq;                  # true: ML-DSA/SLH-DSA end-entity and CA signatures
    u32 max_validity_days;          # 398 for TLS server certificates (CA/B BR 2020), 0 = unlimited
}
```

**Verification profiles** (`PolicyBuilder::enable_profile(name)`; each is a named `(Policy, ExtensionPolicy, AlgorithmPolicy, RevocationPolicy)` bundle):

| Profile | Subject check | EKU required | Max validity | Revocation default | Notes |
| :--- | :--- | :--- | :---: | :--- | :--- |
| `"webpki"` | SAN DNS/IP only (no CN fallback, RFC 6125) | `serverAuth` | 398 d | `PreferOcsp`, soft-fail | rejects SHA-1, RSA < 2048, CA with `pathlen` violated, certs with `PrecertPoison` |
| `"tls-client"` | SAN (DNS/email/URI/UPN `OtherName`) | `clientAuth` | unlimited | `PreferCrl` | |
| `"rfc5280"` | none (caller-checked) | none | unlimited | `Off` | pure RFC 5280 section 6 algorithm |
| `"code-signing"` | none | `codeSigning` | unlimited | `PreferOcsp` | requires `TIME_STAMPING` countersignature to extend validity |
| `"email"` | `RFC822Name` | `emailProtection` | unlimited | `PreferOcsp` | S/MIME BR |
| `"pqc-hybrid"` | as `webpki` | `serverAuth` | 398 d | `PreferOcsp` | requires an ML-DSA or hybrid chain |

RFC 5280 section 6.1 is implemented in full: valid-policy tree (policy mappings, `inhibitPolicyMapping`, `requireExplicitPolicy`, `inhibitAnyPolicy`), name-constraint intersection per subtree type (DNS, email, URI host, IP CIDR, directoryName RDN prefix), `pathLenConstraint`, `keyCertSign` check, and the maximum chain depth (default 6). Path *building* uses the issuer name + `AuthorityKeyIdentifier` + `AIA caIssuers` fetch (optional, `ASYNC`) and prefers shorter chains and longest-validity issuers; the number of candidate paths explored is capped at 100 and total signature verifications at `4 * max_chain_depth * candidates` (chain-bomb DoS guard).

## 5.1 Async verification, revocation and caching

Anything that touches the network is `ASYNC`. Pure path validation with a preloaded `Store`, preloaded intermediates and no revocation is `COMPUTE`. There is no `SYNC-GATE` in this library.

```vetra
$cls: "RevocationChecker" {
    $static $fn:"new"(RevocationPolicy policy) -> RevocationChecker;
    # ASYNC: fetches OCSP (HTTP POST/GET RFC 6960 Appendix A) and/or CRL, validates responder authority, checks nonce, thisUpdate/nextUpdate
    $fn:"check_async"(&self, &Certificate cert, &Certificate issuer) -> $handle[Result[RevocationStatus, X509PkiError]];
    $fn:"check_chain_async"(&self, &$list[Certificate] chain) -> $handle[Result[$list[RevocationStatus], X509PkiError]];
    $fn:"check_stapled"(&self, &Certificate cert, &Certificate issuer, &$buf[u8] ocsp_der, u64 now_unix) -> Result[RevocationStatus, X509PkiError];   # COMPUTE
    $fn:"cache"(&self) -> &RevocationCache;
}

$enum: RevocationStatus { Good, Revoked(ReasonFlags, u64), Unknown, Unavailable }

$cls: "RevocationCache" {
    $static $fn:"new"(usize max_entries <- 4096usize) -> RevocationCache;           # LRU in $tier2_dram; entries expire at min(nextUpdate, fetched + max_response_age)
    $fn:"insert_ocsp"(&self, &OCSPResponse resp);
    $fn:"insert_crl"(&self, &CertificateRevocationList crl);
    $fn:"evict_expired"(&self, u64 now_unix) -> usize;
}

# Extended verifier entry points (methods of ServerVerifier / ClientVerifier)
$impl: ServerVerifier {
    $fn:"verify_async"(&self, &Certificate leaf, &$list[Certificate] intermediates, &RevocationChecker rc) -> $handle[Result[VerificationResult, VerificationError]];
    $fn:"verify_with_staple"(&self, &Certificate leaf, &$list[Certificate] intermediates, &$buf[u8] stapled_ocsp, &$list[$buf[u8]] stapled_scts) -> Result[VerificationResult, VerificationError];   # COMPUTE
}
```

`RevocationStatus::Unavailable` is mapped to `RevocationUnavailable` when `soft_fail == false` and to a pass when `true` (a `$lint` event is logged). An OCSP `UNKNOWN` status is always a failure for `RequireStaple`. A `TLSFeature(status_request)` certificate (Must-Staple) without a valid staple fails with `RevocationUnavailable` regardless of `soft_fail`. Dropping the `$handle` cancels outstanding fetches and returns `Cancelled`.

| OCSP/CRL edge case | Behaviour |
| :--- | :--- |
| Responder certificate | must be the issuer, or delegated: issued by the issuer with `id-kp-OCSPSigning` EKU; `OCSPNoCheck` honoured |
| `producedAt` in the future by more than `clock_skew_secs` | `ExpiredOrNotYetValid` |
| Missing `nextUpdate` | treated as valid for `max_response_age_secs` from `thisUpdate` |
| Response for a different serial / `issuerKeyHash` | `RevocationUnavailable` (never `Good`) |
| CRL signed by a different key than the certificate issuer (indirect CRL) | requires `IssuingDistributionPoint.indirect_crl` and `CertificateIssuer` entry extension |
| CRL `reason == remove_from_crl` on a delta CRL | removes the hold from the base CRL entry |
| OCSP request nonce | sent by default for non-GET requests; response nonce checked when present; responders without nonce support are accepted (CA/B BR) |

## 5.2 Certificate Transparency

```vetra
$struct: CtLog { $buf[u8] log_id; $buf[u8] public_key_der; str url; u64 not_after_unix; bool usable; }

$cls: "CtLogList" {
    $static $fn:"from_json"(&$buf[u8] log_list_json) -> Result[CtLogList, X509PkiError];     # Chrome/Apple log-list schema v3
    $fn:"find"(&self, &$buf[u8] log_id) -> Option[CtLog];
}

$fn:"verify_sct"(&SignedCertificateTimestamp sct, &Certificate cert, Option[&Certificate] issuer, &CtLogList logs) -> Result[void, X509PkiError];   # SctInvalid; COMPUTE
$fn:"count_distinct_valid_scts"(&Certificate cert, Option[&Certificate] issuer, &CtLogList logs, u64 now_unix) -> usize;
$fn:"ct_policy_satisfied"(&Certificate cert, usize scts_valid, u64 validity_days) -> bool;   # 2 (<=180 d) or 3 (>180 d) SCTs from distinct operators
```

`SignedCertificateTimestamp` additionally exposes `signature()`, `hash_algorithm()`, `signature_algorithm()` (`ecdsa_secp256r1_sha256` or `rsa_pkcs1_sha256`) and `extensions()`; SCT embedding uses the `tbsCertificate` with poison and SCT extensions removed for `PRE_CERTIFICATE` signatures. Inclusion proof and signed-tree-head verification (`verify_inclusion_proof_async`, RFC 6962 section 2.1.1 / RFC 9162) fetch from the log (`ASYNC`) and run `O(log n)` SHA-256 hashing.

---

# 6. SSH CERTIFICATES AND OPENSSH KEY FORMAT

OpenSSH certificates (PROTOCOL.certkeys) are *not* X.509: they carry a key type string such as `ssh-ed25519-cert-v01@openssh.com`, a 64-bit serial, `type` (1 user, 2 host), `key id`, `valid principals`, `valid after/before` (64-bit, `0xFFFFFFFFFFFFFFFF` = forever), critical options (`force-command`, `source-address`, `verify-required`) and extensions (`permit-pty`, `permit-X11-forwarding`, `permit-agent-forwarding`, `permit-port-forwarding`, `permit-user-rc`, `no-touch-required`), then the CA signature key and signature (`ssh-ed25519`, `rsa-sha2-256`, `rsa-sha2-512`, `ecdsa-sha2-nistp256`, `sk-ssh-ed25519@openssh.com`). Signing with SHA-1 `ssh-rsa` is refused (`UnsupportedSignatureAlgorithm`).

```vetra
$impl: SSHCertificate {
    $fn:"is_valid_for_principal"(&self, str principal, u64 now_unix) -> Result[void, X509PkiError];   # SshCertInvalid: window, type, principal match
    $fn:"critical_option"(&self, str name) -> Option[str];
    $fn:"fingerprint_sha256"(&self) -> str;              # "SHA256:" + unpadded base64, `ssh-keygen -l` parity
    $fn:"is_trusted_by"(&self, &$list[PublicKeyTypes] trusted_cas) -> bool;
}
$fn:"ssh_public_key_fingerprint"(&PublicKeyTypes key, &HashAlgorithm h) -> str;
$fn:"parse_authorized_keys"(&$buf[u8] data) -> Result[$list[SshAuthorizedKey], X509PkiError];
$fn:"parse_known_hosts"(&$buf[u8] data) -> Result[$list[SshKnownHost], X509PkiError];     # hashed hosts (|1|salt|hash) supported

$struct: SshAuthorizedKey { Option[str] options; PublicKeyTypes key; str comment; }
$struct: SshKnownHost { str host_pattern; bool hashed; bool cert_authority; bool revoked; PublicKeyTypes key; }
```

Private-key files (`openssh-key-v1`): magic `openssh-key-v1\0`, cipher name (`none`, `aes256-ctr`, `aes256-gcm@openssh.com`, `chacha20-poly1305@openssh.com`), KDF (`bcrypt` with `rounds` default 16, 16-byte salt), then checkint twice (wrong passphrase detection) and padding `1,2,3,...`. `load_ssh_private_key` is `COMPUTE`; bcrypt rounds make the call take ~0.1 s per default setting, so the `*_async` form (`load_ssh_private_key_async`) is preferred on UI routines.

---

# 7. CMS / PKCS#7 SIGNED & ENVELOPED DATA, RFC 3161 TIMESTAMPS

Beyond the PyCA `pkcs7` builders (section 1) the library provides the full CMS (RFC 5652) read/verify side and AEAD envelopes (RFC 5083 `AuthEnvelopedData`, RFC 5084 AES-GCM/CCM).

```vetra
$enum: CmsContentType { Data, SignedData, EnvelopedData, DigestedData, EncryptedData, AuthenticatedData, AuthEnvelopedData }

$cls: "CmsMessage" {
    $static $fn:"from_der"(&$buf[u8] der) -> Result[CmsMessage, X509PkiError];            # CmsInvalid
    $static $fn:"from_pem"(&$buf[u8] pem) -> Result[CmsMessage, X509PkiError];
    $fn:"content_type"(&self) -> CmsContentType;
    $fn:"certificates"(&self) -> $list[Certificate];
    $fn:"signers"(&self) -> $list[CmsSignerInfo];
    $fn:"verify"(&self, &Store trust, &Policy policy, Option[&$buf[u8]] detached_content) -> Result[$buf[u8], X509PkiError];   # returns the signed content; COMPUTE
    $fn:"decrypt"(&self, &Certificate recipient, &PrivateKeyTypes key) -> Result[Zeroizing[$buf[u8]], X509PkiError];            # EnvelopedData / AuthEnvelopedData
    $fn:"verify_async"(&self, &Store trust, &Policy policy, &RevocationChecker rc, Option[$own $buf[u8]] detached_content) -> $handle[Result[$buf[u8], X509PkiError]];
}

$struct: CmsSignerInfo {
    $buf[u8] signer_identifier;            # issuerAndSerialNumber or subjectKeyIdentifier
    HashAlgorithm digest_algorithm;
    ObjectIdentifier signature_algorithm;
    Option[u64] signing_time_unix;         # signed attribute, UNTRUSTED unless a timestamp countersignature validates
    Option[$buf[u8]] timestamp_token;      # id-aa-signatureTimeStampToken
}

$cls: "CmsEnvelopeBuilder" {
    $static $fn:"new"() -> CmsEnvelopeBuilder;
    $mtd: "set_data"($mut self, &$buf[u8] data) -> Self;
    $mtd: "add_recipient"($mut self, &Certificate cert) -> Self;                     # KeyTransRecipientInfo (RSA-OAEP or ECDH ephemeral-static KeyAgreeRecipientInfo)
    $mtd: "content_cipher"($mut self, AeadAlg alg) -> Self;                          # AES-256-GCM default; AES-256-CBC only under crypto_legacy for old S/MIME clients
    $mtd: "build"($self_ref, Encoding encoding) -> Result[$buf[u8], X509PkiError];
}

# RFC 3161 Time-Stamp Protocol
$cls: "TimeStampRequest" {
    $static $fn:"new"(&$buf[u8] message_digest, HashAlgorithm alg, Option[u128] nonce <- None, bool cert_req <- true, Option[ObjectIdentifier] policy <- None) -> TimeStampRequest;
    $fn:"public_bytes"(&self) -> $buf[u8];
}
$cls: "TimeStampToken" {
    $static $fn:"from_der"(&$buf[u8] der) -> Result[TimeStampToken, X509PkiError];
    $fn:"gen_time_unix_nanos"(&self) -> u128;
    $fn:"message_imprint"(&self) -> ($buf[u8], HashAlgorithm);
    $fn:"verify"(&self, &$buf[u8] original_digest, &Store tsa_trust, u64 now_unix) -> Result[void, X509PkiError];     # TimestampInvalid: imprint, TSA EKU `timeStamping` critical, nonce
}
```

`CmsMessage::verify` checks (in order): message-digest signed attribute against the content digest, the signature over the DER-encoded `SignedAttributes` with the `SET OF` tag (0x31) substituted for the implicit `[0]`, signer certificate chain with the `"code-signing"` or `"email"` profile (caller-selected), `signingTime` only as advisory. Execution class: `from_*`, `verify`, `decrypt` are `COMPUTE`; `*_async` variants and TSA HTTP transport are `ASYNC`.

---

# 8. OPENSSL `X509_V_ERR_*` MAPPING AND VERIFICATION DIAGNOSTICS

`VerificationError.error_code` is the numeric `X509PkiError` code; `VerificationError.reason` carries the stable lowercase token below, which mirrors OpenSSL's `X509_V_ERR_*` names for diagnostics portability.

| OpenSSL `X509_V_ERR_*` | `X509PkiError` | `reason` token |
| :--- | :--- | :--- |
| `UNABLE_TO_GET_ISSUER_CERT`, `UNABLE_TO_GET_ISSUER_CERT_LOCALLY`, `UNABLE_TO_VERIFY_LEAF_SIGNATURE` | `ChainNotFound` | `no_issuer` |
| `CERT_NOT_YET_VALID`, `CERT_HAS_EXPIRED`, `CRL_HAS_EXPIRED` | `ExpiredOrNotYetValid` | `validity` |
| `HOSTNAME_MISMATCH`, `EMAIL_MISMATCH`, `IP_ADDRESS_MISMATCH` | `SubjectMismatch` | `subject_mismatch` |
| `INVALID_CA`, `PATH_LENGTH_EXCEEDED`, `PERMITTED_VIOLATION`, `EXCLUDED_VIOLATION`, `INVALID_PURPOSE`... | `ConstraintViolation` / `KeyUsageMismatch` | `constraints` |
| `UNHANDLED_CRITICAL_EXTENSION` | `UnsupportedCriticalExt` | `critical_ext` |
| `CERT_REVOKED` | `Revoked` | `revoked` |
| `UNABLE_TO_GET_CRL`, `UNABLE_TO_GET_CRL_ISSUER` | `RevocationUnavailable` | `no_crl` |
| `CERT_SIGNATURE_FAILURE`, `CRL_SIGNATURE_FAILURE` | `UnsupportedSignatureAlgorithm` or `WeakKeyOrSignature` | `bad_signature` |
| `CA_KEY_TOO_SMALL`, `CA_MD_TOO_WEAK`, `EE_KEY_TOO_SMALL` | `WeakKeyOrSignature` | `weak_algorithm` |
| `INVALID_POLICY_EXTENSION`, `NO_EXPLICIT_POLICY`, `INVALID_NON_CA` | `PolicyViolation` | `policy` |
| `DEPTH_ZERO_SELF_SIGNED_CERT`, `SELF_SIGNED_CERT_IN_CHAIN` | `ChainNotFound` | `self_signed` |
| any ASN.1 decoding error (`ERROR_IN_CERT_NOT_BEFORE_FIELD`, ...) | `DerParseError` | `asn1` |

---

# 9. ERRORS (`X509PkiError`) & PYCA EXCEPTION MAPPING

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `X509PkiError` -> `@error_band("E7400..E7419")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E7400..E7419")
$enum: X509PkiError : u16 {
    DerParseError            = 7400,   # ERR_X509_PKI_DER_PARSE_ERROR: malformed ASN.1 TLV, non-canonical DER length, or trailing bytes
    PemFramingError          = 7401,   # ERR_X509_PKI_PEM_FRAMING_ERROR: missing BEGIN/END armor or invalid base64
    BadPassword              = 7402,   # ERR_X509_PKI_BAD_PASSWORD: encrypted PEM/PKCS#8/PKCS#12 MAC or decryption failed
    ChainNotFound            = 7403,   # ERR_X509_PKI_CHAIN_NOT_FOUND: no path to any trust anchor in Store
    ExpiredOrNotYetValid     = 7404,   # ERR_X509_PKI_EXPIRED_OR_NOT_YET_VALID: validation_time outside [not_valid_before, not_valid_after]
    SubjectMismatch          = 7405,   # ERR_X509_PKI_SUBJECT_MISMATCH: leaf SAN does not match requested DNSName / IPAddress
    ConstraintViolation      = 7406,   # ERR_X509_PKI_CONSTRAINT_VIOLATION: BasicConstraints CA=false, pathlen exceeded, or NameConstraints violation
    UnsupportedCriticalExt   = 7407,   # ERR_X509_PKI_UNSUPPORTED_CRITICAL_EXT: critical extension OID not permitted by ExtensionPolicy
    Revoked                  = 7408,   # ERR_X509_PKI_REVOKED: certificate present on CRL or OCSP status == REVOKED
    WeakKeyOrSignature       = 7409,   # ERR_X509_PKI_WEAK_KEY_OR_SIGNATURE: RSA < 2048 bits or SHA-1/MD5 signature in WebPKI profile
    UnsupportedSignatureAlgorithm = 7410, # ERR_X509_PKI_UNSUPPORTED_SIGNATURE_ALGORITHM: unknown OID or hash/key mismatch (e.g. hash with Ed25519)
    RevocationUnavailable    = 7411,   # ERR_X509_PKI_REVOCATION_UNAVAILABLE: no usable OCSP/CRL and soft_fail == false, or Must-Staple without staple
    PolicyViolation          = 7412,   # ERR_X509_PKI_POLICY_VIOLATION: certificate-policy tree empty or EKU not permitted
    KeyUsageMismatch         = 7413,   # ERR_X509_PKI_KEY_USAGE_MISMATCH: keyUsage/EKU forbids the requested purpose
    SctInvalid               = 7414,   # ERR_X509_PKI_SCT_INVALID: SCT signature, log id or timestamp invalid
    TimestampInvalid         = 7415,   # ERR_X509_PKI_TIMESTAMP_INVALID: RFC 3161 token imprint/nonce/TSA invalid
    CmsInvalid               = 7416,   # ERR_X509_PKI_CMS_INVALID: CMS structure or signed-attribute digest invalid
    Pkcs12Invalid            = 7417,   # ERR_X509_PKI_PKCS12_INVALID: bag structure / MAC structure invalid (distinct from BadPassword)
    SshCertInvalid           = 7418,   # ERR_X509_PKI_SSH_CERT_INVALID: SSH cert window, type, principal or signature
    Cancelled                = 7419    # ERR_X509_PKI_CANCELLED: async fetch/verify handle dropped
}
```

| `X509PkiError` | PyCA / OpenSSL-compat struct returned by the PyCA-parity entry points |
| :--- | :--- |
| `DerParseError`, `PemFramingError`, `Pkcs12Invalid` | `ValueError`-class `InvalidKey`/`InternalError` (`E7005`/`E7011`) |
| `BadPassword` | `ValueError("Bad decrypt")` mapped to `InvalidKey` |
| `UnsupportedSignatureAlgorithm`, unsupported OID | `UnsupportedAlgorithm` (`E7001`) |
| `ChainNotFound`, `ExpiredOrNotYetValid`, `SubjectMismatch`, `ConstraintViolation`, ... | `VerificationError` struct (this document), `X509VerificationError` (`E7010`) at the std-crypto boundary |
| missing extension / attribute / duplicate | `ExtensionNotFound`, `AttributeNotFound`, `DuplicateExtension` (TLS-band `E7101`-series) |

---

# 10. OWNERSHIP, THREAD-SAFETY, COMPLEXITY, EDGE CASES

| Type / Class | Ownership & Memory | Thread-Safety | Complexity | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `Certificate` / `CertificateRevocationList` | Immutable parsed ASN.1 + raw TBS bytes (`Shared` internally) | `Send + Sync`; cheap `clone()` | Parse O(n); `public_bytes` O(n) | Retains exact original DER for signature verification |
| `Store` | Immutable trust-anchor index (hashed by `Subject` + `SKI`) | `Send + Sync` | Build O(anchors); lookup O(1) | Share one `Store` across all TLS/verifier workers |
| `ServerVerifier` / `ClientVerifier` | Holds `Store` + `Policy` | `Send + Sync`; `verify()` takes `&self` | O(depth * sig_verify), bounded by `max_chain_depth` (default 6) | Exponential path-search capped against chain-bomb DoS |
| `RevocationChecker` / `RevocationCache` | Owns LRU map in `$tier2_dram` | `Send + Sync`, sharded locks (16 shards) | O(1) amortized | in-flight fetches de-duplicated per `(issuer, serial)` |
| `PKCS12Bundle` | Owns decrypted `PrivateKeyTypes` (zeroized on `$drop`) + certs | `Send` | O(certs + PBKDF2_iters) | Validates PKCS#12 MAC before returning key |
| `SSHCertificate` | Immutable OpenSSH wire cert | `Send + Sync` | O(1) verify | Checks `valid_after <= now < valid_before` |

| Case | Required Behavior |
| :--- | :--- |
| Wildcard DNS SAN (`*.example.com`) | Matches `a.example.com`; **never** matches `a.b.example.com` or bare `example.com`; partial wildcards (`f*.example.com`) rejected |
| Common Name (`CN`) fallback | **Disabled** in `webpki_defaults_ee`; subject matching requires `SubjectAlternativeName` extension |
| Unrecognized `critical = true` extension | Rejected with `UnsupportedCriticalExt` unless explicitly registered via `ExtensionPolicy::may_be_present` |
| `load_pem_x509_certificates` on bundle | Parses all `-----BEGIN CERTIFICATE-----` blocks, ignores comments/whitespace between blocks; empty bundle returns `Err` |
| Negative or zero `serial_number` in builder | `CertificateBuilder` rejects non-positive serials per RFC 5280 §4.1.2.2; serials are at most 20 octets |
| `OCSPResponse` with `response_status != SUCCESSFUL` | `responses()` is empty; caller must inspect `response_status()` first |
| `BestAvailableEncryption` | Uses PBES2 (`PBKDF2-HMAC-SHA256` + `AES-256-CBC`) for PKCS#8 and AES-256-CBC/GCM for PKCS#12 |
| `GeneralizedTime`/`UTCTime` | dates before 2050 are encoded as `UTCTime`, from 2050 as `GeneralizedTime`; `UTCTime` two-digit years `>= 50` mean 19xx (RFC 5280 4.1.2.5); `not_valid_before_utc` returns Unix seconds (i64 range check, `DerParseError` otherwise) |
| Certificate with `not_valid_after < not_valid_before` | `DerParseError`; builders reject |
| Self-signed leaf that is also a trust anchor | accepted by `rfc5280` and `webpki` (chain of length 1, anchor equality by DER bytes) |
| Cross-signed intermediates | path builder tries every issuer by (name, AKI); duplicates by `spki_sha256` are collapsed |
| Leap-second `23:59:60` | `DerParseError` (X.509 forbids) |
| `verify_async` cancelled mid-way | `Cancelled`; cache entries fetched so far remain valid |

---

# 11. WORKED EXAMPLES

## 11.1 Two-tier CA: issue a leaf from an intermediate, then verify with revocation

```vetra
$async $fn:"issue_and_verify"(&PrivateKeyTypes root_key, &Certificate root_cert,
                              &PrivateKeyTypes int_key, &Certificate int_cert,
                              &PublicKeyTypes leaf_pub, u64 now) -> Result[VerificationResult, VerificationError] {
    $var: Name subject <- Name::new(&[NameAttribute::new(NameOID::COMMON_NAME, "svc.vetra.local")]);
    $var: Certificate leaf <- CertificateBuilder::new()
        .issuer_name(int_cert.subject())
        .subject_name(subject)
        .public_key(leaf_pub)
        .serial_number(random_serial_number())
        .not_valid_before(now)
        .not_valid_after(now + 90u64 * 86_400u64)
        .add_extension(&BasicConstraints::new(false, None), true)
        .add_extension(&KeyUsage::new(true, false, false, false, false, false, false, false, false), true)
        .add_extension(&ExtendedKeyUsage::new(&[ExtendedKeyUsageOID::SERVER_AUTH]), false)
        .add_extension(&SubjectAlternativeName::new(&[DNSName::new("svc.vetra.local")]), false)
        .add_extension(&AuthorityInformationAccess::new(&[AccessDescription::new(AuthorityInformationAccessOID::OCSP, UniformResourceIdentifier::new("http://ocsp.vetra.local"))]), false)
        .sign(int_key, None, None)?;

    $var: Store store <- Store::new(&[root_cert.clone()]);
    $var: ServerVerifier v <- PolicyBuilder::new()
        .time(now)
        .store(store)
        .enable_profile("webpki")
        .build_server_verifier(&Subject::from_dns("svc.vetra.local"));
    $var: RevocationChecker rc <- RevocationChecker::new(RevocationPolicy {
        mode: RevocationMode::PreferOcsp, soft_fail: false, only_end_entity: true,
        max_response_age_secs: 604_800u32, clock_skew_secs: 300u32, fetch_timeout_ms: 3_000u32,
        stapled_ocsp: None, use_delta_crls: false });
    $ret v.verify_async(&leaf, &[int_cert.clone()], &rc).await;
}
```

## 11.2 CSR, PKCS#12 export and CMS signing

```vetra
$fn:"make_csr_and_p12"(&PrivateKeyTypes key, &Certificate issued, &Certificate ca, &$buf[u8] pw) -> Result[($buf[u8], $buf[u8]), X509PkiError] {
    $var: CertificateSigningRequest csr <- CertificateSigningRequestBuilder::new()
        .subject_name(Name::new(&[NameAttribute::new(NameOID::COMMON_NAME, "svc.vetra.local")]))
        .add_extension(&SubjectAlternativeName::new(&[DNSName::new("svc.vetra.local")]), false)
        .sign(key, None, None)?;
    $var: $buf[u8] p12 <- serialize_key_and_certificates(Some(b"svc"), Some(key), Some(issued), Some(&[ca.clone()]), &BestAvailableEncryption::new(pw)?)?;
    $ret (csr.public_bytes(Encoding::PEM), p12);
}

$fn:"sign_release_manifest"(&Certificate signer, &PrivateKeyTypes key, &$buf[u8] manifest) -> Result[$buf[u8], X509PkiError] {
    $ret PKCS7SignatureBuilder::new(Some(manifest), &[], &[])
        .add_signer(signer, key, &SHA256::new(), None)
        .sign(Encoding::DER, &[PKCS7Options::DetachedSignature, PKCS7Options::Binary]);
}
```

## 11.3 Must-Staple check with a stapled response (COMPUTE)

```vetra
$fn:"check_staple"(&Certificate leaf, &Certificate issuer, &$buf[u8] staple, u64 now) -> Result[RevocationStatus, X509PkiError] {
    $var: RevocationChecker rc <- RevocationChecker::new(RevocationPolicy {
        mode: RevocationMode::RequireStaple, soft_fail: false, only_end_entity: true,
        max_response_age_secs: 259_200u32, clock_skew_secs: 60u32, fetch_timeout_ms: 0u32,
        stapled_ocsp: None, use_delta_crls: false });
    $ret rc.check_stapled(leaf, issuer, staple, now);
}
```

---

# 12. CROSS-LANGUAGE MAPPING, TESTS & BENCHMARKS

| Concept | Vetra (`$std::crypto::x509`, `serialization`) | C (`OpenSSL 3`) | C++ (`Botan 3`) | Python (`cryptography`) | Rust (`rustls-webpki` / `x509-cert`) | Java (`java.security.cert`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Cert / Builder | `Certificate`, `CertificateBuilder` | `X509`, `X509_set_*` | `X509_Certificate` | `x509.CertificateBuilder` | `rcgen` / `x509_cert` | `X509Certificate`, BouncyCastle `X509v3CertificateBuilder` |
| Path Verifier | `PolicyBuilder`, `ServerVerifier` | `X509_STORE_CTX`, `X509_verify_cert` | `x509_path_validate` | `x509.verification.PolicyBuilder` | `webpki::EndEntityCert::verify_for_usage` | `CertPathValidator` (`PKIX`), `PKIXParameters`, `TrustAnchor` |
| Path building | `PolicyBuilder` + AIA | `X509_STORE_CTX` built-in | `Certificate_Store` | internal | `rustls-webpki` (provided intermediates) | `CertPathBuilder`, `CertStore`, `X509CertSelector` |
| OCSP | `OCSPRequestBuilder`, `OCSPResponse`, `RevocationChecker` | `OCSP_REQUEST`, `OCSP_RESPONSE`, `OCSP_basic_verify` | `OCSP::Request` | `x509.ocsp` | `x509_ocsp` | `PKIXRevocationChecker` (`Option.SOFT_FAIL`, `ONLY_END_ENTITY`, `PREFER_CRLS`) |
| CRL | `CertificateRevocationList` | `X509_CRL` | `X509_CRL` | `x509.load_pem_x509_crl` | `x509_parser::revocation_list` | `X509CRL` |
| PKCS#12 | `load_pkcs12`, `serialize_key_and_certificates` | `PKCS12_parse` | `PKCS12_Container` | `serialization.pkcs12` | `p12` | `KeyStore.getInstance("PKCS12")` |
| PEM / DER Key | `load_pem_private_key`, `load_der_private_key` | `PEM_read_bio_PrivateKey` | `PKCS8::load_key` | `serialization.load_pem_private_key` | `pkcs8::DecodePrivateKey` | `KeyFactory` (`PKCS8EncodedKeySpec`) |
| CMS / S/MIME | `CmsMessage`, `PKCS7SignatureBuilder` | `CMS_sign`, `CMS_verify` | `CMS_*` (Botan lacks) | `pkcs7` | `cms` crate | BouncyCastle `CMSSignedData` |
| Timestamp | `TimeStampRequest/Token` | `TS_REQ`, `TS_RESP_verify_*` | none | none (asn1crypto) | `cms` + `x509-tsp` | BouncyCastle `TimeStampToken` |
| CT | `CtLogList`, `verify_sct` | `SCT_validate` | none | `x509.SignedCertificateTimestamp` | `sct` | none |
| Trust store | `Store::system_async`, `Store::mozilla_bundle` | `X509_STORE_set_default_paths` | `System_Certificate_Store` | `certifi`, `ssl.create_default_context` | `rustls-native-certs`, `webpki-roots` | `KeyStore` `cacerts`, `TrustManagerFactory` |
| SSH cert | `SSHCertificate`, `SSHCertificateBuilder` | `ssh-keygen -s` | none | `serialization.ssh` | `ssh-key` | JSch / Apache MINA SSHD |
| Not provided | N-A: JKS keystores (use PKCS#12), `X509_V_FLAG_PARTIAL_CHAIN` without explicit anchor flag (use `Policy::allow_partial_chain`), HPKP (removed from browsers), proxy certificates (RFC 3820), SCEP/EST/CMP/ACME enrollment protocols (live in `$std::net` clients) | | | | | |

```vetra
$test: "x509_self_signed_and_server_verifier" {
    $var: X509CertSpec spec <- X509CertSpec {
        common_name: "api.vetra.local",
        san_dns_names: ["api.vetra.local"],
        san_ip_addrs: [],
        is_ca: true,
        validity_days: 30u
    };
    $var: (str cert_pem, Zeroizing[str] _key_pem) <- X509CertTool::create_self_signed_ed25519(spec)?;
    $var: Certificate cert <- load_pem_x509_certificate(cert_pem.as_bytes())?;
    $var: Store store <- Store::new(&[cert.clone()]);
    $var: ServerVerifier verifier <- PolicyBuilder::new()
        .store(store)
        .build_server_verifier(&Subject::from_dns("api.vetra.local"));
    $var: $list[Certificate] chain <- verifier.verify(&cert, &[])?;
    assert_true(chain.len() == 1usize);
}

$test: "name_rfc4514_roundtrip_and_wildcards" {
    $var: Name n <- Name::from_rfc4514_string("CN=Smith\\, John,O=Vetra\\+Labs,C=DE")?;
    assert_eq(n.rfc4514_string(None), "CN=Smith\\, John,O=Vetra\\+Labs,C=DE");
    assert_eq(n.get_attributes_for_oid(&NameOID::COMMON_NAME)[0].value, "Smith, John");
}

$test: "reject_weak_and_expired" {
    $var: Certificate c <- load_pem_x509_certificate(&SHA1_RSA1024_PEM)?;
    $var: ServerVerifier v <- PolicyBuilder::new().enable_profile("webpki").store(Store::new(&[c.clone()])).build_server_verifier(&Subject::from_dns("old.example"));
    assert_eq(v.verify(&c, &[]).unwrap_err().error_code, 7409u32);          # WeakKeyOrSignature
}

$bench: "x509_pem_parse_and_verify" {
    $var: Certificate cert <- load_pem_x509_certificate(&SAMPLE_CERT_PEM)?;
    assert_true(cert.serial_number() > 0u128);
}
```

Validation corpora: the PKITS suite (NIST PKI Test Suite, RFC 5280 path validation, 292 tests) as `$test` loop, Project Wycheproof X.509, BetterTLS (name constraints), x509-limbo (cross-implementation verification vectors), CA/B Forum certlint/zlint profile checks on every builder output, and a differential fuzz target against OpenSSL for `Certificate::parse` (`$fuzz` harness feeds DER and requires identical accept/reject on structurally valid inputs). Performance design targets: parse a 1.2 KB RSA-2048 leaf in about 6 us (zero-copy, lazy extension decode), P-256 chain verification (3 certs) about 150 us, RSA-2048 chain about 90 us per signature.

See also: [`std-ssl-tls-library.md`](std-ssl-tls-library.md) (TLS stack consuming `ServerVerifier`), [`std-crypto-dh-ecc-library.md`](std-crypto-dh-ecc-library.md), [`std-crypto-hash-kdf-library.md`](std-crypto-hash-kdf-library.md), [`std-crypto-pq-protocols-library.md`](std-crypto-pq-protocols-library.md), [`security-and-cryptography.md`](../../engines/security-and-cryptography.md).

## 12.1 `$export` manifest

```vetra
$export: {
    Encoding, PrivateFormat, PublicFormat, ParameterFormat, SecretEncoding,
    KeySerializationEncryption, NoEncryption, BestAvailableEncryption, KeySerializationEncryptionBuilder,
    load_pem_private_key, load_pem_public_key, load_pem_parameters,
    load_der_private_key, load_der_public_key, load_der_parameters,
    load_private_key_auto, load_public_key_auto, serialize_private_key, serialize_public_key, serialize_parameters, spki_fingerprint,
    SSHCertificateType, load_ssh_public_key, load_ssh_private_key, load_ssh_public_identity,
    SSHCertificate, SSHCertificateBuilder, ssh_public_key_fingerprint, parse_authorized_keys, parse_known_hosts, SshAuthorizedKey, SshKnownHost,
    PKCS12Certificate, PKCS12Bundle, load_key_and_certificates, load_pkcs12, serialize_key_and_certificates,
    PKCS7Options, PBES, PKCS7SignatureBuilder, PKCS7EnvelopeBuilder, load_pem_pkcs7_certificates, load_der_pkcs7_certificates,
    CmsContentType, CmsMessage, CmsSignerInfo, CmsEnvelopeBuilder, TimeStampRequest, TimeStampToken,
    X509Version, TLSFeatureType, ReasonFlags, ObjectIdentifier,
    NameOID, ExtensionOID, ExtendedKeyUsageOID, SignatureAlgorithmOID, PublicKeyAlgorithmOID, OtherNameFormOID,
    AuthorityInformationAccessOID, CertificatePoliciesOID, CRLEntryExtensionOID, OCSPExtensionOID, AttributeOID,
    NameAttribute, RelativeDistinguishedName, Name, GeneralNames,
    GeneralName, DNSName, RFC822Name, DirectoryName, UniformResourceIdentifier, IPAddress, RegisteredID, OtherName,
    ExtensionType, Extension, Extensions,
    BasicConstraints, KeyUsage, ExtendedKeyUsage, SubjectAlternativeName, IssuerAlternativeName,
    SubjectKeyIdentifier, AuthorityKeyIdentifier, AccessDescription, AuthorityInformationAccess,
    SubjectInformationAccess, DistributionPoint, CRLDistributionPoints, FreshestCRL, IssuingDistributionPoint,
    NoticeReference, UserNotice, PolicyInformation, CertificatePolicies, PolicyConstraints,
    NameConstraints, InhibitAnyPolicy, OCSPNoCheck, TLSFeature, PrecertPoison, MSCertificateTemplate,
    SubjectDirectoryAttributes, PolicyMapping, PolicyMappings, NamingAuthority, ProfessionInfo, Admission, Admissions, PrivateKeyUsagePeriod, ExemptFromOCSP,
    UnrecognizedExtension, CRLReason, CertificateIssuer, InvalidityDate, CRLNumber, DeltaCRLIndicator,
    LogEntryType, CtVersion, SignedCertificateTimestamp, SignedCertificateTimestamps, PrecertificateSignedCertificateTimestamps,
    CtLog, CtLogList, verify_sct, count_distinct_valid_scts, ct_policy_satisfied,
    Attribute, Attributes, PublicKeyInfo,
    Certificate, CertificateBuilder, CertificateSigningRequest, CertificateSigningRequestBuilder,
    RevokedCertificate, RevokedCertificateBuilder, CertificateRevocationList, CertificateRevocationListBuilder,
    random_serial_number, load_pem_x509_certificate, load_pem_x509_certificates, load_der_x509_certificate,
    load_pem_x509_csr, load_der_x509_csr, load_pem_x509_crl, load_der_x509_crl,
    OCSPResponseStatus, OCSPCertStatus, SingleResponse, OCSPRequest, OCSPRequestBuilder,
    OCSPResponse, OCSPResponseBuilder, load_der_ocsp_request, load_der_ocsp_response,
    Criticality, ExtensionValidator, Store, VerifiedClient, Subject, Policy, ExtensionPolicy, CriticalityWarningPolicy,
    RevocationMode, RevocationPolicy, RevocationStatus, RevocationChecker, RevocationCache, AlgorithmPolicy,
    VerificationError, ServerVerifier, ClientVerifier, PolicyBuilder, VerificationResult, Asn1DerCodec, X509CertSpec, X509CertTool,
    X509PkiError,
    $state_x509_chain_building, $state_x509_signature_checked, $state_x509_constraints_ok,
    $state_x509_revocation_checked, $state_x509_verified_trusted, $state_x509_rejected_fault,
    X509PathValidationStateMachine
};
```
