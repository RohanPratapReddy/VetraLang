# STANDARD X.509 PKI, OCSP, CT & KEY SERIALIZATION LIBRARY ($std::crypto::x509, serialization)

- **NOTE**: This specification defines **`$std::crypto::x509`**, **`$std::crypto::pki`**, **`$std::crypto::serialization`**, **`$std::crypto::pkcs12`**, and **`$std::crypto::pkcs7`** (member module `#8` of the [`std-crypto`](std-crypto-library.md) package, registered in **`$default`**).
- **NOTE**: Delivers complete parity with Python's `cryptography.hazmat.primitives.serialization` (PEM, DER, OpenSSH, PKCS#8, SubjectPublicKeyInfo, PKCS#1, `SSHCertificate`, `pkcs12`, `pkcs7`) and `cryptography.x509` (all Certificates, Builders, CSRs, CRLs, `ObjectIdentifier`, `Name`/`RelativeDistinguishedName`/`NameAttribute`, all OID catalogs, all 8 `GeneralName` variants, all 25+ X.509 & CRL extensions, Certificate Transparency SCTs, `x509.ocsp`, and RFC 5280 `x509.verification` `PolicyBuilder` / `ServerVerifier` / `ClientVerifier`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$const_time`, `$secure_zero`). Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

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
    $field: Zeroizing<$buf[u8]> password;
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

---

# 2. X.509 CORE TYPES, OID CATALOGS, NAMES & GENERAL NAMES (`$std::crypto::x509`)

```vetra
$enum: X509Version { v1, v3 }
$enum: TLSFeatureType { status_request, status_request_v2 }
@error_band("E13580..E13599", discr: "external")
$enum: ReasonFlags { unspecified, key_compromise, ca_compromise, affiliation_changed, superseded, cessation_of_operation, certificate_hold, privilege_withdrawn, aa_compromise, remove_from_crl }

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
$enum: OCSPResponseStatus { SUCCESSFUL, MALFORMED_REQUEST, INTERNAL_ERROR, TRY_LATER, SIG_REQUIRED, UNAUTHORIZED }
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

---

# 4. X.509 PATH VALIDATION STATE MACHINE (`$stmac`) & COMPLETE `$export`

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
    $transition: ($from <- &$state_x509_constraints_ok, $to <- &$state_x509_rejected_fault, $guard <- (constraints_passed == false)) { $current_state <- &$state_x509_rejected_fault; }
    $transition: ($from <- &$state_x509_revocation_checked, $to <- &$state_x509_rejected_fault, $guard <- (not_revoked == false)) { $current_state <- &$state_x509_rejected_fault; }
}

$export: {
    Encoding, PrivateFormat, PublicFormat, ParameterFormat,
    KeySerializationEncryption, NoEncryption, BestAvailableEncryption, KeySerializationEncryptionBuilder,
    load_pem_private_key, load_pem_public_key, load_pem_parameters,
    load_der_private_key, load_der_public_key, load_der_parameters,
    SSHCertificateType, load_ssh_public_key, load_ssh_private_key, load_ssh_public_identity,
    SSHCertificate, SSHCertificateBuilder,
    PKCS12Certificate, PKCS12Bundle, load_key_and_certificates, load_pkcs12, serialize_key_and_certificates,
    PKCS7Options, PBES, PKCS7SignatureBuilder, PKCS7EnvelopeBuilder, load_pem_pkcs7_certificates, load_der_pkcs7_certificates,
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
    Attribute, Attributes, PublicKeyInfo,
    Certificate, CertificateBuilder, CertificateSigningRequest, CertificateSigningRequestBuilder,
    RevokedCertificate, RevokedCertificateBuilder, CertificateRevocationList, CertificateRevocationListBuilder,
    random_serial_number, load_pem_x509_certificate, load_pem_x509_certificates, load_der_x509_certificate,
    load_pem_x509_csr, load_der_x509_csr, load_pem_x509_crl, load_der_x509_crl,
    OCSPResponseStatus, OCSPCertStatus, SingleResponse, OCSPRequest, OCSPRequestBuilder,
    OCSPResponse, OCSPResponseBuilder, load_der_ocsp_request, load_der_ocsp_response,
    Criticality, ExtensionValidator, Store, VerifiedClient, Subject, Policy, ExtensionPolicy, CriticalityWarningPolicy,
    VerificationError, ServerVerifier, ClientVerifier, PolicyBuilder, VerificationResult, Asn1DerCodec, X509CertSpec, X509CertTool,
    $state_x509_chain_building, $state_x509_signature_checked, $state_x509_constraints_ok,
    $state_x509_revocation_checked, $state_x509_verified_trusted, $state_x509_rejected_fault,
    X509PathValidationStateMachine
};
```

---

# 5. SUPPLEMENTAL REFERENCE: ERRORS, OWNERSHIP, RFC 5280 EDGE CASES, CROSS-LANGUAGE MAP & TEST/BENCH GUIDANCE (`$std::crypto::x509`, `serialization`)

