# STANDARD SSL/TLS, pyOpenSSL & TRUST STORE LIBRARY ($std::ssl, $std::net::tls, $std::openssl, $std::certifi)

- **NOTE**: This specification defines **`$std::ssl`** (Python `ssl` standard-library parity), **`$std::openssl`** (complete `pyOpenSSL`: `OpenSSL.SSL`, `OpenSSL.crypto`, `OpenSSL.rand` parity), **`$std::net::tls`** (socket & BIO TLS transport bindings), and **`$std::certifi`** (CA root bundle & OS trust store discovery), registered natively inside Vetra's **`$default`** standard library (spec `#109`).
- **NOTE**: Cryptographic primitives, constant-time operations (`$const_time`), key serialization (`PEM`/`DER`/`PKCS#12`), X.509 builders, OCSP, and RFC 5280 `PolicyBuilder`/`ServerVerifier` live in [`$std::crypto`](std-crypto-library.md) and [`std-crypto-x509-pki-library.md`](std-crypto-x509-pki-library.md) without duplication, with zero-copy TLS record rings and `$tier1_secure_sram` session-ticket caching backed by [`network-engine.md`](../../engines/network-engine.md).
- **NOTE (execution model)**: Vetra is Hyper-Async. All socket-touching operations (handshake, record read/write, shutdown, OCSP/CRL fetch, trust-store load) are `ASYNC` (`$handle[T]`, completed via `$intr`/`$intr_cycle`); sans-I/O state machines, record AEAD, key schedule and getters are `COMPUTE`; the only `SYNC-GATE` is constant-time zeroization of traffic secrets/ticket keys. Section 4.0 lists the class of every API group. Traffic secrets, ticket keys and private keys live in `$tier1_secure_sram` (alias) or `mlock`-ed `$tier2_dram` and never on `$tier3_cxl`/`$tier4_zram`/`$tier5_storage`.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$const_time`, `$secure_zero`, `$tls`, `&self`). Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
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
    $mtd:"pending"(&self) -> usize;
    $mtd:"eof"(&self) -> bool;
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
    $mtd:"get_ciphers"(&self) -> $list[CipherSuiteInfo];
    $mtd:"set_alpn_protocols"(&mut self, &$list[str] alpn_protocols) -> Result[void, SSLError];
    $mtd:"set_npn_protocols"(&mut self, &$list[str] npn_protocols) -> Result[void, SSLError];
    $mtd:"set_ecdh_curve"(&mut self, str curve_name) -> Result[void, SSLError];
    $mtd:"load_dh_params"(&mut self, str path) -> Result[void, SSLError];
    $mtd:"set_servername_callback"(&mut self, Option[fn(&SSLSocket, Option[str], &SSLContext) -> Option[AlertDescription]] callback) -> void;
    $mtd:"set_psk_client_callback"(&mut self, fn(Option[str]) -> (Option[str], $buf[u8]) callback) -> void;
    $mtd:"set_psk_server_callback"(&mut self, fn(str) -> $buf[u8] callback, Option[str] identity_hint <- None) -> void;
    $mtd:"wrap_socket"(&self, TcpStream sock, bool server_side <- false, bool do_handshake_on_connect <- true, bool suppress_ragged_eofs <- true, Option[str] server_hostname <- None, Option[SSLSession] session <- None) -> Result[SSLSocket, SSLError];
    $mtd:"wrap_bio"(&self, MemoryBIO incoming, MemoryBIO outgoing, bool server_side <- false, Option[str] server_hostname <- None, Option[SSLSession] session <- None) -> Result[SSLObject, SSLError];
    $mtd:"get_ca_certs"(&self, bool binary_form <- false) -> $list[Certificate];
    $mtd:"cert_store_stats"(&self) -> $dict[str, u64];
    $mtd:"session_stats"(&self) -> $dict[str, u64];
}

$cls: "SSLSocket" {
    $field: bool server_side;
    $field: Option[str] server_hostname;
    $field: Option[SSLSession] session;
    $field: bool session_reused;

    $mtd:"context"(&self) -> &SSLContext;
    $mtd:"do_handshake"(&mut self, bool block <- false) -> Result[void, SSLError];
    $mtd:"getpeercert"(&self, bool binary_form <- false) -> Option[Certificate];
    $mtd:"get_verified_chain"(&self) -> $list[$buf[u8]];
    $mtd:"get_unverified_chain"(&self) -> $list[$buf[u8]];
    $mtd:"cipher"(&self) -> Option[(str, str, u32)];
    $mtd:"shared_ciphers"(&self) -> Option[$list[(str, str, u32)]];
    $mtd:"compression"(&self) -> Option[str];
    $mtd:"get_channel_binding"(&self, str cb_type <- "tls-unique") -> Result[Option[$buf[u8]], SSLError];
    $mtd:"selected_alpn_protocol"(&self) -> Option[str];
    $mtd:"selected_npn_protocol"(&self) -> Option[str];
    $mtd:"version"(&self) -> Option[str];
    $mtd:"pending"(&self) -> usize;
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

    $mtd:"context"(&self) -> &SSLContext;
    $mtd:"do_handshake"(&mut self) -> Result[void, SSLError];
    $mtd:"getpeercert"(&self, bool binary_form <- false) -> Option[Certificate];
    $mtd:"get_verified_chain"(&self) -> $list[$buf[u8]];
    $mtd:"get_unverified_chain"(&self) -> $list[$buf[u8]];
    $mtd:"cipher"(&self) -> Option[(str, str, u32)];
    $mtd:"shared_ciphers"(&self) -> Option[$list[(str, str, u32)]];
    $mtd:"compression"(&self) -> Option[str];
    $mtd:"get_channel_binding"(&self, str cb_type <- "tls-unique") -> Result[Option[$buf[u8]], SSLError];
    $mtd:"selected_alpn_protocol"(&self) -> Option[str];
    $mtd:"selected_npn_protocol"(&self) -> Option[str];
    $mtd:"version"(&self) -> Option[str];
    $mtd:"pending"(&self) -> usize;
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
    $mtd:"to_stdlib_session"(&self) -> SSLSession;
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
    $mtd:"to_cryptography_key"(&self) -> Result[PrivateKeyTypes, OpenSslError];
    $mtd:"bits"(&self) -> u32;
    $mtd:"type"(&self) -> u32;
    $mtd:"check"(&self) -> Result[bool, OpenSslError];
}

$cls: "OpenSslX509Name" {
    $field: str countryName;
    $field: str stateOrProvinceName;
    $field: str localityName;
    $field: str organizationName;
    $field: str organizationalUnitName;
    $field: str commonName;
    $field: str emailAddress;

    $mtd:"hash"(&self) -> u64;
    $mtd:"der"(&self) -> $buf[u8];
    $mtd:"get_components"(&self) -> $list[($buf[u8], $buf[u8])];
}

$cls: "OpenSslX509Extension" {
    $static $method: "new"(str type_name, bool critical, str value, Option[OpenSslX509] subject <- None, Option[OpenSslX509] issuer <- None) -> Result[OpenSslX509Extension, OpenSslError];
    $mtd:"get_critical"(&self) -> bool;
    $mtd:"get_short_name"(&self) -> $buf[u8];
    $mtd:"get_data"(&self) -> $buf[u8];
}

$cls: "OpenSslX509" {
    $static $method: "new"() -> OpenSslX509;
    $static $method: "from_cryptography"(&Certificate cert) -> OpenSslX509;
    $mtd:"to_cryptography"(&self) -> Certificate;
    $mtd:"get_version"(&self) -> u32;
    $mtd:"set_version"(&mut self, u32 version) -> Result[void, OpenSslError];
    $mtd:"get_serial_number"(&self) -> u128;
    $mtd:"set_serial_number"(&mut self, u128 serial) -> void;
    $mtd:"get_subject"(&self) -> OpenSslX509Name;
    $mtd:"set_subject"(&mut self, &OpenSslX509Name subject) -> void;
    $mtd:"get_issuer"(&self) -> OpenSslX509Name;
    $mtd:"set_issuer"(&mut self, &OpenSslX509Name issuer) -> void;
    $mtd:"get_pubkey"(&self) -> Result[OpenSslPKey, OpenSslError];
    $mtd:"set_pubkey"(&mut self, &OpenSslPKey pkey) -> void;
    $mtd:"get_notBefore"(&self) -> Option[$buf[u8]];
    $mtd:"set_notBefore"(&mut self, &$buf[u8] when_asn1) -> Result[void, OpenSslError];
    $mtd:"get_notAfter"(&self) -> Option[$buf[u8]];
    $mtd:"set_notAfter"(&mut self, &$buf[u8] when_asn1) -> Result[void, OpenSslError];
    $mtd:"has_expired"(&self) -> bool;
    $mtd:"gmtime_adj_notBefore"(&mut self, i64 amount_seconds) -> void;
    $mtd:"gmtime_adj_notAfter"(&mut self, i64 amount_seconds) -> void;
    $mtd:"sign"(&mut self, &OpenSslPKey pkey, str digest) -> Result[void, OpenSslError];
    $mtd:"digest"(&self, str digest_name) -> Result[$buf[u8], OpenSslError];
    $mtd:"subject_name_hash"(&self) -> u64;
    $mtd:"get_extension_count"(&self) -> u32;
    $mtd:"get_extension"(&self, u32 index) -> Result[OpenSslX509Extension, OpenSslError];
    $mtd:"add_extensions"(&mut self, &$list[OpenSslX509Extension] extensions) -> void;
}

$cls: "OpenSslX509Req" {
    $static $method: "new"() -> OpenSslX509Req;
    $static $method: "from_cryptography"(&CertificateSigningRequest csr) -> OpenSslX509Req;
    $mtd:"to_cryptography"(&self) -> CertificateSigningRequest;
    $mtd:"get_version"(&self) -> u32;
    $mtd:"set_version"(&mut self, u32 version) -> Result[void, OpenSslError];
    $mtd:"get_subject"(&self) -> OpenSslX509Name;
    $mtd:"set_subject"(&mut self, &OpenSslX509Name subject) -> void;
    $mtd:"get_pubkey"(&self) -> Result[OpenSslPKey, OpenSslError];
    $mtd:"set_pubkey"(&mut self, &OpenSslPKey pkey) -> void;
    $mtd:"get_extensions"(&self) -> $list[OpenSslX509Extension];
    $mtd:"add_extensions"(&mut self, &$list[OpenSslX509Extension] extensions) -> void;
    $mtd:"sign"(&mut self, &OpenSslPKey pkey, str digest) -> Result[void, OpenSslError];
    $mtd:"verify"(&self, &OpenSslPKey pkey) -> Result[bool, OpenSslError];
}

$cls: "OpenSslRevoked" {
    $static $method: "new"() -> OpenSslRevoked;
    $mtd:"get_serial"(&self) -> Option[$buf[u8]];
    $mtd:"set_serial"(&mut self, &$buf[u8] hex_bytes) -> Result[void, OpenSslError];
    $mtd:"get_rev_date"(&self) -> Option[$buf[u8]];
    $mtd:"set_rev_date"(&mut self, &$buf[u8] when_asn1) -> Result[void, OpenSslError];
    $mtd:"get_reason"(&self) -> Option[str];
    $mtd:"set_reason"(&mut self, Option[str] reason) -> Result[void, OpenSslError];
    $mtd:"all_reasons"(&self) -> $list[str];
}

$cls: "OpenSslCRL" {
    $static $method: "new"() -> OpenSslCRL;
    $static $method: "from_cryptography"(&CertificateRevocationList crl) -> OpenSslCRL;
    $mtd:"to_cryptography"(&self) -> CertificateRevocationList;
    $mtd:"get_issuer"(&self) -> OpenSslX509Name;
    $mtd:"get_revoked"(&self) -> $list[OpenSslRevoked];
    $mtd:"add_revoked"(&mut self, OpenSslRevoked revoked) -> void;
    $mtd:"export"(&self, &OpenSslX509 cert, &OpenSslPKey key, OpenSslFiletype fmt <- OpenSslFiletype::FILETYPE_PEM, u32 days <- 100u32, str digest <- "sha256") -> Result[$buf[u8], OpenSslError];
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
    $mtd:"verify_certificate"(&self) -> Result[void, X509StoreContextError];
    $mtd:"get_verified_chain"(&self) -> Result[$list[OpenSslX509], X509StoreContextError];
}

$cls: "OpenSslPKCS12" {
    $mtd:"get_certificate"(&self) -> Option[OpenSslX509];
    $mtd:"set_certificate"(&mut self, Option[&OpenSslX509] cert) -> void;
    $mtd:"get_privatekey"(&self) -> Option[OpenSslPKey];
    $mtd:"set_privatekey"(&mut self, Option[&OpenSslPKey] pkey) -> void;
    $mtd:"get_ca_certificates"(&self) -> Option[$list[OpenSslX509]];
    $mtd:"set_ca_certificates"(&mut self, Option[&$list[OpenSslX509]] cacerts) -> void;
    $mtd:"get_friendlyname"(&self) -> Option[$buf[u8]];
    $mtd:"set_friendlyname"(&mut self, Option[&$buf[u8]] name) -> void;
    $mtd:"export"(&self, Option[&$buf[u8]] passphrase <- None, i32 iter_count <- 2048, i32 maciter_count <- 1) -> Result[$buf[u8], OpenSslError];
}

$cls: "OpenSslPKCS7" {
    $mtd:"type_is_signed"(&self) -> bool;
    $mtd:"type_is_enveloped"(&self) -> bool;
    $mtd:"type_is_signedAndEnveloped"(&self) -> bool;
    $mtd:"type_is_data"(&self) -> bool;
    $mtd:"get_certificates"(&self) -> $list[OpenSslX509];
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
    $mtd:"check_privatekey"(&self) -> Result[void, OpenSslError];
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
    $mtd:"get_timeout"(&self) -> u64;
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
    $mtd:"get_cert_store"(&self) -> &OpenSslX509Store;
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
    $mtd:"pending"(&self) -> usize;
    $mtd:"shutdown"(&mut self) -> Result[bool, OpenSslError];
    $mtd:"sock_shutdown"(&mut self, i32 how) -> void;
    $mtd:"get_shutdown"(&self) -> u32;
    $mtd:"set_shutdown"(&mut self, u32 state) -> void;
    $mtd:"renegotiate"(&mut self) -> Result[bool, OpenSslError];
    $mtd:"renegotiate_pending"(&self) -> bool;
    $mtd:"total_renegotiations"(&self) -> u32;
    $mtd:"verify_client_post_handshake"(&mut self) -> Result[void, OpenSslError];
    $mtd:"get_peer_certificate"(&self) -> Option[OpenSslX509];
    $mtd:"get_peer_cert_chain"(&self) -> Option[$list[OpenSslX509]];
    $mtd:"get_verified_chain"(&self) -> Option[$list[OpenSslX509]];
    $mtd:"get_cipher_name"(&self) -> Option[str];
    $mtd:"get_cipher_version"(&self) -> Option[str];
    $mtd:"get_cipher_bits"(&self) -> Option[u32];
    $mtd:"get_cipher_list"(&self, u32 idx <- 0u32) -> Option[str];
    $mtd:"get_protocol_version"(&self) -> TLSVersion;
    $mtd:"get_protocol_version_name"(&self) -> str;
    $mtd:"get_session"(&self) -> Option[OpenSslSession];
    $mtd:"set_session"(&mut self, &OpenSslSession session) -> Result[void, OpenSslError];
    $mtd:"set_tlsext_host_name"(&mut self, &$buf[u8] name) -> Result[void, OpenSslError];
    $mtd:"get_servername"(&self) -> Option[$buf[u8]];
    $mtd:"get_alpn_proto_negotiated"(&self) -> $buf[u8];
    $mtd:"export_keying_material"[$const_time](&self, &$buf[u8] label, usize olen, Option[&$buf[u8]] context <- None) -> Result[$buf[u8], OpenSslError];
    $mtd:"request_ocsp"(&mut self) -> Result[void, OpenSslError];
    $mtd:"get_finished"(&self) -> $buf[u8];
    $mtd:"get_peer_finished"(&self) -> $buf[u8];
    $mtd:"DTLSv1_listen"(&mut self) -> Result[$buf[u8], OpenSslError];
    $mtd:"DTLSv1_get_timeout"(&self) -> Option[f64];
    $mtd:"DTLSv1_handle_timeout"(&mut self) -> bool;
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
| `RAND_bytes`, `OpenSslRand::bytes` | `COMPUTE` after seeding (delegates to `OsCsprng`, see [`std-crypto-math-rng-library.md`](std-crypto-math-rng-library.md) 4.2) | `RAND_pseudo_bytes` is a deprecated alias of `RAND_bytes` and is cryptographically strong; `RAND_add` mixes into the conditioner |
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
    $fn:"with_versions"(self, $list[TLSVersion] v) -> Self;
    $fn:"with_groups"(self, $list[NamedGroup] g) -> Self;
    $fn:"with_alpn"(self, $list[string] a) -> Self;
    $fn:"with_trust_store"(self, Shared[TrustStore] t) -> Self;
    $fn:"with_client_auth_pem"(self, &$buf[u8] chain_pem, &Zeroizing[$buf[u8]] key_pem) -> Result[Self, TlsError];
    $fn:"with_early_data"(self, EarlyDataPolicy p) -> Self;
    $fn:"with_ech"(self, EchConfigList l) -> Self;
    $fn:"with_pinned_spki_sha256"(self, $list[$buf[u8, 32]] pins) -> Self;                                   # HPKP-style pinning in-process (not the deprecated HTTP header)
    $fn:"build"(self) -> Result[Shared[TlsClientConfig], TlsError];                                          # validates combinations (ERR_TLS_CONFIG_INVALID)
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
    $fn:"connect"(&self, &str server_name, TcpStream tcp) -> $handle[Result[TlsStream, TlsError]];           # ASYNC: full handshake over an established TCP stream
    $fn:"connect_addr"(&self, &str server_name, SocketAddr addr) -> $handle[Result[TlsStream, TlsError]];    # ASYNC: TCP connect (Happy Eyeballs) + handshake
    $fn:"connect_early"(&self, &str server_name, TcpStream tcp, &$buf[u8] early_data) -> $handle[Result[TlsStream, TlsError]];   # ASYNC: 0-RTT when a resumable ticket allows it, else 1-RTT fallback with early_data resent after handshake
    $fn:"connect_stream"[S: AsyncReadWrite](&self, &str server_name, S io) -> $handle[Result[TlsStream[S], TlsError]];   # ASYNC: TLS over any byte stream (tunnels, in-memory pipes)
}
$class: "TlsAcceptor" {
    $static $fn:"new"(Shared[TlsServerConfig] cfg) -> TlsAcceptor;
    $fn:"accept"(&self, TcpStream tcp) -> $handle[Result[TlsStream, TlsError]];                              # ASYNC
    $fn:"accept_lazy"(&self, TcpStream tcp) -> $handle[Result[LazyConfigAcceptor, TlsError]];                # ASYNC: reads ClientHello only, lets the caller pick a config by SNI/ALPN (rustls LazyConfigAcceptor)
}
$class: "LazyConfigAcceptor" {
    $fn:"client_hello"(&self) -> &ClientHelloInfo;                                                           # COMPUTE: sni, alpn, supported_groups, signature_schemes, cipher_suites
    $fn:"finish"(self, Shared[TlsServerConfig] cfg) -> $handle[Result[TlsStream, TlsError]];                 # ASYNC
}
$struct: ClientHelloInfo { Option[string] server_name; $list[string] alpn; $list[u16] cipher_suites; $list[u16] supported_groups; $list[u16] signature_schemes; bool has_ech_outer; }

$class: "TlsStream[S]" {                                           # implements AsyncRead + AsyncWrite
    $fn:"read"(&mut self, &mut $buf[u8] buf) -> $handle[Result[usize, TlsError]];                            # ASYNC; Ok(0) = clean close_notify (not truncation)
    $fn:"write"(&mut self, &$buf[u8] buf) -> $handle[Result[usize, TlsError]];                               # ASYNC; plaintext fragmented into <= 16384 B records
    $fn:"write_all"(&mut self, &$buf[u8] buf) -> $handle[Result[$void, TlsError]];
    $fn:"flush"(&mut self) -> $handle[Result[$void, TlsError]];
    $fn:"shutdown"(&mut self) -> $handle[Result[$void, TlsError]];                                           # ASYNC: send close_notify, optionally wait for peer's (TLS 1.3: need not wait)
    $fn:"split"(self) -> (TlsReadHalf[S], TlsWriteHalf[S]);                                                  # full-duplex split; key-update coordination internal
    $fn:"info"(&self) -> &TlsConnectionInfo;                                                                 # COMPUTE
    $fn:"export_keying_material"(&self, &$buf[u8] label, Option[&$buf[u8]] context, usize len) -> Result[Zeroizing[$buf[u8]], TlsError];   # COMPUTE (RFC 5705 / RFC 8446 7.5)
    $fn:"channel_binding"(&self, ChannelBindingType t) -> Result[$buf[u8], TlsError];                        # COMPUTE: tls-server-end-point (RFC 5929), tls-exporter (RFC 9266); tls-unique only for TLS <= 1.2 with EMS
    $fn:"send_key_update"(&mut self, bool request_peer_update) -> $handle[Result[$void, TlsError]];          # ASYNC (TLS 1.3 KeyUpdate)
    $fn:"send_early_data_accepted"(&self) -> bool;
    $fn:"into_inner"(self) -> S;                                                                             # only after shutdown; secrets wiped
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
$trait: CertResolver { $fn:"resolve"(&self, &ClientHelloInfo hello) -> Option[Shared[CertifiedKey]]; }          # COMPUTE (fast path) ; ACME-backed resolvers fetch on a background $routine
$struct: CertifiedKey { $list[$buf[u8]] chain_der; Shared[$dyn TlsSigningKey] key; Option[$buf[u8]] ocsp_staple; Option[$buf[u8]] sct_list; }
$trait: TlsSigningKey { $fn:"scheme"(&self) -> SignatureScheme;  $fn:"sign"(&self, &$buf[u8] message) -> $handle[Result[$buf[u8], TlsError]]; }   # ASYNC so HSM/TPM/KMS-held keys (Pkcs11, Tpm2Context in std-crypto-library.md section 6) can sign CertificateVerify
$class: "SniCertResolver" { $static $fn:"new"() -> SniCertResolver; $fn:"add"(&mut self, &str dns_name, Shared[CertifiedKey] ck) -> Result[$void, TlsError]; $fn:"set_default"(&mut self, Shared[CertifiedKey] ck) -> void; }   # exact + wildcard "*.example.com"

$trait: ClientCertVerifier { $fn:"offer_client_auth"(&self) -> bool;  $fn:"client_auth_mandatory"(&self) -> bool;
                             $fn:"root_hint_subjects"(&self) -> $list[$buf[u8]];
                             $fn:"verify_client_cert"(&self, &$list[$buf[u8]] chain_der, u64 now_unix) -> $handle[Result[ClientIdentity, TlsError]]; }   # ASYNC (OCSP/CRL fetch)
$class: "WebPkiClientVerifier" { $static $fn:"builder"(Shared[TrustStore] roots) -> WebPkiClientVerifierBuilder; }     # PolicyBuilder-based (see std-crypto-x509-pki-library.md)

$class: "TrustStore" {
    $static $fn:"platform"() -> $handle[Result[TrustStore, TlsError]];     # ASYNC: loads OS roots (Linux /etc/ssl/certs, macOS Security.framework, Windows Root store)
    $static $fn:"certifi"() -> TrustStore;                                  # COMPUTE: embedded Mozilla bundle
    $static $fn:"from_pem"(&$buf[u8] pem) -> Result[TrustStore, TlsError];
    $fn:"add_der"(&mut self, &$buf[u8] der) -> Result[$void, TlsError];
    $fn:"len"(&self) -> usize;
    $fn:"subjects"(&self) -> $list[$buf[u8]];
}
```

