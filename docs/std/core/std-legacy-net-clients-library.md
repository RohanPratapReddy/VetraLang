# LEGACY NETWORK CLIENTS LIBRARY ($std::legacy_net_clients)

- **NOTE**: Covers Python `ftplib` (supported), `telnetlib` (removed in Python 3.13) and `nntplib` (removed in Python 3.13), public constants, functions, classes only. `telnet` and `nntp` parts are marked **legacy** and provided as thin compatibility clients.
- **NOTE**: Snake_case, no dunder names. Protocol framing and option negotiation are `COMPUTE`; every socket call is `ASYNC`, returning `$handle[Result[T, LegacyNetError]]`, shown awaited below. TLS is `SYNC-GATE` through `ssl_tls`. Plaintext FTP/telnet are blocked by default (`allow_plaintext`).

## 1. Purpose and dependencies

| Dependency | Use |
| :--- | :--- |
| `net` | TCP sockets, passive/active data connections |
| `ssl_tls` | `FtpClient` explicit TLS (`AUTH TLS`, `PROT P`), NNTP over TLS |
| `std-fs-library.md` | file transfer sources and sinks |
| `std-io-library.md` | `Reader`/`Writer` for `retrbinary`/`storbinary` callbacks |
| `std-time-library.md` | timeouts, `MDTM` parse |
| `mail_protocols` | `email` parsing of NNTP articles |

## 2. Python-to-Vetra mapping: `ftplib`

### 2.1 Constants and functions

| Python | Vetra | Notes |
| :--- | :--- | :--- |
| `FTP_PORT`, `MAXLINE`, `MSG_OOB`, `B_CRLF`, `CRLF` | `$const FTP_PORT: uint16 = 21`, `FTP_MAX_LINE: uint64 = 8192`, `FTP_CRLF: &[uint8]` | `MSG_OOB` not exposed (abort uses `ABOR` over the control channel) |
| `all_errors` | `ftp_all_error_kinds() -> &[LegacyNetErrorKind]` | tuple of exception classes becomes the kind list |
| `parse150(resp)` | `ftp_parse_transfer_size(str resp) -> Option[uint64]` | |
| `parse227(resp)` | `ftp_parse_passive_v4(str resp) -> Result[(str, uint16), LegacyNetError]` | |
| `parse229(resp, peer)` | `ftp_parse_passive_ext(str resp, &SocketAddr peer) -> Result[(str, uint16), LegacyNetError]` | |
| `parse257(resp)` | `ftp_parse_pwd(str resp) -> str` | |
| `print_line(line)` | `ftp_print_line(str line)` | writes to stdout |
| `ftpcp(source, sourcename, target, targetname, type)` | `ftp_copy(&mut FtpClient src, str srcname, &mut FtpClient dst, str dstname, FtpType t) -> Result[void, LegacyNetError]` | server-to-server |
| `test()` CLI | out of scope | |

### 2.2 Classes

