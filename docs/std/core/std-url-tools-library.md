# URL TOOLS LIBRARY SPECIFICATION ($std::url_tools)

- **NOTE**: Covers the public variables, functions and classes of Python `urllib.parse`, `urllib.request`, `urllib.error`, `urllib.response`, `urllib.robotparser`, `mimetypes` and `webbrowser`. Conventions follow `$xxx`; identifiers are snake_case with no digits or hyphens.
- **NOTE (float gate)**: no float API is exposed. Timeouts are `Duration`; `RequestRate` and `crawl_delay` use integer seconds; `Retry-After` handling uses integer seconds.
- **NOTE (execution classes)**: parsing, quoting, joining, MIME lookups and robots rule matching are `COMPUTE`. `urlopen`, `urlretrieve`, `OpenerDirector.open`, `RobotFileParser.read` are `ASYNC` and return `$handle[Result[T, UrlError]]`. `webbrowser` launches are `SYNC-GATE` (spawn only, no wait).

## 1. Purpose and dependencies

URL splitting, quoting and query handling; an opener/handler chain for fetching URLs (http, https, file, data, ftp via legacy clients); URL error values; robots.txt evaluation; filename to MIME type tables; launching the user's browser.

| Depends on | Used for |
| :--- | :--- |
| `std-net-library.md` | transport behind `HTTPHandler`/`HTTPSHandler`, `CookieJar` for `HTTPCookieProcessor`, `HttpResponse`/header types, redirect and auth rules |
| `std-net-library.md` | `SocketAddr`, DNS, proxy connect, `IpAddr` host validation |
| `std-fs-library.md` | `file:` handler, `urlretrieve` targets, `mimetypes` file reads |
| `std-io-library.md`, `std-streams-library.md` | `BytesIO`-style response bodies, `TextIO` |
| `std-encoding-library.md` | percent and IDNA codecs, `data:` URL base64 |
| `std-os-services-library.md`, `std-process-library.md` | `webbrowser` spawn, environment (`BROWSER`, `*_proxy`) |
| `std-time-library.md` | `Duration`, `Retry-After`, robots `mtime` |
| `std-concurrency-library.md` | opener use from many routines (opener is `Send + Sync` after `build`) |

## 2. `urllib.parse`: constants

| Python | Vetra | Type | Notes |
| :--- | :--- | :--- | :--- |
| `uses_relative` | `USES_RELATIVE` | `str[]` | schemes that support relative joins |
| `uses_netloc` | `USES_NETLOC` | `str[]` | schemes with a network location |
| `uses_params` | `USES_PARAMS` | `str[]` | schemes with `;params` |
| `non_hierarchical` | `NON_HIERARCHICAL` | `str[]` | `mailto`, `news`, ... |
| `uses_query` | `USES_QUERY` | `str[]` | schemes with queries |
| `uses_fragment` | `USES_FRAGMENT` | `str[]` | schemes with fragments |
| `scheme_chars` | `SCHEME_CHARS` | `str` | legal scheme characters |
| `MAX_CACHE_SIZE` | `MAX_CACHE_SIZE` | `uint32` | kept for source compatibility; split cache bound |

## 3. `urllib.parse`: functions

