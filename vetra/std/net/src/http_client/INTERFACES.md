# http_client module: interfaces and conventions

Facade `../http_client.vtra`, parts `common`, `status`, `url`, `headers`, `message`, `cookie`, `date`, `policy`, `transport`. Import `$import: $sn::http_client;` (compile with `--root sn=<vetra>/std/net/src --root sc=<vetra>/std/core/src --root cr=<vetra>/std/crypto/src`). Language level 1. Names are `hc_*`, `ERR_HTTP_*`, `HC_*`. `policy` uses `$sc::encoding` (Base64) and the `sha1` part of `$cr::hash_kdf`.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, HttpClientError]` (7230 .. 7259) | status `int64`, `hc_error_name` | payload enums and generics |
| `Url`, `HttpResponse`, `CookieStore`, `HttpCache` | `HcUrl` (ranges of the source text), `HcResponse`, `HcJar` (caller tables), `HcCache` (parsed directives) | classes |
| `HttpMethod` enum | `HC_GET` .. `HC_PATCH` constants | enums |
| `HttpClient`, `Session`, `HttpxClient`, `MockTransport`, pools, HTTP/2 and HTTP/3 | none; `hc_connect`, `hc_send`, ... return `ERR_HTTP_NOT_BUILT` (the protocol error 7242) | sockets and TLS |

Every parser works on a byte slice and reports offsets; headers, cookies and the frontier use tables that the caller passes in. No function allocates or touches the network.

Part `client` (language level 9): generics, traits, closures, async and float64 models over in-memory transports; see GAPS.md.
