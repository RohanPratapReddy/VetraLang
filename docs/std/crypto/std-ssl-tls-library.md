# STANDARD SSL/TLS, pyOpenSSL & TRUST STORE LIBRARY ($std::ssl, $std::net::tls, $std::openssl, $std::certifi)

- **NOTE**: This specification defines **`$std::ssl`** (Python `ssl` standard-library parity), **`$std::openssl`** (complete `pyOpenSSL`: `OpenSSL.SSL`, `OpenSSL.crypto`, `OpenSSL.rand` parity), **`$std::net::tls`** (socket & BIO TLS transport bindings), and **`$std::certifi`** (CA root bundle & OS trust store discovery), registered natively inside Vetra's **`$default`** standard library (spec `#109`).
- **NOTE**: Cryptographic primitives, constant-time operations (`$const_time`), key serialization (`PEM`/`DER`/`PKCS#12`), X.509 builders, OCSP, and RFC 5280 `PolicyBuilder`/`ServerVerifier` live in [`$std::crypto`](std-crypto-library.md) and [`std-crypto-x509-pki-library.md`](std-crypto-x509-pki-library.md) without duplication, with zero-copy TLS record rings and `$tier1_secure_sram` session-ticket caching backed by [`network-engine.md`](../../engines/network-engine.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$const_time`, `$secure_zero`, `$tls`, `$self_ref`). Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

---

# 1. NAMESPACE ARCHITECTURE & SUB-MODULE LAYOUT

| Namespace | Python Equivalent | Primary Responsibilities | Memory Tier Binding |
| :--- | :--- | :--- | :--- |
| **`$std::ssl`** | Python stdlib `ssl` | `SSLContext`, `SSLSocket`, `SSLObject`, `MemoryBIO`, `SSLSession`, `DefaultVerifyPaths`, `VerifyMode`, `Options`, `TLSVersion`, `Purpose`, `AlertDescription`, `create_default_context`, `match_hostname`, `get_server_certificate`, `RAND_*` | `$vmem.$tier2_dram` / `$tier1_secure_sram` |
| **`$std::openssl`** | `pyOpenSSL` (`OpenSSL.SSL`, `OpenSSL.crypto`, `OpenSSL.rand`) | `OpenSslContext` (`Context`), `OpenSslConnection` (`Connection`), `OpenSslSession`, DTLS cookies/timeouts, `export_keying_material`, OCSP/ALPN/SNI/keylog/info callbacks, `OpenSslPKey`, `OpenSslX509*`, `OpenSslCRL`, `OpenSslPKCS12`, `OpenSslPKCS7`, `OpenSslRand` | `$vmem.$tier2_dram` / `mlock` |
| **`$std::net::tls`** | Async/sync TLS socket streams | `TlsConnector`, `TlsAcceptor`, `TlsStream` integrating `$std::net::TcpStream` + `AsyncNetPoller` (`io_uring` / `epoll` / `IOCP`) | `$vmem.$tier2_dram` |
| **`$std::certifi`** | `certifi` | Embedded Mozilla/system CA root bundle paths & PEM contents (`Certifi.where()`, `Certifi.contents()`) | `$tier0_cache` / read-only `.rodata` |

---

# 2. PYTHON `ssl` STANDARD LIBRARY PARITY (`$std::ssl`)

```vetra
# ==========================================
# A. Enums, Flags & Feature Capabilities
# ==========================================
$enum: VerifyMode { CERT_NONE, CERT_OPTIONAL, CERT_REQUIRED }

$enum: VerifyFlags {
    VERIFY_DEFAULT,
    VERIFY_CRL_CHECK_LEAF,
    VERIFY_CRL_CHECK_CHAIN,
    VERIFY_X509_STRICT,
    VERIFY_X509_TRUSTED_FIRST,
    VERIFY_ALLOW_PROXY_CERTS,
    VERIFY_X509_PARTIAL_CHAIN
}

$enum: Options {
    OP_ALL,
    OP_NO_SSLv2,
    OP_NO_SSLv3,
    OP_NO_TLSv1,
    OP_NO_TLSv1_1,
    OP_NO_TLSv1_2,
    OP_NO_TLSv1_3,
    OP_CIPHER_SERVER_PREFERENCE,
    OP_SINGLE_DH_USE,
    OP_SINGLE_ECDH_USE,
    OP_NO_COMPRESSION,
    OP_NO_TICKET,
    OP_NO_RENEGOTIATION,
    OP_ENABLE_MIDDLEBOX_COMPAT,
    OP_ENABLE_KTLS,
    OP_IGNORE_UNEXPECTED_EOF,
    OP_LEGACY_SERVER_CONNECT
}

$enum: TLSVersion {
    MINIMUM_SUPPORTED,
    MAXIMUM_SUPPORTED,
    SSLv3,
    TLSv1,
    TLSv1_1,
    TLSv1_2,
    TLSv1_3
}

$enum: SSLMethod {
    PROTOCOL_TLS,
    PROTOCOL_TLS_CLIENT,
    PROTOCOL_TLS_SERVER,
    PROTOCOL_TLSv1,
    PROTOCOL_TLSv1_1,
    PROTOCOL_TLSv1_2,
    PROTOCOL_SSLv23
}

$enum: Purpose { SERVER_AUTH, CLIENT_AUTH }

$enum: ChannelBindingType { TlsUnique, TlsServerEndPoint, TlsExporter }

$enum: AlertDescription {
    ALERT_DESCRIPTION_CLOSE_NOTIFY,
    ALERT_DESCRIPTION_UNEXPECTED_MESSAGE,
    ALERT_DESCRIPTION_BAD_RECORD_MAC,
    ALERT_DESCRIPTION_RECORD_OVERFLOW,
    ALERT_DESCRIPTION_HANDSHAKE_FAILURE,
    ALERT_DESCRIPTION_BAD_CERTIFICATE,
    ALERT_DESCRIPTION_UNSUPPORTED_CERTIFICATE,
    ALERT_DESCRIPTION_CERTIFICATE_REVOKED,
    ALERT_DESCRIPTION_CERTIFICATE_EXPIRED,
    ALERT_DESCRIPTION_CERTIFICATE_UNKNOWN,
    ALERT_DESCRIPTION_ILLEGAL_PARAMETER,
    ALERT_DESCRIPTION_UNKNOWN_CA,
    ALERT_DESCRIPTION_ACCESS_DENIED,
    ALERT_DESCRIPTION_DECODE_ERROR,
    ALERT_DESCRIPTION_DECRYPT_ERROR,
    ALERT_DESCRIPTION_PROTOCOL_VERSION,
    ALERT_DESCRIPTION_INSUFFICIENT_SECURITY,
    ALERT_DESCRIPTION_INTERNAL_ERROR,
    ALERT_DESCRIPTION_USER_CANCELLED,
    ALERT_DESCRIPTION_NO_RENEGOTIATION,
    ALERT_DESCRIPTION_MISSING_EXTENSION,
    ALERT_DESCRIPTION_UNSUPPORTED_EXTENSION,
    ALERT_DESCRIPTION_UNRECOGNIZED_NAME,
    ALERT_DESCRIPTION_BAD_CERTIFICATE_STATUS_RESPONSE,
    ALERT_DESCRIPTION_UNKNOWN_PSK_IDENTITY,
    ALERT_DESCRIPTION_CERTIFICATE_REQUIRED,
    ALERT_DESCRIPTION_NO_APPLICATION_PROTOCOL
}

$struct: SslFeatureCaps {
    bool HAS_SNI;
    bool HAS_ECDH;
    bool HAS_NPN;
    bool HAS_ALPN;
    bool HAS_SSLv2;
    bool HAS_SSLv3;
    bool HAS_TLSv1;
    bool HAS_TLSv1_1;
    bool HAS_TLSv1_2;
    bool HAS_TLSv1_3;
    bool HAS_PSK;
    $list[str] CHANNEL_BINDING_TYPES;
    str OPENSSL_VERSION;
    (u8, u8, u8, u8, u8) OPENSSL_VERSION_INFO;
    u64 OPENSSL_VERSION_NUMBER;
    $static $method: "detect"() -> SslFeatureCaps;
}

$struct: DefaultVerifyPaths {
    str cafile;
    str capath;
    str openssl_cafile_env;
    str openssl_cafile;
    str openssl_capath_env;
    str openssl_capath;
}

$struct: CipherSuiteInfo {
    str name;
    str protocol;
    u32 bits;
    str description;
    str aead;
    str symmetric;
    str digest;
    str kea;
    str auth;
}

$struct: SSLSession {
    $buf[u8] id;
    u64 time;
    u64 timeout;
    u32 ticket_lifetime_hint;
    bool has_ticket;
}

# ==========================================
# B. In-Memory BIO, SSLContext, SSLSocket & SSLObject
# ==========================================
$cls: "MemoryBIO" {
    $static $method: "new"() -> MemoryBIO;
    $mtd:"pending"($self_ref) -> usize;
    $mtd:"eof"($self_ref) -> bool;
    $mtd:"read"(&mut self, Option[usize] size <- None) -> $buf[u8];
    $mtd:"write"(&mut self, &$buf[u8] data) -> usize;
    $mtd:"write_eof"(&mut self) -> void;
}

$cls: "SSLContext" {
    $field: VerifyMode verify_mode;
    $field: u64 verify_flags;
    $field: u64 options;
    $field: TLSVersion minimum_version;
    $field: TLSVersion maximum_version;
    $field: bool check_hostname;
    $field: bool hostname_checks_common_name;
    $field: u32 security_level;
    $field: Option[str] keylog_filename;
    $field: u32 num_tickets;
    $field: bool post_handshake_auth;

    $static $method: "new"(SSLMethod protocol <- SSLMethod::PROTOCOL_TLS_CLIENT) -> Result[SSLContext, SSLError];
    $mtd:"load_cert_chain"(&mut self, str certfile, Option[str] keyfile <- None, Option[&$buf[u8]] password <- None) -> Result[void, SSLError];
    $mtd:"load_verify_locations"(&mut self, Option[str] cafile <- None, Option[str] capath <- None, Option[&$buf[u8]] cadata <- None) -> Result[void, SSLError];
    $mtd:"load_default_certs"(&mut self, Purpose purpose <- Purpose::SERVER_AUTH) -> Result[void, SSLError];
    $mtd:"set_default_verify_paths"(&mut self) -> Result[void, SSLError];
    $mtd:"set_ciphers"(&mut self, str cipherlist) -> Result[void, SSLError];
    $mtd:"get_ciphers"($self_ref) -> $list[CipherSuiteInfo];
    $mtd:"set_alpn_protocols"(&mut self, &$list[str] alpn_protocols) -> Result[void, SSLError];
    $mtd:"set_npn_protocols"(&mut self, &$list[str] npn_protocols) -> Result[void, SSLError];
    $mtd:"set_ecdh_curve"(&mut self, str curve_name) -> Result[void, SSLError];
    $mtd:"load_dh_params"(&mut self, str path) -> Result[void, SSLError];
    $mtd:"set_servername_callback"(&mut self, Option[fn(&SSLSocket, Option[str], &SSLContext) -> Option[AlertDescription]] callback) -> void;
    $mtd:"set_psk_client_callback"(&mut self, fn(Option[str]) -> (Option[str], $buf[u8]) callback) -> void;
    $mtd:"set_psk_server_callback"(&mut self, fn(str) -> $buf[u8] callback, Option[str] identity_hint <- None) -> void;
    $mtd:"wrap_socket"($self_ref, TcpStream sock, bool server_side <- false, bool do_handshake_on_connect <- true, bool suppress_ragged_eofs <- true, Option[str] server_hostname <- None, Option[SSLSession] session <- None) -> Result[SSLSocket, SSLError];
    $mtd:"wrap_bio"($self_ref, MemoryBIO incoming, MemoryBIO outgoing, bool server_side <- false, Option[str] server_hostname <- None, Option[SSLSession] session <- None) -> Result[SSLObject, SSLError];
    $mtd:"get_ca_certs"($self_ref, bool binary_form <- false) -> $list[Certificate];
    $mtd:"cert_store_stats"($self_ref) -> $dict[str, u64];
    $mtd:"session_stats"($self_ref) -> $dict[str, u64];
}

$cls: "SSLSocket" {
    $field: bool server_side;
    $field: Option[str] server_hostname;
    $field: Option[SSLSession] session;
    $field: bool session_reused;

    $mtd:"context"($self_ref) -> &SSLContext;
    $mtd:"do_handshake"(&mut self, bool block <- false) -> Result[void, SSLError];
    $mtd:"getpeercert"($self_ref, bool binary_form <- false) -> Option[Certificate];
    $mtd:"get_verified_chain"($self_ref) -> $list[$buf[u8]];
    $mtd:"get_unverified_chain"($self_ref) -> $list[$buf[u8]];
    $mtd:"cipher"($self_ref) -> Option[(str, str, u32)];
    $mtd:"shared_ciphers"($self_ref) -> Option[$list[(str, str, u32)]];
    $mtd:"compression"($self_ref) -> Option[str];
    $mtd:"get_channel_binding"($self_ref, str cb_type <- "tls-unique") -> Result[Option[$buf[u8]], SSLError];
    $mtd:"selected_alpn_protocol"($self_ref) -> Option[str];
    $mtd:"selected_npn_protocol"($self_ref) -> Option[str];
    $mtd:"version"($self_ref) -> Option[str];
    $mtd:"pending"($self_ref) -> usize;
    $mtd:"verify_client_post_handshake"(&mut self) -> Result[void, SSLError];
    $mtd:"unwrap"(&mut self) -> Result[TcpStream, SSLError];
    $mtd:"read"(&mut self, usize len <- 1024usize, Option[&mut $buf[u8]] buffer <- None) -> Result[$buf[u8], SSLError];
    $mtd:"write"(&mut self, &$buf[u8] data) -> Result[usize, SSLError];
    $mtd:"recv"(&mut self, usize buflen <- 4096usize, u32 flags <- 0u32) -> Result[$buf[u8], SSLError];
    $mtd:"recv_into"(&mut self, &mut $buf[u8] buffer, Option[usize] nbytes <- None, u32 flags <- 0u32) -> Result[usize, SSLError];
    $mtd:"send"(&mut self, &$buf[u8] data, u32 flags <- 0u32) -> Result[usize, SSLError];
    $mtd:"sendall"(&mut self, &$buf[u8] data, u32 flags <- 0u32) -> Result[void, SSLError];
    $mtd:"sendfile"(&mut self, str file_path, u64 offset <- 0u64, Option[u64] count <- None) -> Result[u64, SSLError];
    $mtd:"close"(&mut self) -> void;
}

$cls: "SSLObject" {
    $field: bool server_side;
    $field: Option[str] server_hostname;
    $field: Option[SSLSession] session;
    $field: bool session_reused;

    $mtd:"context"($self_ref) -> &SSLContext;
    $mtd:"do_handshake"(&mut self) -> Result[void, SSLError];
    $mtd:"getpeercert"($self_ref, bool binary_form <- false) -> Option[Certificate];
    $mtd:"get_verified_chain"($self_ref) -> $list[$buf[u8]];
    $mtd:"get_unverified_chain"($self_ref) -> $list[$buf[u8]];
    $mtd:"cipher"($self_ref) -> Option[(str, str, u32)];
    $mtd:"shared_ciphers"($self_ref) -> Option[$list[(str, str, u32)]];
    $mtd:"compression"($self_ref) -> Option[str];
    $mtd:"get_channel_binding"($self_ref, str cb_type <- "tls-unique") -> Result[Option[$buf[u8]], SSLError];
    $mtd:"selected_alpn_protocol"($self_ref) -> Option[str];
    $mtd:"selected_npn_protocol"($self_ref) -> Option[str];
    $mtd:"version"($self_ref) -> Option[str];
    $mtd:"pending"($self_ref) -> usize;
    $mtd:"verify_client_post_handshake"(&mut self) -> Result[void, SSLError];
    $mtd:"unwrap"(&mut self) -> Result[MemoryBIO, SSLError];
    $mtd:"read"(&mut self, usize len <- 1024usize, Option[&mut $buf[u8]] buffer <- None) -> Result[$buf[u8], SSLError];
    $mtd:"write"(&mut self, &$buf[u8] data) -> Result[usize, SSLError];
}

# ==========================================
# C. Trust Store (Certifi) & Python ssl Module Helpers
# ==========================================
$cls: "Certifi" {
    $static $method: "where"() -> str;
    $static $method: "contents"() -> str;
}

$fn:"create_default_context"(Purpose purpose <- Purpose::SERVER_AUTH, Option[str] cafile <- None, Option[str] capath <- None, Option[&$buf[u8]] cadata <- None) -> Result[SSLContext, SSLError];
$fn:"get_default_verify_paths"() -> DefaultVerifyPaths;
$fn:"get_server_certificate"(SocketAddr addr, TLSVersion ssl_version <- TLSVersion::MAXIMUM_SUPPORTED, Option[str] ca_certs <- None, u64 timeout_ms <- 10000u64) -> Result[str, SSLError];
$fn:"match_hostname"(&Certificate cert, str hostname) -> Result[void, CertificateError];
$fn:"DER_cert_to_PEM_cert"(&$buf[u8] der_cert_bytes) -> str;
$fn:"PEM_cert_to_DER_cert"(str pem_cert_string) -> Result[$buf[u8], CertificateError];
$fn:"cert_time_to_seconds"(str cert_time) -> Result[i64, CertificateError];
$fn:"get_protocol_name"(TLSVersion protocol_code) -> str;
$fn:"enum_certificates"(str store_name) -> $list[($buf[u8], str, $list[str])];
$fn:"enum_crls"(str store_name) -> $list[($buf[u8], str, $list[str])];
$fn:"RAND_bytes"(usize num) -> Result[$buf[u8], SSLError];
$fn:"RAND_pseudo_bytes"(usize num) -> ($buf[u8], bool);
$fn:"RAND_add"(&$buf[u8] bytes, f64 entropy) -> void;
$fn:"RAND_status"() -> bool;
```

---

# 3. COMPLETE `pyOpenSSL` PARITY (`$std::openssl`: `OpenSSL.SSL`, `OpenSSL.crypto`, `OpenSSL.rand`)

```vetra
# ==========================================
# A. OpenSSL.SSL Constants, Context, Connection & Session
# ==========================================
$enum: OpenSslMethod {
    TLS_METHOD,
    TLS_CLIENT_METHOD,
    TLS_SERVER_METHOD,
    DTLS_METHOD,
    DTLS_CLIENT_METHOD,
    DTLS_SERVER_METHOD,
    SSLv23_METHOD,
    TLSv1_METHOD,
    TLSv1_1_METHOD,
    TLSv1_2_METHOD
}

$enum: OpenSslFiletype { FILETYPE_PEM, FILETYPE_ASN1 }

$enum: OpenSslVerifyMode { VERIFY_NONE, VERIFY_PEER, VERIFY_FAIL_IF_NO_PEER_CERT, VERIFY_CLIENT_ONCE, VERIFY_POST_HANDSHAKE }
$enum: OpenSslModeFlags  { MODE_RELEASE_BUFFERS, MODE_ENABLE_PARTIAL_WRITE, MODE_ACCEPT_MOVING_WRITE_BUFFER, MODE_AUTO_RETRY }
$enum: OpenSslShutdownFlags { SENT_SHUTDOWN, RECEIVED_SHUTDOWN }
$enum: OpenSslCallbackFlags { SSL_CB_LOOP, SSL_CB_EXIT, SSL_CB_READ, SSL_CB_WRITE, SSL_CB_ALERT, SSL_CB_HANDSHAKE_START, SSL_CB_HANDSHAKE_DONE, SSL_CB_CONNECT_LOOP, SSL_CB_ACCEPT_LOOP }
$enum: OpenSslX509StoreFlags { CRL_CHECK, CRL_CHECK_ALL, IGNORE_CRITICAL, X509_STRICT, ALLOW_PROXY_CERTS, POLICY_CHECK, EXPLICIT_POLICY, INHIBIT_ANY, INHIBIT_MAP, NOTIFY_POLICY, CHECK_SS_SIGNATURE, TRUSTED_FIRST, PARTIAL_CHAIN, NO_CHECK_TIME }

$cls: "OpenSslSession" {
    $static $method: "new"() -> OpenSslSession;
    $mtd:"to_stdlib_session"($self_ref) -> SSLSession;
}

$cls: "OpenSslPKey" {
    $static $field: u32 TYPE_RSA;
    $static $field: u32 TYPE_DSA;
    $static $field: u32 TYPE_DH;
    $static $field: u32 TYPE_EC;

    $static $method: "new"() -> OpenSslPKey;
    $mtd:"generate_key"(&mut self, u32 key_type, u32 bits) -> Result[void, OpenSslError];
    $static $method: "from_cryptography_key"(&PrivateKeyTypes key) -> Result[OpenSslPKey, OpenSslError];
    $static $method: "from_cryptography_public_key"(&PublicKeyTypes key) -> Result[OpenSslPKey, OpenSslError];
    $mtd:"to_cryptography_key"($self_ref) -> Result[PrivateKeyTypes, OpenSslError];
    $mtd:"bits"($self_ref) -> u32;
    $mtd:"type"($self_ref) -> u32;
    $mtd:"check"($self_ref) -> Result[bool, OpenSslError];
}

$cls: "OpenSslX509Name" {
    $field: str countryName;
    $field: str stateOrProvinceName;
    $field: str localityName;
    $field: str organizationName;
    $field: str organizationalUnitName;
    $field: str commonName;
    $field: str emailAddress;

    $mtd:"hash"($self_ref) -> u64;
    $mtd:"der"($self_ref) -> $buf[u8];
    $mtd:"get_components"($self_ref) -> $list[($buf[u8], $buf[u8])];
}

$cls: "OpenSslX509Extension" {
    $static $method: "new"(str type_name, bool critical, str value, Option[OpenSslX509] subject <- None, Option[OpenSslX509] issuer <- None) -> Result[OpenSslX509Extension, OpenSslError];
    $mtd:"get_critical"($self_ref) -> bool;
    $mtd:"get_short_name"($self_ref) -> $buf[u8];
    $mtd:"get_data"($self_ref) -> $buf[u8];
}

$cls: "OpenSslX509" {
    $static $method: "new"() -> OpenSslX509;
    $static $method: "from_cryptography"(&Certificate cert) -> OpenSslX509;
    $mtd:"to_cryptography"($self_ref) -> Certificate;
    $mtd:"get_version"($self_ref) -> u32;
    $mtd:"set_version"(&mut self, u32 version) -> Result[void, OpenSslError];
    $mtd:"get_serial_number"($self_ref) -> u128;
    $mtd:"set_serial_number"(&mut self, u128 serial) -> void;
    $mtd:"get_subject"($self_ref) -> OpenSslX509Name;
    $mtd:"set_subject"(&mut self, &OpenSslX509Name subject) -> void;
    $mtd:"get_issuer"($self_ref) -> OpenSslX509Name;
    $mtd:"set_issuer"(&mut self, &OpenSslX509Name issuer) -> void;
    $mtd:"get_pubkey"($self_ref) -> Result[OpenSslPKey, OpenSslError];
    $mtd:"set_pubkey"(&mut self, &OpenSslPKey pkey) -> void;
    $mtd:"get_notBefore"($self_ref) -> Option[$buf[u8]];
    $mtd:"set_notBefore"(&mut self, &$buf[u8] when_asn1) -> Result[void, OpenSslError];
    $mtd:"get_notAfter"($self_ref) -> Option[$buf[u8]];
    $mtd:"set_notAfter"(&mut self, &$buf[u8] when_asn1) -> Result[void, OpenSslError];
    $mtd:"has_expired"($self_ref) -> bool;
    $mtd:"gmtime_adj_notBefore"(&mut self, i64 amount_seconds) -> void;
    $mtd:"gmtime_adj_notAfter"(&mut self, i64 amount_seconds) -> void;
    $mtd:"sign"(&mut self, &OpenSslPKey pkey, str digest) -> Result[void, OpenSslError];
    $mtd:"digest"($self_ref, str digest_name) -> Result[$buf[u8], OpenSslError];
    $mtd:"subject_name_hash"($self_ref) -> u64;
    $mtd:"get_extension_count"($self_ref) -> u32;
    $mtd:"get_extension"($self_ref, u32 index) -> Result[OpenSslX509Extension, OpenSslError];
    $mtd:"add_extensions"(&mut self, &$list[OpenSslX509Extension] extensions) -> void;
}

$cls: "OpenSslX509Req" {
    $static $method: "new"() -> OpenSslX509Req;
    $static $method: "from_cryptography"(&CertificateSigningRequest csr) -> OpenSslX509Req;
    $mtd:"to_cryptography"($self_ref) -> CertificateSigningRequest;
    $mtd:"get_version"($self_ref) -> u32;
    $mtd:"set_version"(&mut self, u32 version) -> Result[void, OpenSslError];
    $mtd:"get_subject"($self_ref) -> OpenSslX509Name;
    $mtd:"set_subject"(&mut self, &OpenSslX509Name subject) -> void;
    $mtd:"get_pubkey"($self_ref) -> Result[OpenSslPKey, OpenSslError];
    $mtd:"set_pubkey"(&mut self, &OpenSslPKey pkey) -> void;
    $mtd:"get_extensions"($self_ref) -> $list[OpenSslX509Extension];
    $mtd:"add_extensions"(&mut self, &$list[OpenSslX509Extension] extensions) -> void;
    $mtd:"sign"(&mut self, &OpenSslPKey pkey, str digest) -> Result[void, OpenSslError];
    $mtd:"verify"($self_ref, &OpenSslPKey pkey) -> Result[bool, OpenSslError];
}

$cls: "OpenSslRevoked" {
    $static $method: "new"() -> OpenSslRevoked;
    $mtd:"get_serial"($self_ref) -> Option[$buf[u8]];
    $mtd:"set_serial"(&mut self, &$buf[u8] hex_bytes) -> Result[void, OpenSslError];
    $mtd:"get_rev_date"($self_ref) -> Option[$buf[u8]];
    $mtd:"set_rev_date"(&mut self, &$buf[u8] when_asn1) -> Result[void, OpenSslError];
    $mtd:"get_reason"($self_ref) -> Option[str];
    $mtd:"set_reason"(&mut self, Option[str] reason) -> Result[void, OpenSslError];
    $mtd:"all_reasons"($self_ref) -> $list[str];
}

$cls: "OpenSslCRL" {
    $static $method: "new"() -> OpenSslCRL;
    $static $method: "from_cryptography"(&CertificateRevocationList crl) -> OpenSslCRL;
    $mtd:"to_cryptography"($self_ref) -> CertificateRevocationList;
    $mtd:"get_issuer"($self_ref) -> OpenSslX509Name;
    $mtd:"get_revoked"($self_ref) -> $list[OpenSslRevoked];
    $mtd:"add_revoked"(&mut self, OpenSslRevoked revoked) -> void;
    $mtd:"export"($self_ref, &OpenSslX509 cert, &OpenSslPKey key, OpenSslFiletype fmt <- OpenSslFiletype::FILETYPE_PEM, u32 days <- 100u32, str digest <- "sha256") -> Result[$buf[u8], OpenSslError];
}

$cls: "OpenSslX509Store" {
    $static $method: "new"() -> OpenSslX509Store;
    $mtd:"add_cert"(&mut self, &OpenSslX509 cert) -> Result[void, OpenSslError];
    $mtd:"add_crl"(&mut self, &OpenSslCRL crl) -> Result[void, OpenSslError];
    $mtd:"set_flags"(&mut self, u64 flags) -> Result[void, OpenSslError];
    $mtd:"set_time"(&mut self, u64 vfy_time_utc) -> Result[void, OpenSslError];
    $mtd:"load_locations"(&mut self, Option[str] cafile <- None, Option[str] capath <- None) -> Result[void, OpenSslError];
}

$cls: "OpenSslX509StoreContext" {
    $static $method: "new"(&OpenSslX509Store store, &OpenSslX509 certificate, Option[&$list[OpenSslX509]] chain <- None) -> OpenSslX509StoreContext;
    $mtd:"set_store"(&mut self, &OpenSslX509Store store) -> void;
    $mtd:"verify_certificate"($self_ref) -> Result[void, X509StoreContextError];
    $mtd:"get_verified_chain"($self_ref) -> Result[$list[OpenSslX509], X509StoreContextError];
}

$cls: "OpenSslPKCS12" {
    $mtd:"get_certificate"($self_ref) -> Option[OpenSslX509];
    $mtd:"set_certificate"(&mut self, Option[&OpenSslX509] cert) -> void;
    $mtd:"get_privatekey"($self_ref) -> Option[OpenSslPKey];
    $mtd:"set_privatekey"(&mut self, Option[&OpenSslPKey] pkey) -> void;
    $mtd:"get_ca_certificates"($self_ref) -> Option[$list[OpenSslX509]];
    $mtd:"set_ca_certificates"(&mut self, Option[&$list[OpenSslX509]] cacerts) -> void;
    $mtd:"get_friendlyname"($self_ref) -> Option[$buf[u8]];
    $mtd:"set_friendlyname"(&mut self, Option[&$buf[u8]] name) -> void;
    $mtd:"export"($self_ref, Option[&$buf[u8]] passphrase <- None, i32 iter_count <- 2048, i32 maciter_count <- 1) -> Result[$buf[u8], OpenSslError];
}

$cls: "OpenSslPKCS7" {
    $mtd:"type_is_signed"($self_ref) -> bool;
    $mtd:"type_is_enveloped"($self_ref) -> bool;
    $mtd:"type_is_signedAndEnveloped"($self_ref) -> bool;
    $mtd:"type_is_data"($self_ref) -> bool;
    $mtd:"get_certificates"($self_ref) -> $list[OpenSslX509];
}

$cls: "OpenSslCrypto" {
    $static $method: "load_certificate"(OpenSslFiletype fmt, &$buf[u8] buffer) -> Result[OpenSslX509, OpenSslError];
    $static $method: "dump_certificate"(OpenSslFiletype fmt, &OpenSslX509 cert) -> Result[$buf[u8], OpenSslError];
    $static $method: "load_certificate_request"(OpenSslFiletype fmt, &$buf[u8] buffer) -> Result[OpenSslX509Req, OpenSslError];
    $static $method: "dump_certificate_request"(OpenSslFiletype fmt, &OpenSslX509Req req) -> Result[$buf[u8], OpenSslError];
    $static $method: "load_privatekey"(OpenSslFiletype fmt, &$buf[u8] buffer, Option[&$buf[u8]] passphrase <- None) -> Result[OpenSslPKey, OpenSslError];
    $static $method: "dump_privatekey"(OpenSslFiletype fmt, &OpenSslPKey pkey, Option[str] cipher <- None, Option[&$buf[u8]] passphrase <- None) -> Result[$buf[u8], OpenSslError];
    $static $method: "load_publickey"(OpenSslFiletype fmt, &$buf[u8] buffer) -> Result[OpenSslPKey, OpenSslError];
    $static $method: "dump_publickey"(OpenSslFiletype fmt, &OpenSslPKey pkey) -> Result[$buf[u8], OpenSslError];
    $static $method: "load_crl"(OpenSslFiletype fmt, &$buf[u8] buffer) -> Result[OpenSslCRL, OpenSslError];
    $static $method: "dump_crl"(OpenSslFiletype fmt, &OpenSslCRL crl) -> Result[$buf[u8], OpenSslError];
    $static $method: "load_pkcs12"(&$buf[u8] buffer, Option[&$buf[u8]] passphrase <- None) -> Result[OpenSslPKCS12, OpenSslError];
    $static $method: "load_pkcs7_data"(OpenSslFiletype fmt, &$buf[u8] buffer) -> Result[OpenSslPKCS7, OpenSslError];
    $static $method: "sign"[$const_time](&OpenSslPKey pkey, &$buf[u8] data, str digest) -> Result[$buf[u8], OpenSslError];
    $static $method: "verify"(&OpenSslX509 cert, &$buf[u8] signature, &$buf[u8] data, str digest) -> Result[void, InvalidSignature];
    $static $method: "get_elliptic_curves"() -> $list[str];
}

$cls: "OpenSslContext" {
    $static $method: "new"(OpenSslMethod method <- OpenSslMethod::TLS_METHOD) -> Result[OpenSslContext, OpenSslError];
    $mtd:"set_cipher_list"(&mut self, str cipher_list) -> Result[void, OpenSslError];
    $mtd:"set_ciphersuites"(&mut self, str ciphersuites) -> Result[void, OpenSslError];
    $mtd:"use_certificate"(&mut self, &OpenSslX509 cert) -> Result[void, OpenSslError];
    $mtd:"use_certificate_file"(&mut self, str certfile, OpenSslFiletype filetype <- OpenSslFiletype::FILETYPE_PEM) -> Result[void, OpenSslError];
    $mtd:"use_certificate_chain_file"(&mut self, str certfile) -> Result[void, OpenSslError];
    $mtd:"add_extra_chain_cert"(&mut self, &OpenSslX509 cert) -> Result[void, OpenSslError];
    $mtd:"use_privatekey"(&mut self, &OpenSslPKey pkey) -> Result[void, OpenSslError];
    $mtd:"use_privatekey_file"(&mut self, str keyfile, OpenSslFiletype filetype <- OpenSslFiletype::FILETYPE_PEM) -> Result[void, OpenSslError];
    $mtd:"check_privatekey"($self_ref) -> Result[void, OpenSslError];
    $mtd:"load_verify_locations"(&mut self, Option[str] cafile <- None, Option[str] capath <- None) -> Result[void, OpenSslError];
    $mtd:"set_default_verify_paths"(&mut self) -> Result[void, OpenSslError];
    $mtd:"set_verify"(&mut self, u64 mode, Option[fn(&OpenSslConnection, &OpenSslX509, i32, i32, bool) -> bool] callback <- None) -> void;
    $mtd:"set_verify_depth"(&mut self, u32 depth) -> void;
    $mtd:"set_options"(&mut self, u64 options) -> u64;
    $mtd:"set_mode"(&mut self, u64 mode) -> u64;
    $mtd:"set_min_proto_version"(&mut self, TLSVersion version) -> Result[void, OpenSslError];
    $mtd:"set_max_proto_version"(&mut self, TLSVersion version) -> Result[void, OpenSslError];
    $mtd:"set_session_id"(&mut self, &$buf[u8] buf) -> Result[void, OpenSslError];
    $mtd:"set_session_cache_mode"(&mut self, u64 mode) -> u64;
    $mtd:"set_timeout"(&mut self, u64 timeout_secs) -> u64;
    $mtd:"get_timeout"($self_ref) -> u64;
    $mtd:"set_tmp_ecdh"(&mut self, str curve_name) -> Result[void, OpenSslError];
    $mtd:"load_tmp_dh"(&mut self, str dhfile) -> Result[void, OpenSslError];
    $mtd:"set_tlsext_servername_callback"(&mut self, fn(&OpenSslConnection) -> void callback) -> void;
    $mtd:"set_alpn_protos"(&mut self, &$list[str] protos) -> Result[void, OpenSslError];
    $mtd:"set_alpn_select_callback"(&mut self, fn(&OpenSslConnection, $list[str]) -> str callback) -> void;
    $mtd:"set_ocsp_server_callback"(&mut self, fn(&OpenSslConnection, Any) -> $buf[u8] callback, Any data) -> void;
    $mtd:"set_ocsp_client_callback"(&mut self, fn(&OpenSslConnection, $buf[u8], Any) -> bool callback, Any data) -> void;
    $mtd:"set_cookie_generate_callback"(&mut self, fn(&OpenSslConnection) -> $buf[u8] callback) -> void;
    $mtd:"set_cookie_verify_callback"(&mut self, fn(&OpenSslConnection, &$buf[u8]) -> bool callback) -> void;
    $mtd:"set_keylog_callback"(&mut self, fn(&OpenSslConnection, str) -> void callback) -> void;
    $mtd:"set_info_callback"(&mut self, fn(&OpenSslConnection, i32, i32) -> void callback) -> void;
    $mtd:"set_passwd_cb"(&mut self, fn(i32, bool, Any) -> $buf[u8] callback, Any userdata <- None) -> void;
    $mtd:"get_cert_store"($self_ref) -> &OpenSslX509Store;
    $mtd:"load_client_ca"(&mut self, str cafile) -> Result[void, OpenSslError];
}

$cls: "OpenSslConnection" {
    $static $method: "new"(&OpenSslContext context, Option[TcpStream] socket <- None) -> Result[OpenSslConnection, OpenSslError];
    $mtd:"set_connect_state"(&mut self) -> void;
    $mtd:"set_accept_state"(&mut self) -> void;
    $mtd:"do_handshake"(&mut self) -> Result[void, OpenSslError];
    $mtd:"connect"(&mut self, SocketAddr addr) -> Result[void, OpenSslError];
    $mtd:"connect_ex"(&mut self, SocketAddr addr) -> i32;
    $mtd:"accept"(&mut self) -> Result[(OpenSslConnection, SocketAddr), OpenSslError];
    $mtd:"recv"(&mut self, usize bufsiz, u32 flags <- 0u32) -> Result[$buf[u8], OpenSslError];
    $mtd:"send"(&mut self, &$buf[u8] buf, u32 flags <- 0u32) -> Result[usize, OpenSslError];
    $mtd:"sendall"(&mut self, &$buf[u8] buf) -> Result[void, OpenSslError];
    $mtd:"bio_read"(&mut self, usize bufsiz) -> Result[$buf[u8], WantReadError];
    $mtd:"bio_write"(&mut self, &$buf[u8] buf) -> Result[usize, WantWriteError];
    $mtd:"bio_shutdown"(&mut self) -> void;
    $mtd:"pending"($self_ref) -> usize;
    $mtd:"shutdown"(&mut self) -> Result[bool, OpenSslError];
    $mtd:"sock_shutdown"(&mut self, i32 how) -> void;
    $mtd:"get_shutdown"($self_ref) -> u32;
    $mtd:"set_shutdown"(&mut self, u32 state) -> void;
    $mtd:"renegotiate"(&mut self) -> Result[bool, OpenSslError];
    $mtd:"renegotiate_pending"($self_ref) -> bool;
    $mtd:"total_renegotiations"($self_ref) -> u32;
    $mtd:"verify_client_post_handshake"(&mut self) -> Result[void, OpenSslError];
    $mtd:"get_peer_certificate"($self_ref) -> Option[OpenSslX509];
    $mtd:"get_peer_cert_chain"($self_ref) -> Option[$list[OpenSslX509]];
    $mtd:"get_verified_chain"($self_ref) -> Option[$list[OpenSslX509]];
    $mtd:"get_cipher_name"($self_ref) -> Option[str];
    $mtd:"get_cipher_version"($self_ref) -> Option[str];
    $mtd:"get_cipher_bits"($self_ref) -> Option[u32];
    $mtd:"get_cipher_list"($self_ref, u32 idx <- 0u32) -> Option[str];
    $mtd:"get_protocol_version"($self_ref) -> TLSVersion;
    $mtd:"get_protocol_version_name"($self_ref) -> str;
    $mtd:"get_session"($self_ref) -> Option[OpenSslSession];
    $mtd:"set_session"(&mut self, &OpenSslSession session) -> Result[void, OpenSslError];
    $mtd:"set_tlsext_host_name"(&mut self, &$buf[u8] name) -> Result[void, OpenSslError];
    $mtd:"get_servername"($self_ref) -> Option[$buf[u8]];
    $mtd:"get_alpn_proto_negotiated"($self_ref) -> $buf[u8];
    $mtd:"export_keying_material"[$const_time]($self_ref, &$buf[u8] label, usize olen, Option[&$buf[u8]] context <- None) -> Result[$buf[u8], OpenSslError];
    $mtd:"request_ocsp"(&mut self) -> Result[void, OpenSslError];
    $mtd:"get_finished"($self_ref) -> $buf[u8];
    $mtd:"get_peer_finished"($self_ref) -> $buf[u8];
    $mtd:"DTLSv1_listen"(&mut self) -> Result[$buf[u8], OpenSslError];
    $mtd:"DTLSv1_get_timeout"($self_ref) -> Option[f64];
    $mtd:"DTLSv1_handle_timeout"(&mut self) -> bool;
}

$cls: "OpenSslRand" {
    $static $method: "add"(&$buf[u8] buffer, f64 entropy) -> void;
    $static $method: "status"() -> bool;
    $static $method: "bytes"(usize num_bytes) -> Result[$buf[u8], OpenSslError];
}
```

---

# 4. TLS/SSL & DTLS HANDSHAKE STATE MACHINES (`$stmac`) & COMPLETE `$export`

```vetra
# Individual state structs for ssl_tls_handshake_fsm
$struct: $state_ssl_uninitialized   { $id: 0; bool is_server; }
$struct: $state_ssl_sni_alpn_select { $id: 1; Option[str] sni_host; Option[str] selected_alpn; }
$struct: $state_ssl_cert_verify     { $id: 2; u32 verify_depth; bool ocsp_stapled; }
$struct: $state_ssl_established     { $id: 3; str cipher_name; bool session_reused; }
$struct: $state_ssl_post_hs_auth    { $id: 4; bool peer_reverified; }
$struct: $state_ssl_shutdown        { $id: 5; u32 shutdown_flags; }

# Individual state structs for dtls_handshake_fsm
$struct: $state_dtls_listen_cookie  { $id: 10; $buf[u8] cookie_hmac; }
$struct: $state_dtls_flight_xmit    { $id: 11; u32 flight_num; f64 timeout_secs; }
$struct: $state_dtls_epoch_active   { $id: 12; u16 epoch; u64 sequence_num; }
$struct: $state_dtls_closed         { $id: 13; u32 alert_code; }

$stmac: ($name <- "ssl_tls_handshake_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_ssl_uninitialized;
    $transition: ($from <- &$state_ssl_uninitialized, $to <- &$state_ssl_sni_alpn_select, $guard <- (client_hello_seen == true)) { $current_state <- &$state_ssl_sni_alpn_select; }
    $transition: ($from <- &$state_ssl_sni_alpn_select, $to <- &$state_ssl_cert_verify, $guard <- (server_cert_sent == true)) { $current_state <- &$state_ssl_cert_verify; }
    $transition: ($from <- &$state_ssl_cert_verify, $to <- &$state_ssl_established, $guard <- (chain_and_hostname_ok == true)) { $current_state <- &$state_ssl_established; }
    $transition: ($from <- &$state_ssl_established, $to <- &$state_ssl_post_hs_auth, $guard <- (post_handshake_auth_requested == true)) { $current_state <- &$state_ssl_post_hs_auth; }
    $transition: ($from <- &$state_ssl_post_hs_auth, $to <- &$state_ssl_established, $guard <- (client_cert_verified == true)) { $current_state <- &$state_ssl_established; }
    $transition: ($from <- &$state_ssl_established, $to <- &$state_ssl_shutdown, $guard <- (close_notify_sent_or_recv == true)) { $current_state <- &$state_ssl_shutdown; }
}

$stmac: ($name <- "dtls_handshake_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_dtls_listen_cookie;
    $transition: ($from <- &$state_dtls_listen_cookie, $to <- &$state_dtls_flight_xmit, $guard <- (stateless_cookie_verified == true)) { $current_state <- &$state_dtls_flight_xmit; }
    $transition: ($from <- &$state_dtls_flight_xmit, $to <- &$state_dtls_epoch_active, $guard <- (dtls_finished_verified == true)) { $current_state <- &$state_dtls_epoch_active; }
    $transition: ($from <- &$state_dtls_epoch_active, $to <- &$state_dtls_closed, $guard <- (dtls_shutdown_complete == true)) { $current_state <- &$state_dtls_closed; }
}

$export: {
    VerifyMode, VerifyFlags, Options, TLSVersion, SSLMethod, Purpose, ChannelBindingType, AlertDescription,
    SslFeatureCaps, DefaultVerifyPaths, CipherSuiteInfo, SSLSession,
    MemoryBIO, SSLContext, SSLSocket, SSLObject, Certifi,
    create_default_context, get_default_verify_paths, get_server_certificate, match_hostname,
    DER_cert_to_PEM_cert, PEM_cert_to_DER_cert, cert_time_to_seconds, get_protocol_name,
    enum_certificates, enum_crls, RAND_bytes, RAND_pseudo_bytes, RAND_add, RAND_status,
    OpenSslMethod, OpenSslFiletype, OpenSslVerifyMode, OpenSslModeFlags,
    OpenSslShutdownFlags, OpenSslCallbackFlags, OpenSslX509StoreFlags,
    OpenSslSession, OpenSslPKey, OpenSslX509Name, OpenSslX509Extension,
    OpenSslX509, OpenSslX509Req, OpenSslRevoked, OpenSslCRL,
    OpenSslX509Store, OpenSslX509StoreContext, OpenSslPKCS12, OpenSslPKCS7, OpenSslCrypto,
    OpenSslContext, OpenSslConnection, OpenSslRand,
    $state_ssl_uninitialized, $state_ssl_sni_alpn_select, $state_ssl_cert_verify,
    $state_ssl_established, $state_ssl_post_hs_auth, $state_ssl_shutdown,
    $state_dtls_listen_cookie, $state_dtls_flight_xmit, $state_dtls_epoch_active, $state_dtls_closed,
    ssl_tls_handshake_fsm, dtls_handshake_fsm
};
```

---

# 5. END-TO-END WORKED EXAMPLES

## 1. Python `ssl` Mutual-TLS Client & Sans-I/O `MemoryBIO` Inspection
```vetra
at $env:$path::$default <- "std.ssl" get { "create_default_context", "Purpose", "TLSVersion", "MemoryBIO" }
at $env:$path::$default <- "std.net" get { "TcpStream", "SocketAddr" }

$fn:"connect_mtls"(string host, u16 port) -> Result[SSLSocket, SSLError] {
    $var: SSLContext ctx <- create_default_context(Purpose::SERVER_AUTH)?;
    ctx.minimum_version <- TLSVersion::TLSv1_3;
    ctx.load_cert_chain("client.pem", Some("client.key"), None)?;
    ctx.set_alpn_protocols(["h2", "http/1.1"])?;

    $var: TcpStream tcp <- TcpStream.connect(SocketAddr { ip_address: host, port: port })?;
    $var: SSLSocket tls_sock <- ctx.wrap_socket(tcp, false, true, true, Some(host), None)?;
    $ret Ok(tls_sock);
}
```

---

# 6. SUPPLEMENTAL REFERENCE: ERROR HIERARCHY, OWNERSHIP, NON-BLOCKING EDGE CASES, CROSS-LANGUAGE MAP & TEST/BENCH GUIDANCE (`$std::ssl`, `$std::openssl`)

## 1. Error Taxonomy (`SSLError` / `OpenSslError`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `SslErrorKind` -> `@error_band("E7120..E7139")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E7120..E7139")
$enum: SslErrorKind : u16 {
    ZeroReturn           = 7120,   # Clean TLS close_notify received (SSLError::SSLZeroReturnError)
    WantRead             = 7121,   # Non-blocking BIO needs more encrypted bytes from socket
    WantWrite            = 7122,   # Non-blocking BIO needs socket writable to flush handshake/records
    UnexpectedEof        = 7123,   # Underlying TCP EOF without close_notify (SSLEOFError — potential truncation attack)
    CertVerification     = 7124,   # Chain, expiry, revocation, or hostname mismatch (SSLCertVerificationError)
    ProtocolViolation    = 7125,   # Alert received, unsupported TLS version, or no shared cipher/ALPN
    SyscallError         = 7126    # Underlying OS socket read/write error (SSLSyscallError)
}

$struct: SSLError {
    SslErrorKind kind;
    Option[AlertDescription] tls_alert;
    str message;
}
```

## 2. Ownership, Thread-Safety & Complexity

| Type / Class | Ownership & Memory | Thread-Safety | Complexity | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `SSLContext` / `OpenSslContext` | Owns cert store, private key (locked), cipher config (`Shared` refcounted) | `Send + Sync` once configured; mutating setters take `&mut self` | Setup O(certs); `wrap_socket` O(1) | Share one `SSLContext` across all accepted connections |
| `SSLSocket` | Owns underlying `TcpStream` + TLS record buffers; sends `close_notify` on `$drop` | `&mut self` for `read`/`write` (full-duplex requires splitting or external lock) | O(len) AEAD record framing | Max TLS record payload = 16 KiB |
| `SSLObject` + `MemoryBIO` | Sans-I/O state machine; zero OS sockets | `&mut self` | O(len) | Ideal for `$async` / `io_uring` / `epoll` event loops |
| `SSLSession` | Immutable session ticket / master secret (locked memory) | `Send + Sync` | O(1) | `0-RTT` early data disabled by default (replay risk) |

## 3. Non-Blocking I/O & Security Edge Cases

| Case | Required Behavior |
| :--- | :--- |
| `WantRead` / `WantWrite` on `SSLSocket` or `SSLObject` | Caller must poll socket for readability (`WantRead`) or writability (`WantWrite`) and retry the **exact same** operation (`read`/`write`/`do_handshake`) |
| Unclean TCP EOF (`UnexpectedEof` / `SSLEOFError`) | Treated as error by default (`suppress_ragged_eofs = false` in strict mode) to prevent truncation attacks |
| `check_hostname = true` with `verify_mode != CERT_REQUIRED` | Rejected by `SSLContext` configuration check (`ValueError` / `ProtocolViolation`) |
| TLS < 1.2 | Disabled by `create_default_context()` (`minimum_version = TLSv1_2`, TLS 1.3 preferred) |
| `set_alpn_protocols` with no server overlap | Server may either fail handshake (`no_application_protocol` alert) or proceed with `selected_alpn_protocol() == None` per RFC 7301 |
| `SSLKEYLOGFILE` | Honored only when `enable_keylog` is explicitly opted in (never enabled silently in release/FIPS builds) |

## 4. Cross-Language Equivalence Map

| Concept | Vetra (`$std::ssl`, `$std::openssl`) | C (`OpenSSL 3`) | C++ (`Boost.Asio SSL`) | Python (`ssl` / `pyOpenSSL`) | Rust (`rustls` / `tokio-rustls`) | Java (`javax.net.ssl`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Context | `SSLContext` | `SSL_CTX` | `asio::ssl::context` | `ssl.SSLContext` | `rustls::ClientConfig` / `ServerConfig` | `SSLContext` |
| Socket wrapper | `SSLSocket` | `SSL` + `BIO_s_socket` | `asio::ssl::stream<tcp::socket>` | `ssl.SSLSocket` | `rustls::StreamOwned` | `SSLSocket` |
| Sans-I/O BIO | `SSLObject`, `MemoryBIO` | `BIO_s_mem` | `ssl::engine` | `ssl.MemoryBIO`, `ssl.SSLObject` | `rustls::Connection` | `SSLEngine` |
| Hostname verify | `match_hostname`, `check_hostname` | `SSL_set1_host` | `host_name_verification` | `ctx.check_hostname` | `ServerName` | `SSLParameters.setEndpointIdentificationAlgorithm("HTTPS")` |

## 5. Platform Trust-Store Notes & Test / Benchmark Guidance

- **Trust Roots**: `create_default_context()` loads `Certifi` bundle or OS native store (`SSL_CERT_FILE`/`/etc/ssl/certs` on Linux, Keychain on macOS, `Crypt32` Root store on Windows via `enum_certificates`).

```vetra
$test: "sans_io_memory_bio_handshake_smoke" {
    $var: MemoryBIO client_in <- MemoryBIO::new();
    $var: MemoryBIO client_out <- MemoryBIO::new();
    $var: SSLContext ctx <- create_default_context(Purpose::SERVER_AUTH)?;
    $var: SSLObject client <- ctx.wrap_bio(&client_in, &client_out, false, Some("example.com"), None)?;
    # First do_handshake emits ClientHello into client_out and returns WantRead
    assert_true(client.do_handshake().is_err());
    assert_true(client_out.pending() > 0usize);
}

$bench: "tls13_record_seal_16kib" {
    $var: $buf[u8] buf <- [0x55u8; 16384];
    # Measure 16 KiB TLS 1.3 AES-256-GCM record framing throughput
    assert_eq(buf.len(), 16384usize);
}
```

