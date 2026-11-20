# MAIL PROTOCOLS LIBRARY ($std::mail_protocols)

- **NOTE**: Covers Python `email` (all subpackages), `smtplib`, `imaplib`, `poplib`, `mailbox` (public constants, functions, classes only). `smtpd` (removed in Python 3.12) is out of scope; see decisions.
- **NOTE**: Snake_case, no dunder names. Message model, parsing, formatting, policy and mailbox formats are `COMPUTE` (file-backed mailbox and network client calls are `ASYNC`, returning `$handle[Result[T, MailError]]`, shown awaited below). TLS is `SYNC-GATE` through `ssl_tls`.

## 1. Purpose and dependencies

| Dependency | Use |
| :--- | :--- |
| `net` | TCP sockets for SMTP/IMAP/POP clients |
| `ssl_tls` | `SMTP_SSL`, STARTTLS, `IMAP4_SSL`, `POP3_SSL`, `SslContext` |
| `encoding` | base64, quoted-printable, uuencode, charset codecs (`email.base64mime`, `email.quoprimime`, `email.charset`) |
| `std-time-library.md` | `parsedate_to_datetime`, `format_datetime`, `Date:` headers |
| `std-fs-library.md` | mailbox files, locking, atomic rename |
| `std-hash-library.md` | `make_msgid` randomness helper, CRAM-MD5/HMAC for SMTP/IMAP/POP authentication |
| `std-regex-library.md` | header and address token scanning |

## 2. Python-to-Vetra mapping: `email`

### 2.1 Constants and enums

| Python | Vetra | Notes |
| :--- | :--- | :--- |
| `email.charset.QP`, `BASE64`, `SHORTEST` | `$const CHARSET_QP`, `CHARSET_BASE64`, `CHARSET_SHORTEST: CharsetEncoding` | transfer encoding selectors |
| `email.charset.CHARSETS`, `ALIASES`, `CODEC_MAP` | `charset_table() -> &[CharsetEntry]`, `charset_aliases() -> &[(str, str)]` | read-only tables |
| `email.policy.compat32`, `default`, `SMTP`, `SMTPUTF8`, `HTTP, strict` | `$const POLICY_COMPAT`, `POLICY_DEFAULT`, `POLICY_SMTP`, `POLICY_SMTPUTF8`, `POLICY_HTTP: MailPolicy`; `POLICY_STRICT` | immutable policy values; `strict` is the name of the policy with `raise_on_defect` on |
| `email.utils` internal tables | not exposed | |
| `email.errors` classes | `MailError` band (section 6) | exceptions map to Result errors; defects map to `MailDefect` enum |
| `email.header` `Header`, `MAXLINELEN` | `$const MAX_LINE_LEN: uint64 = 78` | |
| `email.mime.*` | `MimeKind` enum: `Text`, `Image`, `Audio`, `Application`, `Multipart`, `MessageRfc822`, `NonMultipart` | |

### 2.2 Functions

| Python | Vetra signature | Notes |
| :--- | :--- | :--- |
| `email.message_from_string(s, policy)` | `message_from_str(str s, &MailPolicy policy) -> Result[EmailMessage, MailError]` | |
| `message_from_bytes` | `message_from_bytes(&[uint8] b, &MailPolicy policy) -> Result[EmailMessage, MailError]` | |
| `message_from_file` / `message_from_binary_file` | `message_from_reader[R: Reader](R r, &MailPolicy policy) -> Result[EmailMessage, MailError]` | ASYNC |
| `email.utils.formataddr(pair, charset)` | `format_addr((str, str) pair, str charset) -> str` | |
| `parseaddr(s)` | `parse_addr(str s) -> (str, str)` | `("", "")` on failure |
| `getaddresses(list)` | `get_addresses(&[str] values) -> Vec[(str, str)]` | |
| `parsedate`, `parsedate_tz`, `mktime_tz` | `parse_date(str s) -> Option[DateTuple]`, `parse_date_tz(str s) -> Option[DateTupleTz]`, `mktime_tz(DateTupleTz t) -> int64` | integer only |
| `parsedate_to_datetime(s)` | `parse_date_to_datetime(str s) -> Result[OffsetDateTime, MailError]` | `std-time` type |
| `formatdate(timeval, localtime, usegmt)` | `format_date(Option[int64] unix_secs, bool localtime, bool usegmt) -> str` | RFC 5322 date |
| `format_datetime(dt, usegmt)` | `format_datetime(&OffsetDateTime dt, bool usegmt) -> str` | |
| `localtime(dt)` | `local_time(Option[OffsetDateTime] dt) -> OffsetDateTime` | |
| `make_msgid(idstring, domain)` | `make_msgid(Option[str] idstring, Option[str] domain) -> str` | |
| `quote`, `unquote` | `mail_quote(str s) -> str`, `mail_unquote(str s) -> str` | |
| `decode_rfc2231`, `encode_rfc2231`, `collapse_rfc2231_value` | `decode_rfc2231(str s) -> (Option[str], Option[str], str)`, `encode_rfc2231(str s, Option[str] charset, Option[str] language) -> str`, `collapse_rfc2231_value(...) -> str` | |
| `email.header.decode_header`, `make_header` | `decode_header(str h) -> Vec[(&[uint8], Option[str])]`, `make_header(&[(&[uint8], Option[str])] parts, Option[str] sep) -> MailHeader` | |
| `email.encoders.encode_base64/quopri/7or8bit/noop` | `encode_base64(&mut EmailMessage m)`, `encode_quopri`, `encode_seven_or_eight_bit`, `encode_noop` | in-place payload transfer-encoding |
| `email.charset.add_charset`, `add_alias`, `add_codec` | `charset_add(str name, CharsetEncoding header_enc, CharsetEncoding body_enc, Option[str] codec)`, `charset_add_alias(str alias, str name)`, `charset_add_codec(str charset, str codec)` | process-global table, write-once per name |
| `email.base64mime`: `header_length`, `header_encode`, `body_encode`, `decode`, `decodestring`, `body_decode` | `b64_header_length`, `b64_header_encode`, `b64_body_encode`, `b64_decode` | via `encoding` |
| `email.quoprimime`: `header_check`, `body_check`, `header_length`, `body_length`, `quote`, `unquote`, `header_encode`, `body_encode`, `decode`, `header_decode`, `decodestring` | `qp_header_check`, `qp_body_check`, `qp_header_length`, `qp_body_length`, `qp_quote`, `qp_unquote`, `qp_header_encode`, `qp_body_encode`, `qp_decode`, `qp_header_decode` | |
| `email.iterators.body_line_iterator`, `typed_subpart_iterator`, `walk`, `_structure` | `body_line_iter`, `typed_subpart_iter`, `walk_parts`, `structure_dump(&EmailMessage, &mut Writer, Option[str] maintype)` | |
| `email.contentmanager.raw_data_manager` | `$const RAW_CONTENT_MANAGER: ContentManager` | |
| `email.headerregistry` helpers | see section 2.3 | |
| `email.generator.*`, `email.parser.*` | see classes | |

