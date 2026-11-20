# STANDARD SSL/TLS, pyOpenSSL & TRUST STORE LIBRARY ($std::ssl, $std::net::tls, $std::openssl, $std::certifi)

- **NOTE**: This specification defines **`$std::ssl`** (Python `ssl` standard-library parity), **`$std::openssl`** (complete `pyOpenSSL`: `OpenSSL.SSL`, `OpenSSL.crypto`, `OpenSSL.rand` parity), **`$std::net::tls`** (socket & BIO TLS transport bindings), and **`$std::certifi`** (CA root bundle & OS trust store discovery), registered natively inside Vetra's **`$default`** standard library (spec `#109`).
- **NOTE**: Cryptographic primitives, constant-time operations (`$const_time`), key serialization (`PEM`/`DER`/`PKCS#12`), X.509 builders, OCSP, and RFC 5280 `PolicyBuilder`/`ServerVerifier` live in [`$std::crypto`](std-crypto-library.md) and [`std-crypto-secure-transport-library.md`](std-crypto-secure-transport-library.md) without duplication, with zero-copy TLS record rings and `$tier1_secure_sram` session-ticket caching backed by [`network-engine.md`](../../engines/network-engine.md).
- **NOTE (execution model)**: Vetra is Hyper-Async. All socket-touching operations (handshake, record read/write, shutdown, OCSP/CRL fetch, trust-store load) are `ASYNC` (`$handle[T]`, completed via `$intr`/`$intr_cycle`); sans-I/O state machines, record AEAD, key schedule and getters are `COMPUTE`; the only `SYNC-GATE` is constant-time zeroization of traffic secrets/ticket keys. Section 4.0 lists the class of every API group. Traffic secrets, ticket keys and private keys live in `$tier1_secure_sram` (alias) or `mlock`-ed `$tier2_dram` and never on `$tier3_cxl`/`$tier4_zram`/`$tier5_storage`.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$const_time`, `$secure_zero`, `$tls`, read-only operations). Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

## Table of contents

1. Namespace architecture · 2. Python `ssl` parity · 3. `pyOpenSSL` parity · 4. Async-native TLS transport (`TlsConnector`/`TlsAcceptor`/configs/resumption/0-RTT/ECH/QUIC/DTLS) · 5. Protocol code-point tables · 6. Handshake state machines & `$export` · 7. Worked examples · 8. Errors, ownership, edge cases, cross-language map, tests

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
    $mtd:"pending"() -> usize;
    $mtd:"eof"() -> bool;
    $mtd:"read"(Option[usize] size <- None) -> $buf[u8];
    $mtd:"write"(&$buf[u8] data) -> usize;
    $mtd:"write_eof"() -> void;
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
    $mtd:"load_cert_chain"(str certfile, Option[str] keyfile <- None, Option[&$buf[u8]] password <- None) -> Result[void, SSLError];
    $mtd:"load_verify_locations"(Option[str] cafile <- None, Option[str] capath <- None, Option[&$buf[u8]] cadata <- None) -> Result[void, SSLError];
    $mtd:"load_default_certs"(Purpose purpose <- Purpose::SERVER_AUTH) -> Result[void, SSLError];
    $mtd:"set_default_verify_paths"() -> Result[void, SSLError];
    $mtd:"set_ciphers"(str cipherlist) -> Result[void, SSLError];
    $mtd:"get_ciphers"() -> $list[CipherSuiteInfo];
    $mtd:"set_alpn_protocols"(&$list[str] alpn_protocols) -> Result[void, SSLError];
    $mtd:"set_npn_protocols"(&$list[str] npn_protocols) -> Result[void, SSLError];
    $mtd:"set_ecdh_curve"(str curve_name) -> Result[void, SSLError];
    $mtd:"load_dh_params"(str path) -> Result[void, SSLError];
    $mtd:"set_servername_callback"(Option[fn(&SSLSocket, Option[str], &SSLContext) -> Option[AlertDescription]] callback) -> void;
    $mtd:"set_psk_client_callback"(fn(Option[str]) -> (Option[str], $buf[u8]) callback) -> void;
    $mtd:"set_psk_server_callback"(fn(str) -> $buf[u8] callback, Option[str] identity_hint <- None) -> void;
    $mtd:"wrap_socket"(TcpStream sock, bool server_side <- false, bool do_handshake_on_connect <- true, bool suppress_ragged_eofs <- true, Option[str] server_hostname <- None, Option[SSLSession] session <- None) -> Result[SSLSocket, SSLError];
    $mtd:"wrap_bio"(MemoryBIO incoming, MemoryBIO outgoing, bool server_side <- false, Option[str] server_hostname <- None, Option[SSLSession] session <- None) -> Result[SSLObject, SSLError];
    $mtd:"get_ca_certs"(bool binary_form <- false) -> $list[Certificate];
    $mtd:"cert_store_stats"() -> $dict[str, u64];
    $mtd:"session_stats"() -> $dict[str, u64];
}

$cls: "SSLSocket" {
    $field: bool server_side;
    $field: Option[str] server_hostname;
    $field: Option[SSLSession] session;
    $field: bool session_reused;

    $mtd:"context"() -> &SSLContext;
    $mtd:"do_handshake"(bool block <- false) -> Result[void, SSLError];
    $mtd:"getpeercert"(bool binary_form <- false) -> Option[Certificate];
    $mtd:"get_verified_chain"() -> $list[$buf[u8]];
    $mtd:"get_unverified_chain"() -> $list[$buf[u8]];
    $mtd:"cipher"() -> Option[(str, str, u32)];
    $mtd:"shared_ciphers"() -> Option[$list[(str, str, u32)]];
    $mtd:"compression"() -> Option[str];
    $mtd:"get_channel_binding"(str cb_type <- "tls-unique") -> Result[Option[$buf[u8]], SSLError];
    $mtd:"selected_alpn_protocol"() -> Option[str];
    $mtd:"selected_npn_protocol"() -> Option[str];
    $mtd:"version"() -> Option[str];
    $mtd:"pending"() -> usize;
    $mtd:"verify_client_post_handshake"() -> Result[void, SSLError];
    $mtd:"unwrap"() -> Result[TcpStream, SSLError];
    $mtd:"read"(usize len <- 1024usize, Option[&mut $buf[u8]] buffer <- None) -> Result[$buf[u8], SSLError];
    $mtd:"write"(&$buf[u8] data) -> Result[usize, SSLError];
    $mtd:"recv"(usize buflen <- 4096usize, u32 flags <- 0u32) -> Result[$buf[u8], SSLError];
    $mtd:"recv_into"(&mut $buf[u8] buffer, Option[usize] nbytes <- None, u32 flags <- 0u32) -> Result[usize, SSLError];
    $mtd:"send"(&$buf[u8] data, u32 flags <- 0u32) -> Result[usize, SSLError];
    $mtd:"sendall"(&$buf[u8] data, u32 flags <- 0u32) -> Result[void, SSLError];
    $mtd:"sendfile"(str file_path, u64 offset <- 0u64, Option[u64] count <- None) -> Result[u64, SSLError];
    $mtd:"close"() -> void;
}

$cls: "SSLObject" {
    $field: bool server_side;
    $field: Option[str] server_hostname;
    $field: Option[SSLSession] session;
    $field: bool session_reused;

    $mtd:"context"() -> &SSLContext;
    $mtd:"do_handshake"() -> Result[void, SSLError];
    $mtd:"getpeercert"(bool binary_form <- false) -> Option[Certificate];
    $mtd:"get_verified_chain"() -> $list[$buf[u8]];
    $mtd:"get_unverified_chain"() -> $list[$buf[u8]];
    $mtd:"cipher"() -> Option[(str, str, u32)];
    $mtd:"shared_ciphers"() -> Option[$list[(str, str, u32)]];
    $mtd:"compression"() -> Option[str];
    $mtd:"get_channel_binding"(str cb_type <- "tls-unique") -> Result[Option[$buf[u8]], SSLError];
    $mtd:"selected_alpn_protocol"() -> Option[str];
    $mtd:"selected_npn_protocol"() -> Option[str];
    $mtd:"version"() -> Option[str];
    $mtd:"pending"() -> usize;
    $mtd:"verify_client_post_handshake"() -> Result[void, SSLError];
    $mtd:"unwrap"() -> Result[MemoryBIO, SSLError];
    $mtd:"read"(usize len <- 1024usize, Option[&mut $buf[u8]] buffer <- None) -> Result[$buf[u8], SSLError];
    $mtd:"write"(&$buf[u8] data) -> Result[usize, SSLError];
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
    $mtd:"to_stdlib_session"() -> SSLSession;
}

$cls: "OpenSslPKey" {
    $static $field: u32 TYPE_RSA;
    $static $field: u32 TYPE_DSA;
    $static $field: u32 TYPE_DH;
    $static $field: u32 TYPE_EC;

    $static $method: "new"() -> OpenSslPKey;
    $mtd:"generate_key"(u32 key_type, u32 bits) -> Result[void, OpenSslError];
    $static $method: "from_cryptography_key"(&PrivateKeyTypes key) -> Result[OpenSslPKey, OpenSslError];
    $static $method: "from_cryptography_public_key"(&PublicKeyTypes key) -> Result[OpenSslPKey, OpenSslError];
    $mtd:"to_cryptography_key"() -> Result[PrivateKeyTypes, OpenSslError];
    $mtd:"bits"() -> u32;
    $mtd:"type"() -> u32;
    $mtd:"check"() -> Result[bool, OpenSslError];
}

$cls: "OpenSslX509Name" {
    $field: str countryName;
    $field: str stateOrProvinceName;
    $field: str localityName;
    $field: str organizationName;
    $field: str organizationalUnitName;
    $field: str commonName;
    $field: str emailAddress;

    $mtd:"hash"() -> u64;
    $mtd:"der"() -> $buf[u8];
    $mtd:"get_components"() -> $list[($buf[u8], $buf[u8])];
}

$cls: "OpenSslX509Extension" {
    $static $method: "new"(str type_name, bool critical, str value, Option[OpenSslX509] subject <- None, Option[OpenSslX509] issuer <- None) -> Result[OpenSslX509Extension, OpenSslError];
    $mtd:"get_critical"() -> bool;
    $mtd:"get_short_name"() -> $buf[u8];
    $mtd:"get_data"() -> $buf[u8];
}

$cls: "OpenSslX509" {
    $static $method: "new"() -> OpenSslX509;
    $static $method: "from_cryptography"(&Certificate cert) -> OpenSslX509;
    $mtd:"to_cryptography"() -> Certificate;
    $mtd:"get_version"() -> u32;
    $mtd:"set_version"(u32 version) -> Result[void, OpenSslError];
    $mtd:"get_serial_number"() -> u128;
    $mtd:"set_serial_number"(u128 serial) -> void;
    $mtd:"get_subject"() -> OpenSslX509Name;
    $mtd:"set_subject"(&OpenSslX509Name subject) -> void;
    $mtd:"get_issuer"() -> OpenSslX509Name;
    $mtd:"set_issuer"(&OpenSslX509Name issuer) -> void;
    $mtd:"get_pubkey"() -> Result[OpenSslPKey, OpenSslError];
    $mtd:"set_pubkey"(&OpenSslPKey pkey) -> void;
    $mtd:"get_notBefore"() -> Option[$buf[u8]];
    $mtd:"set_notBefore"(&$buf[u8] when_asn1) -> Result[void, OpenSslError];
    $mtd:"get_notAfter"() -> Option[$buf[u8]];
    $mtd:"set_notAfter"(&$buf[u8] when_asn1) -> Result[void, OpenSslError];
    $mtd:"has_expired"() -> bool;
    $mtd:"gmtime_adj_notBefore"(i64 amount_seconds) -> void;
    $mtd:"gmtime_adj_notAfter"(i64 amount_seconds) -> void;
    $mtd:"sign"(&OpenSslPKey pkey, str digest) -> Result[void, OpenSslError];
    $mtd:"digest"(str digest_name) -> Result[$buf[u8], OpenSslError];
    $mtd:"subject_name_hash"() -> u64;
    $mtd:"get_extension_count"() -> u32;
    $mtd:"get_extension"(u32 index) -> Result[OpenSslX509Extension, OpenSslError];
    $mtd:"add_extensions"(&$list[OpenSslX509Extension] extensions) -> void;
}

$cls: "OpenSslX509Req" {
    $static $method: "new"() -> OpenSslX509Req;
    $static $method: "from_cryptography"(&CertificateSigningRequest csr) -> OpenSslX509Req;
    $mtd:"to_cryptography"() -> CertificateSigningRequest;
    $mtd:"get_version"() -> u32;
    $mtd:"set_version"(u32 version) -> Result[void, OpenSslError];
    $mtd:"get_subject"() -> OpenSslX509Name;
    $mtd:"set_subject"(&OpenSslX509Name subject) -> void;
    $mtd:"get_pubkey"() -> Result[OpenSslPKey, OpenSslError];
    $mtd:"set_pubkey"(&OpenSslPKey pkey) -> void;
    $mtd:"get_extensions"() -> $list[OpenSslX509Extension];
    $mtd:"add_extensions"(&$list[OpenSslX509Extension] extensions) -> void;
    $mtd:"sign"(&OpenSslPKey pkey, str digest) -> Result[void, OpenSslError];
    $mtd:"verify"(&OpenSslPKey pkey) -> Result[bool, OpenSslError];
}

$cls: "OpenSslRevoked" {
    $static $method: "new"() -> OpenSslRevoked;
    $mtd:"get_serial"() -> Option[$buf[u8]];
    $mtd:"set_serial"(&$buf[u8] hex_bytes) -> Result[void, OpenSslError];
    $mtd:"get_rev_date"() -> Option[$buf[u8]];
    $mtd:"set_rev_date"(&$buf[u8] when_asn1) -> Result[void, OpenSslError];
    $mtd:"get_reason"() -> Option[str];
    $mtd:"set_reason"(Option[str] reason) -> Result[void, OpenSslError];
    $mtd:"all_reasons"() -> $list[str];
}

$cls: "OpenSslCRL" {
    $static $method: "new"() -> OpenSslCRL;
    $static $method: "from_cryptography"(&CertificateRevocationList crl) -> OpenSslCRL;
    $mtd:"to_cryptography"() -> CertificateRevocationList;
    $mtd:"get_issuer"() -> OpenSslX509Name;
    $mtd:"get_revoked"() -> $list[OpenSslRevoked];
    $mtd:"add_revoked"(OpenSslRevoked revoked) -> void;
    $mtd:"export"(&OpenSslX509 cert, &OpenSslPKey key, OpenSslFiletype fmt <- OpenSslFiletype::FILETYPE_PEM, u32 days <- 100u32, str digest <- "sha256") -> Result[$buf[u8], OpenSslError];
}

$cls: "OpenSslX509Store" {
    $static $method: "new"() -> OpenSslX509Store;
    $mtd:"add_cert"(&OpenSslX509 cert) -> Result[void, OpenSslError];
    $mtd:"add_crl"(&OpenSslCRL crl) -> Result[void, OpenSslError];
    $mtd:"set_flags"(u64 flags) -> Result[void, OpenSslError];
    $mtd:"set_time"(u64 vfy_time_utc) -> Result[void, OpenSslError];
    $mtd:"load_locations"(Option[str] cafile <- None, Option[str] capath <- None) -> Result[void, OpenSslError];
}

$cls: "OpenSslX509StoreContext" {
    $static $method: "new"(&OpenSslX509Store store, &OpenSslX509 certificate, Option[&$list[OpenSslX509]] chain <- None) -> OpenSslX509StoreContext;
    $mtd:"set_store"(&OpenSslX509Store store) -> void;
    $mtd:"verify_certificate"() -> Result[void, X509StoreContextError];
    $mtd:"get_verified_chain"() -> Result[$list[OpenSslX509], X509StoreContextError];
}

$cls: "OpenSslPKCS12" {
    $mtd:"get_certificate"() -> Option[OpenSslX509];
    $mtd:"set_certificate"(Option[&OpenSslX509] cert) -> void;
    $mtd:"get_privatekey"() -> Option[OpenSslPKey];
    $mtd:"set_privatekey"(Option[&OpenSslPKey] pkey) -> void;
    $mtd:"get_ca_certificates"() -> Option[$list[OpenSslX509]];
    $mtd:"set_ca_certificates"(Option[&$list[OpenSslX509]] cacerts) -> void;
    $mtd:"get_friendlyname"() -> Option[$buf[u8]];
    $mtd:"set_friendlyname"(Option[&$buf[u8]] name) -> void;
    $mtd:"export"(Option[&$buf[u8]] passphrase <- None, i32 iter_count <- 2048, i32 maciter_count <- 1) -> Result[$buf[u8], OpenSslError];
}

$cls: "OpenSslPKCS7" {
    $mtd:"type_is_signed"() -> bool;
    $mtd:"type_is_enveloped"() -> bool;
    $mtd:"type_is_signedAndEnveloped"() -> bool;
    $mtd:"type_is_data"() -> bool;
    $mtd:"get_certificates"() -> $list[OpenSslX509];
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
    $mtd:"set_cipher_list"(str cipher_list) -> Result[void, OpenSslError];
    $mtd:"set_ciphersuites"(str ciphersuites) -> Result[void, OpenSslError];
    $mtd:"use_certificate"(&OpenSslX509 cert) -> Result[void, OpenSslError];
    $mtd:"use_certificate_file"(str certfile, OpenSslFiletype filetype <- OpenSslFiletype::FILETYPE_PEM) -> Result[void, OpenSslError];
    $mtd:"use_certificate_chain_file"(str certfile) -> Result[void, OpenSslError];
    $mtd:"add_extra_chain_cert"(&OpenSslX509 cert) -> Result[void, OpenSslError];
    $mtd:"use_privatekey"(&OpenSslPKey pkey) -> Result[void, OpenSslError];
    $mtd:"use_privatekey_file"(str keyfile, OpenSslFiletype filetype <- OpenSslFiletype::FILETYPE_PEM) -> Result[void, OpenSslError];
    $mtd:"check_privatekey"() -> Result[void, OpenSslError];
    $mtd:"load_verify_locations"(Option[str] cafile <- None, Option[str] capath <- None) -> Result[void, OpenSslError];
    $mtd:"set_default_verify_paths"() -> Result[void, OpenSslError];
    $mtd:"set_verify"(u64 mode, Option[fn(&OpenSslConnection, &OpenSslX509, i32, i32, bool) -> bool] callback <- None) -> void;
    $mtd:"set_verify_depth"(u32 depth) -> void;
    $mtd:"set_options"(u64 options) -> u64;
    $mtd:"set_mode"(u64 mode) -> u64;
    $mtd:"set_min_proto_version"(TLSVersion version) -> Result[void, OpenSslError];
    $mtd:"set_max_proto_version"(TLSVersion version) -> Result[void, OpenSslError];
    $mtd:"set_session_id"(&$buf[u8] buf) -> Result[void, OpenSslError];
    $mtd:"set_session_cache_mode"(u64 mode) -> u64;
    $mtd:"set_timeout"(u64 timeout_secs) -> u64;
    $mtd:"get_timeout"() -> u64;
    $mtd:"set_tmp_ecdh"(str curve_name) -> Result[void, OpenSslError];
    $mtd:"load_tmp_dh"(str dhfile) -> Result[void, OpenSslError];
    $mtd:"set_tlsext_servername_callback"(fn(&OpenSslConnection) -> void callback) -> void;
    $mtd:"set_alpn_protos"(&$list[str] protos) -> Result[void, OpenSslError];
    $mtd:"set_alpn_select_callback"(fn(&OpenSslConnection, $list[str]) -> str callback) -> void;
    $mtd:"set_ocsp_server_callback"(fn(&OpenSslConnection, Any) -> $buf[u8] callback, Any data) -> void;
    $mtd:"set_ocsp_client_callback"(fn(&OpenSslConnection, $buf[u8], Any) -> bool callback, Any data) -> void;
    $mtd:"set_cookie_generate_callback"(fn(&OpenSslConnection) -> $buf[u8] callback) -> void;
    $mtd:"set_cookie_verify_callback"(fn(&OpenSslConnection, &$buf[u8]) -> bool callback) -> void;
    $mtd:"set_keylog_callback"(fn(&OpenSslConnection, str) -> void callback) -> void;
    $mtd:"set_info_callback"(fn(&OpenSslConnection, i32, i32) -> void callback) -> void;
    $mtd:"set_passwd_cb"(fn(i32, bool, Any) -> $buf[u8] callback, Any userdata <- None) -> void;
    $mtd:"get_cert_store"() -> &OpenSslX509Store;
    $mtd:"load_client_ca"(str cafile) -> Result[void, OpenSslError];
}

$cls: "OpenSslConnection" {
    $static $method: "new"(&OpenSslContext context, Option[TcpStream] socket <- None) -> Result[OpenSslConnection, OpenSslError];
    $mtd:"set_connect_state"() -> void;
    $mtd:"set_accept_state"() -> void;
    $mtd:"do_handshake"() -> Result[void, OpenSslError];
    $mtd:"connect"(SocketAddr addr) -> Result[void, OpenSslError];
    $mtd:"connect_ex"(SocketAddr addr) -> i32;
    $mtd:"accept"() -> Result[(OpenSslConnection, SocketAddr), OpenSslError];
    $mtd:"recv"(usize bufsiz, u32 flags <- 0u32) -> Result[$buf[u8], OpenSslError];
    $mtd:"send"(&$buf[u8] buf, u32 flags <- 0u32) -> Result[usize, OpenSslError];
    $mtd:"sendall"(&$buf[u8] buf) -> Result[void, OpenSslError];
    $mtd:"bio_read"(usize bufsiz) -> Result[$buf[u8], WantReadError];
    $mtd:"bio_write"(&$buf[u8] buf) -> Result[usize, WantWriteError];
    $mtd:"bio_shutdown"() -> void;
    $mtd:"pending"() -> usize;
    $mtd:"shutdown"() -> Result[bool, OpenSslError];
    $mtd:"sock_shutdown"(i32 how) -> void;
    $mtd:"get_shutdown"() -> u32;
    $mtd:"set_shutdown"(u32 state) -> void;
    $mtd:"renegotiate"() -> Result[bool, OpenSslError];
    $mtd:"renegotiate_pending"() -> bool;
    $mtd:"total_renegotiations"() -> u32;
    $mtd:"verify_client_post_handshake"() -> Result[void, OpenSslError];
    $mtd:"get_peer_certificate"() -> Option[OpenSslX509];
    $mtd:"get_peer_cert_chain"() -> Option[$list[OpenSslX509]];
    $mtd:"get_verified_chain"() -> Option[$list[OpenSslX509]];
    $mtd:"get_cipher_name"() -> Option[str];
    $mtd:"get_cipher_version"() -> Option[str];
    $mtd:"get_cipher_bits"() -> Option[u32];
    $mtd:"get_cipher_list"(u32 idx <- 0u32) -> Option[str];
    $mtd:"get_protocol_version"() -> TLSVersion;
    $mtd:"get_protocol_version_name"() -> str;
    $mtd:"get_session"() -> Option[OpenSslSession];
    $mtd:"set_session"(&OpenSslSession session) -> Result[void, OpenSslError];
    $mtd:"set_tlsext_host_name"(&$buf[u8] name) -> Result[void, OpenSslError];
    $mtd:"get_servername"() -> Option[$buf[u8]];
    $mtd:"get_alpn_proto_negotiated"() -> $buf[u8];
    $mtd:"export_keying_material"[$const_time](&$buf[u8] label, usize olen, Option[&$buf[u8]] context <- None) -> Result[$buf[u8], OpenSslError];
    $mtd:"request_ocsp"() -> Result[void, OpenSslError];
    $mtd:"get_finished"() -> $buf[u8];
    $mtd:"get_peer_finished"() -> $buf[u8];
    $mtd:"DTLSv1_listen"() -> Result[$buf[u8], OpenSslError];
    $mtd:"DTLSv1_get_timeout"() -> Option[f64];
    $mtd:"DTLSv1_handle_timeout"() -> bool;
}

$cls: "OpenSslRand" {
    $static $method: "add"(&$buf[u8] buffer, f64 entropy) -> void;
    $static $method: "status"() -> bool;
    $static $method: "bytes"(usize num_bytes) -> Result[$buf[u8], OpenSslError];
}
```

