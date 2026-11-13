# STANDARD HTTP CLIENTS, CONNECTION POOLS & TLS-FINGERPRINT LIBRARY ($std::http, $std::requests, $std::httpx, $std::urllib3, $std::curl_cffi)

- **NOTE**: This specification defines **`$std::http`**, **`$std::requests`** (Python `requests` parity), **`$std::httpx`** (sync/async HTTP/1.1 & HTTP/2 `httpx` parity), **`$std::urllib3`** (`PoolManager`, `ProxyManager`, `Retry`, thread-safe connection pools), and **`$std::curl_cffi`** (browser TLS/JA3/JA4/HTTP/2 fingerprint impersonation & WebSockets), registered natively in **`$default`** (spec `#110`).
- **NOTE**: Reuses TLS/SSL contexts from [`$std::ssl`](../crypto/std-ssl-tls-library.md) and [`$std::openssl`](../crypto/std-ssl-tls-library.md), raw sockets from [`$std::net`](std-net-library.md), structured errors (`E7201`–`E7204`) from [`$std::errors`](../core/std-errors-and-exceptions-library.md), and the `O(1)` Swiss-table connection pool + SIMD zero-copy HTTP frame scanner from [`network-engine.md`](../../engines/network-engine.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$async`, `$self_ref`, `$const_time`). Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

---

# 1. SUB-MODULE ARCHITECTURE

| Sub-Namespace | Python Library | Primary Capabilities | Memory Tier Binding |
| :--- | :--- | :--- | :--- |
| **`$std::requests`** | `requests` | `Session`, `Request`, `PreparedRequest`, `RequestsResponse`, `HTTPAdapter`, `RequestsCookieJar`, Basic/Digest/Proxy auth, auto JSON/charset decode | `$vmem.$tier2_dram` |
| **`$std::httpx`** | `httpx` | `HttpxClient`, `AsyncClient` (`$async`), HTTP/2 multiplexing, `Limits`, `Timeout`, `URL`, `Headers`, `QueryParams`, `WSGITransport`/`ASGITransport`/`MockTransport`, streaming | `$vmem.$tier2_dram` / `$routine` |
| **`$std::urllib3`** | `urllib3` | `PoolManager`, `ProxyManager`, `HTTPConnectionPool`, `HTTPSConnectionPool`, `Retry` exponential backoff, thread-safe pool eviction, multipart encoding | `$vmem.$tier2_dram` |
| **`$std::curl_cffi`** | `curl_cffi` | `BrowserType` impersonation (`chrome*`, `safari*`, `firefox*`, `edge*`), `Ja3Fingerprint`, `Http2Settings`, `ExtraFp` (GREASE/ALPS/Brotli cert), `CurlCffiSession`/`AsyncSession`, `CurlWebsocket` | `$vmem.$tier2_dram` / `$tier1_secure_sram` |

---

# 2. PYTHON `requests` PARITY (`$std::requests`)

```vetra
$struct: RequestsCodes {
    u16 ok <- 200u16;
    u16 created <- 201u16;
    u16 no_content <- 204u16;
    u16 moved_permanently <- 301u16;
    u16 found <- 302u16;
    u16 temporary_redirect <- 307u16;
    u16 permanent_redirect <- 308u16;
    u16 bad_request <- 400u16;
    u16 unauthorized <- 401u16;
    u16 forbidden <- 403u16;
    u16 not_found <- 404u16;
    u16 too_many_requests <- 429u16;
    u16 internal_server_error <- 500u16;
    u16 bad_gateway <- 502u16;
    u16 service_unavailable <- 503u16;
    u16 gateway_timeout <- 504u16;
}

$trait: AuthBase {
    $fn:"apply_auth"(&self, &mut PreparedRequest req) -> void;
}

$cls: "HTTPBasicAuth" $impl AuthBase {
    $static $method: "new"(str username, str password) -> HTTPBasicAuth;
    $mtd:"apply_auth"(&self, &mut PreparedRequest req) -> void;
}

$cls: "HTTPDigestAuth" $impl AuthBase {
    $static $method: "new"(str username, str password) -> HTTPDigestAuth;
    $mtd:"apply_auth"(&self, &mut PreparedRequest req) -> void;
}

$cls: "HTTPProxyAuth" $impl AuthBase {
    $static $method: "new"(str username, str password) -> HTTPProxyAuth;
    $mtd:"apply_auth"(&self, &mut PreparedRequest req) -> void;
}

$cls: "RequestsCookieJar" {
    $static $method: "new"() -> RequestsCookieJar;
    $mtd:"set"(&mut self, str name, str value, Option[str] domain <- None, str path <- "/", bool secure <- false, Option[i64] expires <- None) -> void;
    $mtd:"get"($self_ref, str name, Option[str] default_val <- None, Option[str] domain <- None, Option[str] path <- None) -> Option[str];
    $mtd:"get_dict"($self_ref, Option[str] domain <- None, Option[str] path <- None) -> $dict[str, str];
    $mtd:"clear"(&mut self, Option[str] domain <- None, Option[str] path <- None, Option[str] name <- None) -> void;
    $mtd:"update"(&mut self, &RequestsCookieJar other) -> void;
}

$cls: "Request" {
    $field: str method;
    $field: str url;
    $field: $dict[str, str] headers;
    $field: $dict[str, str] params;
    $field: Option[$buf[u8]] data;
    $field: Option[Any] json;
    $field: Option[RequestsCookieJar] cookies;
    $field: Option[Box[dyn AuthBase]] auth;
    $static $method: "new"(str method, str url) -> Request;
    $mtd:"prepare"($self_ref) -> PreparedRequest;
}

$cls: "PreparedRequest" {
    $field: str method;
    $field: str url;
    $field: $dict[str, str] headers;
    $field: Option[$buf[u8]] body;
    $mtd:"prepare_url"(&mut self, str url, &$dict[str, str] params) -> void;
    $mtd:"prepare_headers"(&mut self, &$dict[str, str] headers) -> void;
    $mtd:"prepare_body"(&mut self, Option[$buf[u8]] data, Option[Any] json) -> void;
    $mtd:"prepare_auth"(&mut self, &dyn AuthBase auth) -> void;
    $mtd:"prepare_cookies"(&mut self, &RequestsCookieJar cookies) -> void;
}

$cls: "RequestsResponse" {
    $field: u16 status_code;
    $field: str reason;
    $field: str url;
    $field: $dict[str, str] headers;
    $field: RequestsCookieJar cookies;
    $field: Option[str] encoding;
    $field: str apparent_encoding;
    $field: f64 elapsed_secs;
    $field: $list[RequestsResponse] history;
    $field: PreparedRequest request;

    $mtd:"ok"($self_ref) -> bool;
    $mtd:"is_redirect"($self_ref) -> bool;
    $mtd:"content"($self_ref) -> $buf[u8];
    $mtd:"text"($self_ref) -> str;
    $mtd:"json"($self_ref) -> Result[Any, RequestException];
    $mtd:"raise_for_status"($self_ref) -> Result[void, HttpStatusError];
    $mtd:"iter_content"(&mut self, usize chunk_size <- 8192usize, bool decode_unicode <- false) -> $list[$buf[u8]];
    $mtd:"iter_lines"(&mut self, usize chunk_size <- 512usize, bool decode_unicode <- true) -> $list[str];
    $mtd:"close"(&mut self) -> void;
}

$cls: "HTTPAdapter" {
    $static $method: "new"(u32 pool_connections <- 10u32, u32 pool_maxsize <- 10u32, Option[Retry] max_retries <- None, bool pool_block <- false) -> HTTPAdapter;
    $mtd:"send"(&mut self, &PreparedRequest request, bool stream <- false, f64 timeout_secs <- 30.0, Option[SSLContext] verify <- None, Option[str] cert <- None, Option[$dict[str, str]] proxies <- None) -> Result[RequestsResponse, RequestException];
    $mtd:"get_connection_with_tls_context"($self_ref, &PreparedRequest request, bool verify <- true) -> Result[HTTPSConnectionPool, RequestException];
    $mtd:"close"(&mut self) -> void;
}

$cls: "Session" {
    $field: $dict[str, str] headers;
    $field: RequestsCookieJar cookies;
    $field: $dict[str, str] proxies;
    $field: $dict[str, str] params;
    $field: bool stream;
    $field: bool trust_env;
    $field: u32 max_redirects;
    $field: Option[SSLContext] ssl_context;

    $static $method: "new"() -> Session;
    $mtd:"mount"(&mut self, str prefix, HTTPAdapter adapter) -> void;
    $mtd:"prepare_request"($self_ref, &Request req) -> PreparedRequest;
    $mtd:"send"(&mut self, &PreparedRequest request, Option[f64] timeout <- None, bool allow_redirects <- true, bool stream <- false) -> Result[RequestsResponse, RequestException];
    $mtd:"request"(&mut self, str method, str url, Option[$dict[str, str]] params <- None, Option[$buf[u8]] data <- None, Option[Any] json <- None, Option[$dict[str, str]] headers <- None, Option[f64] timeout <- None, bool allow_redirects <- true) -> Result[RequestsResponse, RequestException];
    $mtd:"get"(&mut self, str url, Option[$dict[str, str]] params <- None) -> Result[RequestsResponse, RequestException];
    $mtd:"options"(&mut self, str url) -> Result[RequestsResponse, RequestException];
    $mtd:"head"(&mut self, str url) -> Result[RequestsResponse, RequestException];
    $mtd:"post"(&mut self, str url, Option[$buf[u8]] data <- None, Option[Any] json <- None) -> Result[RequestsResponse, RequestException];
    $mtd:"put"(&mut self, str url, Option[$buf[u8]] data <- None, Option[Any] json <- None) -> Result[RequestsResponse, RequestException];
    $mtd:"patch"(&mut self, str url, Option[$buf[u8]] data <- None, Option[Any] json <- None) -> Result[RequestsResponse, RequestException];
    $mtd:"delete"(&mut self, str url) -> Result[RequestsResponse, RequestException];
    $mtd:"close"(&mut self) -> void;
}

$fn:"requests_request"(str method, str url, Option[$dict[str, str]] params <- None, Option[$buf[u8]] data <- None, Option[Any] json <- None, Option[$dict[str, str]] headers <- None, Option[f64] timeout <- None) -> Result[RequestsResponse, RequestException];
$fn:"requests_get"(str url, Option[$dict[str, str]] params <- None, Option[$dict[str, str]] headers <- None, Option[f64] timeout <- None) -> Result[RequestsResponse, RequestException];
$fn:"requests_post"(str url, Option[$buf[u8]] data <- None, Option[Any] json <- None, Option[$dict[str, str]] headers <- None, Option[f64] timeout <- None) -> Result[RequestsResponse, RequestException];
$fn:"requests_put"(str url, Option[$buf[u8]] data <- None, Option[Any] json <- None) -> Result[RequestsResponse, RequestException];
$fn:"requests_patch"(str url, Option[$buf[u8]] data <- None, Option[Any] json <- None) -> Result[RequestsResponse, RequestException];
$fn:"requests_delete"(str url) -> Result[RequestsResponse, RequestException];
$fn:"requests_head"(str url) -> Result[RequestsResponse, RequestException];
$fn:"requests_options"(str url) -> Result[RequestsResponse, RequestException];
```

---

# 3. PYTHON `httpx` PARITY (`$std::httpx`: SYNC & `$async` HTTP/2)

```vetra
$cls: "HttpxURL" {
    $field: str scheme;
    $field: str host;
    $field: Option[u16] port;
    $field: str path;
    $field: str query;
    $field: str fragment;
    $static $method: "new"(str url) -> Result[HttpxURL, RequestException];
    $mtd:"copy_with"($self_ref, Option[str] path <- None, Option[str] query <- None, Option[u16] port <- None) -> HttpxURL;
    $mtd:"join"($self_ref, str relative_url) -> HttpxURL;
    $mtd:"to_str"($self_ref) -> str;
}

$cls: "HttpxHeaders" {
    $static $method: "new"(Option[$dict[str, str]] init <- None) -> HttpxHeaders;
    $mtd:"get"($self_ref, str key, Option[str] default_val <- None) -> Option[str];
    $mtd:"get_list"($self_ref, str key, bool split_commas <- false) -> $list[str];
    $mtd:"set"(&mut self, str key, str value) -> void;
    $mtd:"multi_items"($self_ref) -> $list[(str, str)];
}

$cls: "QueryParams" {
    $static $method: "new"(Option[$dict[str, str]] init <- None) -> QueryParams;
    $mtd:"get"($self_ref, str key) -> Option[str];
    $mtd:"get_list"($self_ref, str key) -> $list[str];
    $mtd:"set"(&mut self, str key, str value) -> QueryParams;
    $mtd:"merge"($self_ref, &QueryParams other) -> QueryParams;
}

$cls: "HttpxCookies" {
    $static $method: "new"() -> HttpxCookies;
    $mtd:"set"(&mut self, str name, str value, str domain <- "", str path <- "/") -> void;
    $mtd:"get"($self_ref, str name, Option[str] domain <- None, Option[str] path <- None) -> Option[str];
    $mtd:"clear"(&mut self) -> void;
}

$struct: HttpxLimits {
    Option[u32] max_connections;
    Option[u32] max_keepalive_connections;
    Option[f64] keepalive_expiry;
}

$struct: HttpxTimeout {
    Option[f64] connect;
    Option[f64] read;
    Option[f64] write;
    Option[f64] pool;
}

$struct: HttpxProxy {
    str url;
    Option[(str, str)] auth;
    Option[HttpxHeaders] headers;
    Option[SSLContext] ssl_context;
}

$trait: HttpxAuth {
    $fn:"auth_flow"(&self, &mut HttpxRequest req) -> void;
}

$cls: "HttpxBasicAuth"  $impl HttpxAuth { $static $method: "new"(str username, str password) -> HttpxBasicAuth; $mtd:"auth_flow"(&self, &mut HttpxRequest req) -> void; }
$cls: "HttpxDigestAuth" $impl HttpxAuth { $static $method: "new"(str username, str password) -> HttpxDigestAuth; $mtd:"auth_flow"(&self, &mut HttpxRequest req) -> void; }
$cls: "NetRCAuth"       $impl HttpxAuth { $static $method: "new"(Option[str] file <- None) -> NetRCAuth; $mtd:"auth_flow"(&self, &mut HttpxRequest req) -> void; }
$cls: "FunctionAuth"    $impl HttpxAuth { $static $method: "new"(fn(&mut HttpxRequest) -> void func) -> FunctionAuth; $mtd:"auth_flow"(&self, &mut HttpxRequest req) -> void; }

$trait: SyncByteStream  { $fn:"iter_bytes"(&mut self) -> $list[$buf[u8]]; $fn:"close"(&mut self) -> void; }
$trait: AsyncByteStream { $async $fn:"aiter_bytes"(&mut self) -> $list[$buf[u8]]; $async $fn:"aclose"(&mut self) -> void; }

$trait: BaseTransport {
    $fn:"handle_request"(&self, &HttpxRequest request) -> Result[HttpxResponse, RequestException];
    $fn:"close"(&mut self) -> void;
}

$trait: AsyncBaseTransport {
    $async $fn:"handle_async_request"(&self, &HttpxRequest request) -> Result[HttpxResponse, RequestException];
    $async $fn:"aclose"(&mut self) -> void;
}

$cls: "HTTPTransport"      $impl BaseTransport      { $static $method: "new"(bool http2 <- false, u32 retries <- 0u32, Option[HttpxLimits] limits <- None, Option[SSLContext] verify <- None) -> HTTPTransport; $mtd:"handle_request"(&self, &HttpxRequest req) -> Result[HttpxResponse, RequestException]; $mtd:"close"(&mut self) -> void; }
$cls: "AsyncHTTPTransport" $impl AsyncBaseTransport { $static $method: "new"(bool http2 <- false, u32 retries <- 0u32, Option[HttpxLimits] limits <- None, Option[SSLContext] verify <- None) -> AsyncHTTPTransport; $async $mtd:"handle_async_request"(&self, &HttpxRequest req) -> Result[HttpxResponse, RequestException]; $async $mtd:"aclose"(&mut self) -> void; }
$cls: "MockTransport"      $impl BaseTransport, AsyncBaseTransport { $static $method: "new"(fn(&HttpxRequest) -> HttpxResponse handler) -> MockTransport; $mtd:"handle_request"(&self, &HttpxRequest req) -> Result[HttpxResponse, RequestException]; $async $mtd:"handle_async_request"(&self, &HttpxRequest req) -> Result[HttpxResponse, RequestException]; $mtd:"close"(&mut self) -> void; $async $mtd:"aclose"(&mut self) -> void; }
$cls: "WSGITransport"      $impl BaseTransport      { $static $method: "new"(Any wsgi_app) -> WSGITransport; $mtd:"handle_request"(&self, &HttpxRequest req) -> Result[HttpxResponse, RequestException]; $mtd:"close"(&mut self) -> void; }
$cls: "ASGITransport"      $impl AsyncBaseTransport { $static $method: "new"(Any asgi_app, str root_path <- "") -> ASGITransport; $async $mtd:"handle_async_request"(&self, &HttpxRequest req) -> Result[HttpxResponse, RequestException]; $async $mtd:"aclose"(&mut self) -> void; }

$cls: "HttpxRequest" {
    $field: str method;
    $field: HttpxURL url;
    $field: HttpxHeaders headers;
    $field: $buf[u8] content;
    $static $method: "new"(str method, str url, Option[HttpxHeaders] headers <- None, Option[$buf[u8]] content <- None) -> Result[HttpxRequest, RequestException];
    $mtd:"read"(&mut self) -> $buf[u8];
    $async $mtd:"aread"(&mut self) -> $buf[u8];
}

$cls: "HttpxResponse" {
    $field: u16 status_code;
    $field: str reason_phrase;
    $field: str http_version;
    $field: HttpxURL url;
    $field: HttpxHeaders headers;
    $field: HttpxCookies cookies;
    $field: bool is_success;
    $field: bool is_error;
    $field: bool is_redirect;
    $field: f64 elapsed_secs;
    $field: $list[HttpxResponse] history;

    $mtd:"read"(&mut self) -> Result[$buf[u8], RequestException];
    $async $mtd:"aread"(&mut self) -> Result[$buf[u8], RequestException];
    $mtd:"text"($self_ref) -> str;
    $mtd:"json"($self_ref) -> Result[Any, RequestException];
    $mtd:"raise_for_status"($self_ref) -> Result[void, HttpStatusError];
    $mtd:"iter_bytes"(&mut self, Option[usize] chunk_size <- None) -> $list[$buf[u8]];
    $mtd:"iter_text"(&mut self, Option[usize] chunk_size <- None) -> $list[str];
    $mtd:"iter_lines"(&mut self) -> $list[str];
    $async $mtd:"aiter_bytes"(&mut self, Option[usize] chunk_size <- None) -> $list[$buf[u8]];
    $async $mtd:"aiter_lines"(&mut self) -> $list[str];
    $mtd:"close"(&mut self) -> void;
    $async $mtd:"aclose"(&mut self) -> void;
}

$cls: "HttpxClient" {
    $static $method: "new"(Option[str] base_url <- None, bool http2 <- false, Option[HttpxTimeout] timeout <- None, Option[HttpxLimits] limits <- None, Option[Box[dyn BaseTransport]] transport <- None, bool follow_redirects <- false) -> HttpxClient;
    $mtd:"build_request"($self_ref, str method, str url, Option[Any] json <- None, Option[QueryParams] params <- None) -> Result[HttpxRequest, RequestException];
    $mtd:"send"(&mut self, &HttpxRequest request, bool stream <- false) -> Result[HttpxResponse, RequestException];
    $mtd:"request"(&mut self, str method, str url, Option[Any] json <- None, Option[QueryParams] params <- None, bool stream <- false) -> Result[HttpxResponse, RequestException];
    $mtd:"get"(&mut self, str url, Option[QueryParams] params <- None) -> Result[HttpxResponse, RequestException];
    $mtd:"post"(&mut self, str url, Option[Any] json <- None, Option[$buf[u8]] content <- None) -> Result[HttpxResponse, RequestException];
    $mtd:"stream"(&mut self, str method, str url) -> Result[HttpxResponse, RequestException];
    $mtd:"close"(&mut self) -> void;
}

$cls: "AsyncClient" {
    $static $method: "new"(Option[str] base_url <- None, bool http2 <- true, Option[HttpxTimeout] timeout <- None, Option[HttpxLimits] limits <- None, Option[Box[dyn AsyncBaseTransport]] transport <- None, bool follow_redirects <- false) -> AsyncClient;
    $async $mtd:"send"(&mut self, &HttpxRequest request, bool stream <- false) -> Result[HttpxResponse, RequestException];
    $async $mtd:"request"(&mut self, str method, str url, Option[Any] json <- None, Option[QueryParams] params <- None, bool stream <- false) -> Result[HttpxResponse, RequestException];
    $async $mtd:"get"(&mut self, str url, Option[QueryParams] params <- None) -> Result[HttpxResponse, RequestException];
    $async $mtd:"post"(&mut self, str url, Option[Any] json <- None, Option[$buf[u8]] content <- None) -> Result[HttpxResponse, RequestException];
    $async $mtd:"put"(&mut self, str url, Option[Any] json <- None) -> Result[HttpxResponse, RequestException];
    $async $mtd:"patch"(&mut self, str url, Option[Any] json <- None) -> Result[HttpxResponse, RequestException];
    $async $mtd:"delete"(&mut self, str url) -> Result[HttpxResponse, RequestException];
    $async $mtd:"stream"(&mut self, str method, str url) -> Result[HttpxResponse, RequestException];
    $async $mtd:"aclose"(&mut self) -> void;
}

$fn:"httpx_request"(str method, str url, Option[HttpxTimeout] timeout <- None, Option[bool] follow_redirects <- None) -> Result[HttpxResponse, RequestException];
$fn:"httpx_get"(str url, Option[QueryParams] params <- None, Option[$dict[str, str]] headers <- None) -> Result[HttpxResponse, RequestException];
$fn:"httpx_post"(str url, Option[Any] json <- None, Option[$buf[u8]] content <- None) -> Result[HttpxResponse, RequestException];
$fn:"httpx_put"(str url, Option[Any] json <- None) -> Result[HttpxResponse, RequestException];
$fn:"httpx_patch"(str url, Option[Any] json <- None) -> Result[HttpxResponse, RequestException];
$fn:"httpx_delete"(str url) -> Result[HttpxResponse, RequestException];
```

---

# 4. PYTHON `urllib3` & `curl_cffi` PARITY (`$std::urllib3`, `$std::curl_cffi`)

```vetra
# ==========================================
# A. urllib3 Thread-Safe Connection Pooling & Retries
# ==========================================
$struct: Urllib3Timeout {
    Option[f64] connect;
    Option[f64] read;
    Option[f64] total;
}

$cls: "Retry" {
    $field: u32 total;
    $field: u32 connect;
    $field: u32 read;
    $field: u32 redirect;
    $field: u32 status;
    $field: f64 backoff_factor;
    $field: f64 backoff_max;
    $field: $list[str] allowed_methods;
    $field: $list[u16] status_forcelist;
    $field: bool respect_retry_after_header;
    $field: bool raise_on_status;

    $static $method: "new"(u32 total <- 10u32, u32 connect <- 3u32, u32 read <- 3u32, f64 backoff_factor <- 0.5, Option[$list[u16]] status_forcelist <- None) -> Retry;
    $mtd:"get_backoff_time"($self_ref) -> f64;
    $mtd:"is_retry"($self_ref, str method, u16 status_code, bool has_retry_after <- false) -> bool;
    $mtd:"increment"($self_ref, Option[str] method <- None, Option[str] url <- None) -> Result[Retry, RequestException];
}

$cls: "BaseHTTPResponse" {
    $field: u16 status;
    $field: str reason;
    $field: $dict[str, str] headers;
    $mtd:"data"($self_ref) -> $buf[u8];
    $mtd:"json"($self_ref) -> Result[Any, RequestException];
}

$cls: "Urllib3HTTPResponse" {
    $field: u16 status;
    $field: str reason;
    $field: $dict[str, str] headers;
    $mtd:"read"(&mut self, Option[usize] amt <- None, bool decode_content <- true) -> $buf[u8];
    $mtd:"stream"(&mut self, usize amt <- 65536usize, bool decode_content <- true) -> $list[$buf[u8]];
    $mtd:"release_conn"(&mut self) -> void;
    $mtd:"drain_conn"(&mut self) -> void;
}

$cls: "RequestField" {
    $static $method: "from_tuples"(str fieldname, str value) -> RequestField;
    $mtd:"make_multipart"(&mut self, Option[str] content_disposition <- None, Option[str] content_type <- None) -> void;
}

$cls: "HTTPConnectionPool" {
    $static $method: "new"(str host, u16 port <- 80u16, u32 maxsize <- 10u32, bool block <- false, Option[Urllib3Timeout] timeout <- None) -> HTTPConnectionPool;
    $mtd:"request"(&mut self, str method, str url, Option[$dict[str, str]] fields <- None, Option[$dict[str, str]] headers <- None, Option[Retry] retries <- None) -> Result[Urllib3HTTPResponse, RequestException];
    $mtd:"close"(&mut self) -> void;
}

$cls: "HTTPSConnectionPool" {
    $static $method: "new"(str host, u16 port <- 443u16, u32 maxsize <- 10u32, Option[SSLContext] ssl_context <- None, Option[str] assert_hostname <- None) -> HTTPSConnectionPool;
    $mtd:"request"(&mut self, str method, str url, Option[$dict[str, str]] fields <- None, Option[$dict[str, str]] headers <- None, Option[Retry] retries <- None) -> Result[Urllib3HTTPResponse, RequestException];
    $mtd:"close"(&mut self) -> void;
}

$cls: "PoolManager" {
    $static $method: "new"(u32 num_pools <- 10u32, Option[SSLContext] ssl_context <- None, Option[Retry] retries <- None) -> PoolManager;
    $mtd:"connection_from_url"(&mut self, str url) -> Result[HTTPSConnectionPool, RequestException];
    $mtd:"request"(&mut self, str method, str url, Option[$dict[str, str]] fields <- None, Option[$buf[u8]] body <- None, Option[$dict[str, str]] headers <- None, bool preload_content <- true) -> Result[Urllib3HTTPResponse, RequestException];
    $mtd:"clear"(&mut self) -> void;
}

$cls: "ProxyManager" {
    $static $method: "new"(str proxy_url, u32 num_pools <- 10u32, Option[$dict[str, str]] proxy_headers <- None, Option[SSLContext] proxy_ssl_context <- None) -> Result[ProxyManager, RequestException];
    $mtd:"request"(&mut self, str method, str url, Option[$dict[str, str]] headers <- None) -> Result[Urllib3HTTPResponse, RequestException];
    $mtd:"clear"(&mut self) -> void;
}

$fn:"encode_multipart_formdata"(&$dict[str, str] fields, Option[str] boundary <- None) -> ($buf[u8], str);
$fn:"make_headers"(bool keep_alive <- false, bool accept_encoding <- false, Option[str] user_agent <- None, Option[str] basic_auth <- None, Option[str] proxy_basic_auth <- None, bool disable_cache <- false) -> $dict[str, str];

# ==========================================
# B. curl_cffi Browser TLS/JA3/HTTP2 Fingerprint Impersonation & WebSockets
# ==========================================
$enum: BrowserType {
    chrome99, chrome100, chrome101, chrome104, chrome107, chrome110, chrome116, chrome119, chrome120, chrome124, chrome131,
    edge99, edge101,
    safari15_3, safari15_5, safari17_0, safari17_2_ios, safari18_0,
    firefox120, firefox133, firefox135
}

$enum: CurlOpt  { TIMEOUT, FOLLOWLOCATION, MAXREDIRS, PROXY, SSLVERSION, HTTPHEADER, JA3, AKAMAI, HTTP2_PSEUDO_HEADER_ORDER }
$enum: CurlInfo { EFFECTIVE_URL, RESPONSE_CODE, TOTAL_TIME, SPEED_DOWNLOAD, PRIMARY_IP, HTTP_VERSION }

$struct: Ja3Fingerprint {
    u16 tls_version;
    $list[u16] ciphers;
    $list[u16] extensions;
    $list[u16] elliptic_curves;
    $list[u8] ec_point_formats;
}

$struct: Http2Settings {
    u32 header_table_size;
    bool enable_push;
    u32 max_concurrent_streams;
    u32 initial_window_size;
    u32 max_frame_size;
    u32 max_header_list_size;
    $list[str] pseudo_header_order;
}

$struct: ExtraFp {
    bool tls_grease;
    bool tls_alps_new;
    bool tls_permute_extensions;
    str cert_compression;              # "brotli" | "zlib" | "zstd" | "none"
    $list[str] sig_algs;
    bool http2_stream_weight_exclusive;
}

$cls: "CurlMime" {
    $static $method: "new"() -> CurlMime;
    $mtd:"addpart"(&mut self, str name, Option[str] content_type <- None, Option[str] filename <- None, Option[$buf[u8]] data <- None) -> void;
}

$cls: "CurlWebsocket" {
    $mtd:"recv"(&mut self) -> Result[($buf[u8], u8), CurlFingerprintError];
    $async $mtd:"arecv"(&mut self) -> Result[($buf[u8], u8), CurlFingerprintError];
    $mtd:"send"(&mut self, &$buf[u8] payload, u8 flags <- 1u8) -> Result[void, CurlFingerprintError];
    $async $mtd:"asend"(&mut self, &$buf[u8] payload, u8 flags <- 1u8) -> Result[void, CurlFingerprintError];
    $mtd:"close"(&mut self, u16 code <- 1000u16, str reason <- "") -> void;
}

$cls: "CurlCffiResponse" {
    $field: u16 status_code;
    $field: str url;
    $field: $dict[str, str] headers;
    $field: $buf[u8] content;
    $field: str text;
    $field: RequestsCookieJar cookies;
    $field: f64 elapsed;
    $mtd:"json"($self_ref) -> Result[Any, RequestException];
    $mtd:"raise_for_status"($self_ref) -> Result[void, HttpStatusError];
}

$cls: "CurlCffiSession" {
    $static $method: "new"(Option[BrowserType] impersonate <- None, Option[Ja3Fingerprint] ja3 <- None, Option[str] akamai <- None, Option[ExtraFp] extra_fp <- None, bool verify <- true) -> CurlCffiSession;
    $mtd:"request"(&mut self, str method, str url, Option[$dict[str, str]] params <- None, Option[$buf[u8]] data <- None, Option[Any] json <- None, Option[$dict[str, str]] headers <- None, Option[CurlMime] multipart <- None, Option[BrowserType] impersonate <- None, Option[f64] timeout <- None) -> Result[CurlCffiResponse, CurlFingerprintError];
    $mtd:"get"(&mut self, str url) -> Result[CurlCffiResponse, CurlFingerprintError];
    $mtd:"post"(&mut self, str url, Option[Any] json <- None) -> Result[CurlCffiResponse, CurlFingerprintError];
    $mtd:"ws_connect"(&mut self, str url) -> Result[CurlWebsocket, CurlFingerprintError];
    $mtd:"close"(&mut self) -> void;
}

$cls: "CurlCffiAsyncSession" {
    $static $method: "new"(Option[BrowserType] impersonate <- None, Option[ExtraFp] extra_fp <- None, u32 max_clients <- 16u32) -> CurlCffiAsyncSession;
    $async $mtd:"request"(&mut self, str method, str url, Option[$dict[str, str]] headers <- None, Option[Any] json <- None, Option[BrowserType] impersonate <- None) -> Result[CurlCffiResponse, CurlFingerprintError];
    $async $mtd:"get"(&mut self, str url) -> Result[CurlCffiResponse, CurlFingerprintError];
    $async $mtd:"post"(&mut self, str url, Option[Any] json <- None) -> Result[CurlCffiResponse, CurlFingerprintError];
    $async $mtd:"ws_connect"(&mut self, str url) -> Result[CurlWebsocket, CurlFingerprintError];
    $async $mtd:"aclose"(&mut self) -> void;
}

$fn:"curl_requests_request"(str method, str url, Option[BrowserType] impersonate <- None, Option[$dict[str, str]] headers <- None) -> Result[CurlCffiResponse, CurlFingerprintError];
$fn:"curl_requests_get"(str url, Option[BrowserType] impersonate <- None) -> Result[CurlCffiResponse, CurlFingerprintError];
$fn:"curl_requests_post"(str url, Option[Any] json <- None, Option[BrowserType] impersonate <- None) -> Result[CurlCffiResponse, CurlFingerprintError];
```

---

# 5. CONNECTION POOL & FINGERPRINT STATE MACHINE (`$stmac`) & COMPLETE `$export`

```vetra
$struct: $state_http_pool_idle      { $id: 0; u32 idle_conns; }
$struct: $state_http_tls_fp_shaped  { $id: 1; str ja3_hash; str akamai_h2_fp; }
$struct: $state_http_inflight       { $id: 2; u32 active_streams; }
$struct: $state_http_retry_backoff  { $id: 3; u32 attempt; f64 sleep_secs; }
$struct: $state_http_closed         { $id: 4; u64 total_requests; }

$stmac: ($name <- "http_client_pool_and_fingerprint_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_http_pool_idle;
    $transition: ($from <- &$state_http_pool_idle, $to <- &$state_http_tls_fp_shaped, $guard <- (impersonate_set == true)) { $current_state <- &$state_http_tls_fp_shaped; }
    $transition: ($from <- &$state_http_tls_fp_shaped, $to <- &$state_http_inflight, $guard <- (tls_handshake_ok == true)) { $current_state <- &$state_http_inflight; }
    $transition: ($from <- &$state_http_inflight, $to <- &$state_http_retry_backoff, $guard <- (retryable_status_or_reset == true)) { $current_state <- &$state_http_retry_backoff; }
    $transition: ($from <- &$state_http_retry_backoff, $to <- &$state_http_inflight, $guard <- (backoff_elapsed == true)) { $current_state <- &$state_http_inflight; }
    $transition: ($from <- &$state_http_inflight, $to <- &$state_http_pool_idle, $guard <- (keepalive_reusable == true)) { $current_state <- &$state_http_pool_idle; }
    $transition: ($from <- &$state_http_pool_idle, $to <- &$state_http_closed, $guard <- (pool_closed == true)) { $current_state <- &$state_http_closed; }
}

$export: {
    RequestsCodes, AuthBase, HTTPBasicAuth, HTTPDigestAuth, HTTPProxyAuth,
    RequestsCookieJar, Request, PreparedRequest, RequestsResponse, HTTPAdapter, Session,
    requests_request, requests_get, requests_post, requests_put, requests_patch, requests_delete, requests_head, requests_options,
    HttpxURL, HttpxHeaders, QueryParams, HttpxCookies, HttpxLimits, HttpxTimeout, HttpxProxy,
    HttpxAuth, HttpxBasicAuth, HttpxDigestAuth, NetRCAuth, FunctionAuth,
    SyncByteStream, AsyncByteStream, BaseTransport, AsyncBaseTransport,
    HTTPTransport, AsyncHTTPTransport, MockTransport, WSGITransport, ASGITransport,
    HttpxRequest, HttpxResponse, HttpxClient, AsyncClient,
    httpx_request, httpx_get, httpx_post, httpx_put, httpx_patch, httpx_delete,
    Urllib3Timeout, Retry, BaseHTTPResponse, Urllib3HTTPResponse, RequestField,
    HTTPConnectionPool, HTTPSConnectionPool, PoolManager, ProxyManager,
    encode_multipart_formdata, make_headers,
    BrowserType, CurlOpt, CurlInfo, Ja3Fingerprint, Http2Settings, ExtraFp,
    CurlMime, CurlWebsocket, CurlCffiResponse, CurlCffiSession, CurlCffiAsyncSession,
    curl_requests_request, curl_requests_get, curl_requests_post,
    $state_http_pool_idle, $state_http_tls_fp_shaped, $state_http_inflight,
    $state_http_retry_backoff, $state_http_closed,
    http_client_pool_and_fingerprint_fsm
};
```

---

# 6. END-TO-END WORKED EXAMPLE

```vetra
at $env:$path::$default <- "std.curl_cffi" get { "CurlCffiSession", "BrowserType" }

$fn:"fetch_with_chrome_tls_fp"(str url) -> Result[Any, RequestException] {
    $var: CurlCffiSession sess <- CurlCffiSession.new(Some(BrowserType::chrome124), None, None, None, true);
    $var: CurlCffiResponse resp <- sess.get(url)?;
    resp.raise_for_status()?;
    $ret resp.json();
}
```

---

# 7. SUPPLEMENTAL REFERENCE: ERROR TAXONOMY, OWNERSHIP, EDGE CASES, CROSS-LANGUAGE MAP & TEST/BENCH GUIDANCE (`$std::requests`, `httpx`, `urllib3`, `curl_cffi`)

## 1. Error Taxonomy (`HttpClientError`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `HttpClientError` -> `@error_band("E7230..E7259")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E7230..E7259")
$enum: HttpClientError : u16 {
    InvalidUrl            = 7230,   # Missing scheme, malformed host/port, or invalid percent-encoding
    ConnectTimeout        = 7231,   # TCP/QUIC connect exceeded HttpxTimeout.connect
    ReadTimeout           = 7232,   # Socket read stalled past HttpxTimeout.read
    WriteTimeout          = 7233,   # Socket write stalled past HttpxTimeout.write
    PoolTimeout           = 7234,   # Connection pool exhausted past HttpxTimeout.pool
    TooManyRedirects      = 7235,   # Redirect hops > max_redirects (default 30)
    HttpStatusError       = 7236,   # 4xx/5xx raised by raise_for_status()
    TlsVerifyError        = 7237,   # Certificate or hostname verification failed
    ProxyError            = 7238,   # CONNECT tunnel or SOCKS5 handshake failed
    DecodeError           = 7239,   # Invalid gzip/br/zstd stream or UTF-8/JSON parse failure
    FingerprintMismatch   = 7240   # Requested JA3/HTTP2 profile unsupported by TLS backend
}
```

## 2. Ownership, Thread-Safety & Complexity

| Type / Class | Ownership & Pool Lifecycle | Thread-Safety | Complexity / Notes |
| :--- | :--- | :--- | :--- |
| `Session` / `HttpxClient` | Owns `PoolManager` / `HTTPTransport` + `Cookies`; closes idle sockets on `$drop` | Thread-safe connection pool; cookie jar synchronized internally | Reuses TCP+TLS+HTTP/2 sessions (amortized 0-RTT/1-RTT) |
| `AsyncClient` / `CurlCffiAsyncSession` | Owns async `$netpoller` pool (`max_clients` / `HttpxLimits`) | `Send`; multiplexes HTTP/2 streams over 1 TLS conn | O(1) stream open on warm H2 connection |
| `RequestsResponse` / `HttpxResponse` | Owns body buffer (or streaming `SyncByteStream` / `AsyncByteStream`) | Immutable once buffered; streaming reader is `&mut self` | Streaming mode is O(1) memory for arbitrary payload sizes |
| `MockTransport` | Owns closure handler; zero network I/O | `Send + Sync` | Deterministic unit testing |

## 3. HTTP Edge Cases & Normative Behaviors

| Case | Required Behavior |
| :--- | :--- |
| Cross-origin `3xx` redirect | Strips `Authorization`, `Proxy-Authorization`, and `Cookie` headers unless explicitly preserved |
| `301`/`302`/`303` vs `307`/`308` | `303` (and `301`/`302` for `POST`) rewrites method to `GET` and drops body; `307`/`308` preserve method and body |
| `Retry` backoff | Retries only idempotent methods (`GET`, `HEAD`, `OPTIONS`, `PUT`, `DELETE`) by default; `POST` requires explicit `allowed_methods` |
| `raise_for_status()` | Returns `Ok(())` for `1xx..3xx`, `Err(HttpStatusError)` for `400..599` |
| `stream = true` | Defers body read until `.iter_bytes()` / `.iter_lines()` / `.read()`; caller must `.close()` or `$drop` to return socket to pool |
| `verify = false` | Disables X.509 verification and emits `$warn(insecure_tls_request)` |

## 4. Cross-Language Equivalence Map

| Concept | Vetra (`$std::requests` / `httpx` / `curl_cffi`) | C (`libcurl`) | C++ (`cpr` / `Beast`) | Python (`requests` / `httpx`) | Rust (`reqwest`) | Java (`java.net.http` / `OkHttp`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Pooled client | `Session`, `HttpxClient` | `CURLM*` + `CURLSH*` | `cpr::Session` | `requests.Session`, `httpx.Client` | `reqwest::blocking::Client` | `HttpClient` / `OkHttpClient` |
| Async client | `AsyncClient`, `CurlCffiAsyncSession` | `curl_multi_socket_action` | `Beast` async | `httpx.AsyncClient` | `reqwest::Client` | `HttpClient.sendAsync` |
| Retry & pool | `Retry`, `PoolManager` | Custom / `CURLOPT_MAXCONNECTS` | Custom | `urllib3.Retry`, `PoolManager` | `tower::retry` | `OkHttp` `RetryAndFollowUp` |
| TLS fingerprint | `CurlCffiSession(impersonate)` | `curl-impersonate` | N/A | `curl_cffi.Session` | `rquest` | N/A |

## 5. Test & Benchmark Guidance

```vetra
$test: "httpx_mock_transport_redirect_and_json" {
    $var: MockTransport mock <- MockTransport::new(|&HttpxRequest req| -> HttpxResponse {
        $ret HttpxResponse::json(200u16, { "ok": true, "path": req.url.path });
    });
    $var: HttpxClient client <- HttpxClient::with_transport(mock);
    $var: HttpxResponse resp <- client.get("https://api.vetra.local/v1/health")?;
    assert_eq(resp.status_code, 200u16);
}

$bench: "httpx_mock_throughput" {
    $var: MockTransport mock <- MockTransport::new(|&_req| -> HttpxResponse {
        $ret HttpxResponse::bytes(200u16, b"pong");
    });
    $var: HttpxClient client <- HttpxClient::with_transport(mock);
    $var: HttpxResponse _ <- client.get("https://bench.local/ping")?;
}
```