## 1. Error Taxonomy (`X509PkiError`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `X509PkiError` -> `@error_band("E7400..E7419")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E7400..E7419")
$enum: X509PkiError : u16 {
    DerParseError            = 7400,   # malformed ASN.1 TLV, non-canonical DER length, or trailing bytes
    PemFramingError          = 7401,   # missing BEGIN/END armor or invalid base64
    BadPassword              = 7402,   # encrypted PEM/PKCS#8/PKCS#12 MAC or decryption failed
    ChainNotFound            = 7403,   # no path to any trust anchor in Store
    ExpiredOrNotYetValid     = 7404,   # validation_time outside [not_valid_before, not_valid_after]
    SubjectMismatch          = 7405,   # leaf SAN does not match requested DNSName / IPAddress
    ConstraintViolation      = 7406,   # BasicConstraints CA=false, pathlen exceeded, or NameConstraints violation
    UnsupportedCriticalExt   = 7407,   # critical extension OID not permitted by ExtensionPolicy
    Revoked                  = 7408,   # certificate present on CRL or OCSP status == REVOKED
    WeakKeyOrSignature       = 7409    # RSA < 2048 bits or SHA-1/MD5 signature in WebPKI profile
}
```

## 2. Ownership, Thread-Safety & Complexity

| Type / Class | Ownership & Memory | Thread-Safety | Complexity | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `Certificate` / `CertificateRevocationList` | Immutable parsed ASN.1 + raw TBS bytes (`Shared` internally) | `Send + Sync`; cheap `clone()` | Parse O(n); `public_bytes` O(n) | Retains exact original DER for signature verification |
| `Store` | Immutable trust-anchor index (hashed by `Subject` + `SKI`) | `Send + Sync` | Build O(anchors); lookup O(1) | Share one `Store` across all TLS/verifier workers |
| `ServerVerifier` / `ClientVerifier` | Holds `Store` + `Policy` | `Send + Sync`; `verify()` takes `&self` | O(depth · sig_verify), bounded by `max_chain_depth` (default 6) | Exponential path-search capped against chain-bomb DoS |
| `PKCS12Bundle` | Owns decrypted `PrivateKeyTypes` (zeroized on `$drop`) + certs | `Send` | O(certs + PBKDF2_iters) | Validates PKCS#12 HMAC before returning key |
| `SSHCertificate` | Immutable OpenSSH wire cert | `Send + Sync` | O(1) verify | Checks `valid_after <= now < valid_before` |

## 3. RFC 5280 & Serialization Edge Cases

| Case | Required Behavior |
| :--- | :--- |
| Wildcard DNS SAN (`*.example.com`) | Matches `a.example.com`; **never** matches `a.b.example.com` or bare `example.com`; partial wildcards (`f*.example.com`) rejected |
| Common Name (`CN`) fallback | **Disabled** in `webpki_defaults_ee`; subject matching requires `SubjectAlternativeName` extension |
| Unrecognized `critical = true` extension | Rejected with `UnsupportedCriticalExt` unless explicitly registered via `ExtensionPolicy::may_be_present` |
| `load_pem_x509_certificates` on bundle | Parses all `-----BEGIN CERTIFICATE-----` blocks, ignores comments/whitespace between blocks; empty bundle returns `Err` |
| Negative or zero `serial_number` in builder | `CertificateBuilder` rejects non-positive serials per RFC 5280 §4.1.2.2 |
| `OCSPResponse` with `response_status != SUCCESSFUL` | `responses()` is empty; caller must inspect `response_status()` first |
| `BestAvailableEncryption` | Uses PBES2 (`PBKDF2-HMAC-SHA256` + `AES-256-CBC`) for PKCS#8 and AES-256-CBC/GCM for PKCS#12 |

## 4. Cross-Language Equivalence Map

| Concept | Vetra (`$std::crypto::x509`, `serialization`) | C (`OpenSSL 3`) | C++ (`Botan 3`) | Python (`cryptography`) | Rust (`rustls-webpki` / `x509-cert`) | Java (`java.security.cert`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Cert / Builder | `Certificate`, `CertificateBuilder` | `X509`, `X509_set_*` | `X509_Certificate` | `x509.CertificateBuilder` | `rcgen` / `x509_cert` | `X509Certificate` |
| Path Verifier | `PolicyBuilder`, `ServerVerifier` | `X509_STORE_CTX` | `x509_path_validate` | `x509.verification.PolicyBuilder` | `webpki::EndEntityCert` | `CertPathValidator` (`PKIX`) |
| OCSP | `OCSPRequestBuilder`, `OCSPResponse` | `OCSP_REQUEST`, `OCSP_RESPONSE` | `OCSP::Request` | `x509.ocsp` | `x509_ocsp` | `PKIXRevocationChecker` |
| PKCS#12 | `load_pkcs12`, `serialize_key_and_certificates` | `PKCS12_parse` | `PKCS12_Container` | `serialization.pkcs12` | `p12` | `KeyStore.getInstance("PKCS12")` |
| PEM / DER Key | `load_pem_private_key`, `load_der_private_key` | `PEM_read_bio_PrivateKey` | `PKCS8::load_key` | `serialization.load_pem_private_key` | `pkcs8::DecodePrivateKey` | `KeyFactory` (`PKCS8EncodedKeySpec`) |

## 5. Test & Benchmark Guidance

```vetra
$test: "x509_self_signed_and_server_verifier" {
    $var: X509CertSpec spec <- X509CertSpec {
        common_name: "api.vetra.local",
        san_dns_names: ["api.vetra.local"],
        san_ip_addrs: [],
        is_ca: true,
        validity_days: 30u
    };
    $var: (str cert_pem, Zeroizing[str] _key_pem) <-- X509CertTool::create_self_signed_ed25519(spec)?;
    $var: Certificate cert <- load_pem_x509_certificate(cert_pem.as_bytes())?;
    $var: Store store <- Store::new(&[cert.clone()]);
    $var: ServerVerifier verifier <- PolicyBuilder::new()
        .store(store)
        .build_server_verifier(&Subject::from_dns("api.vetra.local"));
    $var: $list[Certificate] chain <- verifier.verify(&cert, &[])?;
    assert_true(chain.len() == 1usize);
}

$bench: "x509_pem_parse_and_verify" {
    $var: Certificate cert <- load_pem_x509_certificate(&SAMPLE_CERT_PEM)?;
    assert_true(cert.serial_number() > 0u128);
}
```