### 2.3 Classes

```vetra
$class: "EmailMessage" {                    # email.message.EmailMessage (and legacy Message via compat policy)
    $fn:"new"(&MailPolicy policy) -> EmailMessage;
    $method: "as_string"(bool unixfrom, int64 maxheaderlen, &MailPolicy policy) -> str;      # str(msg)
    $method: "as_bytes"(bool unixfrom, &MailPolicy policy) -> Vec[uint8];
    $method: "is_multipart"() -> bool;
    $method: "set_unixfrom"(str s);   $method: "get_unixfrom"() -> Option[str];
    $method: "attach"(EmailMessage payload) -> Result[void, MailError];
    $method: "get_payload"(Option[int64] i, bool decode) -> Result[MailPayload, MailError];
    $method: "set_payload"(MailPayload p, Option[str] charset);
    $method: "set_charset"(Option[str] cs);   $method: "get_charset"() -> Option[Charset];
    $method: "len"() -> uint64;                  # number of headers
    $method: "contains"(str name) -> bool;       # in
    $method: "get_header"(str name) -> Option[MailHeaderValue];     # msg[name]
    $method: "set_header"(str name, str value);                      # replaces; add_header semantic via add
    $method: "del_header"(str name);
    $method: "keys"() -> Vec[str];  $method: "values"() -> Vec[MailHeaderValue];  $method: "items"() -> Vec[(str, MailHeaderValue)];
    $method: "get_all"(str name) -> Vec[MailHeaderValue];
    $method: "add_header"(str name, str value, &[(str, str)] params);
    $method: "replace_header"(str name, str value) -> Result[void, MailError];
    $method: "get_content_type"() -> str;   $method: "get_content_maintype"() -> str;   $method: "get_content_subtype"() -> str;
    $method: "get_default_type"() -> str;   $method: "set_default_type"(str t);
    $method: "get_params"(str header) -> Vec[(str, str)];   $method: "get_param"(str name, str header) -> Option[str];
    $method: "set_param"(str name, str value, str header);  $method: "del_param"(str name, str header);
    $method: "set_type"(str t, str header);
    $method: "get_filename"() -> Option[str];  $method: "get_boundary"() -> Option[str];  $method: "set_boundary"(str b) -> Result[void, MailError];
    $method: "get_content_charset"() -> Option[str];  $method: "get_charsets"() -> Vec[Option[str]];
    $method: "get_content_disposition"() -> Option[str];
    $method: "walk"() -> MailPartIter;
    $method: "get_body"(&[str] preferencelist) -> Option[EmailMessage];
    $method: "iter_attachments"() -> MailPartIter;  $method: "iter_parts"() -> MailPartIter;
    $method: "get_content"(&ContentManager cm) -> Result[MailContent, MailError];
    $method: "set_content"(MailContent c, &ContentManager cm) -> Result[void, MailError];
    $method: "make_related"(Option[str] boundary);  $method: "make_alternative"(...);  $method: "make_mixed"(...);
    $method: "add_related"(MailContent c);  $method: "add_alternative"(MailContent c);  $method: "add_attachment"(MailContent c);
    $method: "clear"();  $method: "clear_content"();
    $method: "is_attachment"() -> bool;
    $method: "preamble"() -> Option[str];  $method: "epilogue"() -> Option[str];  $method: "defects"() -> &[MailDefect];
    $method: "policy"() -> &MailPolicy;
}
$class: "MimePart" {            # MIMEPart; EmailMessage adds the MIME-Version header and Content-* defaults
    # same methods as EmailMessage without MIME-Version enforcement
}
$class: "MimeBuilder" {         # factory for MIMEBase, MIMEText, MIMEImage, MIMEAudio, MIMEApplication, MIMEMultipart, MIMEMessage, MIMENonMultipart
    $fn:"base"(str maintype, str subtype, &[(str, str)] params) -> EmailMessage;
    $fn:"text"(str text, str subtype, str charset) -> EmailMessage;
    $fn:"image"(&[uint8] data, Option[str] subtype, &[(str, str)] params) -> Result[EmailMessage, MailError];   # sniffs type via imghdr-equivalent magic when None
    $fn:"audio"(&[uint8] data, Option[str] subtype, &[(str, str)] params) -> Result[EmailMessage, MailError];
    $fn:"application"(&[uint8] data, str subtype, &[(str, str)] params) -> EmailMessage;
    $fn:"multipart"(str subtype, Option[str] boundary, &[EmailMessage] parts, &[(str, str)] params) -> EmailMessage;
    $fn:"message"(EmailMessage m, str subtype) -> EmailMessage;
}
$class: "MailParser" {          # Parser, BytesParser, HeaderParser, BytesHeaderParser
    $fn:"new"(&MailPolicy policy, bool headers_only) -> MailParser;
    $method: "parse_str"(str s) -> Result[EmailMessage, MailError];
    $method: "parse_bytes"(&[uint8] b) -> Result[EmailMessage, MailError];
    $method: "parse_reader"[R: Reader](R r) -> Result[EmailMessage, MailError];
}
$class: "MailFeedParser" {      # FeedParser, BytesFeedParser
    $fn:"new"(&MailPolicy policy) -> MailFeedParser;
    $method: "feed"(&[uint8] chunk) -> Result[void, MailError];
    $method: "close"() -> Result[EmailMessage, MailError];
}
$class: "MailGenerator" {       # Generator, BytesGenerator, DecodedGenerator
    $fn:"new"[W: Writer](W out, bool mangle_from, Option[int64] maxheaderlen, &MailPolicy policy, bool binary, Option[str] fmt) -> MailGenerator;
    $method: "flatten"(&EmailMessage m, bool unixfrom, Option[str] linesep) -> Result[void, MailError];
    $method: "clone"[W: Writer](W out) -> MailGenerator;
    $method: "write"(str s);
}
$class: "MailPolicy" {          # Policy, Compat32, EmailPolicy, and the constants above
    $fn:"new_default"() -> MailPolicy;   $fn:"new_compat"() -> MailPolicy;
    $method: "clone_with"(&[(str, MailPolicyValue)] overrides) -> MailPolicy;       # policy.clone(**kw)
    $method: "max_line_length"() -> Option[uint64];  $method: "linesep"() -> str;  $method: "cte_type"() -> str;
    $method: "raise_on_defect"() -> bool;  $method: "mangle_from"() -> bool;  $method: "message_factory"() -> MailMessageFactory;
    $method: "utf8"() -> bool;  $method: "refold_source"() -> str;  $method: "header_factory"() -> &HeaderRegistry;  $method: "content_manager"() -> &ContentManager;
    $method: "handle_defect"(&EmailMessage m, MailDefect d) -> Result[void, MailError];
    $method: "register_defect"(&EmailMessage m, MailDefect d);
    $method: "header_max_count"(str name) -> Option[uint64];
    $method: "header_source_parse"(&[str] sourcelines) -> (str, str);
    $method: "header_store_parse"(str name, str value) -> (str, str);
    $method: "header_fetch_parse"(str name, str value) -> str;
    $method: "fold"(str name, str value) -> str;   $method: "fold_binary"(str name, str value) -> Vec[uint8];
}
$class: "HeaderRegistry" {      # email.headerregistry.HeaderRegistry and header value classes
    $fn:"new"(bool use_default_map) -> HeaderRegistry;
    $method: "map_to_type"(str name, HeaderKind k);
    $method: "make"(str name, str value) -> MailHeaderValue;
}
# Header value kinds (BaseHeader, UnstructuredHeader, DateHeader, AddressHeader, SingleAddressHeader, MIMEVersionHeader, ParameterizedMIMEHeader, ContentTypeHeader, ContentDispositionHeader, ContentTransferEncodingHeader, MessageIDHeader):
$enum: "HeaderKind" { Base, Unstructured, Date, Address, SingleAddress, MimeVersion, ParameterizedMime, ContentType, ContentDisposition, ContentTransferEncoding, MessageId }
$class: "MailHeaderValue" {     # BaseHeader surface; typed accessors
    $method: "name"() -> str;  $method: "to_str"() -> str;  $method: "defects"() -> &[MailDefect];  $method: "max_count"() -> Option[uint64];
    $method: "datetime"() -> Option[OffsetDateTime];                      # DateHeader
    $method: "groups"() -> &[MailAddressGroup];  $method: "addresses"() -> &[MailAddress];       # AddressHeader
    $method: "version"() -> Option[str];  $method: "major"() -> Option[uint32];  $method: "minor"() -> Option[uint32];                       # MIMEVersionHeader
    $method: "params"() -> &[(str, str)];  $method: "maintype"() -> str;  $method: "subtype"() -> str;  $method: "content_type"() -> str;         # Content-Type
    $method: "content_disposition"() -> Option[str];  $method: "cte"() -> str;                                                                # Disposition / CTE
}
$class: "MailAddress" {         # email.headerregistry.Address
    $fn:"new"(str display_name, str username, str domain, Option[str] addr_spec) -> Result[MailAddress, MailError];
    $method: "display_name"() -> str;  $method: "username"() -> str;  $method: "domain"() -> str;  $method: "addr_spec"() -> str;  $method: "to_str"() -> str;
}
$class: "MailAddressGroup" {    # Group
    $fn:"new"(Option[str] display_name, &[MailAddress] addresses) -> MailAddressGroup;
    $method: "display_name"() -> Option[str];  $method: "addresses"() -> &[MailAddress];  $method: "to_str"() -> str;
}
$class: "ContentManager" {      # email.contentmanager.ContentManager
    $fn:"new"() -> ContentManager;
    $method: "add_get_handler"(str key, Fn(&EmailMessage) -> MailContent h);
    $method: "add_set_handler"(str type_name, Fn(&mut EmailMessage, MailContent) h);
    $method: "get_content"(&EmailMessage m) -> Result[MailContent, MailError];
    $method: "set_content"(&mut EmailMessage m, MailContent c, &[(str, str)] params) -> Result[void, MailError];
}
$class: "Charset" {             # email.charset.Charset
    $fn:"new"(str input_charset) -> Charset;
    $method: "input_charset"() -> str;  $method: "output_charset"() -> str;  $method: "input_codec"() -> Option[str];  $method: "output_codec"() -> Option[str];
    $method: "header_encoding"() -> CharsetEncoding;  $method: "body_encoding"() -> CharsetEncoding;
    $method: "get_body_encoding"() -> str;  $method: "get_output_charset"() -> str;
    $method: "header_encode"(str s) -> str;  $method: "header_encode_lines"(str s, uint64 maxlengths) -> Vec[str];  $method: "body_encode"(str s) -> str;
    $method: "to_splittable"(str s) -> &[uint8];  $method: "from_splittable"(&[uint8] b, bool to_output) -> str;  $method: "convert"(str s) -> str;
}
$class: "MailHeader" {          # email.header.Header
    $fn:"new"(Option[str] s, Option[Charset] charset, uint64 maxlinelen, Option[str] header_name, str continuation_ws, bool errors_strict) -> MailHeader;
    $method: "append"(str s, Option[Charset] charset) -> Result[void, MailError];
    $method: "encode"(str splitchars, Option[uint64] maxlinelen, str linesep) -> str;
    $method: "to_str"() -> str;
}
```