---

# 4. ASYNC-NATIVE TLS TRANSPORT (`$std::net::tls`): CONNECTOR, ACCEPTOR, CONFIG BUILDERS, RESUMPTION, 0-RTT, ECH & QUIC HOOKS

## 4.0 Execution classes of the blocking-looking `$std::ssl` / `$std::openssl` APIs

Vetra is Hyper-Async. Sections 2 and 3 keep the Python names for parity, but their execution classes are normative:

| API group | Execution class | Rule |
| :--- | :--- | :--- |
| `SSLContext` configuration (`load_cert_chain`, `load_verify_locations`, `set_ciphers`, `set_alpn_protocols`, ...) | `ASYNC` for `load_*` that read files/dirs (returns `$handle[Result[...]]`); `COMPUTE` for pure setters | file reads use the `$std::fs` async path; parsing is `COMPUTE` |
| `SSLSocket`/`OpenSslConnection`: `do_handshake`, `connect`, `accept`, `read`, `write`, `recv`, `recv_into`, `send`, `sendall`, `sendfile`, `shutdown`, `unwrap`, `renegotiate`, `verify_client_post_handshake` | `ASYNC` | the Python-style method is a shim that is only legal in an `$async` context (it `$await`s the async core `TlsStream`); calling it from a non-async context is rejected at compile time. They never block an OS thread |
| `SSLObject`/`MemoryBIO`/`OpenSslConnection::bio_read/bio_write` (sans-I/O) | `COMPUTE` | pure state machine over byte buffers; `WantRead`/`WantWrite` are *values* not waits |
| `getpeercert`, `cipher`, `version`, `selected_alpn_protocol`, `session`, getters | `COMPUTE` | read cached handshake results |
| `get_server_certificate`, OCSP/CRL fetches, trust-store enumeration (`enum_certificates`) | `ASYNC` | network or OS call |
| `RAND_bytes`, `OpenSslRand::bytes` | `COMPUTE` after seeding (delegates to `OsCsprng`, see [`std-crypto-primitives-library.md`](std-crypto-primitives-library.md) 4.2) | `RAND_pseudo_bytes` is a deprecated alias of `RAND_bytes` and is cryptographically strong; `RAND_add` mixes into the conditioner |
| Record protection (AEAD seal/open of one record) | `COMPUTE` | constant-time; key schedule in locked memory |
| Handshake key-schedule transcript updates, ticket key rotation | `COMPUTE` | |
| Key/ticket zeroization on `$drop` | `SYNC-GATE` (constant-time zeroization) | the only gate in this library |

## 4.1 `TlsClientConfig` / `TlsServerConfig` (immutable, `Shared`, rustls-style)

```vetra
$enum: TlsProfile : u8 { MODERN = 0, INTERMEDIATE = 1, OLD = 2, FIPS_140_3 = 3, CUSTOM = 4 }   # Mozilla server-side-TLS guideline names

$struct: TlsClientConfig {
    TlsProfile profile;
    $list[TLSVersion] versions;                    # default [TLSv1_3, TLSv1_2]
    $list[NamedGroup] key_share_groups;            # default [X25519MLKEM768, X25519, SECP256R1, SECP384R1]
    $list[CipherSuite] cipher_suites;
    $list[SignatureScheme] signature_schemes;
    $list[string] alpn_protocols;
    Option[Shared[TrustStore]] trust_store;        # None = platform + Certifi
    Option[Shared[ClientCertResolver]] client_auth;
    Shared[SessionStore] session_store;            # default: in-memory LRU (256 entries), $tier2_dram
    EarlyDataPolicy early_data;                    # default DISABLED
    Option[EchConfigList] ech;
    bool enable_sni;                               # default true
    bool enable_ocsp_stapling_check;               # default true (soft-fail)
    RevocationPolicy revocation;
    Option[Shared[TlsKeyLog]] key_log;             # None unless explicitly set; ignored under fips_only/release
    bool enable_ktls;
    $list[CertCompressionAlg] cert_compression;    # default [ZSTD, BROTLI, ZLIB]
    bool require_extended_master_secret;           # TLS 1.2 only; default true
    bool allow_renegotiation;                      # default false
    u32 max_fragment_size;                         # default 16384; RFC 8449 record_size_limit offered if smaller

    $static $fn:"builder"(TlsProfile p <- TlsProfile::INTERMEDIATE) -> TlsClientConfigBuilder;             # COMPUTE
}
$class: "TlsClientConfigBuilder" {
    $fn:"with_versions"($list[TLSVersion] v) -> Self;
    $fn:"with_groups"($list[NamedGroup] g) -> Self;
    $fn:"with_alpn"($list[string] a) -> Self;
    $fn:"with_trust_store"(Shared[TrustStore] t) -> Self;
    $fn:"with_client_auth_pem"(&$buf[u8] chain_pem, &Zeroizing[$buf[u8]] key_pem) -> Result[Self, TlsError];
    $fn:"with_early_data"(EarlyDataPolicy p) -> Self;
    $fn:"with_ech"(EchConfigList l) -> Self;
    $fn:"with_pinned_spki_sha256"($list[$buf[u8, 32]] pins) -> Self;                                   # HPKP-style pinning in-process (not the deprecated HTTP header)
    $fn:"build"() -> Result[Shared[TlsClientConfig], TlsError];                                          # validates combinations (ERR_TLS_CONFIG_INVALID)
}

$struct: TlsServerConfig {
    TlsProfile profile;
    $list[TLSVersion] versions;
    $list[NamedGroup] key_share_groups;
    $list[CipherSuite] cipher_suites;
    $list[SignatureScheme] signature_schemes;
    $list[string] alpn_protocols;
    Shared[CertResolver] cert_resolver;            # SNI -> chain+key (static, SNI map, ACME-backed)
    Option[Shared[ClientCertVerifier]] client_auth;   # mTLS
    Shared[TicketKeyRing] ticket_keys;             # rotated session ticket keys
    u32 max_tickets;                               # tickets issued per full handshake (default 2, TLS 1.3)
    EarlyDataPolicy early_data;
    Option[EchServerKeys] ech;
    bool prefer_server_cipher_order;               # default true
    bool send_ocsp_staple;
    bool enable_ktls;
    u32 max_handshake_concurrency;                 # backpressure: handshakes beyond this limit queue in $tc
    $static $fn:"builder"(TlsProfile p <- TlsProfile::INTERMEDIATE) -> TlsServerConfigBuilder;
}

$enum: EarlyDataPolicy : u8 { DISABLED = 0, IDEMPOTENT_ONLY = 1, ALLOW_WITH_ANTI_REPLAY = 2 }
$enum: RevocationPolicy : u8 { OFF = 0, OCSP_STAPLE_SOFT_FAIL = 1, OCSP_STAPLE_HARD_FAIL = 2, CRL_AND_OCSP = 3 }
$enum: CertCompressionAlg : u16 { ZLIB = 1, BROTLI = 2, ZSTD = 3 }     # RFC 8879 values
```

