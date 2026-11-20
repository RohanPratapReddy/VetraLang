# url_tools module: interfaces and conventions

Facade `../url_tools.vtra`, parts `errors`, `parse`, `quote`, `request`, `robots`, `mime`, `handlers`. Import `$import: $sc::url_tools;` (compile with `--root sc=<vetra>/std/core --root sn=<vetra>/std/net --root cr=<vetra>/std/crypto --root bt=<vetra>/platform/vdk/lib`). Language level 1. Names are `ut_*`, `ERR_URL_*`, `UT_*`.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, UrlError]` | status `int64` (0 or `ERR_URL_*`, provisional E7800 .. E7829), `ut_error_name` | payload enums and generics |
| `ParseResult`, `SplitResult`, `DefragResult` | `UtParts` (ranges of the source text), `ut_urldefrag` offsets | classes |
| `str` results | caller output slice plus `&uint64 len` | owned strings |
| `RobotFileParser`, `HTTPPasswordMgr`, `MimeTypes` | `UtRobots`, `UtCreds`, `UtGuess` with tables passed by the caller | classes |
| handlers, `OpenerDirector`, `urlopen`, `Browser` | scheme policy and pure helpers; `ut_urlopen` returns `ERR_URL_TRANSPORT`, browser entry points `ERR_URL_BROWSER_NOT_FOUND` | sockets, function values |

Reused: `$sn::net::http_client_url` (`hc_url_parse`, `hc_url_resolve` for `urljoin`), `::policy` (`hc_no_proxy_match`, `hc_redirect_decide`), `::cookie` (`hc_trim_range`), `$sc::encoding::baseenc` (data: URLs). No function allocates or touches the network.