`MailDefect` enum (email.errors defect classes): `NoBoundaryInMultipart`, `StartBoundaryNotFound`, `CloseBoundaryNotFound`, `FirstHeaderLineIsContinuation`, `MisplacedEnvelopeHeader`, `MissingHeaderBodySeparator`, `MultipartInvariantViolation`, `InvalidMultipartContentTransferEncoding`, `UndecodableBytes`, `InvalidBase64Padding`, `InvalidBase64Characters`, `InvalidBase64Length`, `InvalidDateDefect`, `NonPrintableDefect`, `ObsoleteHeaderDefect`, `NonASCIILocalPartDefect`, `InvalidHeaderDefect`, `HeaderMissingRequiredValue`, `HeaderParseError`.

## 3. Python-to-Vetra mapping: `smtplib`

| Python | Vetra | Notes |
| :--- | :--- | :--- |
| `SMTP_PORT`, `SMTP_SSL_PORT`, `CRLF`, `bCRLF`, `LMTP_PORT` | `$const SMTP_PORT: uint16 = 25`, `SMTP_SSL_PORT = 465`, `LMTP_PORT = 2003`, `SMTP_CRLF: &[uint8]` | |
| `quoteaddr`, `quotedata` | `smtp_quote_addr(str a) -> str`, `smtp_quote_data(str d) -> str` | dot-stuffing and CRLF normalise |
| `SMTP` | `$class "SmtpClient"` | methods below |
| `SMTP_SSL` | `SmtpClient::connect_tls(...)` | implicit TLS |
| `LMTP` | `SmtpClient::connect_lmtp(...)` | LMTP and Unix socket path |