| Python | Vetra | Signature | Notes |
| :--- | :--- | :--- | :--- |
| `urlparse(url, scheme="", allow_fragments=True)` | `urlparse` | `(&str url, str scheme, bool allow_fragments) -> Result[ParseResult, UrlError]` | splits `;params` from last path segment |
| `urlsplit(url, scheme="", allow_fragments=True)` | `urlsplit` | `(&str url, str scheme, bool allow_fragments) -> Result[SplitResult, UrlError]` | strips leading C0 and space, removes tab/CR/LF; `ERR_URL_INVALID_IPV6`, `ERR_URL_INVALID_PORT` lazily on `port()` |
| `urlunparse(components)` | `urlunparse` | `(&ParseResult c) -> str` | |
| `urlunsplit(components)` | `urlunsplit` | `(&SplitResult c) -> str` | |
| `urljoin(base, url, allow_fragments=True)` | `urljoin` | `(&str base, &str url, bool allow_fragments) -> str` | RFC 3986 section 5.2 |
| `urldefrag(url)` | `urldefrag` | `(&str url) -> DefragResult` | |
| `parse_qs(qs, keep_blank_values=False, strict_parsing=False, encoding="utf-8", errors="replace", max_num_fields=None, separator="&")` | `parse_qs` | `(&str qs, bool keep_blank_values, bool strict_parsing, ParseOpts opts) -> Result[$map[str, str[]], UrlError]` | `ParseOpts { str encoding, Option[uint32] max_num_fields, str separator }`; `ERR_URL_TOO_MANY_FIELDS`, `ERR_URL_BAD_QUERY` |
| `parse_qsl(...)` | `parse_qsl` | `(... same) -> Result[(str, str)[], UrlError]` | |
| `quote(string, safe="/", encoding=None, errors=None)` | `quote` | `(&str s, &str safe, Option[str] encoding) -> str` | |
| `quote_plus(string, safe="", ...)` | `quote_plus` | `(&str s, &str safe, Option[str] encoding) -> str` | space to `+` |
| `quote_from_bytes(bs, safe="/")` | `quote_from_bytes` | `(&uint8[] bs, &str safe) -> str` | |
| `unquote(string, encoding="utf-8", errors="replace")` | `unquote` | `(&str s, &str encoding) -> str` | invalid UTF-8 becomes U+FFFD |
| `unquote_plus(string, ...)` | `unquote_plus` | `(&str s, &str encoding) -> str` | |
| `unquote_to_bytes(string)` | `unquote_to_bytes` | `(&str s) -> uint8[]` | |
| `urlencode(query, doseq=False, safe="", encoding=None, errors=None, quote_via=quote_plus)` | `urlencode` | `(&(str, QueryValue)[] query, bool doseq, &str safe, QuotePolicy via) -> str` | `QuotePolicy { plus, percent }`; `QueryValue = str \| uint8[] \| str[]` |
| `unwrap(url)` | `unwrap_url` | `(&str url) -> str` | strips `<>` and `URL:` |
| `splittype/splithost/splituser/splitpasswd/splitport/splitnport/splitquery/splittag/splitattr/splitvalue` (deprecated) | `split_type`, `split_host`, `split_user`, `split_passwd`, `split_port`, `split_nport`, `split_query`, `split_tag`, `split_attr`, `split_value` | `(&str s) -> (str, Option[str])` | kept deprecated, emit `DeprecationWarning`; `split_nport` adds `uint16 default` |
| `to_bytes(url)` (deprecated) | `url_to_bytes` | `(&str url) -> Result[uint8[], UrlError]` | ASCII only; `ERR_URL_NOT_ASCII` |

## 4. `urllib.parse`: classes

All result classes are immutable `$struct` values (tuple compatible: fixed field order, index access, equality, hash).

| Class | Fields | Methods and properties |
| :--- | :--- | :--- |
| `ParseResult` | `scheme, netloc, path, params, query, fragment` (`str`) | `geturl() -> str`, `replace(...) -> ParseResult` (named optional args), `encode() -> ParseResultBytes`, plus netloc accessors below |
| `SplitResult` | `scheme, netloc, path, query, fragment` | `geturl`, `replace`, `encode`, netloc accessors |
| `DefragResult` | `url, fragment` | `geturl`, `encode` |
| `ParseResultBytes`, `SplitResultBytes`, `DefragResultBytes` | same fields as `uint8[]` | `geturl`, `decode(&str encoding) -> Result[ParseResult, UrlError]`, `replace`, accessors |
| netloc accessors (mixin `NetlocMixin`) | | `username() -> Option[str]`, `password() -> Option[str]`, `hostname() -> Option[str]` (lowercased), `port() -> Result[Option[uint16], UrlError]` (`ERR_URL_INVALID_PORT` if not 0..65535) |
| `_NetlocResultMixinBase`, `_ResultMixinStr`, `_ResultMixinBytes` | | private; not exposed |

## 5. `urllib.request`: constants, functions