All builders and getters are `COMPUTE`. Defaults of `TlsProfile`: MODERN = TLS 1.3 only, groups `{X25519MLKEM768, X25519, secp256r1, secp384r1}`; INTERMEDIATE = TLS 1.2+1.3 with ECDHE + AEAD suites only; OLD = TLS 1.0+ with legacy suites (requires `$cap_crypto_legacy` and a `$warn`); FIPS_140_3 = approved groups/ciphers only, no X25519 until the module lists it, no ChaCha20.

## 4.2 `TlsConnector`, `TlsAcceptor`, `TlsStream`

```vetra
$class: "TlsConnector" {
    $static $fn:"new"(Shared[TlsClientConfig] cfg) -> TlsConnector;                                           # COMPUTE
    $fn:"connect"(&str server_name, TcpStream tcp) -> $handle[Result[TlsStream, TlsError]];           # ASYNC: full handshake over an established TCP stream
    $fn:"connect_addr"(&str server_name, SocketAddr addr) -> $handle[Result[TlsStream, TlsError]];    # ASYNC: TCP connect (Happy Eyeballs) + handshake
    $fn:"connect_early"(&str server_name, TcpStream tcp, &$buf[u8] early_data) -> $handle[Result[TlsStream, TlsError]];   # ASYNC: 0-RTT when a resumable ticket allows it, else 1-RTT fallback with early_data resent after handshake
    $fn:"connect_stream"[S: AsyncReadWrite](&str server_name, S io) -> $handle[Result[TlsStream[S], TlsError]];   # ASYNC: TLS over any byte stream (tunnels, in-memory pipes)
}
$class: "TlsAcceptor" {
    $static $fn:"new"(Shared[TlsServerConfig] cfg) -> TlsAcceptor;
    $fn:"accept"(TcpStream tcp) -> $handle[Result[TlsStream, TlsError]];                              # ASYNC
    $fn:"accept_lazy"(TcpStream tcp) -> $handle[Result[LazyConfigAcceptor, TlsError]];                # ASYNC: reads ClientHello only, lets the caller pick a config by SNI/ALPN (rustls LazyConfigAcceptor)
}
$class: "LazyConfigAcceptor" {
    $fn:"client_hello"() -> &ClientHelloInfo;                                                           # COMPUTE: sni, alpn, supported_groups, signature_schemes, cipher_suites
    $fn:"finish"(Shared[TlsServerConfig] cfg) -> $handle[Result[TlsStream, TlsError]];                 # ASYNC
}
$struct: ClientHelloInfo { Option[string] server_name; $list[string] alpn; $list[u16] cipher_suites; $list[u16] supported_groups; $list[u16] signature_schemes; bool has_ech_outer; }

$class: "TlsStream[S]" {                                           # implements AsyncRead + AsyncWrite
    $fn:"read"(&mut $buf[u8] buf) -> $handle[Result[usize, TlsError]];                            # ASYNC; Ok(0) = clean close_notify (not truncation)
    $fn:"write"(&$buf[u8] buf) -> $handle[Result[usize, TlsError]];                               # ASYNC; plaintext fragmented into <= 16384 B records
    $fn:"write_all"(&$buf[u8] buf) -> $handle[Result[$void, TlsError]];
    $fn:"flush"() -> $handle[Result[$void, TlsError]];
    $fn:"shutdown"() -> $handle[Result[$void, TlsError]];                                           # ASYNC: send close_notify, optionally wait for peer's (TLS 1.3: need not wait)
    $fn:"split"() -> (TlsReadHalf[S], TlsWriteHalf[S]);                                                  # full-duplex split; key-update coordination internal
    $fn:"info"() -> &TlsConnectionInfo;                                                                 # COMPUTE
    $fn:"export_keying_material"(&$buf[u8] label, Option[&$buf[u8]] context, usize len) -> Result[Zeroizing[$buf[u8]], TlsError];   # COMPUTE (RFC 5705 / RFC 8446 7.5)
    $fn:"channel_binding"(ChannelBindingType t) -> Result[$buf[u8], TlsError];                        # COMPUTE: tls-server-end-point (RFC 5929), tls-exporter (RFC 9266); tls-unique only for TLS <= 1.2 with EMS
    $fn:"send_key_update"(bool request_peer_update) -> $handle[Result[$void, TlsError]];          # ASYNC (TLS 1.3 KeyUpdate)
    $fn:"send_early_data_accepted"() -> bool;
    $fn:"into_inner"() -> S;                                                                             # only after shutdown; secrets wiped
}

$struct: TlsConnectionInfo {
    TLSVersion version;
    CipherSuite cipher_suite;
    NamedGroup key_exchange_group;
    SignatureScheme peer_signature_scheme;
    Option[string] alpn;
    Option[string] server_name;
    bool session_resumed;
    bool early_data_accepted;
    bool ech_accepted;
    bool ocsp_stapled;
    $list[$buf[u8]] peer_certificates_der;
    Option[$buf[u8]] sct_list;
    bool extended_master_secret;
    u64 handshake_duration_ns;
    u64 bytes_sent;
    u64 bytes_received;
}
```

Backpressure/`$tc`: each `TlsStream` registers its record ring with the traffic controller; `write` completes only when the record has been accepted by the TCP send path (never buffers unboundedly). A handshake in flight holds at most one `$tier2_dram` flight buffer (~16 KiB + certificate chain size); `TlsServerConfig::max_handshake_concurrency` queues excess ClientHellos to defend against handshake floods.

## 4.3 Certificate resolution, client authentication, trust

```vetra
$trait: CertResolver { $fn:"resolve"(&ClientHelloInfo hello) -> Option[Shared[CertifiedKey]]; }          # COMPUTE (fast path) ; ACME-backed resolvers fetch on a background $routine
$struct: CertifiedKey { $list[$buf[u8]] chain_der; Shared[$dyn TlsSigningKey] key; Option[$buf[u8]] ocsp_staple; Option[$buf[u8]] sct_list; }
$trait: TlsSigningKey { $fn:"scheme"() -> SignatureScheme;  $fn:"sign"(&$buf[u8] message) -> $handle[Result[$buf[u8], TlsError]]; }   # ASYNC so HSM/TPM/KMS-held keys (Pkcs11, Tpm2Context in std-crypto-library.md section 6) can sign CertificateVerify
$class: "SniCertResolver" { $static $fn:"new"() -> SniCertResolver; $fn:"add"(&str dns_name, Shared[CertifiedKey] ck) -> Result[$void, TlsError]; $fn:"set_default"(Shared[CertifiedKey] ck) -> void; }   # exact + wildcard "*.example.com"

$trait: ClientCertVerifier { $fn:"offer_client_auth"() -> bool;  $fn:"client_auth_mandatory"() -> bool;
                             $fn:"root_hint_subjects"() -> $list[$buf[u8]];
                             $fn:"verify_client_cert"(&$list[$buf[u8]] chain_der, u64 now_unix) -> $handle[Result[ClientIdentity, TlsError]]; }   # ASYNC (OCSP/CRL fetch)
$class: "WebPkiClientVerifier" { $static $fn:"builder"(Shared[TrustStore] roots) -> WebPkiClientVerifierBuilder; }     # PolicyBuilder-based (see std-crypto-secure-transport-library.md)

$class: "TrustStore" {
    $static $fn:"platform"() -> $handle[Result[TrustStore, TlsError]];     # ASYNC: loads OS roots (Linux /etc/ssl/certs, macOS Security.framework, Windows Root store)
    $static $fn:"certifi"() -> TrustStore;                                  # COMPUTE: embedded Mozilla bundle
    $static $fn:"from_pem"(&$buf[u8] pem) -> Result[TrustStore, TlsError];
    $fn:"add_der"(&$buf[u8] der) -> Result[$void, TlsError];
    $fn:"len"() -> usize;
    $fn:"subjects"() -> $list[$buf[u8]];
}
```

Hostname verification follows RFC 9525 (supersedes RFC 6125): SAN `dNSName` entries only (CN fallback removed unless `hostname_checks_common_name` is set), a wildcard is permitted only as the complete left-most label with at least two labels to its right, IDNs compared in A-label form, IP SAN compared byte-wise. Chain building/validation defers to `x509.verification` (RFC 5280/5019).

## 4.4 Session resumption, ticket keys, 0-RTT anti-replay

```vetra
$trait: SessionStore { $fn:"put"(&SessionKey k, TlsSessionValue v) -> void;  $fn:"take"(&SessionKey k) -> Option[TlsSessionValue]; }   # take(): TLS 1.3 tickets are single-use by default (privacy)
$class: "InMemorySessionStore" { $static $fn:"new"(usize capacity) -> InMemorySessionStore; }                          # LRU, per-server_name buckets
$class: "TicketKeyRing" {
    $static $fn:"new"(u64 rotation_period_secs <- 43200u64, u32 retained <- 3u32) -> TicketKeyRing;                    # default 12 h rotation, keep 3 keys; keys 32 B AEAD (AES-256-GCM / ChaCha20-Poly1305), stored in $tier1_secure_sram
    $fn:"rotate_now"() -> void;
    $fn:"share_from"(&SecretKey[32] cluster_seed) -> void;                                                      # multi-node: all nodes derive the same ring from a shared seed + epoch (HKDF)
}
$trait: AntiReplay { $fn:"check_and_record"(&$buf[u8] binder_or_ticket_id, u64 age_ms) -> bool; }                # true = fresh
$class: "StrikeRegister" { $static $fn:"new"(u64 window_secs <- 10u64, usize capacity <- 1_000_000usize) -> StrikeRegister; }   # single-use ticket id Bloom+set within the allowed ticket-age window (RFC 8446 8.2)
```

0-RTT rules (normative): `EarlyDataPolicy::DISABLED` is the default; `IDEMPOTENT_ONLY` marks early data as replayable to the application (`TlsStream::early_data_accepted()` plus a `$replayable` taint on the received bytes); `ALLOW_WITH_ANTI_REPLAY` additionally requires an `AntiReplay` implementation; `max_early_data_size` is carried in the ticket (default 16384 B). Early data is never accepted on PSK-less or ECH-rejected handshakes.

## 4.5 Encrypted ClientHello, certificate compression, kTLS, key logging

```vetra
$struct: EchConfig { u8 config_id; $buf[u8] public_name; $buf[u8] hpke_public_key; u16 kem_id; $list[(u16, u16)] cipher_suites; u8 maximum_name_length; }    # HPKE: DHKEM(X25519, HKDF-SHA256) kem_id 0x0020, HKDF-SHA256 0x0001, AES-128-GCM 0x0001, ChaCha20Poly1305 0x0003
$struct: EchConfigList { $list[EchConfig] configs; $fn:"from_dns_https_rr"(&$buf[u8] svcb_ech_param) -> Result[EchConfigList, TlsError]; }   # ech= SvcParam of an HTTPS/SVCB RR
$struct: EchServerKeys { $list[(EchConfig, Zeroizing[$buf[u8]])] keys; }
$class: "TlsKeyLog" { $static $fn:"to_file"(&str path) -> $handle[Result[TlsKeyLog, TlsError]]; $static $fn:"from_env"() -> Option[TlsKeyLog]; }   # SSLKEYLOGFILE (NSS key log format: CLIENT_RANDOM / CLIENT_HANDSHAKE_TRAFFIC_SECRET ...)
```
`TlsKeyLog` is hard-disabled when `fips_only` is active or the build profile is `$release` without `--allow-keylog`. Certificate compression (RFC 8879) is negotiated via extension 27 and can shrink a typical 3-certificate chain from ~4.5 KB to ~2.4 KB; decompression output is capped at `2^24 − 1` bytes and at 8× the compressed size (decompression-bomb guard). kTLS (`enable_ktls`): after the handshake the record keys are installed in the kernel (`setsockopt(SOL_TLS, TLS_TX/TLS_RX)`) so `sendfile`/`splice` encrypt in-kernel; only AES-GCM-128/256, ChaCha20-Poly1305 and AES-CCM-128 are offloadable, and `KeyUpdate`/`close_notify` still go through user space.

## 4.6 QUIC TLS interface and DTLS

```vetra
# TLS 1.3 handshake engine without a record layer: QUIC (RFC 9001) supplies its own packet protection
$class: "QuicTlsSession" {
    $static $fn:"new_client"(Shared[TlsClientConfig] cfg, &str server_name, &$buf[u8] transport_params) -> Result[QuicTlsSession, TlsError];
    $static $fn:"new_server"(Shared[TlsServerConfig] cfg, &$buf[u8] transport_params) -> Result[QuicTlsSession, TlsError];
    $fn:"read_handshake"(EncryptionLevel level, &$buf[u8] data) -> Result[$void, TlsError];             # COMPUTE: feed CRYPTO frame bytes
    $fn:"write_handshake"(&mut $list[u8] out) -> Option[KeyChange];                                     # COMPUTE: next CRYPTO bytes + optional new level secrets
    $fn:"peer_transport_params"() -> Option[&$buf[u8]];
    $fn:"next_1rtt_keys"() -> Option[QuicKeys];                                                           # key update derivation (RFC 9001 6)
    $fn:"is_handshaking"() -> bool;
}
$enum: EncryptionLevel : u8 { INITIAL = 0, EARLY_DATA = 1, HANDSHAKE = 2, APPLICATION = 3 }
```
DTLS 1.2 (RFC 6347) and 1.3 (RFC 9147) are provided by `OpenSslConnection::DTLSv1_*` (section 3) and by `DtlsConnector`/`DtlsAcceptor` (same shape as the TLS ones, over `UdpSocket`; `ASYNC`): stateless HelloVerifyRequest/cookie (HMAC over client address + timestamp), path-MTU aware record sizing (`set_mtu`), flight retransmission with exponential backoff starting at 1 s and cap 60 s, replay window of 64 records, connection ID extension (RFC 9146) for NAT rebinding, epoch handling per `$state_dtls_epoch_active`.