```vetra
$class: "SmtpClient" {
    $fn:"connect"(str host, uint16 port, Option[str] local_hostname, Option[Duration] timeout, Option[SocketAddr] source) -> Result[SmtpClient, MailError];
    $fn:"connect_tls"(str host, uint16 port, Option[str] local_hostname, &SslContext ctx, Option[Duration] timeout) -> Result[SmtpClient, MailError];
    $fn:"connect_lmtp"(str host_or_unix_path, uint16 port, Option[str] local_hostname) -> Result[SmtpClient, MailError];
    $method: "set_debuglevel"(uint8 level);
    $method: "ehlo"(Option[str] name) -> Result[SmtpReply, MailError];   $method: "helo"(Option[str] name) -> Result[SmtpReply, MailError];
    $method: "ehlo_or_helo_if_needed"() -> Result[void, MailError];
    $method: "has_extn"(str name) -> bool;   $method: "esmtp_features"() -> &[(str, str)];  $method: "does_esmtp"() -> bool;
    $method: "starttls"(&SslContext ctx) -> Result[SmtpReply, MailError];
    $method: "login"(str user, str password, Option[str] initial_response_ok) -> Result[SmtpReply, MailError];
    $method: "auth"(str mechanism, Fn(Option[&[uint8]]) -> Option[str] authobject, bool initial_response_ok) -> Result[SmtpReply, MailError];
    $method: "mail"(str sender, &[str] options) -> Result[SmtpReply, MailError];   $method: "rcpt"(str recip, &[str] options) -> Result[SmtpReply, MailError];
    $method: "data"(&[uint8] msg) -> Result[SmtpReply, MailError];
    $method: "send_message"(&EmailMessage msg, Option[str] from_addr, Option[&[str]] to_addrs, &[str] mail_options, &[str] rcpt_options) -> Result[Vec[(str, SmtpReply)], MailError];   # refused recipients
    $method: "sendmail"(str from_addr, &[str] to_addrs, &[uint8] msg, &[str] mail_options, &[str] rcpt_options) -> Result[Vec[(str, SmtpReply)], MailError];
    $method: "verify"(str address) -> Result[SmtpReply, MailError];   $method: "vrfy"(...) ;  $method: "expn"(str address) -> Result[SmtpReply, MailError];
    $method: "help"(Option[str] arg) -> Result[str, MailError];
    $method: "noop"() -> Result[SmtpReply, MailError];  $method: "rset"() -> Result[SmtpReply, MailError];
    $method: "putcmd"(str cmd, str arg) -> Result[void, MailError];  $method: "getreply"() -> Result[SmtpReply, MailError];  $method: "docmd"(str cmd, str arg) -> Result[SmtpReply, MailError];
    $method: "quit"() -> Result[SmtpReply, MailError];   $method: "close"();
}
$struct: "SmtpReply" { uint16 code; str text; }
```