| Python | Vetra | Signature | Notes |
| :--- | :--- | :--- | :--- |
| `__version__` | `VERSION` | `str` | user-agent version token |
| `urlopen(url, data=None, timeout=..., context=None)` | `urlopen` | `(UrlTarget url, Option[uint8[]] data, Option[Duration] timeout, Option[TlsContext] context) -> $handle[Result[UrlResponse, UrlError]]` | `UrlTarget = str \| Request`; uses the installed opener; `ERR_URL_HTTP_STATUS` carries `HTTPError` for 4xx and 5xx |
| `install_opener(opener)` | `install_opener` | `(OpenerDirector opener) -> $void` | process-wide default; atomic swap |
| `build_opener(*handlers)` | `build_opener` | `(Handler[] handlers) -> OpenerDirector` | user handlers replace defaults of the same class or subclass |
| `pathname2url(path)` | `pathname2url` | `(&str path) -> str` | host path to percent-encoded URL path; Windows drive letters mapped |
| `url2pathname(url)` | `url2pathname` | `(&str url) -> Result[str, UrlError]` | |
| `getproxies()` | `getproxies` | `() -> $map[str, str]` | environment, then platform (registry/system settings) |
| `getproxies_environment()` | `getproxies_environment` | `() -> $map[str, str]` | `*_proxy` vars, lowercase wins |
| `proxy_bypass(host)` | `proxy_bypass` | `(&str host) -> bool` | |
| `proxy_bypass_environment(host, proxies=None)` | `proxy_bypass_environment` | `(&str host, Option[&$map[str, str]] proxies) -> bool` | `no_proxy` incl. CIDR |
| `parse_http_list(s)` | `parse_http_list` | `(&str s) -> str[]` | |
| `parse_keqv_list(l)` | `parse_keqv_list` | `(&str[] items) -> $map[str, str]` | |
| `urlretrieve(url, filename=None, reporthook=None, data=None)` | `urlretrieve` | `(&str url, Option[&str] filename, Option[ReportHook] hook, Option[uint8[]] data) -> $handle[Result[(str, HeaderMap), UrlError]]` | `ReportHook = fn(uint64 blocks, uint32 block_size, int64 total)`; `ERR_URL_CONTENT_TOO_SHORT` |
| `urlcleanup()` | `urlcleanup` | `() -> $handle[Result[$void, UrlError]]` | removes temp files created by `urlretrieve` |

## 6. `urllib.request`: classes