```vetra
$enum: "FtpType" { Ascii, Image }
$class: "FtpClient" {          # FTP; FTP_TLS is the tls-enabled form (attribute tls_enabled)
    $fn:"new"() -> FtpClient;
    $fn:"connect"(str host, uint16 port, Option[Duration] timeout, Option[SocketAddr] source) -> Result[FtpClient, LegacyNetError];
    $fn:"connect_tls"(str host, uint16 port, &SslContext ctx, Option[Duration] timeout) -> Result[FtpClient, LegacyNetError];    # FTP_TLS
    $method: "getwelcome"() -> str;   $method: "set_debuglevel"(uint8 level);   $method: "set_pasv"(bool on);   $method: "passiveserver"() -> bool;
    $method: "sanitize"(str s) -> str;   $method: "putline"(str line) -> Result[void, LegacyNetError];   $method: "putcmd"(str line) -> Result[void, LegacyNetError];
    $method: "getline"() -> Result[str, LegacyNetError];   $method: "getmultiline"() -> Result[str, LegacyNetError];   $method: "getresp"() -> Result[str, LegacyNetError];
    $method: "voidresp"() -> Result[str, LegacyNetError];   $method: "abort"() -> Result[str, LegacyNetError];
    $method: "sendcmd"(str cmd) -> Result[str, LegacyNetError];   $method: "voidcmd"(str cmd) -> Result[str, LegacyNetError];
    $method: "sendport"(str host, uint16 port) -> Result[str, LegacyNetError];   $method: "sendeprt"(str host, uint16 port) -> Result[str, LegacyNetError];
    $method: "makeport"() -> Result[DataListener, LegacyNetError];   $method: "makepasv"() -> Result[(str, uint16), LegacyNetError];
    $method: "ntransfercmd"(str cmd, Option[uint64] rest) -> Result[(DataStream, Option[uint64]), LegacyNetError];
    $method: "transfercmd"(str cmd, Option[uint64] rest) -> Result[DataStream, LegacyNetError];
    $method: "login"(str user, str passwd, str acct) -> Result[str, LegacyNetError];
    $method: "retrbinary"(str cmd, Fn(&[uint8]) callback, uint64 blocksize, Option[uint64] rest) -> Result[str, LegacyNetError];
    $method: "retrlines"(str cmd, Fn(str) callback) -> Result[str, LegacyNetError];
    $method: "storbinary"[R: Reader](str cmd, R fp, uint64 blocksize, Option[Fn(&[uint8])] callback, Option[uint64] rest) -> Result[str, LegacyNetError];
    $method: "storlines"[R: Reader](str cmd, R fp, Option[Fn(&[uint8])] callback) -> Result[str, LegacyNetError];
    $method: "acct"(str password) -> Result[str, LegacyNetError];
    $method: "nlst"(&[str] args) -> Result[Vec[str], LegacyNetError];   $method: "dir"(&[str] args, Option[Fn(str)] callback) -> Result[void, LegacyNetError];
    $method: "mlsd"(str path, &[str] facts) -> Result[Vec[(str, FtpFacts)], LegacyNetError];
    $method: "rename"(str fromname, str toname) -> Result[str, LegacyNetError];   $method: "delete"(str filename) -> Result[str, LegacyNetError];
    $method: "cwd"(str dirname) -> Result[str, LegacyNetError];   $method: "size"(str filename) -> Result[Option[uint64], LegacyNetError];
    $method: "mkd"(str dirname) -> Result[str, LegacyNetError];   $method: "rmd"(str dirname) -> Result[str, LegacyNetError];   $method: "pwd"() -> Result[str, LegacyNetError];
    $method: "quit"() -> Result[str, LegacyNetError];   $method: "close"();
    $field: "host"() -> str;   $field: "port"() -> uint16;   $field: "timeout"() -> Option[Duration];   $field: "encoding"() -> str;   $field: "trust_server_pasv_ipv4_address"() -> bool;
    # TLS-only (FTP_TLS)
    $method: "auth"() -> Result[str, LegacyNetError];   $method: "ccc"() -> Result[str, LegacyNetError];   $method: "prot_p"() -> Result[str, LegacyNetError];   $method: "prot_c"() -> Result[str, LegacyNetError];
    $field: "tls_enabled"() -> bool;   $field: "ssl_version"() -> TlsVersion;
}
$struct: "FtpFacts" { Option[str] type_; Option[uint64] size; Option[OffsetDateTime] modify; Option[str] perm; Option[str] unix_mode; Option[str] unique; }
```

`FTP` exception classes (`Error`, `error_reply`, `error_temp`, `error_perm`, `error_proto`) map to `LegacyNetErrorKind` values in section 6.

## 3. Python-to-Vetra mapping: `telnetlib` (legacy)

| Python | Vetra | Notes |
| :--- | :--- | :--- |
| `DEBUGLEVEL`, `TELNET_PORT` | `$const TELNET_PORT: uint16 = 23`; debug level on instance | |
| command bytes `IAC`, `DONT`, `DO`, `WONT`, `WILL`, `theNULL`, `SE`, `NOP`, `DM`, `BRK`, `IP`, `AO`, `AYT`, `EC`, `EL`, `GA`, `SB` | `$const TELNET_IAC` ... as `uint8` (`TELNET_NULL` for `theNULL`) | 255, 254, 253, 252, 251, 0, 240 ... 250 |
| option bytes `BINARY`, `ECHO`, `RCP`, `SGA`, `NAMS`, `STATUS`, `TM`, `RCTE`, `NAOL`, `NAOP`, `NAOCRD`, `NAOHTS`, `NAOHTD`, `NAOFFD`, `NAOVTS`, `NAOVTD`, `NAOLFD`, `XASCII`, `LOGOUT`, `BM`, `DET`, `SUPDUP`, `SUPDUPOUTPUT`, `SNDLOC`, `TTYPE`, `EOR`, `TUID`, `OUTMRK`, `TTYLOC`, `VT3270REGIME`, `X3PAD`, `NAWS`, `TSPEED`, `LFLOW`, `LINEMODE`, `XDISPLOC`, `OLD_ENVIRON`, `AUTHENTICATION`, `ENCRYPT`, `NEW_ENVIRON`, `TN3270E`, `XAUTH`, `CHARSET`, `RSP`, `COM_PORT_OPTION`, `SUPPRESS_LOCAL_ECHO`, `TLS`, `KERMIT`, `SEND_URL`, `FORWARD_X`, `PRAGMA_LOGON`, `SSPI_LOGON`, `PRAGMA_HEARTBEAT`, `EXOPL`, `NOOPT` | `$const TELNET_OPT_*: uint8` (for example `TELNET_OPT_ECHO`) | table per IANA assignment |