`SMTPException` family maps to `MailError` kinds (section 6): `SmtpServerDisconnected`, `SmtpResponse`, `SmtpSenderRefused`, `SmtpRecipientsRefused`, `SmtpDataError`, `SmtpConnectError`, `SmtpHeloError`, `SmtpAuthentication`, `SmtpNotSupported`.

## 4. Python-to-Vetra mapping: `imaplib`, `poplib`

| Python | Vetra | Notes |
| :--- | :--- | :--- |
| `IMAP4_PORT`, `IMAP4_SSL_PORT` | `$const IMAP_PORT = 143`, `IMAPS_PORT = 993` | |
| `Commands` | `$const IMAP_COMMANDS: &[(str, &[ImapState])]` | command to allowed states |
| `Internaldate2tuple`, `Int2AP`, `ParseFlags`, `Time2Internaldate` | `imap_internaldate_parse(str) -> Option[OffsetDateTime]`, `imap_int_to_ap(uint64) -> str`, `imap_parse_flags(str) -> Vec[str]`, `imap_time_to_internaldate(&OffsetDateTime) -> str` | |
| `IMAP4`, `IMAP4_SSL`, `IMAP4_stream` | `ImapClient::connect`, `ImapClient::connect_tls`, `ImapClient::connect_command(str cmd)` | |
| `POP3_PORT`, `POP3_SSL_PORT`, `CR`, `LF`, `CRLF`, `HAVE_SSL` | `$const POP_PORT = 110`, `POPS_PORT = 995` | `HAVE_SSL` is always true |
| `POP3`, `POP3_SSL` | `PopClient::connect`, `PopClient::connect_tls` | |

