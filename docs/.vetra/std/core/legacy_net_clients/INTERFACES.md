# legacy_net_clients module: interfaces and conventions

Facade `../legacy_net_clients.vtra`, parts `errors`, `ftp`, `telnet`, `nntp`. Import `$import: $sc::legacy_net_clients;` (roots as for url_tools). Names are `ftp_*`, `telnet_*`, `nntp_*`, `ln_*`, `ERR_LEGACY_*`, `TELNET_*`.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, LegacyNetError]` | status `int64` (provisional E7910 .. E7922), `ln_error_name` | payload enums and generics |
| `FtpClient`, `TelnetClient`, `NntpClient` | parsers and builders over byte ranges; connect and session verbs return `ERR_LEGACY_UNSUPPORTED` | sockets, TLS, classes |
| `parse150/227/229/257` | `ftp_parse_transfer_size`, `ftp_parse_passive_v4`, `ftp_parse_passive_ext`, `ftp_parse_pwd` | none |

Reused: `$sc::mail_protocols` (`mp_smtp_reply` for multi line replies, `mp_ew_decode` for RFC 2047, `mp_pop_body` for dot unstuffing), `$sn::net::http_client::date`.

## Container adapters (part `container`)

Names `legacy_net_clients_container_<record>_encode` and `legacy_net_clients_container_<record>_decode` for reply, command; helpers `legacy_net_clients_container_schema_put` and `legacy_net_clients_container_schema_check`. Encode takes the profile `&ValueLimits`, the fields, a scratch body buffer, the destination, the start bit and `&end`; decode takes the profile, the buffer, the start bit, one out per field (byte and text fields give a slice and `<field>_len`) and `&end`. Statuses are `ERR_VALUE_CONTAINER_*`. Imports are the submodules `$sc::value_container::base::errors`, `::limits`, `::record` (compile with `--root sc=<std/core>`; the tests also need `--root cr=<std/crypto>`).