---

# 5. TLS PROTOCOL REFERENCE TABLES (code points used by the API above)

## 5.0 Code-point types

```vetra
$enum: NamedGroup : u16 { SECP256R1 = 0x0017, SECP384R1 = 0x0018, SECP521R1 = 0x0019, X25519 = 0x001D, X448 = 0x001E,
                          FFDHE2048 = 0x0100, FFDHE3072 = 0x0101, FFDHE4096 = 0x0102, FFDHE6144 = 0x0103, FFDHE8192 = 0x0104,
                          SECP256R1_MLKEM768 = 0x11EB, X25519MLKEM768 = 0x11EC, SECP384R1_MLKEM1024 = 0x11ED }
$enum: SignatureScheme : u16 { RSA_PKCS1_SHA256 = 0x0401, RSA_PKCS1_SHA384 = 0x0501, RSA_PKCS1_SHA512 = 0x0601,
                               ECDSA_SECP256R1_SHA256 = 0x0403, ECDSA_SECP384R1_SHA384 = 0x0503, ECDSA_SECP521R1_SHA512 = 0x0603,
                               RSA_PSS_RSAE_SHA256 = 0x0804, RSA_PSS_RSAE_SHA384 = 0x0805, RSA_PSS_RSAE_SHA512 = 0x0806,
                               ED25519 = 0x0807, ED448 = 0x0808, RSA_PSS_PSS_SHA256 = 0x0809, RSA_PSS_PSS_SHA384 = 0x080A, RSA_PSS_PSS_SHA512 = 0x080B }
$enum: CipherSuite : u16 { TLS_AES_128_GCM_SHA256 = 0x1301, TLS_AES_256_GCM_SHA384 = 0x1302, TLS_CHACHA20_POLY1305_SHA256 = 0x1303,
                           TLS_AES_128_CCM_SHA256 = 0x1304, TLS_AES_128_CCM_8_SHA256 = 0x1305,
                           TLS_ECDHE_ECDSA_AES128_GCM_SHA256 = 0xC02B, TLS_ECDHE_RSA_AES128_GCM_SHA256 = 0xC02F,
                           TLS_ECDHE_ECDSA_AES256_GCM_SHA384 = 0xC02C, TLS_ECDHE_RSA_AES256_GCM_SHA384 = 0xC030,
                           TLS_ECDHE_ECDSA_CHACHA20_POLY1305 = 0xCCA9, TLS_ECDHE_RSA_CHACHA20_POLY1305 = 0xCCA8 }
```

These are wire-value enums (discriminants are IANA TLS registry numbers, not error codes). `.code()` returns the discriminant.

## 5.1 Cipher suites

| Name | Code | Version | Notes |
| :--- | :--- | :--- | :--- |
| `TLS_AES_128_GCM_SHA256` | `0x1301` | 1.3 | mandatory-to-implement |
| `TLS_AES_256_GCM_SHA384` | `0x1302` | 1.3 | |
| `TLS_CHACHA20_POLY1305_SHA256` | `0x1303` | 1.3 | preferred without AES-NI/ARM CE |
| `TLS_AES_128_CCM_SHA256` | `0x1304` | 1.3 | IoT |
| `TLS_AES_128_CCM_8_SHA256` | `0x1305` | 1.3 | 8-byte tag; disabled by default |
| `TLS_ECDHE_ECDSA_WITH_AES_128_GCM_SHA256` | `0xC02B` | 1.2 | |
| `TLS_ECDHE_RSA_WITH_AES_128_GCM_SHA256` | `0xC02F` | 1.2 | |
| `TLS_ECDHE_ECDSA_WITH_AES_256_GCM_SHA384` | `0xC02C` | 1.2 | |
| `TLS_ECDHE_RSA_WITH_AES_256_GCM_SHA384` | `0xC030` | 1.2 | |
| `TLS_ECDHE_ECDSA_WITH_CHACHA20_POLY1305_SHA256` | `0xCCA9` | 1.2 | |
| `TLS_ECDHE_RSA_WITH_CHACHA20_POLY1305_SHA256` | `0xCCA8` | 1.2 | |
| `TLS_EMPTY_RENEGOTIATION_INFO_SCSV` | `0x00FF` | 1.2 | secure renegotiation signalling |
| `TLS_FALLBACK_SCSV` | `0x5600` | any | downgrade protection (RFC 7507) |
| CBC suites, RSA key-exchange suites, 3DES, RC4, export, NULL, anonymous | various | <= 1.2 | LEGACY provider only |

## 5.2 Named groups and signature schemes

| Group | Code | | Signature scheme | Code |
| :--- | :--- | :--- | :--- | :--- |
| `secp256r1` | `0x0017` | | `ecdsa_secp256r1_sha256` | `0x0403` |
| `secp384r1` | `0x0018` | | `ecdsa_secp384r1_sha384` | `0x0503` |
| `secp521r1` | `0x0019` | | `ecdsa_secp521r1_sha512` | `0x0603` |
| `x25519` | `0x001D` | | `rsa_pss_rsae_sha256` | `0x0804` |
| `x448` | `0x001E` | | `rsa_pss_rsae_sha384` | `0x0805` |
| `ffdhe2048` .. `ffdhe8192` | `0x0100`..`0x0104` | | `rsa_pss_pss_sha256` | `0x0809` |
| `X25519MLKEM768` | `0x11EC` | | `ed25519` | `0x0807` |
| `SecP256r1MLKEM768` | `0x11EB` | | `ed448` | `0x0808` |
| `SecP384r1MLKEM1024` | `0x11ED` | | `rsa_pkcs1_sha256` (certificates only in 1.3) | `0x0401` |

Hybrid groups concatenate the classical and ML-KEM key shares (`X25519MLKEM768`: ML-KEM-768 encapsulation key 1184 B ‖ X25519 32 B in ClientHello; the server returns ciphertext 1088 B ‖ X25519 32 B); the shared secret is `ML-KEM ss ‖ X25519 ss`. ClientHello size therefore grows by about 1.2 KB, which may split across TCP segments/QUIC packets; `TlsClientConfig.key_share_groups` lists the groups for which a key share is sent eagerly (default: hybrid + X25519, all others via HelloRetryRequest).

## 5.3 Alerts (numeric)

`close_notify 0, unexpected_message 10, bad_record_mac 20, record_overflow 22, handshake_failure 40, bad_certificate 42, unsupported_certificate 43, certificate_revoked 44, certificate_expired 45, certificate_unknown 46, illegal_parameter 47, unknown_ca 48, access_denied 49, decode_error 50, decrypt_error 51, protocol_version 70, insufficient_security 71, internal_error 80, inappropriate_fallback 86, user_canceled 90, missing_extension 109, unsupported_extension 110, unrecognized_name 112, bad_certificate_status_response 113, unknown_psk_identity 115, certificate_required 116, no_application_protocol 120`. `AlertDescription` (section 2) maps by name; `SSLError.tls_alert` carries the received/sent one. `bad_record_mac` and `decrypt_error` are sent with identical timing (Lucky-13 / Bleichenbacher oracle defence): padding/MAC failures return the same alert after a constant-time full check.

## 5.4 Extensions handled

`server_name 0, status_request 5, supported_groups 10, ec_point_formats 11, signature_algorithms 13, application_layer_protocol_negotiation 16, signed_certificate_timestamp 18, padding 21, extended_master_secret 23, compress_certificate 27, record_size_limit 28, session_ticket 35, pre_shared_key 41, early_data 42, supported_versions 43, cookie 44, psk_key_exchange_modes 45, certificate_authorities 47, post_handshake_auth 49, signature_algorithms_cert 50, key_share 51, encrypted_client_hello 0xFE0D, renegotiation_info 0xFF01`. Unknown extensions in ClientHello are ignored; unknown extensions in ServerHello/EncryptedExtensions abort with `unsupported_extension`.

## 5.5 Java / Go / Rust API mapping

| Concept | Vetra | Java `javax.net.ssl` | Go `crypto/tls` | Rust `rustls` |
| :--- | :--- | :--- | :--- | :--- |
| Sans-I/O engine | `SSLObject` / `SslEngine` | `SSLEngine` (`NEED_WRAP`/`NEED_UNWRAP`/`NEED_TASK`) | none | `ClientConnection`/`ServerConnection` |
| Config | `TlsClientConfig` | `SSLContext` + `SSLParameters` | `tls.Config` | `ClientConfig` |
| Trust | `TrustStore` | `X509TrustManager` | `RootCAs` | `RootCertStore` |
| Key/cert chooser | `CertResolver` | `X509KeyManager` | `GetCertificate` | `ResolvesServerCert` |
| Hostname verify | RFC 9525 verifier | `HostnameVerifier` / endpoint id algorithm `HTTPS` | `ServerName` | `ServerName` |
| Session cache | `SessionStore` | `SSLSessionContext` | `ClientSessionCache` | `ClientSessionStore` |
| Key log | `TlsKeyLog` | `-Djavax.net.debug` (no keylog) | `KeyLogWriter` | `KeyLog` |
| Lazy SNI config | `LazyConfigAcceptor` | `SNIMatcher`/`SSLEngine` | `GetConfigForClient` | `Acceptor` |
| Delegated tasks | `$handle` completions of `TlsSigningKey::sign` | `Runnable getDelegatedTask()` | n/a | `Signer` |

---

# 6. TLS/SSL & DTLS HANDSHAKE STATE MACHINES (`$stmac`) & COMPLETE `$export`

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
    ssl_tls_handshake_fsm, dtls_handshake_fsm,
    TlsProfile, TlsClientConfig, TlsClientConfigBuilder, TlsServerConfig, TlsServerConfigBuilder, EarlyDataPolicy, RevocationPolicy, CertCompressionAlg,
    TlsConnector, TlsAcceptor, LazyConfigAcceptor, ClientHelloInfo, TlsStream, TlsConnectionInfo,
    CertResolver, CertifiedKey, TlsSigningKey, SniCertResolver, ClientCertVerifier, WebPkiClientVerifier, TrustStore,
    SessionStore, InMemorySessionStore, TicketKeyRing, AntiReplay, StrikeRegister,
    EchConfig, EchConfigList, EchServerKeys, TlsKeyLog, QuicTlsSession, EncryptionLevel, SslErrorKind, SSLError, TlsError
};
```

---

# 7. END-TO-END WORKED EXAMPLES

## 7.1 Python `ssl` Mutual-TLS Client & Sans-I/O `MemoryBIO` Inspection
```vetra
at $env:$path::$default <- "std.ssl" get { "create_default_context", "Purpose", "TLSVersion", "MemoryBIO" }
at $env:$path::$default <- "std.net" get { "TcpStream", "SocketAddr" }

$async $fn:"connect_mtls"(string host, u16 port) -> Result[SSLSocket, SSLError] {
    $var: SSLContext ctx <- create_default_context(Purpose::SERVER_AUTH)?;
    ctx.minimum_version <- TLSVersion::TLSv1_3;
    $await ctx.load_cert_chain("client.pem", Some("client.key"), None)?;
    ctx.set_alpn_protocols(["h2", "http/1.1"])?;

    $var: TcpStream tcp <- $await TcpStream.connect(SocketAddr { ip_address: host, port: port })?;
    $var: SSLSocket tls_sock <- $await ctx.wrap_socket(tcp, false, true, true, Some(host), None)?;
    $ret Ok(tls_sock);
}
```

## 7.2 Async-native HTTPS client with hybrid PQ key exchange, resumption and ALPN
```vetra
at $env:$path::$default <- "std.net.tls" get { "TlsClientConfig", "TlsConnector", "TlsProfile", "NamedGroup", "TrustStore" }

$async $fn:"fetch_head"(string host) -> Result[u16, TlsError] {
    $var: Shared[TlsClientConfig] cfg <- TlsClientConfig::builder(TlsProfile::MODERN)
        .with_groups([NamedGroup::X25519MLKEM768, NamedGroup::X25519])
        .with_alpn(["h2", "http/1.1"])
        .with_trust_store(Shared::new($await TrustStore::platform()?))
        .build()?;
    $var: TlsConnector conn <- TlsConnector::new(cfg);
    $var: TlsStream tls <- $await conn.connect_addr(&host, SocketAddr::resolve_443(&host)?)?;
    $assert(tls.info().version == TLSVersion::TLSv1_3);
    $assert(tls.info().key_exchange_group == NamedGroup::X25519MLKEM768 || tls.info().key_exchange_group == NamedGroup::X25519);
    $await tls.write_all(b"HEAD / HTTP/1.1\r\nHost: ")?;
    $await tls.write_all(host.as_bytes())?;
    $await tls.write_all(b"\r\nConnection: close\r\n\r\n")?;
    $var: $buf[u8, 12] status_line <- [0u8; 12];
    $await tls.read(&mut status_line)?;
    $await tls.shutdown()?;
    $ret Ok(parse_status(&status_line));
}
```

## 7.3 Server with SNI certificate map, mTLS, ticket rotation and HSM-held key
```vetra
at $env:$path::$default <- "std.net.tls" get { "TlsServerConfig", "TlsAcceptor", "SniCertResolver", "WebPkiClientVerifier", "TicketKeyRing", "TrustStore" }
at $env:$path::$default <- "std.crypto.enclave" get { "HsmPkcs11Session" }