```vetra
$class: "TelnetClient" {       # Telnet (legacy)
    $fn:"connect"(str host, uint16 port, Option[Duration] timeout, bool allow_plaintext) -> Result[TelnetClient, LegacyNetError];
    $method: "open"(str host, uint16 port, Option[Duration] timeout) -> Result[void, LegacyNetError];
    $method: "msg"(str text);   $method: "set_debuglevel"(uint8 level);   $method: "close"();   $method: "get_socket"() -> &Socket;   $method: "fileno"() -> int32;
    $method: "write"(&[uint8] buffer) -> Result[void, LegacyNetError];       # doubles IAC
    $method: "read_until"(&[uint8] match_, Option[Duration] timeout) -> Result[Vec[uint8], LegacyNetError];
    $method: "read_all"() -> Result[Vec[uint8], LegacyNetError];   $method: "read_some"() -> Result[Vec[uint8], LegacyNetError];
    $method: "read_very_eager"() -> Result[Vec[uint8], LegacyNetError];   $method: "read_eager"() -> ...;   $method: "read_lazy"() -> ...;   $method: "read_very_lazy"() -> ...;
    $method: "read_sb_data"() -> Vec[uint8];   $method: "set_option_negotiation_callback"(Option[Fn(&mut TelnetClient, uint8, uint8)] cb);
    $method: "process_rawq"();   $method: "rawq_getchar"() -> uint8;   $method: "fill_rawq"();
    $method: "sock_avail"() -> bool;   $method: "interact"();   $method: "mt_interact"();   $method: "listener"();
    $method: "expect"(&[Matcher] patterns, Option[Duration] timeout) -> Result[(int64, Option[Match], Vec[uint8]), LegacyNetError];   # Matcher is a byte pattern or Regex from std-regex
    $method: "eof"() -> bool;
}
```

## 4. Python-to-Vetra mapping: `nntplib` (legacy stub)

| Python | Vetra | Notes |
| :--- | :--- | :--- |
| `NNTP_PORT`, `NNTP_SSL_PORT` | `$const NNTP_PORT = 119`, `NNTPS_PORT = 563` | |
| `GroupInfo`, `ArticleInfo` (namedtuples) | `$struct NntpGroupInfo { str group; uint64 last; uint64 first; str flag; }`, `$struct NntpArticleInfo { uint64 number; str message_id; Vec[str] lines; }` | |
| `decode_header(s)` | `nntp_decode_header(str s) -> str` | |
| `NNTP`, `NNTP_SSL` | `NntpClient::connect`, `NntpClient::connect_tls` | |
| exceptions `NNTPError`, `NNTPReplyError`, `NNTPTemporaryError`, `NNTPPermanentError`, `NNTPProtocolError`, `NNTPDataError` | `LegacyNetErrorKind` values | |

```vetra
$class: "NntpClient" {
    $fn:"connect"(str host, uint16 port, Option[str] user, Option[str] password, Option[Duration] timeout) -> Result[NntpClient, LegacyNetError];
    $fn:"connect_tls"(str host, uint16 port, &SslContext ctx, Option[Duration] timeout) -> Result[NntpClient, LegacyNetError];
    $method: "getwelcome"() -> str;   $method: "getcapabilities"() -> Vec[(str, Vec[str])];   $method: "set_debuglevel"(uint8 level);
    $method: "login"(str user, str password, bool usenetrc) -> Result[void, LegacyNetError];   $method: "starttls"(&SslContext ctx) -> Result[void, LegacyNetError];
    $method: "newgroups"(&OffsetDateTime date) -> Result[(str, Vec[NntpGroupInfo]), LegacyNetError];   $method: "newnews"(str group, &OffsetDateTime date) -> Result[(str, Vec[str]), LegacyNetError];
    $method: "list"(Option[str] group_pattern) -> Result[(str, Vec[NntpGroupInfo]), LegacyNetError];   $method: "description"(str group) -> Result[str, LegacyNetError];   $method: "descriptions"(str group_pattern) -> Result[(str, Vec[(str, str)]), LegacyNetError];
    $method: "group"(str name) -> Result[(str, uint64, uint64, uint64, str), LegacyNetError];
    $method: "help"() -> Result[(str, Vec[str]), LegacyNetError];   $method: "stat"(Option[str] message_spec) -> Result[(str, uint64, str), LegacyNetError];
    $method: "next"() ; $method: "last"() ;
    $method: "head"(Option[str] message_spec) ; $method: "body"(Option[str] message_spec, Option[str] file) ; $method: "article"(Option[str] message_spec, Option[str] file) ;
    $method: "slave"() ; $method: "xhdr"(str hdr, str str_, Option[str] file) ; $method: "xover"(uint64 start, uint64 end, Option[str] file) ; $method: "over"(...) ;
    $method: "date"() -> Result[(str, OffsetDateTime), LegacyNetError];
    $method: "post"(&[uint8] data) ; $method: "ihave"(str message_id, &[uint8] data) ; $method: "quit"() ; $method: "close"() ;
    $method: "nntp_version"() -> uint32;   $method: "nntp_implementation"() -> str;
}
```