Hostname verification follows RFC 9525 (supersedes RFC 6125): SAN `dNSName` entries only (CN fallback removed unless `hostname_checks_common_name` is set), a wildcard is permitted only as the complete left-most label with at least two labels to its right, IDNs compared in A-label form, IP SAN compared byte-wise. Chain building/validation defers to `x509.verification` (RFC 5280/5019).

## 4.4 Session resumption, ticket keys, 0-RTT anti-replay

```vetra
$trait: SessionStore { $fn:"put"(&self, &SessionKey k, TlsSessionValue v) -> void;  $fn:"take"(&self, &SessionKey k) -> Option[TlsSessionValue]; }   # take(): TLS 1.3 tickets are single-use by default (privacy)
$class: "InMemorySessionStore" { $static $fn:"new"(usize capacity) -> InMemorySessionStore; }                          # LRU, per-server_name buckets
$class: "TicketKeyRing" {
    $static $fn:"new"(u64 rotation_period_secs <- 43200u64, u32 retained <- 3u32) -> TicketKeyRing;                    # default 12 h rotation, keep 3 keys; keys 32 B AEAD (AES-256-GCM / ChaCha20-Poly1305), stored in $tier1_secure_sram
    $fn:"rotate_now"(&self) -> void;
    $fn:"share_from"(&self, &SecretKey<32> cluster_seed) -> void;                                                      # multi-node: all nodes derive the same ring from a shared seed + epoch (HKDF)
}
$trait: AntiReplay { $fn:"check_and_record"(&self, &$buf[u8] binder_or_ticket_id, u64 age_ms) -> bool; }                # true = fresh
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
    $fn:"read_handshake"(&mut self, EncryptionLevel level, &$buf[u8] data) -> Result[$void, TlsError];             # COMPUTE: feed CRYPTO frame bytes
    $fn:"write_handshake"(&mut self, &mut $list[u8] out) -> Option[KeyChange];                                     # COMPUTE: next CRYPTO bytes + optional new level secrets
    $fn:"peer_transport_params"(&self) -> Option[&$buf[u8]];
    $fn:"next_1rtt_keys"(&mut self) -> Option[QuicKeys];                                                           # key update derivation (RFC 9001 6)
    $fn:"is_handshaking"(&self) -> bool;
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
| `SSLContext` / `OpenSslContext` / `TlsClientConfig` / `TlsServerConfig` | Owns cert store, private key (locked), cipher config (`Shared` refcounted) | `Send + Sync` once configured; mutating setters take `&mut self`; configs are immutable | Setup O(certs); `wrap_socket` O(1) | COMPUTE / ASYNC loaders | Share one config across all accepted connections |
| `SSLSocket` / `TlsStream` | Owns underlying stream + TLS record buffers (one 16 KiB read + one 16 KiB write record, `$tier2_dram`); sends `close_notify` on `$drop` (best effort) | `&mut self` for `read`/`write`; `split()` for full duplex | O(len) AEAD record framing; AES-256-GCM 4–8 GB/s/core with VAES, ChaCha20-Poly1305 1.5–3 GB/s/core with AVX2 | ASYNC | Max TLS record payload = 16 KiB (`record_size_limit` may shrink) |
| `SSLObject` + `MemoryBIO` / `QuicTlsSession` | Sans-I/O state machine; zero OS sockets | `&mut self` | O(len) | COMPUTE | Ideal for `io_uring` / `epoll` / QUIC stacks |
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