$async $fn:"serve"(TcpListener listener, Shared[CertifiedKey] ck_api, Shared[CertifiedKey] ck_default, Shared[TrustStore] client_ca) -> Result[$void, TlsError] {
    $var: SniCertResolver resolver <- SniCertResolver::new();
    resolver.add("api.example.com", ck_api)?;       # key behind TlsSigningKey -> signs via PKCS#11 (ASYNC)
    resolver.set_default(ck_default);
    $var: Shared[TlsServerConfig] cfg <- TlsServerConfig::builder(TlsProfile::INTERMEDIATE)
        .with_cert_resolver(Shared::new(resolver))
        .with_client_auth(WebPkiClientVerifier::builder(client_ca).allow_unauthenticated(false).build()?)
        .with_ticket_keys(Shared::new(TicketKeyRing::new(43200u64, 3u32)))
        .with_alpn(["h2", "http/1.1"])
        .build()?;
    $var: TlsAcceptor acc <- TlsAcceptor::new(cfg);
    $loop {
        $var: TcpStream tcp <- $await listener.accept()?;
        $spawn handle_conn(acc.clone(), tcp);
    }
}
```

## 7.4 Sans-I/O driving loop (`SSLObject`)
```vetra
$async $fn:"pump"(&mut SSLObject tls, &mut TcpStream sock, &MemoryBIO incoming, &MemoryBIO outgoing) -> Result[$void, SSLError] {
    $loop {
        $var: Result[$void, SSLError] r <- tls.do_handshake();
        if (r.is_ok()) { $break; }
        $var: SSLError e <- r.unwrap_err();
        if (e.kind == SslErrorKind::ERR_SSL_WANT_READ) {
            $var: $buf[u8] out <- outgoing.read(None);
            if (out.len() > 0usize) { $await sock.write_all(&out)?; }
            $var: $buf[u8] net <- $await sock.read_some(16384usize)?;
            if (net.is_empty()) { incoming.write_eof(); } else { incoming.write(&net); }
        } else if (e.kind == SslErrorKind::ERR_SSL_WANT_WRITE) {
            $await sock.write_all(&outgoing.read(None))?;
        } else {
            $ret Err(e);
        }
    }
    $ret Ok(());
}
```

---

# 8. REFERENCE: ERROR HIERARCHY, OWNERSHIP, NON-BLOCKING EDGE CASES, CROSS-LANGUAGE MAP & TEST/BENCH GUIDANCE (`$std::ssl`, `$std::openssl`, `$std::net::tls`)

## 8.1 Error Taxonomy (`SSLError` / `OpenSslError` / `TlsError`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `SslErrorKind` -> `@error_band("E7120..E7139")`, `TlsError` -> `@error_band("E7140..E7169")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E7120..E7139")
$enum: SslErrorKind : u16 {
    ERR_SSL_ZERO_RETURN           = 7120,   # Clean TLS close_notify received (SSLError::SSLZeroReturnError)
    ERR_SSL_WANT_READ             = 7121,   # Non-blocking BIO needs more encrypted bytes from socket
    ERR_SSL_WANT_WRITE            = 7122,   # Non-blocking BIO needs socket writable to flush handshake/records
    ERR_SSL_UNEXPECTED_EOF        = 7123,   # Underlying TCP EOF without close_notify (SSLEOFError — potential truncation attack)
    ERR_SSL_CERT_VERIFICATION     = 7124,   # Chain, expiry, revocation, or hostname mismatch (SSLCertVerificationError)
    ERR_SSL_PROTOCOL_VIOLATION    = 7125,   # Alert received, unsupported TLS version, or no shared cipher/ALPN
    ERR_SSL_SYSCALL_ERROR         = 7126,   # Underlying OS socket read/write error (SSLSyscallError)
    ERR_SSL_WANT_X509_LOOKUP      = 7127,   # pyOpenSSL WantX509LookupError: cert callback deferred
    ERR_SSL_INVALID_CONTEXT       = 7128,   # check_hostname with CERT_NONE, min_version > max_version, security level violation
    ERR_SSL_KEY_MISMATCH          = 7129,   # check_privatekey failed: private key does not match certificate
    ERR_SSL_BAD_PASSWORD          = 7130,   # encrypted private key, wrong or missing passphrase
    ERR_SSL_NO_SHARED_CIPHER      = 7131,
    ERR_SSL_NO_PROTOCOLS_AVAILABLE = 7132,  # all versions disabled by options/min/max
    ERR_SSL_SNI_CALLBACK_REJECTED = 7133,   # servername callback returned an alert
    ERR_SSL_PSK_CALLBACK_FAILED   = 7134,
    ERR_SSL_SESSION_NOT_RESUMABLE = 7135,   # set_session with an expired / foreign / wrong-version session
    ERR_SSL_CHANNEL_BINDING_UNAVAILABLE = 7136, # tls-unique requested on TLS 1.3 / without EMS
    ERR_SSL_HOSTNAME_MISMATCH     = 7137,   # CertificateError from match_hostname (also in E7101..E7115 legacy set)
    ERR_SSL_RENEGOTIATION_REFUSED = 7138,   # renegotiation attempt with allow_renegotiation=false
    ERR_SSL_POST_HANDSHAKE_AUTH_FAILED = 7139
}

@error_band("E7140..E7169")
$enum: TlsError : u16 {
    ERR_TLS_CONFIG_INVALID        = 7140,   # builder: contradictory versions/suites/groups, empty cipher set
    ERR_TLS_NO_COMMON_GROUP       = 7141,   # no mutual key-exchange group (HelloRetryRequest impossible)
    ERR_TLS_NO_COMMON_SIGNATURE   = 7142,   # no mutual signature scheme for the offered certificate
    ERR_TLS_BAD_CERTIFICATE_CHAIN = 7143,   # empty, unparsable or mis-ordered chain
    ERR_TLS_BAD_PRIVATE_KEY       = 7144,
    ERR_TLS_UNKNOWN_CA            = 7145,
    ERR_TLS_CERT_EXPIRED          = 7146,
    ERR_TLS_CERT_NOT_YET_VALID    = 7147,
    ERR_TLS_CERT_REVOKED          = 7148,
    ERR_TLS_OCSP_REQUIRED_MISSING = 7149,   # RevocationPolicy hard-fail and no staple
    ERR_TLS_SPKI_PIN_MISMATCH     = 7150,
    ERR_TLS_ALERT_RECEIVED        = 7151,   # payload: AlertDescription
    ERR_TLS_ALERT_SENT            = 7152,
    ERR_TLS_DECRYPT_FAILED        = 7153,   # record AEAD/MAC failure (always reported as bad_record_mac)
    ERR_TLS_RECORD_OVERFLOW       = 7154,   # record > 2^14 (+ expansion limits)
    ERR_TLS_HANDSHAKE_TIMEOUT     = 7155,
    ERR_TLS_DOWNGRADE_DETECTED    = 7156,   # ServerHello.random downgrade sentinel (DOWNGRD\x01 / \x00) or FALLBACK_SCSV rejected
    ERR_TLS_ECH_REJECTED          = 7157,   # server rejected ECH; payload retry_configs
    ERR_TLS_ECH_CONFIG_INVALID    = 7158,
    ERR_TLS_EARLY_DATA_REJECTED   = 7159,   # 0-RTT data must be resent after handshake
    ERR_TLS_TICKET_INVALID        = 7160,   # ticket decrypt/age/replay failure (silently falls back to full handshake on the server)
    ERR_TLS_KEY_UPDATE_LIMIT      = 7161,   # peer exceeded KeyUpdate rate
    ERR_TLS_CERT_COMPRESSION_BOMB = 7162,
    ERR_TLS_HANDSHAKE_FLOOD       = 7163,   # max_handshake_concurrency queue full
    ERR_TLS_SIGNING_KEY_FAILED    = 7164,   # TlsSigningKey::sign failed (HSM/TPM CryptoEnclaveError attached)
    ERR_TLS_KEYLOG_FORBIDDEN      = 7165,   # keylog requested under fips_only/release
    ERR_TLS_KTLS_UNAVAILABLE      = 7166,
    ERR_TLS_UNSUPPORTED_VERSION   = 7167,
    ERR_TLS_PEER_MISBEHAVED       = 7168,   # generic protocol violation (illegal_parameter / unexpected_message)
    ERR_TLS_CLOSED_WITHOUT_NOTIFY = 7169    # TlsStream::read after peer closed without close_notify
}

$struct: SSLError {
    SslErrorKind kind;
    Option[AlertDescription] tls_alert;
    str message;
}
```

`TlsError` converts to `SSLError` (and back) losslessly for the Python-parity surface: `ERR_TLS_CERT_*` -> `ERR_SSL_CERT_VERIFICATION`, `ERR_TLS_ALERT_*`/`ERR_TLS_PEER_MISBEHAVED` -> `ERR_SSL_PROTOCOL_VIOLATION`, `ERR_TLS_CLOSED_WITHOUT_NOTIFY` -> `ERR_SSL_UNEXPECTED_EOF`.

## 8.2 Ownership, Thread-Safety & Complexity

| Type / Class | Ownership & Memory | Thread-Safety | Complexity | Exec class | Notes |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `SSLContext` / `OpenSslContext` / `TlsClientConfig` / `TlsServerConfig` | Owns cert store, private key (locked), cipher config (`Shared` refcounted) | `Send + Sync` once configured; mutating setters take mutating operations; configs are immutable | Setup O(certs); `wrap_socket` O(1) | COMPUTE / ASYNC loaders | Share one config across all accepted connections |
| `SSLSocket` / `TlsStream` | Owns underlying stream + TLS record buffers (one 16 KiB read + one 16 KiB write record, `$tier2_dram`); sends `close_notify` on `$drop` (best effort) | mutating operations for `read`/`write`; `split()` for full duplex | O(len) AEAD record framing; AES-256-GCM 4–8 GB/s/core with VAES, ChaCha20-Poly1305 1.5–3 GB/s/core with AVX2 | ASYNC | Max TLS record payload = 16 KiB (`record_size_limit` may shrink) |
| `SSLObject` + `MemoryBIO` / `QuicTlsSession` | Sans-I/O state machine; zero OS sockets | mutating operations | O(len) | COMPUTE | Ideal for `io_uring` / `epoll` / QUIC stacks |
| `SSLSession` / `TlsSessionValue` | Immutable session ticket / master secret (locked memory) | `Send + Sync` | O(1) | COMPUTE | `0-RTT` early data disabled by default (replay risk) |
| `TicketKeyRing` | Keys in `$tier1_secure_sram`, rotation timer on a background `$routine` | `Send + Sync` (RCU-style swap) | O(1) per ticket | COMPUTE | keys zeroized at expiry (SYNC-GATE) |
| `TrustStore` | Parsed anchors, `$tier2_dram` (~150 KB for the Mozilla bundle) | `Send + Sync` immutable | lookup O(log n) by subject hash | COMPUTE; `platform()` ASYNC | |
| `CertResolver` | user-provided | must be `Send + Sync` | O(1) SNI map | COMPUTE | must not block; ACME work happens off the handshake path |

Throughput/latency reference (informative, per core, x86-64 with AES-NI/VAES and AVX2): full TLS 1.3 handshake with ECDHE-P256 + ECDSA-P256 ≈ 15–25 k handshakes/s server-side, X25519MLKEM768 adds ≈ 0.1 ms; resumption (PSK-only) ≈ 60–90 k/s.

## 8.3 Non-Blocking I/O & Security Edge Cases

| Case | Required Behavior |
| :--- | :--- |
| `ERR_SSL_WANT_READ` / `ERR_SSL_WANT_WRITE` on sans-I/O `SSLObject` | Caller must feed/drain the BIO (or poll the socket) and retry the **exact same** operation (`read`/`write`/`do_handshake`); in the async `TlsStream` these never surface |
| Unclean TCP EOF (`ERR_SSL_UNEXPECTED_EOF` / `ERR_TLS_CLOSED_WITHOUT_NOTIFY`) | Treated as error by default (`suppress_ragged_eofs = false` in strict mode) to prevent truncation attacks; `OP_IGNORE_UNEXPECTED_EOF` downgrades it for legacy peers |
| `check_hostname = true` with `verify_mode != CERT_REQUIRED` | Rejected by `SSLContext` configuration check (`ERR_SSL_INVALID_CONTEXT`) |
| TLS < 1.2 | Disabled by `create_default_context()` (`minimum_version = TLSv1_2`, TLS 1.3 preferred); re-enabling needs `$cap_crypto_legacy` |
| `set_alpn_protocols` with no server overlap | Server may either fail handshake (`no_application_protocol` alert 120) or proceed with `selected_alpn_protocol() == None` per RFC 7301; the default server config fails |
| `SSLKEYLOGFILE` | Honored only when `enable_keylog` is explicitly opted in (never enabled silently in release/FIPS builds) |
| TLS 1.2 renegotiation | refused unless `allow_renegotiation`; secure renegotiation (RFC 5746) only; client-initiated renegotiation on servers always refused (DoS) |
| TLS 1.3 `KeyUpdate` flood | more than 8 KeyUpdates per 60 s -> `ERR_TLS_KEY_UPDATE_LIMIT` |
| AEAD limits | at most `2^24.5` records per key for AES-GCM before the implementation sends `KeyUpdate` (RFC 8446 5.5 / draft limits); automatic |
| Certificate with IP SAN, connecting by name | not matched; verification is by the identity the caller supplies (`server_name` or `IpAddr`) |
| SNI absent | `CertResolver::resolve` receives `server_name = None` and returns the default certificate |
| Handshake interrupted by cancellation | `TlsStream` future dropped mid-handshake -> connection reset, session ticket not stored, secrets wiped |

## 8.4 Cross-Language Equivalence Map

| Concept | Vetra (`$std::ssl`, `$std::openssl`, `$std::net::tls`) | C (`OpenSSL 3`) | C++ (`Boost.Asio SSL`) | Python (`ssl` / `pyOpenSSL`) | Rust (`rustls` / `tokio-rustls`) | Java (`javax.net.ssl`) | Go (`crypto/tls`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Context | `SSLContext`, `TlsClientConfig` | `SSL_CTX` | `asio::ssl::context` | `ssl.SSLContext` | `rustls::ClientConfig` / `ServerConfig` | `SSLContext` | `tls.Config` |
| Socket wrapper | `SSLSocket`, `TlsStream` | `SSL` + `BIO_s_socket` | `asio::ssl::stream<tcp::socket>` | `ssl.SSLSocket` | `rustls::StreamOwned` / `TlsStream` | `SSLSocket` | `tls.Conn` |
| Sans-I/O BIO | `SSLObject`, `MemoryBIO` | `BIO_s_mem` | `ssl::engine` | `ssl.MemoryBIO`, `ssl.SSLObject` | `rustls::Connection` | `SSLEngine` | n/a |
| Hostname verify | `match_hostname`, `check_hostname` | `SSL_set1_host` | `host_name_verification` | `ctx.check_hostname` | `ServerName` | `SSLParameters.setEndpointIdentificationAlgorithm("HTTPS")` | `Config.ServerName` |
| SNI-based cert | `SniCertResolver` | `SSL_CTX_set_tlsext_servername_callback` | `set_verify_callback` | `set_servername_callback` | `ResolvesServerCertUsingSni` | `X509ExtendedKeyManager.chooseEngineServerAlias` | `GetCertificate` |
| Tickets | `TicketKeyRing` | `SSL_CTX_set_tlsext_ticket_key_evp_cb` | n/a | n/a (pyOpenSSL: none) | `Ticketer` | `SSLSessionContext` | `SetSessionTicketKeys` |
| ECH | `EchConfigList` | `SSL_set1_ech_config_list` (OpenSSL 3.6+) | n/a | n/a | `EchConfig` | n/a | `EncryptedClientHelloConfigList` |
| PQ hybrid KEX | `X25519MLKEM768` group | provider `oqs` / 3.5+ | n/a | n/a | `rustls` aws-lc-rs `X25519MLKEM768` | JDK 24+ `X25519MLKEM768` | Go 1.24 `X25519MLKEM768` |
| QUIC TLS | `QuicTlsSession` | `SSL_set_quic_tls_cbs` | n/a | n/a | `rustls::quic` | n/a | `tls.QUICConn` |

Not provided: SSLv2/SSLv3 (removed; `HAS_SSLv2`/`HAS_SSLv3` always false), NPN (`HAS_NPN` false: ALPN only, `set_npn_protocols` returns `ERR_SSL_INVALID_CONTEXT`), TLS compression (CRIME; `OP_NO_COMPRESSION` is permanently set), static RSA key exchange, DH parameter files for TLS 1.3 (named groups only), `SSL_CTX_set_tmp_rsa`, Java `TrustManager` custom-code hooks that bypass verification (use a `ServerCertVerifier` trait with `$cap_crypto_dangerous_verify`).

## 8.5 Platform Trust-Store Notes & Test / Benchmark Guidance

- **Trust Roots**: `create_default_context()` loads `Certifi` bundle or OS native store (`SSL_CERT_FILE`/`/etc/ssl/certs` on Linux, Keychain on macOS, `Crypt32` Root store on Windows via `enum_certificates`).
- **Mozilla profile versions**: `TlsProfile::MODERN` = TLS 1.3 only; `INTERMEDIATE` = 1.2+1.3, ECDHE+AEAD, RSA >= 2048, ECDSA >= P-256; `OLD` for legacy clients.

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

$test: "tls13_loopback_resumption_and_alpn" {
    $var: Shared[TlsServerConfig] scfg <- test_server_config(["h2"])?;
    $var: Shared[TlsClientConfig] ccfg <- test_client_config(["h2"], scfg.trust_anchor())?;
    $var: (TlsStream c1, TlsStream s1) <- $await loopback_pair(&ccfg, &scfg, "localhost")?;
    assert_eq(c1.info().alpn, Some("h2"));
    assert_false(c1.info().session_resumed);
    $await c1.shutdown()?; $await s1.shutdown()?;
    $var: (TlsStream c2, TlsStream s2) <- $await loopback_pair(&ccfg, &scfg, "localhost")?;
    assert_true(c2.info().session_resumed);                    # PSK resumption via ticket
}

$test: "tls_alert_numbers" {
    assert_eq(AlertDescription::ALERT_DESCRIPTION_NO_APPLICATION_PROTOCOL.code(), 120u8);
    assert_eq(AlertDescription::ALERT_DESCRIPTION_CERTIFICATE_REQUIRED.code(), 116u8);
}

$test: "hybrid_group_code_points" {
    assert_eq(NamedGroup::X25519MLKEM768.code(), 0x11ECu16);
    assert_eq(NamedGroup::X25519.code(), 0x001Du16);
}

$bench: "tls13_record_seal_16kib" {
    $var: $buf[u8] buf <- [0x55u8; 16384];
    # Measure 16 KiB TLS 1.3 AES-256-GCM record framing throughput
    assert_eq(buf.len(), 16384usize);
}

$bench: "tls13_full_handshake_p256"(iterations: 2000, warmup: 100) {
    $await loopback_handshake(&bench_ccfg, &bench_scfg);
}
```