## 5. Decisions

| Item | Decision |
| :--- | :--- |
| `telnetlib` (removed upstream 3.13) | provided as `TelnetClient`, marked legacy; plaintext requires `allow_plaintext`; recommended replacement is an SSH client (`ssh` library) |
| `nntplib` (removed upstream 3.13) | provided as a stub with the public surface above; methods return `ERR_LEGACY_UNSUPPORTED` until a server fixture exists; `usenetrc` ignored (no `netrc`) |
| `ftplib` plain-text mode | allowed only with `allow_plaintext`; `FtpClient::connect_tls` is the default path |
| `ftplib.test` CLI | out of scope |
| `MSG_OOB` urgent data | `abort()` uses `ABOR` with Telnet IP/SYNCH sequence via `net` urgent-data option when present |
| `trust_server_pasv_ipv4_address` | defaults false: peer address is used |
| `netrc` credential lookup | out of scope (see `user_credentials`) |
| float use | none |
| error numbers | PENDING registry assignment |

## 6. Error band

Band `LegacyNetError`: numbers PENDING (`@error_band("E?????..E?????")`).

| Name | Meaning |
| :--- | :--- |
| `ERR_LEGACY_CONNECT` | connect failed or timed out |
| `ERR_LEGACY_PROTO` | malformed reply (`error_proto`, `NNTPProtocolError`) |
| `ERR_LEGACY_REPLY` | unexpected reply code (`error_reply`) |
| `ERR_LEGACY_TEMP` | 4xx reply (`error_temp`, `NNTPTemporaryError`) |
| `ERR_LEGACY_PERM` | 5xx reply (`error_perm`, `NNTPPermanentError`) |
| `ERR_LEGACY_DATA` | bad data from server (`NNTPDataError`) |
| `ERR_LEGACY_EOF` | connection closed (`EOFError`) |
| `ERR_LEGACY_TLS` | TLS negotiation failed |
| `ERR_LEGACY_PLAINTEXT_DENIED` | `allow_plaintext` not set |
| `ERR_LEGACY_LINE_TOO_LONG` | line above `FTP_MAX_LINE` |
| `ERR_LEGACY_TIMEOUT` | read or write timeout |
| `ERR_LEGACY_UNSUPPORTED` | stubbed or unadvertised command |

## 7. Examples

```vetra
$var: FtpClient f <- FtpClient::connect_tls("ftp.example.com", FTP_PORT, &ctx, None).unwrap();
f.login("anonymous", "", "").unwrap();  f.prot_p().unwrap();
f.retrbinary("RETR file.bin", |chunk| sink.write(chunk), 8192u, None).unwrap();
f.quit().unwrap();
```

## 8. Tests

1. `ftp_parse_*` known answers for 150/227/229/257 replies including malformed ones.
2. Scripted FTP server: passive and active transfer, `retrbinary`/`storbinary`/`retrlines`, `rest` resume, `mlsd` facts, `abort`.
3. FTP TLS: `auth`, `prot_p`, `prot_c`, `ccc`; plaintext refused without `allow_plaintext`.
4. Telnet: IAC doubling, option negotiation callback, `read_until`, `expect`, SB data.
5. NNTP stub: capability parse and `ERR_LEGACY_UNSUPPORTED` for unfixtured commands; `nntp_decode_header` RFC 2047.
6. Error mapping: each 4xx/5xx and EOF to the right `LegacyNetErrorKind`.
7. Timeout and oversize line handling.

## Container adapters

The unified value container (`docs/conventions/unified-value-container-format.md`) is the common format for sending and storing the messages of this module. Part `container` adds adapters; the public API above is unchanged. Each record is one sequential struct: schema name (text), version (uint 1), then the fields. Decoding verifies the whole value with the limits of the receiver first; wrong schema, wrong field kind, truncation and trailing children are refused. Sealing and encryption use the envelope of the container (`seal_value`, `open_value`, `encrypt_value`, `decrypt_value` in `std/crypto/secure_transport`).

| Functions | Schema | Fields in order |
| :--- | :--- | :--- |
| `legacy_net_clients_container_reply_encode` / `_decode` | `legacy_net_clients_reply` version 1 | protocol (uint), code (uint), text (text) |
| `legacy_net_clients_container_command_encode` / `_decode` | `legacy_net_clients_command` version 1 | protocol (uint), verb (text), argument (text) |