| Class | Constructor | Methods and attributes | Notes |
| :--- | :--- | :--- | :--- |
| `Request` (`$cls`) | `new(&str url, Option[uint8[]] data, HeaderMap headers, Option[&str] origin_req_host, bool unverifiable, Option[&str] method)` | `full_url` get/set, `type`, `host`, `origin_req_host`, `selector`, `data` get/set/del, `unverifiable`, `method`, `get_method`, `add_header`, `add_unredirected_header`, `has_header`, `remove_header`, `get_header(name, default)`, `header_items`, `set_proxy(host, type)`, `get_full_url` | `data` of `str` is rejected (`ERR_URL_DATA_NOT_BYTES`); method defaults `GET` or `POST` when data set |
| `OpenerDirector` | `new()` | `add_handler(Handler)`, `open(UrlTarget, data, timeout) -> $handle[...]`, `error(proto, ...)` | handler chain ordered by `handler_order` |
| `BaseHandler` (`$trait Handler`) | | `add_parent`, `close`, `handler_order: uint16` (default 500), `parent` | `default_open`, `unknown_open`, `<proto>_open`, `<proto>_request`, `<proto>_response`, `<proto>_error_<code>` are registered by `HandlerHooks` table (name dispatch is by trait method set, not string reflection) |
| `HTTPDefaultErrorHandler` | | `http_error_default` | raises `HttpStatusFailure` |
| `HTTPRedirectHandler` | | `redirect_request`, `http_error_301/302/303/307/308`, `max_repeats` (4), `max_redirections` (10) | cross-origin credential stripping follows `std-net-library.md` |
| `HTTPCookieProcessor` | `new(Option[CookieJar] jar)` | `cookiejar`, `http_request`, `http_response`, `https_request`, `https_response` | |
| `ProxyHandler` | `new(Option[$map[str, str]] proxies)` | `<proto>_open` for each key | `no_proxy` honored |
| `HTTPPasswordMgr` | | `add_password(realm, uri, user, passwd)`, `find_user_password(realm, authuri)`, `is_suburi`, `reduce_uri` | |
| `HTTPPasswordMgrWithDefaultRealm` | | as above, `realm=None` default | |
| `HTTPPasswordMgrWithPriorAuth` | | `add_password(..., is_authenticated)`, `update_authenticated`, `is_authenticated` | |
| `AbstractBasicAuthHandler`, `HTTPBasicAuthHandler`, `ProxyBasicAuthHandler` | `new(Option[PasswordMgr])` | `http_error_auth_reqed`, `http_request`, `http_response`, `retry_http_basic_auth` | |
| `AbstractDigestAuthHandler`, `HTTPDigestAuthHandler`, `ProxyDigestAuthHandler` | `new(Option[PasswordMgr])` | `reset_retry_count`, `retry_http_digest_auth`, `get_cnonce`, `get_authorization`, `get_algorithm_impls` | MD5 and SHA-256 per RFC 7616 |
| `AbstractHTTPHandler` | `new(Option[uint32] debuglevel)` | `set_http_debuglevel`, `do_request_`, `do_open` | |
| `HTTPHandler`, `HTTPSHandler` | `HTTPSHandler.new(debuglevel, Option[TlsContext], Option[bool] check_hostname)` | `http_open`, `https_open`, `http_request`, `https_request` | `check_hostname=false` requires explicit `$unsafe_tls` opt-in |
| `FileHandler` | | `file_open`, `open_local_file`, `get_names`, `names` | local host only; non-local host `ERR_URL_FILE_HOST` |
| `DataHandler` | | `data_open` | `data:` URLs (RFC 2397) |
| `FTPHandler` | | `ftp_open`, `connect_ftp` | delegates to `legacy_net_clients` FTP; decision in section 12 |
| `CacheFTPHandler` | | `setTimeout` as `set_timeout`, `set_max_conns`, `check_cache`, `clear_cache` | |
| `UnknownHandler` | | `unknown_open` | `ERR_URL_UNKNOWN_SCHEME` |
| `HTTPErrorProcessor` | | `http_response`, `https_response` | non-2xx to error chain |
| `URLopener`, `FancyURLopener` (deprecated, removed 3.14) | | | OOS, decision section 12 |
| `ftpwrapper` | | | folded into `legacy_net_clients`; not exposed |

## 7. `urllib.response`

| Python | Vetra | Notes |
| :--- | :--- | :--- |
| `addbase` | `ResponseBase` | wraps a byte stream; delegates `read`, `readline`, `readlines`, `close`, iteration, context manager |
| `addclosehook` | `ResponseCloseHook` | `new(stream, Fn hook, args)`; runs hook once on close |
| `addinfo` | `ResponseInfo` | `info() -> HeaderMap` |
| `addinfourl` | `UrlResponse` | `geturl() -> str`, `getcode() -> Option[uint16]`, `status`, `url`, `headers`, `info()`; HTTP responses extend with `HttpResponse` methods (`read`, `readinto`, `getheader`, `getheaders`, `reason`, `version`) |

## 8. `urllib.error`

| Python | Vetra | Fields and methods |
| :--- | :--- | :--- |
| `URLError` | `UrlError : uint16` (typed `$enum`, section 14) plus `UrlFailure` value | `reason: str`, `filename: Option[str]` |
| `HTTPError` | `HttpStatusFailure` (value carried by `ERR_URL_HTTP_STATUS`) | `code: uint16`, `msg: str`, `hdrs: HeaderMap`, `fp: Option[UrlResponse]`, `url: str`, `reason`, `headers`, `status`; also usable as a response (`read`, `info`, `geturl`, `getcode`) |
| `ContentTooShortError` | `ERR_URL_CONTENT_TOO_SHORT` | carries `content: (str, HeaderMap)` |

## 9. `urllib.robotparser`