```vetra
$enum: "ImapState" { Logout, NonAuth, Auth, Selected }
$class: "ImapClient" {      # IMAP4 methods; each returns (status, data) as ImapResponse
    $fn:"connect"(str host, uint16 port, Option[Duration] timeout) -> Result[ImapClient, MailError];
    $fn:"connect_tls"(str host, uint16 port, &SslContext ctx, Option[Duration] timeout) -> Result[ImapClient, MailError];
    $fn:"connect_command"(str command) -> Result[ImapClient, MailError];
    $method: "state"() -> ImapState;  $method: "capabilities"() -> &[str];  $method: "welcome"() -> str;  $method: "debug"(uint8 level);
    $method: "append"(str mailbox, Option[str] flags, Option[OffsetDateTime] date_time, &[uint8] message) -> Result[ImapResponse, MailError];
    $method: "authenticate"(str mechanism, Fn(&[uint8]) -> Vec[uint8] authobject) -> Result[ImapResponse, MailError];
    $method: "check"() ; $method: "close"() ; $method: "copy"(str message_set, str new_mailbox) ; $method: "create"(str mailbox) ; $method: "delete"(str mailbox);
    $method: "deleteacl"(str mailbox, str who) ; $method: "enable"(str capability) ; $method: "expunge"() ; $method: "fetch"(str message_set, str message_parts) ;
    $method: "getacl"(str mailbox) ; $method: "getannotation"(str mailbox, str entry, str attribute) ; $method: "getquota"(str root) ; $method: "getquotaroot"(str mailbox) ;
    $method: "list"(str directory, str pattern) ; $method: "login"(str user, str password) ; $method: "login_cram_md5"(str user, str password) ; $method: "logout"() ;
    $method: "lsub"(str directory, str pattern) ; $method: "myrights"(str mailbox) ; $method: "namespace"() ; $method: "noop"() ; $method: "partial"(str message_num, str message_part, str start, str length) ;
    $method: "proxyauth"(str user) ; $method: "rename"(str oldmailbox, str newmailbox) ; $method: "search"(Option[str] charset, &[str] criteria) ; $method: "select"(str mailbox, bool readonly) ;
    $method: "setacl"(str mailbox, str who, str what) ; $method: "setannotation"(&[str] args) ; $method: "setquota"(str root, str limits) ; $method: "sort"(str sort_criteria, str charset, &[str] search_criteria) ;
    $method: "starttls"(&SslContext ctx) ; $method: "status"(str mailbox, str names) ; $method: "store"(str message_set, str command, str flags) ; $method: "subscribe"(str mailbox) ;
    $method: "thread"(str threading_algorithm, str charset, &[str] search_criteria) ; $method: "uid"(str command, &[str] args) ; $method: "unsubscribe"(str mailbox) ; $method: "unselect"() ;
    $method: "xatom"(str name, &[str] args) ; $method: "idle"() -> Result[ImapIdle, MailError] ; $method: "shutdown"() ; $method: "recent"() ; $method: "response"(str code) ; $method: "read"(uint64 size) ; $method: "readline"() ; $method: "send"(&[uint8] data) ; $method: "open"(...) ; $method: "socket"() -> &Socket;
    # every protocol method above returns Result[ImapResponse, MailError]
}
$struct: "ImapResponse" { str status; Vec[Vec[uint8]] data; }                # status is "OK" | "NO" | "BAD" | "BYE"
$class: "PopClient" {
    $fn:"connect"(str host, uint16 port, Option[Duration] timeout) -> Result[PopClient, MailError];
    $fn:"connect_tls"(str host, uint16 port, &SslContext ctx, Option[Duration] timeout) -> Result[PopClient, MailError];
    $method: "getwelcome"() -> str;  $method: "set_debuglevel"(uint8 level);
    $method: "user"(str user) ; $method: "pass_"(str password) ; $method: "apop"(str user, str password) ; $method: "rpop"(str user) ;
    $method: "stat"() -> Result[(uint64, uint64), MailError];   $method: "list"(Option[uint64] which) -> Result[Vec[(uint64, uint64)], MailError];
    $method: "retr"(uint64 which) -> Result[Vec[str], MailError];   $method: "dele"(uint64 which) ; $method: "noop"() ; $method: "rset"() ; $method: "quit"() ;
    $method: "top"(uint64 which, uint64 howmuch) -> Result[Vec[str], MailError];   $method: "uidl"(Option[uint64] which) ; $method: "utf8"() ;
    $method: "capa"() -> Result[Vec[(str, Vec[str])], MailError];   $method: "stls"(&SslContext ctx) ; $method: "close"();
}
```

IMAP 4 CRAM-MD5/PLAIN and POP APOP use `std-hash` HMAC/MD5 (legacy; flagged in `ssl_tls` weak-algorithm audit). `rpop` is documented but returns `ERR_MAIL_UNSUPPORTED` unless the server advertises it.

## 5. Python-to-Vetra mapping: `mailbox`

| Python | Vetra | Notes |
| :--- | :--- | :--- |
| `Mailbox` (abstract) | `$trait: Mailbox` | `add`, `remove`, `discard`, `set_item`, `get_message`, `get_bytes`, `get_string`, `get_file`, `iter_keys`, `iter_values`, `iter_items`, `contains_key`, `len`, `clear`, `pop`, `popitem`, `update`, `flush`, `lock`, `unlock`, `close` |
| `Maildir`, `mbox`, `MH`, `Babyl`, `MMDF` | `MaildirBox`, `MboxBox`, `MhBox`, `BabylBox`, `MmdfBox` implementing `Mailbox` | formats |
| `Message`, `MaildirMessage`, `mboxMessage`, `MHMessage`, `BabylMessage`, `MMDFMessage` | `MailboxMessage` + format extras | |
| `ExternalClashError`, `FormatError`, `NoSuchMailboxError`, `NotEmptyError` | `ERR_MAIL_BOX_*` | |
| `Error` | `MailError` | |