## 8.6 Migration table

| Source | Vetra |
| :--- | :--- |
| Python `ctx = ssl.create_default_context()` | `create_default_context(Purpose::SERVER_AUTH)?` |
| Python `ctx.wrap_socket(s, server_hostname=h)` | `$await ctx.wrap_socket(s, false, true, true, Some(h), None)?` or `TlsConnector::connect` |
| Rust `ClientConfig::builder().with_root_certificates(r).with_no_client_auth()` | `TlsClientConfig::builder().with_trust_store(r).build()?` |
| Rust `TlsAcceptor::from(Arc::new(cfg)).accept(tcp).await` | `$await TlsAcceptor::new(cfg).accept(tcp)?` |
| Java `SSLContext.getInstance("TLSv1.3")` | `TlsClientConfig::builder(TlsProfile::MODERN)` |
| Go `tls.Dial("tcp", addr, &tls.Config{MinVersion: tls.VersionTLS13})` | `TlsConnector::connect_addr` with `.with_versions([TLSv1_3])` |
| C `SSL_read`/`SSL_write` loops with `SSL_ERROR_WANT_*` | `$await tls.read(..)` / sans-I/O `SSLObject` |


## Additional source libraries: crypto tls (add-only mapping rows)

Libraries of the same function that were not yet named in this document. Each maps to the existing public names of this module family; no new module is created.

| Source library | What it does | Vetra equivalent |
| :--- | :--- | :--- |
| `BoringSSL` | fork of OpenSSL with a smaller surface | ssl tls module (same operations) |
| `mbedTLS` | small footprint tls library | ssl tls module for embedded profile |
| `itsdangerous` | signed and timed tokens | hmac of the hash module plus time; token signing in the auth backend module |


## Added constant tables (add-only)

Integer constants that were listed as missing names, added as data tables in the module (`$pub $module`, Linux values taken from a CPython 3.14 run on Linux, names as in the source module; names already defined elsewhere in the library tree were skipped).

| Table file | Source module | Constants added |
| :--- | :--- | :--- |
| `crypto/secure_transport/ssl_constants.vtra` | ssl | 61 |

---

# 9. STANDARD X.509 PKI, OCSP, CT & KEY SERIALIZATION LIBRARY ($std::crypto::x509, serialization)

- **NOTE**: This specification defines **`$std::crypto::x509`**, **`$std::crypto::pki`**, **`$std::crypto::serialization`**, **`$std::crypto::pkcs12`**, and **`$std::crypto::pkcs7`** (member module `#8` of the [`std-crypto`](std-crypto-library.md) package, registered in **`$default`**).
- **NOTE**: Delivers complete parity with Python's `cryptography.hazmat.primitives.serialization` (PEM, DER, OpenSSH, PKCS#8, SubjectPublicKeyInfo, PKCS#1, `SSHCertificate`, `pkcs12`, `pkcs7`) and `cryptography.x509` (all Certificates, Builders, CSRs, CRLs, `ObjectIdentifier`, `Name`/`RelativeDistinguishedName`/`NameAttribute`, all OID catalogs, all 8 `GeneralName` variants, all 25+ X.509 & CRL extensions, Certificate Transparency SCTs, `x509.ocsp`, and RFC 5280 `x509.verification` `PolicyBuilder` / `ServerVerifier` / `ClientVerifier`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$const_time`, `$secure_zero`). Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE (execution model, Hyper-Async)**: parsing, encoding, signing, signature verification and RFC 5280 path validation over a preloaded `Store` are `COMPUTE` (bounded CPU work, never parks). Everything that touches the network or OS trust stores - OCSP/CRL fetch, AIA `caIssuers` chasing, CT log inclusion proofs, TSA requests, system store loading, bulk bundle parsing above 1 MiB, password-based key derivation on UI routines - is `ASYNC` (`*_async` twin returning `$handle[Result[T, X509PkiError]]`, completing via `$intr_cycle`). The library contains **no `SYNC-GATE`** except constant-time zeroization of decrypted private keys and passwords on `$drop` (`Zeroizing[T]`). Private keys live in `$tier1_secure_sram`/mlock-ed `$tier2_dram`; parsed certificates and the revocation cache are ordinary `$tier2_dram`.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

## 9.0 Sub-table of contents

