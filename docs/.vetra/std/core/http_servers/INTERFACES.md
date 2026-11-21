# http_servers module: interfaces and conventions

Facade `../http_servers.vtra`, parts `errors`, `status`, `request`, `cookies`, `wsgi`, `rpc`, `servers`. Import `$import: $sc::http_servers;` (roots as for url_tools). Names are `hs_*`, `ERR_HSRV_*`, `HS_*`.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, HttpServerError]` | status `int64` (provisional E7830 .. E7865), `hs_error_name` | payload enums and generics |
| `BaseHTTPRequestHandler`, `SimpleHTTPRequestHandler` | `HsRequest` ranges, `HsResponse` output cursor, `hs_parse_request`, `hs_send_*`, `hs_translate_path` | classes, streams |
| `Morsel`, `SimpleCookie` | `HsMorsel` (slice fields), `hs_cookie_load`, `hs_morsel_output` | classes |
| `WSGIServer`, `Headers`, `RpcValue` | pull parser events and value writers on `NetOut`; headers are `HcHeaders` of http_client | enums, classes |
| `socketserver` servers and mixins | `HsServer` configuration; bind, serve, shutdown return `ERR_HSRV_NOT_BUILT` (E7865, added to the doc list as the not-implemented error) | sockets |

Reused: `$sn::net` (`hc_status_reason`, `hc_hdr_*`, `hc_http_date_format`, `hc_http_date_parse`), `$sc::url_tools` (`ut_quote`, `ut_unquote`, `ut_guess_type`), `$sc::encoding::baseenc`.

## Container adapters (part `container`)

Names `http_servers_container_<record>_encode` and `http_servers_container_<record>_decode` for request, response; helpers `http_servers_container_schema_put` and `http_servers_container_schema_check`. Encode takes the profile `&ValueLimits`, the fields, a scratch body buffer, the destination, the start bit and `&end`; decode takes the profile, the buffer, the start bit, one out per field (byte and text fields give a slice and `<field>_len`) and `&end`. Statuses are `ERR_VALUE_CONTAINER_*`. Imports are the submodules `$sc::value_container::base::errors`, `::limits`, `::record` (compile with `--root sc=<std/core>`; the tests also need `--root cr=<std/crypto>`).
