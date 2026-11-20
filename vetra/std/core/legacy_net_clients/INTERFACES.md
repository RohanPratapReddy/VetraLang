# legacy_net_clients module: interfaces and conventions

Facade `../legacy_net_clients.vtra`, parts `errors`, `ftp`, `telnet`, `nntp`. Import `$import: $sc::legacy_net_clients;` (roots as for url_tools). Names are `ftp_*`, `telnet_*`, `nntp_*`, `ln_*`, `ERR_LEGACY_*`, `TELNET_*`.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, LegacyNetError]` | status `int64` (provisional E7910 .. E7922), `ln_error_name` | payload enums and generics |
| `FtpClient`, `TelnetClient`, `NntpClient` | parsers and builders over byte ranges; connect and session verbs return `ERR_LEGACY_UNSUPPORTED` | sockets, TLS, classes |
| `parse150/227/229/257` | `ftp_parse_transfer_size`, `ftp_parse_passive_v4`, `ftp_parse_passive_ext`, `ftp_parse_pwd` | none |

Reused: `$sc::mail_protocols` (`mp_smtp_reply` for multi line replies, `mp_ew_decode` for RFC 2047, `mp_pop_body` for dot unstuffing), `$sn::net::http_client_date`.