```vetra
$trait: Mailbox {
    $fn:"add"(&mut self, &MailboxMessage m) -> Result[str, MailError];
    $fn:"remove"(&mut self, str key) -> Result[void, MailError];
    $fn:"discard"(&mut self, str key);
    $fn:"set_item"(&mut self, str key, &MailboxMessage m) -> Result[void, MailError];
    $fn:"get_message"(&self, str key) -> Result[MailboxMessage, MailError];
    $fn:"get_bytes"(&self, str key) -> Result[Vec[uint8], MailError];   $fn:"get_string"(&self, str key) -> Result[str, MailError];
    $fn:"iter_keys"(&self) -> Vec[str];   $fn:"iter_values"(&self) -> Vec[MailboxMessage];   $fn:"iter_items"(&self) -> Vec[(str, MailboxMessage)];
    $fn:"contains_key"(&self, str key) -> bool;   $fn:"len"(&self) -> uint64;   $fn:"clear"(&mut self);
    $fn:"pop"(&mut self, str key) -> Option[MailboxMessage];   $fn:"popitem"(&mut self) -> Option[(str, MailboxMessage)];   $fn:"update"(&mut self, &[(str, MailboxMessage)] items);
    $fn:"flush"(&mut self) -> Result[void, MailError];   $fn:"lock"(&mut self) -> Result[void, MailError];   $fn:"unlock"(&mut self);   $fn:"close"(&mut self);
}
$class: "MaildirBox" {   # also: list_folders, get_folder, add_folder, remove_folder, clean, get_flags/set_flags/add_flag/remove_flag, get_info/set_info, get_subdir/set_subdir, get_date/set_date, colon
    $fn:"open"(str path, bool create) -> Result[MaildirBox, MailError];
    $method: "list_folders"() -> Vec[str];  $method: "get_folder"(str f) -> Result[MaildirBox, MailError];  $method: "add_folder"(str f) -> Result[MaildirBox, MailError];  $method: "remove_folder"(str f) -> Result[void, MailError];  $method: "clean"() -> Result[void, MailError];
}
$class: "MboxBox"  { $fn:"open"(str path, bool create) -> Result[MboxBox, MailError]; }   # from-line mangling per mboxrd
$class: "MhBox"    { $fn:"open"(str path, bool create) -> ...; $method: "list_folders"(); $method: "get_folder"(str); $method: "add_folder"(str); $method: "remove_folder"(str); $method: "get_sequences"() -> Vec[(str, Vec[uint64])]; $method: "set_sequences"(&[(str, Vec[uint64])]); $method: "pack"(); }
$class: "BabylBox" { $fn:"open"(...); $method: "get_labels"() -> Vec[str]; }
$class: "MmdfBox"  { $fn:"open"(...); }
$class: "MailboxMessage" {      # wraps EmailMessage
    $method: "get_subdir"() / "set_subdir"(str) ; "get_flags"() / "set_flags"(str) / "add_flag"(str) / "remove_flag"(str) ; "get_date"() / "set_date"(int64) ; "get_info"() / "set_info"(str) ;   # Maildir
    $method: "get_from"() / "set_from"(str, Option[int64]) ;                                                                                                       # mbox, MMDF
    $method: "get_sequences"() / "set_sequences"(&[str]) / "add_sequence"(str) / "remove_sequence"(str) ;                                                          # MH
    $method: "get_labels"() / "set_labels"(&[str]) / "add_label"(str) / "remove_label"(str) / "get_visible"() / "set_visible"(EmailMessage) / "update_visible"() ;   # Babyl
    $method: "to_format"(MailboxFormat f) -> MailboxMessage;   # message type conversion across formats
}
```

## 6. Error band

Band `MailError`: numbers PENDING (`@error_band("E?????..E?????")`).

| Name | Meaning |
| :--- | :--- |
| `ERR_MAIL_PARSE` | message or header syntax unrecoverable (policy `raise_on_defect`) |
| `ERR_MAIL_HEADER_DEFECT` | header defect surfaced by `handle_defect` |
| `ERR_MAIL_CHARSET` | unknown charset or codec failure |
| `ERR_MAIL_MIME_STRUCTURE` | boundary missing / multipart invariant violated |
| `ERR_MAIL_CONTENT_MANAGER` | no get/set handler for the key |
| `ERR_MAIL_ADDRESS` | invalid address or addr-spec mismatch |
| `ERR_MAIL_UNSUPPORTED` | extension or method not offered by the server |
| `ERR_MAIL_CONNECT` | connection refused or timed out |
| `ERR_MAIL_DISCONNECTED` | server closed unexpectedly |
| `ERR_MAIL_PROTOCOL` | malformed server reply |
| `ERR_MAIL_AUTH` | authentication rejected or no common mechanism |
| `ERR_MAIL_SENDER_REFUSED` | `MAIL FROM` rejected |
| `ERR_MAIL_RECIPIENTS_REFUSED` | all recipients rejected (details carried) |
| `ERR_MAIL_DATA_REFUSED` | `DATA` rejected |
| `ERR_MAIL_TLS` | STARTTLS or handshake failed |
| `ERR_MAIL_IMAP_STATE` | command not valid in the current `ImapState` |
| `ERR_MAIL_IMAP_NO_BAD` | server reply `NO` or `BAD` |
| `ERR_MAIL_POP_ERR` | POP `-ERR` reply |
| `ERR_MAIL_BOX_NOT_FOUND` | mailbox path absent, not created |
| `ERR_MAIL_BOX_FORMAT` | mailbox file corrupt |
| `ERR_MAIL_BOX_NOT_EMPTY` | folder removal with messages |
| `ERR_MAIL_BOX_CLASH` | lock or name collision |
| `ERR_MAIL_BOX_LOCK` | file lock timeout |