| Python | Vetra | Signature | Notes |
| :--- | :--- | :--- | :--- |
| `RobotFileParser` | `RobotFileParser` (`$cls`) | `new(Option[&str] url)` | |
| `set_url(url)` | `set_url` | `(&str url) -> $void` | |
| `read()` | `read` | `() -> $handle[Result[$void, UrlError]]` | 401/403 disallow all; 4xx other allow all; 5xx disallow all |
| `parse(lines)` | `parse` | `(&str[] lines) -> $void` | |
| `can_fetch(useragent, url)` | `can_fetch` | `(&str useragent, &str url) -> bool` | longest-match rule, `Allow` wins ties |
| `mtime()` | `mtime` | `() -> int64` | unix seconds of last check |
| `modified()` | `modified` | `() -> $void` | stamps now |
| `crawl_delay(useragent)` | `crawl_delay` | `(&str useragent) -> Option[uint32]` | integer seconds |
| `request_rate(useragent)` | `request_rate` | `(&str useragent) -> Option[RequestRate]` | |
| `site_maps()` | `site_maps` | `() -> Option[str[]]` | |
| `RequestRate` (named tuple) | `RequestRate { uint32 requests, uint32 seconds }` | | |
| `RuleLine`, `Entry` | internal | | not exposed |

## 10. `mimetypes`

| Python | Vetra | Signature | Notes |
| :--- | :--- | :--- | :--- |
| `inited` | `inited` | `bool` | set after first `init` |
| `knownfiles` | `KNOWN_FILES` | `str[]` | system mime.types paths |
| `suffix_map` | `SUFFIX_MAP` | `$map[str, str]` | `.tgz` to `.tar.gz` |
| `encodings_map` | `ENCODINGS_MAP` | `$map[str, str]` | `.gz` to `gzip` |
| `types_map` | `TYPES_MAP` | `$map[str, str]` | strict set |
| `common_types` | `COMMON_TYPES` | `$map[str, str]` | non-standard but common |
| `default_format` | n/a | | module state held in `MimeTypes` default instance |
| `init(files=None)` | `init` | `(Option[&str[]] files) -> Result[$void, UrlError]` | `ERR_URL_MIME_READ_FAILED` per bad file is skipped, aggregated |
| `read_mime_types(file)` | `read_mime_types` | `(&str file) -> Option[$map[str, str]]` | |
| `guess_type(url, strict=True)` | `guess_type` | `(&str url, bool strict) -> (Option[str], Option[str])` | (type, encoding); accepts `PathLike` |
| `guess_file_type(path, strict=True)` | `guess_file_type` | `(&str path, bool strict) -> (Option[str], Option[str])` | |
| `guess_all_extensions(type, strict=True)` | `guess_all_extensions` | `(&str type, bool strict) -> str[]` | |
| `guess_extension(type, strict=True)` | `guess_extension` | `(&str type, bool strict) -> Option[str]` | |
| `add_type(type, ext, strict=True)` | `add_type` | `(&str type, &str ext, bool strict) -> Result[$void, UrlError]` | ext must start with `.`; `ERR_URL_MIME_BAD_EXT` |
| `MimeTypes` (`$cls`) | `MimeTypes.new(Option[&str[]] filenames, bool strict)` | `suffix_map`, `encodings_map`, `types_map` (tuple of strict and common), `types_map_inv`, `add_type`, `guess_type`, `guess_file_type`, `guess_all_extensions`, `guess_extension`, `read(filename, strict)`, `readfp(stream, strict)` as `read_stream`, `read_windows_registry(strict)` | registry read `ERR_URL_PLATFORM_UNSUPPORTED` off Windows |

## 11. `webbrowser`

