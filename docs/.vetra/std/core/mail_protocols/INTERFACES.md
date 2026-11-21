# mail_protocols module: interfaces and conventions

Facade `../mail_protocols.vtra`, parts `errors`, `addr`, `codec`, `message`, `smtp`, `imap`, `pop`, `mailbox`. Import `$import: $sc::mail_protocols;` (roots as for url_tools). Names are `mp_*`, `ERR_MAIL_*`, `MP_*`.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, MailError]` | status `int64` (provisional E7870 .. E7893), `mp_error_name` | payload enums and generics |
| `EmailMessage`, header values | `HcHeaders` of http_client filled by `mp_message_parse` (folded lines unfolded), ranges for the body | classes |
| `Address`, dates | ranges and integers (`unix`, `tz` minutes) | `OffsetDateTime` |
| `SmtpClient`, `ImapClient`, `PopClient`, `Mailbox` | pure protocol logic (replies, command lines, quoting, tables); connect and session verbs return `ERR_MAIL_UNSUPPORTED` | sockets, TLS, files |

Reused: `$sn::net` (`hc_hdr_*`, `hc_param_get`, `hc_http_date_format`, `hc_days_from_civil`, `hc_month_index`), `$sc::url_tools::quote` (RFC 2231), `$sc::encoding::baseenc` (base64).

## Container adapters (part `container`)

Names `mail_protocols_container_<record>_encode` and `mail_protocols_container_<record>_decode` for message, reply; helpers `mail_protocols_container_schema_put` and `mail_protocols_container_schema_check`. Encode takes the profile `&ValueLimits`, the fields, a scratch body buffer, the destination, the start bit and `&end`; decode takes the profile, the buffer, the start bit, one out per field (byte and text fields give a slice and `<field>_len`) and `&end`. Statuses are `ERR_VALUE_CONTAINER_*`. Imports are the submodules `$sc::value_container::base::errors`, `::limits`, `::record` (compile with `--root sc=<std/core>`; the tests also need `--root cr=<std/crypto>`).