## 7. Decisions

| Item | Decision |
| :--- | :--- |
| `smtpd` (`SMTPServer`, `DebuggingServer`, `PureProxy`, `MailmanProxy`, `SMTPChannel`) | removed upstream in 3.12; not provided; a server belongs to the networking server libraries |
| `asyncore`/`asynchat` based clients | not provided; clients are `ASYNC` natively |
| `email.mime` classes as separate types | collapsed into `MimeBuilder` factory returning `EmailMessage` |
| legacy `Message` API (`compat32`) | provided through `POLICY_COMPAT`; no separate type |
| `imaplib.IMAP4.xatom`, `proxyauth`, ACL, quota, annotation | included for parity, rejected with `ERR_MAIL_UNSUPPORTED` when not advertised |
| `mailbox` locking | `fcntl` lock plus dot-lock via `unix_services`; Windows uses `LockFileEx`; failure is `ERR_MAIL_BOX_LOCK` |
| `email.utils.parsedate*` float use | none; all integer |
| `HAVE_SSL`, internal underscore names, `_structure` private alias | not exposed except `structure_dump` |
| plaintext authentication | `login` refuses before TLS unless `allow_plaintext` is set on the client builder |
| POP `rpop`, `apop` | legacy; `apop` MD5 flagged by `ssl_tls` audit |
| error numbers | PENDING registry assignment |

## 8. Examples

```vetra
$var: EmailMessage m <- EmailMessage::new(&POLICY_DEFAULT);
m.set_header("From", "a@example.com");  m.set_header("To", "b@example.org");  m.set_header("Subject", "hi");
m.set_content(MailContent::Text("hello"), &RAW_CONTENT_MANAGER).unwrap();
$var: SmtpClient c <- SmtpClient::connect_tls("mail.example.com", SMTP_SSL_PORT, None, &ctx, None).unwrap();
c.login("a", "secret", None).unwrap();
c.send_message(&m, None, None, [], []).unwrap();
c.quit().unwrap();
```

## 9. Tests

1. Parse/serialise round trip for plain, multipart/alternative, nested message/rfc822, 8bit and base64 bodies.
2. RFC 2047 and RFC 2231 header encode/decode known answers; `format_addr`/`parse_addr`/`get_addresses` with groups and quotes.
3. `parse_date_to_datetime` and `format_date` against fixed strings; obsolete zone names.
4. Policy: each constant's `linesep`, `max_line_length`, `utf8`, `raise_on_defect`; `clone_with`.
5. Defects: every `MailDefect` triggered by a crafted input and observed through `defects()` or `raise_on_defect`.
6. `get_body` preference order; `iter_attachments`; `add_related`/`add_alternative`/`add_attachment` structure.
7. SMTP scripted loopback: EHLO feature parse, STARTTLS, AUTH, dot-stuffing, partial recipient refusal, disconnect handling.
8. IMAP scripted loopback: literal parsing, `fetch`/`uid`/`search`/`idle`, state errors.
9. POP scripted loopback: `stat`/`list`/`retr`/`top`/`uidl`/`capa`.
10. Mailbox: each of five formats add/get/remove/iterate/flush with lock; folder ops on Maildir/MH; cross-format message conversion.

## Container adapters

The unified value container (`docs/conventions/unified-value-container-format.md`) is the common format for sending and storing the messages of this module. Part `container` adds adapters; the public API above is unchanged. Each record is one sequential struct: schema name (text), version (uint 1), then the fields. Decoding verifies the whole value with the limits of the receiver first; wrong schema, wrong field kind, truncation and trailing children are refused. Sealing and encryption use the envelope of the container (`seal_value`, `open_value`, `encrypt_value`, `decrypt_value` in `std/crypto/secure_transport`).

| Functions | Schema | Fields in order |
| :--- | :--- | :--- |
| `mail_protocols_container_message_encode` / `_decode` | `mail_protocols_message` version 1 | sender (text), recipient (text), subject (text), head (bytes), body (bytes) |
| `mail_protocols_container_reply_encode` / `_decode` | `mail_protocols_reply` version 1 | code (uint), text (text) |