| Python | Vetra | Signature | Notes |
| :--- | :--- | :--- | :--- |
| `Error` | `ERR_URL_BROWSER_*` | | section 14 |
| `register(name, klass, instance=None, *, preferred=False)` | `register` | `(&str name, BrowserFactory ctor, Option[Browser] instance, bool preferred) -> $void` | |
| `get(using=None)` | `get` | `(Option[&str] using) -> Result[Browser, UrlError]` | `ERR_URL_BROWSER_NOT_FOUND` |
| `open(url, new=0, autoraise=True)` | `open` | `(&str url, uint8 new, bool autoraise) -> Result[bool, UrlError]` | `new`: 0 same window, 1 new window, 2 new tab; only `http`, `https`, `file` schemes unless `allow_any_scheme` |
| `open_new(url)` | `open_new` | `(&str url) -> Result[bool, UrlError]` | |
| `open_new_tab(url)` | `open_new_tab` | `(&str url) -> Result[bool, UrlError]` | |
| `BaseBrowser` | `Browser` (`$trait`) | `name`, `basename`, `open(url, new, autoraise)`, `open_new(url)`, `open_new_tab(url)` | |
| `GenericBrowser` | `GenericBrowser` | `new(str[] cmd)`; `%s` substitution | |
| `BackgroundBrowser` | `BackgroundBrowser` | same, detached | |
| `UnixBrowser`, `Mozilla`, `Netscape`, `Galeon`, `Chrome`, `Chromium`, `Opera`, `Elinks`, `Konqueror`, `Edge`, `Epiphany`, `Grail` | `UnixBrowser` plus `FirefoxBrowser`, `ChromeBrowser`, `ChromiumBrowser`, `OperaBrowser`, `EdgeBrowser`, `ElinksBrowser`, `KonquerorBrowser` | `raise_opts`, `background`, `redirect_stdout`, `remote_args`, `remote_action*` as typed fields | Netscape, Galeon, Grail are obsolete; not provided |
| `MacOSX`, `MacOSXOSAScript` | `MacOsBrowser` | `open` via `open(1)` | |
| `WindowsDefault` | `WindowsDefaultBrowser` | `ShellExecute` | |
| `Android`, `IOSChooser` | `MobileBrowser` | platform intent | `ERR_URL_PLATFORM_UNSUPPORTED` elsewhere |
| `BROWSER` env var | `BROWSER` | read by `get` | `os.pathsep`-separated list |

## 12. Decisions

| Item | Decision |
| :--- | :--- |
| FTP in `urllib.request` | handler present; transport lives in `legacy_net_clients`; `ftp:` off unless the opener is built with `allow_ftp` |
| `URLopener`, `FancyURLopener`, `urllib.request.__getattr__` legacy names | not provided (deprecated, removed in 3.14) |
| `cgi`-era `urllib.parse.parse_qs` leniency | `strict_parsing` default false; semicolon separators rejected unless `separator <- ";"` |
| `urlopen` default context | verifying TLS context; no insecure default; `check_hostname=false` is explicit and lint-flagged |
| Scheme restriction | `urlopen` of `file:` and `ftp:` from untrusted URL text requires `allow_local_schemes` on the opener (SSRF/LFI screening by `network-engine.md`) |
| Splitting helpers (`splittype` family) | provided as deprecated snake_case names |
| `webbrowser` on headless hosts | `get` fails with `ERR_URL_BROWSER_NOT_FOUND`; `open` returns `Ok(false)` |
| `http.cookiejar` | owned by `std-net-library.md` (section 18 there lists remaining names) |
| Handler method name dispatch | replaced by a typed hook table; custom protocols register through `add_protocol(&str proto, ProtocolHooks)` |

## 13. Examples

```vetra
$import: $std::url_tools;
$fn:"main"() -> Result[$void, UrlError] {
    $var: SplitResult p <- urlsplit("https://u:p@Example.com:8443/a/b?x=1&y=2#top", "", true)?;
    $var: str next <- urljoin("https://example.com/a/b", "../c", true);
    $var: $map[str, str[]] q <- parse_qs(p.query, false, false, ParseOpts::default())?;
    $var: OpenerDirector op <- build_opener([HTTPCookieProcessor::new(Option::None)]);
    $var: UrlResponse r <- op.open(UrlTarget::Text(next), Option::None, Option::Some(Duration::from_secs(10u)))?.await;
    $ret Ok($void);
}
```

## 14. Error band and names

Band **PENDING** (request `R13-URL-01`; about 30 numbers). `UrlError : uint16`:

| Name | Number | Meaning |
| :--- | :--- | :--- |
| `ERR_URL_INVALID` | PENDING | malformed URL |
| `ERR_URL_INVALID_IPV6` | PENDING | bad bracketed host |
| `ERR_URL_INVALID_PORT` | PENDING | port not in 0..65535 or non-numeric |
| `ERR_URL_NOT_ASCII` | PENDING | `url_to_bytes` non-ASCII |
| `ERR_URL_BAD_QUERY` | PENDING | `strict_parsing` failure |
| `ERR_URL_TOO_MANY_FIELDS` | PENDING | `max_num_fields` exceeded |
| `ERR_URL_BAD_PERCENT` | PENDING | strict unquote of bad escape |
| `ERR_URL_UNKNOWN_SCHEME` | PENDING | no handler for scheme |
| `ERR_URL_HTTP_STATUS` | PENDING | 4xx or 5xx (carries `HttpStatusFailure`) |
| `ERR_URL_TOO_MANY_REDIRECTS` | PENDING | redirect limit |
| `ERR_URL_REDIRECT_LOOP` | PENDING | `max_repeats` |
| `ERR_URL_CONTENT_TOO_SHORT` | PENDING | `urlretrieve` shorter than `Content-Length` |
| `ERR_URL_DATA_NOT_BYTES` | PENDING | `Request.data` not bytes |
| `ERR_URL_FILE_HOST` | PENDING | `file:` with non-local host |
| `ERR_URL_SCHEME_FORBIDDEN` | PENDING | scheme blocked by opener policy |
| `ERR_URL_AUTH_FAILED` | PENDING | auth retry exhausted |
| `ERR_URL_PROXY_INVALID` | PENDING | bad proxy URL |
| `ERR_URL_TIMEOUT` | PENDING | `timeout` expired |
| `ERR_URL_TRANSPORT` | PENDING | wraps `HttpClientError`/`NetError` as `reason` |
| `ERR_URL_ROBOTS_FETCH` | PENDING | `RobotFileParser.read` transport failure |
| `ERR_URL_MIME_BAD_EXT` | PENDING | extension without leading dot |
| `ERR_URL_MIME_READ_FAILED` | PENDING | unreadable types file |
| `ERR_URL_BROWSER_NOT_FOUND` | PENDING | no runnable browser |
| `ERR_URL_BROWSER_LAUNCH_FAILED` | PENDING | spawn failed |
| `ERR_URL_BROWSER_SCHEME` | PENDING | scheme not allowed |
| `ERR_URL_PLATFORM_UNSUPPORTED` | PENDING | registry or mobile API off-platform |

## 15. Test list

| Area | Cases |
| :--- | :--- |
| parse | RFC 3986 examples for `urljoin`; `urlsplit` edge cases (IPv6, empty parts, control chars stripped, scheme case); `urlunsplit` round trip; `port` errors |
| quote | `quote`, `quote_plus`, `unquote*` with safe sets, bytes, invalid UTF-8, `urlencode` with `doseq` and `quote_via` |
| query | `parse_qs`/`parse_qsl` blanks, strict, `max_num_fields`, separators |
| results | tuple semantics, `replace`, `geturl`, `encode`/`decode` pairs |
| request | local test server: GET/POST, redirects 301/302/303/307/308 with method rules, auth Basic/Digest, cookies via processor, proxies, `no_proxy` |
| handlers | `file`, `data`, `unknown`, handler ordering and replacement in `build_opener` |
| errors | `HttpStatusFailure` body readable, `urlretrieve` short body, timeouts |
| robots | rule precedence, wildcards, 401/403/5xx semantics, crawl delay, request rate, sitemaps |
| mimetypes | strict vs common, suffix and encoding maps, `add_type`, multi-extension names, `MimeTypes.read` |
| webbrowser | `register`/`get` with fake browser, `open` flags, `BROWSER` parsing, headless failure |
| errors | each `ERR_URL_*` |

## Container adapters

The unified value container (`docs/conventions/unified-value-container-format.md`) is the common format for sending and storing the messages of this module. Part `container` adds adapters; the public API above is unchanged. Each record is one sequential struct: schema name (text), version (uint 1), then the fields. Decoding verifies the whole value with the limits of the receiver first; wrong schema, wrong field kind, truncation and trailing children are refused. Sealing and encryption use the envelope of the container (`seal_value`, `open_value`, `encrypt_value`, `decrypt_value` in `std/crypto/secure_transport`).

| Functions | Schema | Fields in order |
| :--- | :--- | :--- |
| `url_tools_container_parts_encode` / `_decode` | `url_tools_parts` version 1 | scheme (text), netloc (text), path (text), params (text), query (text), fragment (text), present (uint) |
| `url_tools_container_response_encode` / `_decode` | `url_tools_response` version 1 | url (text), status (uint), body (bytes) |