10. Key & parameter serialization (PEM, DER, OpenSSH, PKCS#8/#12, PKCS#7) - 1.1 format and encryption tables
11. X.509 core types, OID catalogs, names & general names - 2.1 OID values, 2.2 name rules
12. Extensions, certificates, CSRs, CRLs, OCSP, CT & verification - 3.1 extension semantics, 3.2 `Certificate` API
13. Path validation state machine (`$stmac`)
14. Trust stores, algorithm policy, verification profiles, async revocation, Certificate Transparency
15. SSH certificates and OpenSSH key format
16. CMS / PKCS#7 and RFC 3161 timestamps
17. OpenSSL `X509_V_ERR_*` mapping
18. Errors (`X509PkiError`) and PyCA mapping
19. Ownership, thread-safety, complexity, edge cases
20. Worked examples
21. Cross-language mapping, tests, benchmarks; `$export`

---

# 10. KEY & PARAMETER SERIALIZATION (`PEM`, `DER`, `OpenSSH`, `PKCS#12`, `PKCS#7`) (`$std::crypto::serialization`)

```vetra
$enum: Encoding { PEM, DER, OpenSSH, Raw, X962, SMIME }
$enum: PrivateFormat { PKCS8, TraditionalOpenSSL, Raw, OpenSSH, PKCS12 }
$enum: PublicFormat { SubjectPublicKeyInfo, PKCS1, OpenSSH, Raw, CompressedPoint, UncompressedPoint }
$enum: ParameterFormat { PKCS3 }

$trait: KeySerializationEncryption {
    $fn:"encryption_name"() -> str;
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
    $mtd: "private_format"(PrivateFormat fmt) -> &$cslf;
    $mtd: "kdf_hmac"(HashAlgorithm hmac_hash) -> &$cslf;
    $mtd: "build"(&$buf[u8] password) -> KeySerializationEncryption;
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
    $mtd: "serial"() -> u64;
    $mtd: "key_id"() -> str;
    $mtd: "nonce"() -> $buf[u8];
    $mtd: "valid_after"() -> u64;
    $mtd: "valid_before"() -> u64;
    $mtd: "cert_type"() -> SSHCertificateType;
    $mtd: "valid_principals"() -> $list[str];
    $mtd: "critical_options"() -> $dict[str, str];
    $mtd: "extensions"() -> $dict[str, str];
    $mtd: "public_key"() -> PublicKeyTypes;
    $mtd: "signature_key"() -> PublicKeyTypes;
    $mtd: "verify_cert_signature"() -> Result[void, InvalidSignature];
    $mtd: "public_bytes"() -> $buf[u8];
    $static $method: "from_bytes"(&$buf[u8] data) -> Result[SSHCertificate, CryptoError];
}

$cls: "SSHCertificateBuilder" {
    $mtd: "new"() -> SSHCertificateBuilder;
    $mtd: "serial"(u64 serial) -> Self;
    $mtd: "type"(SSHCertificateType cert_type) -> Self;
    $mtd: "key_id"(str key_id) -> Self;
    $mtd: "valid_after"(u64 unix_secs) -> Self;
    $mtd: "valid_before"(u64 unix_secs) -> Self;
    $mtd: "valid_principals"(&$list[str] principals) -> Self;
    $mtd: "add_critical_option"(str name, str value) -> Self;
    $mtd: "add_extension"(str name, str value) -> Self;
    $mtd: "public_key"(&PublicKeyTypes public_key) -> Self;
    $mtd: "valid_for_all_principals"() -> Self;
    $mtd: "sign"(&PrivateKeyTypes ca_private_key) -> Result[SSHCertificate, CryptoError];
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
    $mtd: "set_data"(&$buf[u8] data) -> Self;
    $mtd: "add_signer"(&Certificate cert, &PrivateKeyTypes private_key, &HashAlgorithm hash_algorithm, Option[AsymmetricPadding] rsa_padding <- None) -> Self;
    $mtd: "add_certificate"(&Certificate certificate) -> Self;
    $mtd: "sign"(Encoding encoding, &$list[PKCS7Options] options <- []) -> Result[$buf[u8], CryptoError];
}

$cls: "PKCS7EnvelopeBuilder" {
    $mtd: "new"() -> PKCS7EnvelopeBuilder;
    $mtd: "set_data"(&$buf[u8] data) -> Self;
    $mtd: "add_recipient"(&Certificate certificate) -> Self;
    $mtd: "encrypt"(Encoding encoding, &$list[PKCS7Options] options <- []) -> Result[$buf[u8], CryptoError];
}

$fn:"load_pem_pkcs7_certificates"(&$buf[u8] data) -> Result[$list[Certificate], CryptoError];
$fn:"load_der_pkcs7_certificates"(&$buf[u8] data) -> Result[$list[Certificate], CryptoError];
```

### 10.1 Serialization formats, defaults and algorithm tables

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
| PKCS#7 / CMS | `DER`, `PEM`, `SMIME` | `PKCS7`, `CMS` | RFC 2315 / 5652 | see section 16 |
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

# 11. X.509 CORE TYPES, OID CATALOGS, NAMES & GENERAL NAMES (`$std::crypto::x509`)

```vetra
$enum: X509Version { v1, v3 }
$enum: TLSFeatureType { status_request, status_request_v2 }
# classification enum — exempt from @error_band (registry §8.13)
$enum: ReasonFlags : u8 { unspecified = 0, key_compromise = 1, ca_compromise = 2, affiliation_changed = 3, superseded = 4, cessation_of_operation = 5, certificate_hold = 6, remove_from_crl = 8, privilege_withdrawn = 9, aa_compromise = 10 }   # RFC 5280 CRLReason values (7 unused); exempt classification enum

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
    $mtd: "rfc4514_string"() -> str;
}

$cls: "RelativeDistinguishedName" {
    $mtd: "new"(&$list[NameAttribute] attributes) -> RelativeDistinguishedName;
    $mtd: "get_attributes_for_oid"(&ObjectIdentifier oid) -> $list[NameAttribute];
    $mtd: "rfc4514_string"() -> str;
}

$cls: "Name" {
    $field: $list[RelativeDistinguishedName] rdns;
    $mtd: "new"(&$list[NameAttribute] attributes) -> Name;
    $mtd: "from_rdns"(&$list[RelativeDistinguishedName] rdns) -> Name;
    $static $method: "from_rfc4514_string"(str data) -> Result[Name, CryptoError];
    $mtd: "get_attributes_for_oid"(&ObjectIdentifier oid) -> $list[NameAttribute];
    $mtd: "rfc4514_string"(Option[$dict[ObjectIdentifier, str]] attr_name_overrides <- None) -> str;
    $mtd: "public_bytes"() -> $buf[u8];
}

# GeneralName Hierarchy
$trait: GeneralName { $fn:"value_str"() -> str; }
$cls: "DNSName"                    { $field: str value; $mtd: "new"(str value) -> DNSName; }
$cls: "RFC822Name"                 { $field: str value; $mtd: "new"(str value) -> RFC822Name; }
$cls: "DirectoryName"              { $field: Name value; $mtd: "new"(Name value) -> DirectoryName; }
$cls: "UniformResourceIdentifier"  { $field: str value; $mtd: "new"(str value) -> UniformResourceIdentifier; }
$cls: "IPAddress"                  { $field: str value; $mtd: "new"(str ip_or_cidr) -> IPAddress; }
$cls: "RegisteredID"               { $field: ObjectIdentifier value; $mtd: "new"(ObjectIdentifier value) -> RegisteredID; }
$cls: "OtherName"                  { $field: ObjectIdentifier type_id; $field: $buf[u8] value; $mtd: "new"(ObjectIdentifier type_id, $buf[u8] value) -> OtherName; }
```

### 11.1 OID value table (normative values)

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

### 11.2 Name handling rules

- `Name::rfc4514_string` emits RDNs in reverse (most-specific-first) order and escapes `, + " \ < > ;` and leading `#`/space and trailing space; `from_rfc4514_string` is its exact inverse (round-trip property test in section 21).
- `DirectoryName` comparison follows RFC 5280 section 16.1: attribute-value strings are compared after case folding and internal-whitespace compression (the simplified RFC 5280 section 16.1 profile), but `public_bytes` always preserves the original encoding (`PrintableString`, `UTF8String`, ...).
- `DNSName`/`RFC822Name` accept A-labels only on the wire; the constructor converts U-labels with IDNA 2008 (strict) and rejects mixed forms; `IPAddress::new("10.0.0.0/8")` is a CIDR constraint (valid only inside `NameConstraints`), a bare address is a SAN entry (4 or 16 octets).
- Maximum limits (DoS guards, all configurable on `Policy`): 128 RDNs per `Name`, 2^16 extensions per certificate, 1 MiB per extension value, ASN.1 nesting depth 64.


---

# 12. COMPLETE X.509 EXTENSIONS, CERTIFICATES, CSRs, CRLs, OCSP, CT & VERIFICATION

```vetra
$trait: ExtensionType {
    $fn:"oid"() -> ObjectIdentifier;
    $fn:"public_bytes"() -> $buf[u8];
}

$cls: "Extension"[T: ExtensionType] {
    $field: ObjectIdentifier oid;
    $field: bool critical;
    $field: T value;
}

$cls: "Extensions" {
    $mtd: "get_extension_for_oid"(&ObjectIdentifier oid) -> Result[Extension[Any], ExtensionNotFound];
    $mtd: "get_extension_for_class"(str ext_class_name) -> Result[Extension[Any], ExtensionNotFound];
}

$cls: "BasicConstraints"     { $field: bool ca; $field: Option[u32] path_length; $mtd: "new"(bool ca, Option[u32] path_length <- None) -> BasicConstraints; }
$cls: "KeyUsage"             { $field: bool digital_signature; $field: bool content_commitment; $field: bool key_encipherment; $field: bool data_encipherment; $field: bool key_agreement; $field: bool key_cert_sign; $field: bool crl_sign; $field: bool encipher_only; $field: bool decipher_only; $mtd: "new"(bool digital_signature, bool content_commitment, bool key_encipherment, bool data_encipherment, bool key_agreement, bool key_cert_sign, bool crl_sign, bool encipher_only, bool decipher_only) -> KeyUsage; }
$cls: "ExtendedKeyUsage"     { $field: $list[ObjectIdentifier] usages; $mtd: "new"(&$list[ObjectIdentifier] usages) -> ExtendedKeyUsage; }
$cls: "SubjectAlternativeName" { $mtd: "new"(&$list[GeneralName] general_names) -> SubjectAlternativeName; $mtd: "get_values_for_type"(str kind) -> $list[Any]; }
$cls: "IssuerAlternativeName"  { $mtd: "new"(&$list[GeneralName] general_names) -> IssuerAlternativeName; $mtd: "get_values_for_type"(str kind) -> $list[Any]; }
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
$cls: "GeneralNames"         { $mtd: "new"(&$list[GeneralName] general_names) -> GeneralNames; $mtd: "get_values_for_type"(str kind) -> $list[Any]; }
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
    $mtd: "version"() -> CtVersion;
    $mtd: "log_id"() -> $buf[u8];
    $mtd: "timestamp"() -> u64;
    $mtd: "entry_type"() -> LogEntryType;
}
$cls: "SignedCertificateTimestamps" {
    $mtd: "new"(&$list[SignedCertificateTimestamp] scts) -> SignedCertificateTimestamps;
}
$cls: "PrecertificateSignedCertificateTimestamps" {
    $mtd: "new"(&$list[SignedCertificateTimestamp] scts) -> PrecertificateSignedCertificateTimestamps;
}

# CSR Attributes
$cls: "Attribute" { $field: ObjectIdentifier oid; $field: $buf[u8] value; $field: u32 tag; }
$cls: "Attributes" { $mtd: "get_attribute_for_oid"(&ObjectIdentifier oid) -> Result[Attribute, AttributeNotFound]; }

# Core X.509 Certificate, CSR, CRL & Builders
$cls: "PublicKeyInfo" { $field: ObjectIdentifier algorithm_oid; $mtd: "fingerprint"(&HashAlgorithm hash_alg) -> $buf[u8]; }

$cls: "Certificate" {
    $mtd: "fingerprint"(&HashAlgorithm algorithm) -> $buf[u8];
    $mtd: "serial_number"() -> u128;
    $mtd: "version"() -> X509Version;
    $mtd: "public_key"() -> PublicKeyTypes;
    $mtd: "public_key_algorithm_oid"() -> ObjectIdentifier;
    $mtd: "not_valid_before_utc"() -> u64;
    $mtd: "not_valid_after_utc"() -> u64;
    $mtd: "issuer"() -> Name;
    $mtd: "subject"() -> Name;
    $mtd: "signature_hash_algorithm"() -> Option[HashAlgorithm];
    $mtd: "signature_algorithm_oid"() -> ObjectIdentifier;
    $mtd: "signature_algorithm_parameters"() -> Option[AsymmetricPadding];
    $mtd: "extensions"() -> Extensions;
    $mtd: "signature"() -> $buf[u8];
    $mtd: "tbs_certificate_bytes"() -> $buf[u8];
    $mtd: "tbs_precertificate_bytes"() -> Result[$buf[u8], CryptoError];
    $mtd: "verify_directly_issued_by"(&Certificate issuer) -> Result[void, CryptoError];
    $mtd: "public_bytes"(Encoding encoding) -> $buf[u8];
}

$cls: "CertificateBuilder" {
    $mtd: "new"() -> CertificateBuilder;
    $mtd: "issuer_name"(Name name) -> Self;
    $mtd: "subject_name"(Name name) -> Self;
    $mtd: "public_key"(&PublicKeyTypes key) -> Self;
    $mtd: "serial_number"(u128 number) -> Self;
    $mtd: "not_valid_before"(u64 time_utc) -> Self;
    $mtd: "not_valid_after"(u64 time_utc) -> Self;
    $mtd: "add_extension"(&ExtensionType extval, bool critical) -> Self;
    $mtd: "sign"(&PrivateKeyTypes private_key, Option[&HashAlgorithm] algorithm <- None, Option[AsymmetricPadding] rsa_padding <- None) -> Result[Certificate, CryptoError];
}

$cls: "CertificateSigningRequest" {
    $mtd: "public_key"() -> PublicKeyTypes;
    $mtd: "subject"() -> Name;
    $mtd: "signature_hash_algorithm"() -> Option[HashAlgorithm];
    $mtd: "signature_algorithm_oid"() -> ObjectIdentifier;
    $mtd: "signature_algorithm_parameters"() -> Option[AsymmetricPadding];
    $mtd: "extensions"() -> Extensions;
    $mtd: "attributes"() -> Attributes;
    $mtd: "signature"() -> $buf[u8];
    $mtd: "tbs_certrequest_bytes"() -> $buf[u8];
    $mtd: "is_signature_valid"() -> bool;
    $mtd: "public_bytes"(Encoding encoding) -> $buf[u8];
}

$cls: "CertificateSigningRequestBuilder" {
    $mtd: "new"() -> CertificateSigningRequestBuilder;
    $mtd: "subject_name"(Name name) -> Self;
    $mtd: "add_extension"(&ExtensionType extval, bool critical) -> Self;
    $mtd: "add_attribute"(ObjectIdentifier oid, &$buf[u8] value) -> Self;
    $mtd: "sign"(&PrivateKeyTypes private_key, Option[&HashAlgorithm] algorithm <- None, Option[AsymmetricPadding] rsa_padding <- None) -> Result[CertificateSigningRequest, CryptoError];
}

$cls: "RevokedCertificate" {
    $mtd: "serial_number"() -> u128;
    $mtd: "revocation_date_utc"() -> u64;
    $mtd: "extensions"() -> Extensions;
}

$cls: "RevokedCertificateBuilder" {
    $mtd: "new"() -> RevokedCertificateBuilder;
    $mtd: "serial_number"(u128 number) -> Self;
    $mtd: "revocation_date"(u64 time_utc) -> Self;
    $mtd: "add_extension"(&ExtensionType extval, bool critical) -> Self;
    $mtd: "build"() -> RevokedCertificate;
}

$cls: "CertificateRevocationList" {
    $mtd: "issuer"() -> Name;
    $mtd: "last_update_utc"() -> u64;
    $mtd: "next_update_utc"() -> Option[u64];
    $mtd: "extensions"() -> Extensions;
    $mtd: "signature_hash_algorithm"() -> Option[HashAlgorithm];
    $mtd: "signature_algorithm_oid"() -> ObjectIdentifier;
    $mtd: "signature_algorithm_parameters"() -> Option[AsymmetricPadding];
    $mtd: "signature"() -> $buf[u8];
    $mtd: "tbs_certlist_bytes"() -> $buf[u8];
    $mtd: "revoked_certificates"() -> $list[RevokedCertificate];
    $mtd: "is_signature_valid"(&PublicKeyTypes public_key) -> bool;
    $mtd: "get_revoked_certificate_by_serial_number"(u128 serial_number) -> Option[RevokedCertificate];
    $mtd: "public_bytes"(Encoding encoding) -> $buf[u8];
}

$cls: "CertificateRevocationListBuilder" {
    $mtd: "new"() -> CertificateRevocationListBuilder;
    $mtd: "issuer_name"(Name issuer_name) -> Self;
    $mtd: "last_update"(u64 last_update_utc) -> Self;
    $mtd: "next_update"(u64 next_update_utc) -> Self;
    $mtd: "add_extension"(&ExtensionType extval, bool critical) -> Self;
    $mtd: "add_revoked_certificate"(RevokedCertificate revoked_certificate) -> Self;
    $mtd: "sign"(&PrivateKeyTypes private_key, Option[&HashAlgorithm] algorithm <- None, Option[AsymmetricPadding] rsa_padding <- None) -> Result[CertificateRevocationList, CryptoError];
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
# classification enum — exempt from @error_band (registry §8.13)
$enum: OCSPResponseStatus : u8 { SUCCESSFUL = 0, MALFORMED_REQUEST = 1, INTERNAL_ERROR = 2, TRY_LATER = 3, SIG_REQUIRED = 5, UNAUTHORIZED = 6 }   # RFC 6960 wire values; exempt classification enum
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
    $mtd: "issuer_name_hash"() -> $buf[u8];
    $mtd: "issuer_key_hash"() -> $buf[u8];
    $mtd: "hash_algorithm"() -> HashAlgorithm;
    $mtd: "serial_number"() -> u128;
    $mtd: "extensions"() -> Extensions;
    $mtd: "public_bytes"(Encoding encoding) -> $buf[u8];
}

$cls: "OCSPRequestBuilder" {
    $mtd: "new"() -> OCSPRequestBuilder;
    $mtd: "add_certificate"(&Certificate cert, &Certificate issuer, &HashAlgorithm algorithm) -> Self;
    $mtd: "add_extension"(&ExtensionType extval, bool critical) -> Self;
    $mtd: "build"() -> OCSPRequest;
}

$cls: "OCSPResponse" {
    $mtd: "response_status"() -> OCSPResponseStatus;
    $mtd: "certificate_status"() -> OCSPCertStatus;
    $mtd: "serial_number"() -> u128;
    $mtd: "this_update_utc"() -> u64;
    $mtd: "next_update_utc"() -> Option[u64];
    $mtd: "produced_at_utc"() -> u64;
    $mtd: "responder_key_hash"() -> Option[$buf[u8]];
    $mtd: "responder_name"() -> Option[Name];
    $mtd: "signature_hash_algorithm"() -> Option[HashAlgorithm];
    $mtd: "signature_algorithm_oid"() -> ObjectIdentifier;
    $mtd: "signature"() -> $buf[u8];
    $mtd: "tbs_response_bytes"() -> $buf[u8];
    $mtd: "single_extensions"() -> Extensions;
    $mtd: "responses"() -> $list[SingleResponse];
    $mtd: "certificates"() -> $list[Certificate];
    $mtd: "public_bytes"(Encoding encoding) -> $buf[u8];
}

$cls: "OCSPResponseBuilder" {
    $mtd: "new"() -> OCSPResponseBuilder;
    $mtd: "add_response"(&Certificate cert, &Certificate issuer, &HashAlgorithm algorithm, OCSPCertStatus cert_status, u64 this_update_utc, Option[u64] next_update_utc, Option[u64] revocation_time_utc, Option[ReasonFlags] revocation_reason) -> Self;
    $mtd: "responder_id"(str encoding_kind, &Certificate responder_cert) -> Self;
    $mtd: "certificates"(&$list[Certificate] certs) -> Self;
    $mtd: "sign"(&PrivateKeyTypes private_key, Option[&HashAlgorithm] algorithm <- None) -> Result[OCSPResponse, CryptoError];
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
    $mtd: "require_present"(ObjectIdentifier oid, Criticality criticality, Option[ExtensionValidator] validator <- None) -> Self;
    $mtd: "may_be_present"(ObjectIdentifier oid, Criticality criticality, Option[ExtensionValidator] validator <- None) -> Self;
    $mtd: "require_not_present"(ObjectIdentifier oid) -> Self;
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
    $mtd: "policy"() -> Policy;
    $mtd: "store"() -> Store;
    $mtd: "verify"(&Certificate leaf, &$list[Certificate] intermediates) -> Result[$list[Certificate], VerificationError];
    $mtd: "verify_detailed"(&Certificate leaf, &$list[Certificate] intermediates) -> Result[VerificationResult, VerificationError];
}

$cls: "ClientVerifier" {
    $mtd: "policy"() -> Policy;
    $mtd: "store"() -> Store;
    $mtd: "verify"(&Certificate leaf, &$list[Certificate] intermediates) -> Result[VerifiedClient, VerificationError];
}

$cls: "PolicyBuilder" {
    $mtd: "new"() -> PolicyBuilder;
    $mtd: "time"(u64 validation_time_utc) -> Self;
    $mtd: "store"(Store new_store) -> Self;
    $mtd: "max_chain_depth"(u32 max_depth) -> Self;
    $mtd: "extension_policies"(Option[ExtensionPolicy] ca_ext_policy, Option[ExtensionPolicy] ee_ext_policy) -> Self;
    $mtd: "enable_profile"(str profile_name) -> Self;
    $mtd: "build_server_verifier"(&GeneralName subject) -> ServerVerifier;
    $mtd: "build_client_verifier"() -> ClientVerifier;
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

### 12.1 Extension semantics and builder rules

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

### 12.2 `Certificate` convenience API

```vetra
$impl: Certificate {                                       # additive inherent methods of Certificate
    $fn: "not_valid_before"() -> u64;            # alias of not_valid_before_utc, unix seconds
    $fn: "is_valid_at"(u64 unix_secs) -> bool;
    $fn: "is_self_issued"() -> bool;             # subject == issuer (byte-wise DER Name compare)
    $fn: "is_ca"() -> bool;
    $fn: "key_usage_allows"(str usage) -> bool;     # "digital_signature", "key_cert_sign", ...
    $fn: "san_dns_names"() -> $list[str];
    $fn: "san_ip_addresses"() -> $list[str];
    $fn: "ocsp_urls"() -> $list[str];            # from AIA
    $fn: "ca_issuer_urls"() -> $list[str];
    $fn: "crl_urls"() -> $list[str];
    $fn: "embedded_scts"() -> Result[$list[SignedCertificateTimestamp], X509PkiError];
    $fn: "spki_sha256"() -> $buf[u8, 32];
    $fn: "to_text"() -> str;                     # `openssl x509 -text` style dump, for diagnostics only (not parseable)
}
```

The methods extend `Certificate` through an inherent `$impl` block (no second type is exported). Likewise `CertificateSigningRequest` gains `public_key_algorithm_oid()` and `CertificateRevocationList` gains `fingerprint(&HashAlgorithm)`, `is_delta()`, and iteration (`$for r in crl.revoked_certificates()`).


---

# 13. X.509 PATH VALIDATION STATE MACHINE (`$stmac`)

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

# 14. TRUST STORES, ALGORITHM POLICY & VERIFICATION PROFILES

```vetra
$impl: Store {                                             # additive members (constructor `new` is in section 3)
    $static $fn:"from_pem_bundle"(&$buf[u8] pem) -> Result[Store, X509PkiError];
    $static $fn:"system_async"() -> $handle[Result[Store, X509PkiError]];           # ASYNC: reads OS stores (Linux /etc/ssl/certs, Windows ROOT, macOS Keychain) via $std::fs / platform APIs
    $static $fn:"mozilla_bundle"() -> Store;                                        # embedded Mozilla/CCADB root list shipped with the toolchain (certifi parity)
    $fn:"len"() -> usize;
    $fn:"find_by_subject"(&Name subject) -> $list[Certificate];
    $fn:"find_by_ski"(&$buf[u8] ski) -> $list[Certificate];
    $fn:"with_added"(&Certificate anchor) -> Store;                          # persistent (copy-on-write) update; stores are immutable
    $fn:"contains"(&Certificate cert) -> bool;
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
| `"rfc5280"` | none (caller-checked) | none | unlimited | `Off` | pure RFC 5280 section 15 algorithm |
| `"code-signing"` | none | `codeSigning` | unlimited | `PreferOcsp` | requires `TIME_STAMPING` countersignature to extend validity |
| `"email"` | `RFC822Name` | `emailProtection` | unlimited | `PreferOcsp` | S/MIME BR |
| `"pqc-hybrid"` | as `webpki` | `serverAuth` | 398 d | `PreferOcsp` | requires an ML-DSA or hybrid chain |

RFC 5280 section 15.1 is implemented in full: valid-policy tree (policy mappings, `inhibitPolicyMapping`, `requireExplicitPolicy`, `inhibitAnyPolicy`), name-constraint intersection per subtree type (DNS, email, URI host, IP CIDR, directoryName RDN prefix), `pathLenConstraint`, `keyCertSign` check, and the maximum chain depth (default 6). Path *building* uses the issuer name + `AuthorityKeyIdentifier` + `AIA caIssuers` fetch (optional, `ASYNC`) and prefers shorter chains and longest-validity issuers; the number of candidate paths explored is capped at 100 and total signature verifications at `4 * max_chain_depth * candidates` (chain-bomb DoS guard).

## 14.1 Async verification, revocation and caching

Anything that touches the network is `ASYNC`. Pure path validation with a preloaded `Store`, preloaded intermediates and no revocation is `COMPUTE`. There is no `SYNC-GATE` in this library.

```vetra
$cls: "RevocationChecker" {
    $static $fn:"new"(RevocationPolicy policy) -> RevocationChecker;
    # ASYNC: fetches OCSP (HTTP POST/GET RFC 6960 Appendix A) and/or CRL, validates responder authority, checks nonce, thisUpdate/nextUpdate
    $fn:"check_async"(&Certificate cert, &Certificate issuer) -> $handle[Result[RevocationStatus, X509PkiError]];
    $fn:"check_chain_async"(&$list[Certificate] chain) -> $handle[Result[$list[RevocationStatus], X509PkiError]];
    $fn:"check_stapled"(&Certificate cert, &Certificate issuer, &$buf[u8] ocsp_der, u64 now_unix) -> Result[RevocationStatus, X509PkiError];   # COMPUTE
    $fn:"cache"() -> &RevocationCache;
}

$enum: RevocationStatus { Good, Revoked(ReasonFlags, u64), Unknown, Unavailable }

$cls: "RevocationCache" {
    $static $fn:"new"(usize max_entries <- 4096usize) -> RevocationCache;           # LRU in $tier2_dram; entries expire at min(nextUpdate, fetched + max_response_age)
    $fn:"insert_ocsp"(&OCSPResponse resp);
    $fn:"insert_crl"(&CertificateRevocationList crl);
    $fn:"evict_expired"(u64 now_unix) -> usize;
}

# Extended verifier entry points (methods of ServerVerifier / ClientVerifier)
$impl: ServerVerifier {
    $fn:"verify_async"(&Certificate leaf, &$list[Certificate] intermediates, &RevocationChecker rc) -> $handle[Result[VerificationResult, VerificationError]];
    $fn:"verify_with_staple"(&Certificate leaf, &$list[Certificate] intermediates, &$buf[u8] stapled_ocsp, &$list[$buf[u8]] stapled_scts) -> Result[VerificationResult, VerificationError];   # COMPUTE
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

## 14.2 Certificate Transparency

```vetra
$struct: CtLog { $buf[u8] log_id; $buf[u8] public_key_der; str url; u64 not_after_unix; bool usable; }

$cls: "CtLogList" {
    $static $fn:"from_json"(&$buf[u8] log_list_json) -> Result[CtLogList, X509PkiError];     # Chrome/Apple log-list schema v3
    $fn:"find"(&$buf[u8] log_id) -> Option[CtLog];
}

$fn:"verify_sct"(&SignedCertificateTimestamp sct, &Certificate cert, Option[&Certificate] issuer, &CtLogList logs) -> Result[void, X509PkiError];   # SctInvalid; COMPUTE
$fn:"count_distinct_valid_scts"(&Certificate cert, Option[&Certificate] issuer, &CtLogList logs, u64 now_unix) -> usize;
$fn:"ct_policy_satisfied"(&Certificate cert, usize scts_valid, u64 validity_days) -> bool;   # 2 (<=180 d) or 3 (>180 d) SCTs from distinct operators
```

`SignedCertificateTimestamp` additionally exposes `signature()`, `hash_algorithm()`, `signature_algorithm()` (`ecdsa_secp256r1_sha256` or `rsa_pkcs1_sha256`) and `extensions()`; SCT embedding uses the `tbsCertificate` with poison and SCT extensions removed for `PRE_CERTIFICATE` signatures. Inclusion proof and signed-tree-head verification (`verify_inclusion_proof_async`, RFC 6962 section 11.1.1 / RFC 9162) fetch from the log (`ASYNC`) and run `O(log n)` SHA-256 hashing.

---

# 15. SSH CERTIFICATES AND OPENSSH KEY FORMAT

OpenSSH certificates (PROTOCOL.certkeys) are *not* X.509: they carry a key type string such as `ssh-ed25519-cert-v01@openssh.com`, a 64-bit serial, `type` (1 user, 2 host), `key id`, `valid principals`, `valid after/before` (64-bit, `0xFFFFFFFFFFFFFFFF` = forever), critical options (`force-command`, `source-address`, `verify-required`) and extensions (`permit-pty`, `permit-X11-forwarding`, `permit-agent-forwarding`, `permit-port-forwarding`, `permit-user-rc`, `no-touch-required`), then the CA signature key and signature (`ssh-ed25519`, `rsa-sha2-256`, `rsa-sha2-512`, `ecdsa-sha2-nistp256`, `sk-ssh-ed25519@openssh.com`). Signing with SHA-1 `ssh-rsa` is refused (`UnsupportedSignatureAlgorithm`).

```vetra
$impl: SSHCertificate {
    $fn:"is_valid_for_principal"(str principal, u64 now_unix) -> Result[void, X509PkiError];   # SshCertInvalid: window, type, principal match
    $fn:"critical_option"(str name) -> Option[str];
    $fn:"fingerprint_sha256"() -> str;              # "SHA256:" + unpadded base64, `ssh-keygen -l` parity
    $fn:"is_trusted_by"(&$list[PublicKeyTypes] trusted_cas) -> bool;
}
$fn:"ssh_public_key_fingerprint"(&PublicKeyTypes key, &HashAlgorithm h) -> str;
$fn:"parse_authorized_keys"(&$buf[u8] data) -> Result[$list[SshAuthorizedKey], X509PkiError];
$fn:"parse_known_hosts"(&$buf[u8] data) -> Result[$list[SshKnownHost], X509PkiError];     # hashed hosts (|1|salt|hash) supported

$struct: SshAuthorizedKey { Option[str] options; PublicKeyTypes key; str comment; }
$struct: SshKnownHost { str host_pattern; bool hashed; bool cert_authority; bool revoked; PublicKeyTypes key; }
```

Private-key files (`openssh-key-v1`): magic `openssh-key-v1\0`, cipher name (`none`, `aes256-ctr`, `aes256-gcm@openssh.com`, `chacha20-poly1305@openssh.com`), KDF (`bcrypt` with `rounds` default 16, 16-byte salt), then checkint twice (wrong passphrase detection) and padding `1,2,3,...`. `load_ssh_private_key` is `COMPUTE`; bcrypt rounds make the call take ~0.1 s per default setting, so the `*_async` form (`load_ssh_private_key_async`) is preferred on UI routines.

---

# 16. CMS / PKCS#7 SIGNED & ENVELOPED DATA, RFC 3161 TIMESTAMPS

Beyond the PyCA `pkcs7` builders (section 10) the library provides the full CMS (RFC 5652) read/verify side and AEAD envelopes (RFC 5083 `AuthEnvelopedData`, RFC 5084 AES-GCM/CCM).

```vetra
$enum: CmsContentType { Data, SignedData, EnvelopedData, DigestedData, EncryptedData, AuthenticatedData, AuthEnvelopedData }

$cls: "CmsMessage" {
    $static $fn:"from_der"(&$buf[u8] der) -> Result[CmsMessage, X509PkiError];            # CmsInvalid
    $static $fn:"from_pem"(&$buf[u8] pem) -> Result[CmsMessage, X509PkiError];
    $fn:"content_type"() -> CmsContentType;
    $fn:"certificates"() -> $list[Certificate];
    $fn:"signers"() -> $list[CmsSignerInfo];
    $fn:"verify"(&Store trust, &Policy policy, Option[&$buf[u8]] detached_content) -> Result[$buf[u8], X509PkiError];   # returns the signed content; COMPUTE
    $fn:"decrypt"(&Certificate recipient, &PrivateKeyTypes key) -> Result[Zeroizing[$buf[u8]], X509PkiError];            # EnvelopedData / AuthEnvelopedData
    $fn:"verify_async"(&Store trust, &Policy policy, &RevocationChecker rc, Option[$own $buf[u8]] detached_content) -> $handle[Result[$buf[u8], X509PkiError]];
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
    $mtd: "set_data"(&$buf[u8] data) -> Self;
    $mtd: "add_recipient"(&Certificate cert) -> Self;                     # KeyTransRecipientInfo (RSA-OAEP or ECDH ephemeral-static KeyAgreeRecipientInfo)
    $mtd: "content_cipher"(AeadAlg alg) -> Self;                          # AES-256-GCM default; AES-256-CBC only under crypto_legacy for old S/MIME clients
    $mtd: "build"(Encoding encoding) -> Result[$buf[u8], X509PkiError];
}

# RFC 3161 Time-Stamp Protocol
$cls: "TimeStampRequest" {
    $static $fn:"new"(&$buf[u8] message_digest, HashAlgorithm alg, Option[u128] nonce <- None, bool cert_req <- true, Option[ObjectIdentifier] policy <- None) -> TimeStampRequest;
    $fn:"public_bytes"() -> $buf[u8];
}
$cls: "TimeStampToken" {
    $static $fn:"from_der"(&$buf[u8] der) -> Result[TimeStampToken, X509PkiError];
    $fn:"gen_time_unix_nanos"() -> u128;
    $fn:"message_imprint"() -> ($buf[u8], HashAlgorithm);
    $fn:"verify"(&$buf[u8] original_digest, &Store tsa_trust, u64 now_unix) -> Result[void, X509PkiError];     # TimestampInvalid: imprint, TSA EKU `timeStamping` critical, nonce
}
```

`CmsMessage::verify` checks (in order): message-digest signed attribute against the content digest, the signature over the DER-encoded `SignedAttributes` with the `SET OF` tag (0x31) substituted for the implicit `[0]`, signer certificate chain with the `"code-signing"` or `"email"` profile (caller-selected), `signingTime` only as advisory. Execution class: `from_*`, `verify`, `decrypt` are `COMPUTE`; `*_async` variants and TSA HTTP transport are `ASYNC`.

---

# 17. OPENSSL `X509_V_ERR_*` MAPPING AND VERIFICATION DIAGNOSTICS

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

# 18. ERRORS (`X509PkiError`) & PYCA EXCEPTION MAPPING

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

# 19. OWNERSHIP, THREAD-SAFETY, COMPLEXITY, EDGE CASES

| Type / Class | Ownership & Memory | Thread-Safety | Complexity | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `Certificate` / `CertificateRevocationList` | Immutable parsed ASN.1 + raw TBS bytes (`Shared` internally) | `Send + Sync`; cheap `clone()` | Parse O(n); `public_bytes` O(n) | Retains exact original DER for signature verification |
| `Store` | Immutable trust-anchor index (hashed by `Subject` + `SKI`) | `Send + Sync` | Build O(anchors); lookup O(1) | Share one `Store` across all TLS/verifier workers |
| `ServerVerifier` / `ClientVerifier` | Holds `Store` + `Policy` | `Send + Sync`; `verify()` is read-only | O(depth * sig_verify), bounded by `max_chain_depth` (default 6) | Exponential path-search capped against chain-bomb DoS |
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

# 20. WORKED EXAMPLES

## 20.1 Two-tier CA: issue a leaf from an intermediate, then verify with revocation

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

## 20.2 CSR, PKCS#12 export and CMS signing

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

## 20.3 Must-Staple check with a stapled response (COMPUTE)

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

# 21. CROSS-LANGUAGE MAPPING, TESTS & BENCHMARKS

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

See also: [`std-crypto-secure-transport-library.md`](std-crypto-secure-transport-library.md) (TLS stack consuming `ServerVerifier`), [`std-crypto-primitives-library.md`](std-crypto-primitives-library.md), [`std-crypto-primitives-library.md`](std-crypto-primitives-library.md), [`std-crypto-advanced-schemes-library.md`](std-crypto-advanced-schemes-library.md), [`security-and-cryptography.md`](../../engines/security-and-cryptography.md).

## 21.1 `$export` manifest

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

## Container adapters and crypto facing envelope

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
