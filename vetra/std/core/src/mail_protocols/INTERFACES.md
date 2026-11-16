# mail_protocols module: interfaces and conventions

Facade `../mail_protocols.vtra`, parts `errors`, `addr`, `codec`, `message`, `smtp`, `imap`, `pop`, `mailbox`. Import `$import: $sc::mail_protocols;` (roots as for url_tools). Names are `mp_*`, `ERR_MAIL_*`, `MP_*`.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, MailError]` | status `int64` (provisional E7870 .. E7893), `mp_error_name` | payload enums and generics |
| `EmailMessage`, header values | `HcHeaders` of http_client filled by `mp_message_parse` (folded lines unfolded), ranges for the body | classes |
| `Address`, dates | ranges and integers (`unix`, `tz` minutes) | `OffsetDateTime` |
| `SmtpClient`, `ImapClient`, `PopClient`, `Mailbox` | pure protocol logic (replies, command lines, quoting, tables); connect and session verbs return `ERR_MAIL_UNSUPPORTED` | sockets, TLS, files |

Reused: `$sn::http_client` (`hc_hdr_*`, `hc_param_get`, `hc_http_date_format`, `hc_days_from_civil`, `hc_month_index`), `$sc::url_tools::quote` (RFC 2231), `$sc::encoding::baseenc` (base64).
