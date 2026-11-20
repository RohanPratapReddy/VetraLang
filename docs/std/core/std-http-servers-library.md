# HTTP SERVERS LIBRARY SPECIFICATION ($std::http_servers)

- **NOTE**: Covers the public variables, functions and classes of Python `http`, `http.server`, `http.cookies`, `socketserver`, `wsgiref` (`simple_server`, `util`, `headers`, `handlers`, `validate`, `types`) and `xmlrpc.client` / `xmlrpc.server`. Conventions follow `$xxx`; identifiers are snake_case with no digits or hyphens.
- **NOTE (float gate)**: timeouts and intervals are `Duration`; `xmlrpc` double values use the `float64` type behind the float gate and the codec is compiled only when floats are enabled (otherwise `ERR_HSRV_FLOAT_GATE`).
- **NOTE (execution classes)**: parsing, enum lookups, cookie encoding, header maps and WSGI validation are `COMPUTE`. `serve_forever`, `handle_request`, `get_request`, `process_request`, `ServerProxy` calls are `ASYNC`. The Python thread/fork mixins map onto routines.

## 1. Purpose and dependencies

Status and method enums, blocking-style request handlers on top of Vetra's non-blocking sockets, cookie objects, the generic socket server framework, WSGI reference server and helpers, XML-RPC client and server.

| Depends on | Used for |
| :--- | :--- |
| `std-net-library.md` | `TcpListener`, `UdpSocket`, `UnixListener`, `SocketAddr`, TLS wrap |
| `std-net-library.md` | `HttpMethod`/`HttpStatus` shared enums, header maps, `HTTPConnection` for `ServerProxy` transport |
| `std-concurrency-library.md`, `std-routines-library.md` | `ThreadingMixin` (routine per request), `ForkingMixin` (process pool), `Event`, `Mutex` |
| `std-io-library.md`, `std-streams-library.md` | `rfile`/`wfile` byte streams |
| `std-fs-library.md`, `std-url-tools-library.md` | `SimpleHTTPRequestHandler` file serving, `mimetypes`, `urlparse`, `unquote` |
| `std-time-library.md` | HTTP-date, cookie `expires`, `Duration` |
| `std-encoding-library.md`, `std-regex-library.md` | base64, XML escapes, cookie grammar |
| `std-file` XML/serialization libs | XML-RPC marshalling |
| `std-logging-lib-library.md` | `log_message` sink |

## 2. `http`: enums

| Python | Vetra | Notes |
| :--- | :--- | :--- |
| `HTTPStatus` (`IntEnum`) | `$enum HttpStatus : uint16` | same enum as `std-net-library.md`; this doc adds the full IANA list below |
| `HTTPStatus.phrase`, `.description`, `.is_informational`, `.is_success`, `.is_redirection`, `.is_client_error`, `.is_server_error` | methods `phrase() -> str`, `description() -> str`, `is_informational() -> bool`, `is_success`, `is_redirection`, `is_client_error`, `is_server_error` | |
| members | `CONTINUE 100`, `SWITCHING_PROTOCOLS 101`, `PROCESSING 102`, `EARLY_HINTS 103`, `OK 200`, `CREATED 201`, `ACCEPTED 202`, `NON_AUTHORITATIVE_INFORMATION 203`, `NO_CONTENT 204`, `RESET_CONTENT 205`, `PARTIAL_CONTENT 206`, `MULTI_STATUS 207`, `ALREADY_REPORTED 208`, `IM_USED 226`, `MULTIPLE_CHOICES 300`, `MOVED_PERMANENTLY 301`, `FOUND 302`, `SEE_OTHER 303`, `NOT_MODIFIED 304`, `USE_PROXY 305`, `TEMPORARY_REDIRECT 307`, `PERMANENT_REDIRECT 308`, `BAD_REQUEST 400`, `UNAUTHORIZED 401`, `PAYMENT_REQUIRED 402`, `FORBIDDEN 403`, `NOT_FOUND 404`, `METHOD_NOT_ALLOWED 405`, `NOT_ACCEPTABLE 406`, `PROXY_AUTHENTICATION_REQUIRED 407`, `REQUEST_TIMEOUT 408`, `CONFLICT 409`, `GONE 410`, `LENGTH_REQUIRED 411`, `PRECONDITION_FAILED 412`, `CONTENT_TOO_LARGE 413`, `URI_TOO_LONG 414`, `UNSUPPORTED_MEDIA_TYPE 415`, `RANGE_NOT_SATISFIABLE 416`, `EXPECTATION_FAILED 417`, `IM_A_TEAPOT 418`, `MISDIRECTED_REQUEST 421`, `UNPROCESSABLE_CONTENT 422`, `LOCKED 423`, `FAILED_DEPENDENCY 424`, `TOO_EARLY 425`, `UPGRADE_REQUIRED 426`, `PRECONDITION_REQUIRED 428`, `TOO_MANY_REQUESTS 429`, `REQUEST_HEADER_FIELDS_TOO_LARGE 431`, `UNAVAILABLE_FOR_LEGAL_REASONS 451`, `INTERNAL_SERVER_ERROR 500`, `NOT_IMPLEMENTED 501`, `BAD_GATEWAY 502`, `SERVICE_UNAVAILABLE 503`, `GATEWAY_TIMEOUT 504`, `HTTP_VERSION_NOT_SUPPORTED 505`, `VARIANT_ALSO_NEGOTIATES 506`, `INSUFFICIENT_STORAGE 507`, `LOOP_DETECTED 508`, `NOT_EXTENDED 510`, `NETWORK_AUTHENTICATION_REQUIRED 511` | deprecated aliases (`REQUEST_ENTITY_TOO_LARGE`, `REQUEST_URI_TOO_LONG`, `REQUESTED_RANGE_NOT_SATISFIABLE`, `UNPROCESSABLE_ENTITY`) are provided as `$deprecated` constants |
| `HTTPMethod` (`StrEnum`) | `$enum HttpMethodName` | `CONNECT, DELETE, GET, HEAD, OPTIONS, PATCH, POST, PUT, TRACE`; `phrase() -> str`, `description() -> str`, `as_str() -> str`; converts to and from client `HttpMethod` (`Custom(str)` has no `HttpMethodName`) |

## 3. `http.server`: constants, functions

| Python | Vetra | Signature | Notes |
| :--- | :--- | :--- | :--- |
| `DEFAULT_ERROR_MESSAGE` | `DEFAULT_ERROR_MESSAGE` | `str` | HTML template with `$code`, `$message`, `$explain` tokens, escaped |
| `DEFAULT_ERROR_CONTENT_TYPE` | `DEFAULT_ERROR_CONTENT_TYPE` | `str` | `text/html;charset=utf-8` |
| `test(HandlerClass, ServerClass, protocol, port, bind)` | `serve_test` | `(HandlerFactory h, ServerKind kind, &str protocol, uint16 port, &str bind) -> $handle[Result[$void, HttpServerError]]` | |
| `executable(path)` | `is_executable_file` | `(&str path) -> bool` | CGI helper |
| `nobody_uid()` | `nobody_uid` | `() -> Result[uint32, HttpServerError]` | `ERR_HSRV_PLATFORM_UNSUPPORTED` on Windows |
| `_get_best_family(*address)` | `best_family` | `(&str host, uint16 port) -> Result[(AddressFamily, SocketAddr), HttpServerError]` | |

## 4. `http.server`: classes

### 4.1 `HTTPServer`, `ThreadingHTTPServer` (`$cls`, extend `TCPServer`)

| Member | Signature | Notes |
| :--- | :--- | :--- |
| `new` | `(SocketAddr addr, HandlerFactory handler, bool bind_and_activate) -> Result[HTTPServer, HttpServerError]` | `ERR_HSRV_BIND_FAILED` |
| `allow_reuse_address` | `bool` (default true) | |
| `allow_reuse_port` | `bool` | |
| `server_name`, `server_port` | `str`, `uint16` | set by `server_bind` |
| `server_bind`, `server_activate`, `server_close`, `shutdown`, `serve_forever`, `handle_request`, `fileno` | per `BaseServer` (section 6) | |
| `ThreadingHTTPServer` | adds `daemon_threads = true`; routine per connection | |
| `HTTPSServer`, `ThreadingHTTPSServer` (3.14) | `new(addr, handler, TlsContext ctx, bind_and_activate)` | TLS-wrapped listener; handshake inside the per-request routine |

### 4.2 `BaseHTTPRequestHandler` (`$cls`, extends `StreamRequestHandler`)

| Python | Vetra | Notes |
| :--- | :--- | :--- |
| `client_address`, `server`, `close_connection`, `requestline`, `command`, `path`, `request_version`, `headers`, `server_version`, `sys_version`, `error_message_format`, `error_content_type`, `protocol_version`, `MessageClass`, `responses`, `default_request_version` | same snake_case fields: `client_address`, `server`, `close_connection`, `requestline`, `command`, `path`, `request_version`, `headers: HeaderMap`, `server_version`, `sys_version`, `error_message_format`, `error_content_type`, `protocol_version` (default `HTTP/1.0`), `responses: $map[uint16, (str, str)]`, `default_request_version` | `MessageClass` becomes the `HeaderMap` type |
| `handle()` | `handle` | loops `handle_one_request` while `!close_connection` |
| `handle_one_request()` | `handle_one_request` | reads line, parses, dispatches `do_<METHOD>` via the typed `RequestDispatch` table; `501` if absent |
| `handle_expect_100()` | `handle_expect_100` | `-> bool`; sends `100 Continue` |
| `parse_request()` | `parse_request` | `-> bool`; fills fields, `400`/`431` on failure |
| `send_error(code, message=None, explain=None)` | `send_error` | `(uint16 code, Option[&str] message, Option[&str] explain) -> $handle[Result[$void, HttpServerError]]`; omits body for `HEAD`, 1xx, 204, 205, 304 |
| `send_response(code, message=None)` | `send_response` | `(uint16 code, Option[&str] message) -> $void`; logs and emits `Server`, `Date` |
| `send_header(keyword, value)` | `send_header` | `(&str k, &str v) -> Result[$void, HttpServerError]`; rejects CR/LF (`ERR_HSRV_HEADER_INJECTION`); `Connection: close` sets `close_connection` |
| `send_response_only(code, message=None)` | `send_response_only` | |
| `end_headers()` | `end_headers` | `-> Result[$void, HttpServerError]`; flushes header buffer |
| `flush_headers()` | `flush_headers` | |
| `log_request(code="-", size="-")` | `log_request` | `(Option[uint16] code, Option[uint64] size)` |
| `log_error(format, *args)` | `log_error` | |
| `log_message(format, *args)` | `log_message` | default sink: `stderr`; routed to `logging_lib` logger `http.server` when configured |
| `version_string()` | `version_string` | `-> str` |
| `date_time_string(timestamp=None)` | `date_time_string` | `(Option[int64] unix_secs) -> str` (RFC 9110 IMF-fixdate) |
| `log_date_time_string()` | `log_date_time_string` | |
| `address_string()` | `address_string` | `-> str` |
| `weekdayname`, `monthname` | `WEEKDAY_NAMES`, `MONTH_NAMES` | `str[]` constants |
| `rfile`, `wfile`, `connection`, `request` | `rfile: BufReader`, `wfile: BufWriter`, `connection`, `request` | `StreamRequestHandler` fields |
| `MAX_REQUEST_LINE` limits | `max_request_line: uint32` (65536), `max_headers: uint32` (100) | Vetra explicit caps |
| `do_GET`, `do_POST`, ... | `$trait RequestMethods` with `do_get`, `do_head`, `do_post`, `do_put`, `do_delete`, `do_options`, `do_patch`, `do_trace`, `do_connect` each `(&mut self) -> $handle[Result[$void, HttpServerError]]` default `send_error(501)` | |

### 4.3 `SimpleHTTPRequestHandler` (`$cls`)

| Python | Vetra | Notes |
| :--- | :--- | :--- |
| `server_version` | `server_version` | `SimpleHTTP/<ver>` |
| `extensions_map` | `extensions_map: $map[str, str]` | seeded from `url_tools` `TYPES_MAP` |
| `index_pages` | `index_pages: str[]` | `["index.html", "index.htm"]` |
| `directory` | `directory: str` | defaults to the current directory; symlink escapes rejected (`ERR_HSRV_PATH_ESCAPE`) |
| `__init__(*args, directory=None, index_pages=None, **kw)` | `new(directory, index_pages)` | |
| `do_GET`, `do_HEAD` | `do_get`, `do_head` | |
| `send_head()` | `send_head` | `-> $handle[Result[Option[FileBody], HttpServerError]]`; `If-Modified-Since` 304, `Last-Modified`, `Content-Length` |
| `list_directory(path)` | `list_directory` | `-> $handle[Result[Option[FileBody], HttpServerError]]`; HTML-escaped sorted listing |
| `translate_path(path)` | `translate_path` | `(&str path) -> str`; removes `.`/`..`, query and fragment, drive letters |
| `copyfile(source, outputfile)` | `copyfile` | `(&mut Reader src, &mut Writer out) -> $handle[Result[uint64, HttpServerError]]` |
| `guess_type(path)` | `guess_type` | `(&str path) -> str` |

### 4.4 `CGIHTTPRequestHandler` (removed in 3.15)

Not provided; decision section 12.

## 5. `http.cookies`

| Python | Vetra | Signature and notes |
| :--- | :--- | :--- |
| `CookieError` | `ERR_HSRV_COOKIE_*` | section 11 |
| `Morsel` (dict subclass) | `Morsel` (`$cls`) | reserved keys `expires, path, comment, domain, max-age, secure, httponly, version, samesite, partitioned` as fields `expires: Option[str]`, `path`, `comment`, `domain`, `max_age: Option[int64]`, `secure: bool`, `httponly: bool`, `version`, `samesite: Option[SameSite]`, `partitioned: bool` (names use underscores, wire form keeps hyphens) |
| `Morsel.key`, `.value`, `.coded_value` | `key: str`, `value: str`, `coded_value: str` | |
| `Morsel.set(key, val, coded_val)` | `set` | `(&str key, &str val, &str coded) -> Result[$void, HttpServerError]`; `ERR_HSRV_COOKIE_ILLEGAL_KEY` |
| `Morsel.isReservedKey(K)` | `is_reserved_key` | `(&str k) -> bool` |
| `Morsel.output(attrs=None, header="Set-Cookie:")` | `output` | `(Option[&str[]] attrs, &str header) -> str` |
| `Morsel.js_output(attrs=None)` | `js_output` | `(Option[&str[]] attrs) -> str` |
| `Morsel.OutputString(attrs=None)` | `output_string` | `(Option[&str[]] attrs) -> str` |
| `Morsel.update(values)`, `.copy()`, `.__setitem__` | `update`, `copy`, `set_attr(&str name, &str v) -> Result[$void, HttpServerError]` | unknown attribute: `ERR_HSRV_COOKIE_BAD_ATTR` |
| `Morsel.__eq__`, `__repr__` | `eq`, `to_debug` | |
| `Morsel._reserved`, `_flags`, `_LegalChars`, `_Translator`, `_is_legal_key` | `RESERVED_KEYS`, `FLAG_KEYS`, `LEGAL_CHARS`, private translator | constants only |
| `BaseCookie` | `BaseCookie` (`$cls`, `$map[str, Morsel]`) | `new(Option[&str] input)`; `value_decode(&str) -> (str, str)`, `value_encode(&str) -> (str, str)`, `output(attrs, header, sep) -> str`, `js_output(attrs)`, `load(&str rawdata) -> Result[$void, HttpServerError]` (accepts string or map), `__setitem__` as `set(&str key, &str value)`, `__getitem__` as `get`, `items`, `keys`, `values` |
| `SimpleCookie` | `SimpleCookie` | `value_decode` unquotes, `value_encode` quotes per RFC 6265 |
| Python `SameSite` key | `$enum SameSite { Strict, Lax, None }` | |

## 6. `socketserver`

| Python | Vetra | Notes |
| :--- | :--- | :--- |
| `BaseServer` | `BaseServer` (`$trait`) | `server_address`, `RequestHandlerClass` as `handler: HandlerFactory`, `timeout: Option[Duration]`; `fileno() -> int32`, `handle_request() -> $handle[Result[$void, HttpServerError]]`, `serve_forever(Duration poll_interval) -> $handle[Result[$void, HttpServerError]]`, `shutdown() -> $void` (blocks until loop exits; calling from the serving routine errors `ERR_HSRV_SHUTDOWN_DEADLOCK`), `server_close()`, `service_actions()`, `server_activate()`, `verify_request(&Request, &SocketAddr) -> bool`, `process_request(Request, SocketAddr)`, `finish_request(Request, SocketAddr)`, `shutdown_request(Request)`, `close_request(Request)`, `handle_error(Request, SocketAddr)`, `handle_timeout()`, `__enter__/__exit__` as `$with` |
| `TCPServer` | `TcpServer` | `address_family`, `socket_type`, `request_queue_size: uint32` (default 5), `allow_reuse_address`, `allow_reuse_port`, `socket`, `server_bind`, `server_activate`, `server_close`, `fileno`, `get_request() -> $handle[Result[(Request, SocketAddr), HttpServerError]]`, `shutdown_request`, `close_request` |
| `UDPServer` | `UdpServer` | `allow_reuse_address`, `max_packet_size: uint32` (8192), `get_request` returns `((bytes, socket), addr)` as `Datagram` |
| `UnixStreamServer` | `UnixStreamServer` | `address_family = AF_UNIX`; unlinks stale path on bind only when it is a socket (`ERR_HSRV_BIND_FAILED` otherwise) |
| `UnixDatagramServer` | `UnixDatagramServer` | |
| `ForkingMixIn` | `ForkingMixin` | `timeout`, `active_children`, `max_children: uint32` (40), `block_on_close`, `collect_children(bool blocking)`, `handle_timeout`, `service_actions`, `process_request`, `server_close`; `ERR_HSRV_PLATFORM_UNSUPPORTED` on Windows; implemented as a process pool via `std-process-library.md` spawn, not raw `fork` |
| `ThreadingMixIn` | `ThreadingMixin` | `daemon_threads: bool`, `block_on_close: bool`, `process_request_thread(Request, SocketAddr)`, `process_request`, `server_close`; routines instead of OS threads by default; `use_os_threads` opt-in |
| `ForkingTCPServer`, `ForkingUDPServer`, `ThreadingTCPServer`, `ThreadingUDPServer`, `ThreadingUnixStreamServer`, `ThreadingUnixDatagramServer`, `ForkingUnixStreamServer`, `ForkingUnixDatagramServer` | same CamelCase names with `Tcp`, `Udp` casing | composed combos |
| `BaseRequestHandler` | `BaseRequestHandler` (`$trait`) | `request`, `client_address`, `server`; `setup()`, `handle()`, `finish()` all `-> $handle[Result[$void, HttpServerError]]`; `finish` runs even on `handle` failure |
| `StreamRequestHandler` | `StreamRequestHandler` | `rbufsize: uint32` (-1 as `0` unbuffered), `wbufsize`, `timeout`, `disable_nagle_algorithm`, `connection`, `rfile`, `wfile` |
| `DatagramRequestHandler` | `DatagramRequestHandler` | `packet`, `socket`, `rfile`, `wfile`; reply sent on `finish` |

## 7. `wsgiref`

| Module | Python | Vetra | Notes |
| :--- | :--- | :--- | :--- |
| `wsgiref.simple_server` | `make_server(host, port, app, server_class, handler_class)` | `make_server(&str host, uint16 port, WsgiApp app, ServerKind kind, HandlerKind handler) -> Result[WsgiServer, HttpServerError]` | |
| | `demo_app(environ, start_response)` | `demo_app` | `Hello world!` app |
| | `WSGIServer` | `WsgiServer` | extends `HTTPServer`; `setup_environ`, `get_app`, `set_app`, `base_environ`, `application` |
| | `WSGIRequestHandler` | `WsgiRequestHandler` | `get_environ`, `get_stderr`, `handle`, `server_version = "WSGIServer/<ver>"` |
| | `ServerHandler` | `WsgiServerHandler` | `server_software`, `close` |
| `wsgiref.util` | `guess_scheme(environ)` | `guess_scheme(&WsgiEnv env) -> str` | |
| | `request_uri(environ, include_query=True)` | `request_uri` | |
| | `application_uri(environ)` | `application_uri` | |
| | `shift_path_info(environ)` | `shift_path_info(&mut WsgiEnv env) -> Option[str]` | |
| | `setup_testing_defaults(environ)` | `setup_testing_defaults(&mut WsgiEnv env) -> $void` | |
| | `is_hop_by_hop(header_name)` | `is_hop_by_hop(&str name) -> bool` | |
| | `FileWrapper` | `FileWrapper` | `new(Reader file, uint32 blksize)`; iterable, `close` |
| | `_hoppish` | `HOP_BY_HOP_HEADERS` | `str[]` |
| `wsgiref.headers` | `Headers` | `WsgiHeaders` (`$cls`) | `new(Option[(str, str)[]] headers)`; `get_all(name) -> str[]`, `get(name)`, `setdefault`, `add_header(name, value, Option[$map[str, str]] params)`, `__setitem__` as `set`, `__delitem__` as `remove`, `__contains__` as `contains`, `keys`, `values`, `items`, `__len__`, `__str__` as `to_wire`, `__bytes__` as `to_bytes` |
| `wsgiref.handlers` | `BaseHandler` | `WsgiBaseHandler` | class attrs `wsgi_version`, `wsgi_multithread`, `wsgi_multiprocess`, `wsgi_run_once`, `origin_server`, `http_version`, `server_software`, `os_environ`, `wsgi_file_wrapper`, `headers_class`, `traceback_limit`, `error_status`, `error_headers`, `error_body`; methods `run`, `setup_environ`, `finish_response`, `get_scheme`, `set_content_length`, `cleanup_headers`, `start_response`, `send_preamble`, `write`, `sendfile`, `finish_content`, `close`, `send_headers`, `result_is_file`, `client_is_modern`, `log_exception`, `handle_error`, `error_output`, `_write`, `_flush`, `get_stdin`, `get_stderr`, `add_cgi_vars` (snake_case already) |
| | `SimpleHandler` | `WsgiSimpleHandler` | `new(stdin, stdout, stderr, environ, multithread, multiprocess)` |
| | `BasicCGIHandler`, `CGIHandler`, `IISCGIHandler` | `BasicCgiHandler`, `CgiHandler`, `IisCgiHandler` | provided because the WSGI reference defines them; run once per process |
| | `format_date_time(timestamp)` | `format_date_time(int64 unix_secs) -> str` | |
| | `read_environ()` | `read_environ() -> $map[str, str]` | |
| `wsgiref.validate` | `validator(application)` | `validator(WsgiApp app) -> WsgiApp` | |
| | `assert_`, `check_environ`, `check_input`, `check_errors`, `check_status`, `check_headers`, `check_content_type`, `check_exc_info`, `check_iterator` | `check_environ(&WsgiEnv) -> Result[$void, HttpServerError]` etc.; `assert_` as `wsgi_assert(bool, &str msg)` | `ERR_HSRV_WSGI_INVALID` |
| | `WSGIWarning`, `InputWrapper`, `ErrorWrapper`, `WriteWrapper`, `PartialIteratorWrapper`, `IteratorWrapper`, `LintApp` | `WsgiWarning`, `InputWrapper`, `ErrorWrapper`, `WriteWrapper`, `PartialIteratorWrapper`, `IteratorWrapper`, `LintApp` | |
| `wsgiref.types` | `StartResponse`, `WSGIEnvironment`, `WSGIApplication`, `InputStream`, `ErrorStream`, `FileWrapper` | `$type StartResponse`, `WsgiEnv`, `WsgiApp`, `InputStream`, `ErrorStream`, `FileWrapperKind` | structural types |

## 8. `xmlrpc.client`

| Python | Vetra | Signature and notes |
| :--- | :--- | :--- |
| `MAXINT`, `MININT` | `MAXINT: int32` (2147483647), `MININT: int32` | XML-RPC `int` is 32 bit; `int64` goes via `i8` extension |
| `PARSE_ERROR`, `SERVER_ERROR`, `APPLICATION_ERROR`, `SYSTEM_ERROR`, `TRANSPORT_ERROR` | same constants | `int32` fault codes (-32700, -32600, -32500, -32400, -32300) |
| `NOT_WELLFORMED_ERROR`, `UNSUPPORTED_ENCODING`, `INVALID_ENCODING_CHAR`, `INVALID_XMLRPC`, `METHOD_NOT_FOUND`, `INVALID_METHOD_PARAMS`, `INTERNAL_ERROR` | same constants | codes -32700, -32701, -32702, -32600, -32601, -32602, -32603 |
| `Error`, `ProtocolError`, `ResponseError`, `Fault` | `ERR_HSRV_RPC_*` values: `RpcProtocolFailure { url, errcode, errmsg, headers }`, `RpcFault { fault_code, fault_string }` | section 11 |
| `ServerProxy(uri, transport=None, encoding=None, verbose=False, allow_none=False, use_datetime=False, use_builtin_types=False, *, headers=(), context=None)` | `ServerProxy.new(&str uri, Option[Transport] transport, RpcOptions opts)` | `RpcOptions { str encoding, bool allow_none, bool use_datetime, bool verbose, HeaderMap headers, Option[TlsContext] context }`; attribute-style method access becomes `call(&str method, RpcValue[] params) -> $handle[Result[RpcValue, HttpServerError]]` and `$proxy` sugar `proxy.method(...)` lowered by the compiler to `call` |
| `ServerProxy.system.listMethods/methodSignature/methodHelp`, `system.multicall` | `list_methods`, `method_signature`, `method_help`, `multicall` | `multicall` via `MultiCall` |
| `ServerProxy.__close()`, `__transport` | `close`, `transport` | |
| `Transport` | `Transport` (`$cls`) | `user_agent`, `accept_gzip_encoding`, `encode_threshold`; `request(host, handler, body, verbose) -> $handle[...]`, `single_request`, `send_request`, `send_headers`, `send_content`, `parse_response`, `get_host_info`, `make_connection`, `close`, `getparser` as `make_parser` |
| `SafeTransport` | `TlsTransport` | `context` |
| `Marshaller` | `Marshaller` | `new(encoding, allow_none)`; `dumps(RpcValue[] values) -> Result[str, HttpServerError]`, `dump_nil`, `dump_bool`, `dump_long`, `dump_int`, `dump_double`, `dump_unicode`, `dump_bytes`, `dump_array`, `dump_struct`, `dump_datetime`, `dump_instance` |
| `Unmarshaller` | `Unmarshaller` | `new(use_datetime, use_builtin_types)`; `close`, `getmethodname`, `xml`, `start`, `data`, `end`, `end_dispatch`, `end_*` per tag as typed handlers |
| `dumps(params, methodname=None, methodresponse=None, encoding=None, allow_none=False)` | `dumps` | `(RpcValue[] params, Option[&str] method, bool is_response, &str encoding, bool allow_none) -> Result[str, HttpServerError]` |
| `loads(data, use_datetime=False, use_builtin_types=False)` | `loads` | `(&str data, bool use_datetime, bool use_builtin_types) -> Result[(RpcValue[], Option[str]), HttpServerError]` |
| `gzip_encode(data)`, `gzip_decode(data, max_decode=20971520)` | `gzip_encode`, `gzip_decode` | `(&uint8[] data, uint64 max_decode) -> Result[uint8[], HttpServerError]`; `ERR_HSRV_RPC_TOO_LARGE` |
| `GzipDecodedResponse` | `GzipDecodedResponse` | |
| `getparser(use_datetime=False, use_builtin_types=False)` | `make_parser` | `(bool use_datetime, bool use_builtin_types) -> (Parser, Unmarshaller)` |
| `DateTime` | `RpcDateTime` | `value: str` (ISO 8601 basic), `make_comparable`, `timetuple`, `encode`, `decode`, ordering and equality |
| `Binary` | `RpcBinary` | `data: uint8[]`, `decode(&str b64)`, `encode(&mut Writer)` |
| `boolean`, `Boolean` | `RpcBool` | alias of `bool` |
| `MultiCall`, `MultiCallIterator` | `MultiCall`, `MultiCallIterator` | `add(&str method, RpcValue[] params)`, `call() -> $handle[Result[MultiCallIterator, HttpServerError]]` |
| `_Method` | internal | |
| `escape(s)` | `rpc_escape` | `(&str s) -> str` |
| `WRAPPERS`, `FastParser`, `FastMarshaller`, `FastUnmarshaller` | internal | no C accelerator; not exposed |
| `RpcValue` | `$enum RpcValue { Nil, Bool(bool), Int(int32), Long(int64), Double(float64), Str(str), Bytes(uint8[]), DateTime(RpcDateTime), Array(RpcValue[]), Struct($map[str, RpcValue]) }` | struct keys are `str` |

## 9. `xmlrpc.server`

| Python | Vetra | Notes |
| :--- | :--- | :--- |
| `resolve_dotted_attribute(obj, attr, allow_dotted_names=True)` | `resolve_dotted_name` | `(&RpcRegistry r, &str name, bool allow_dotted) -> Result[RpcMethod, HttpServerError]`; names with a leading underscore are never resolved |
| `list_public_methods(obj)` | `list_public_methods` | `(&RpcRegistry r) -> str[]` |
| `SimpleXMLRPCDispatcher` | `RpcDispatcher` (`$cls`) | `new(bool allow_none, &str encoding, bool use_builtin_types)`; `register_instance(Registry inst, bool allow_dotted_names)`, `register_function(Fn f, Option[&str] name)` (decorator form `$rpc_method`), `register_introspection_functions`, `register_multicall_functions`, `_marshaled_dispatch` as `marshaled_dispatch(&uint8[] body, Option[DispatchFn] d, Option[&str] path) -> Result[uint8[], HttpServerError]`, `system_listMethods` as `system_list_methods`, `system_methodSignature` as `system_method_signature`, `system_methodHelp` as `system_method_help`, `system_multicall`, `_dispatch` as `dispatch` |
| `SimpleXMLRPCRequestHandler` | `RpcRequestHandler` | `rpc_paths: str[]` (default `["/", "/RPC2"]`), `encode_threshold: uint32` (1400), `aepattern`, `accept_encodings`, `is_rpc_path_valid`, `do_POST`, `decode_request_content`, `report_404`, `log_request` |
| `SimpleXMLRPCServer` | `RpcServer` | `new(SocketAddr addr, RpcRequestHandlerFactory h, bool log_requests, bool allow_none, &str encoding, bool bind_and_activate, bool use_builtin_types)`; `allow_reuse_address` |
| `MultiPathXMLRPCServer` | `MultiPathRpcServer` | `add_dispatcher(&str path, RpcDispatcher d)`, `get_dispatcher(&str path)`, `_marshaled_dispatch` |
| `CGIXMLRPCRequestHandler` | `CgiRpcRequestHandler` | `handle_xmlrpc(&[uint8] body)`, `handle_get`, `handle_request(Option[&[uint8]] body)` |
| `DocXMLRPCServer`, `DocXMLRPCRequestHandler`, `DocCGIXMLRPCRequestHandler`, `ServerHTMLDoc`, `XMLRPCDocGenerator` | `DocRpcServer`, `DocRpcRequestHandler`, `DocCgiRpcRequestHandler`, `RpcHtmlDoc`, `RpcDocGenerator` | `set_server_title`, `set_server_name`, `set_server_documentation`, `generate_html_documentation() -> str`; `do_GET` serves the HTML index; `markup`, `docroutine`, `docserver` produce escaped HTML |

## 10. `cgi` and `cgitb` (removed in Python 3.13)

Not provided; see decisions.

## 11. Error band and names

Band **PENDING** (request `R13-HSRV-01`; about 35 numbers). `HttpServerError : uint16`:

| Name | Number | Meaning |
| :--- | :--- | :--- |
| `ERR_HSRV_BIND_FAILED` | PENDING | bind failed |
| `ERR_HSRV_LISTEN_FAILED` | PENDING | listen/activate failed |
| `ERR_HSRV_ACCEPT_FAILED` | PENDING | accept failed |
| `ERR_HSRV_SHUTDOWN_DEADLOCK` | PENDING | `shutdown` from the serve routine |
| `ERR_HSRV_NOT_SERVING` | PENDING | `shutdown` on a stopped server |
| `ERR_HSRV_REQUEST_LINE_TOO_LONG` | PENDING | over `max_request_line` |
| `ERR_HSRV_TOO_MANY_HEADERS` | PENDING | over `max_headers` |
| `ERR_HSRV_BAD_REQUEST` | PENDING | unparsable request |
| `ERR_HSRV_BAD_VERSION` | PENDING | unsupported HTTP version |
| `ERR_HSRV_HEADER_INJECTION` | PENDING | CR or LF in header name/value |
| `ERR_HSRV_BAD_STATUS` | PENDING | status code outside 100..599 |
| `ERR_HSRV_HEADERS_SENT` | PENDING | header call after `end_headers` |
| `ERR_HSRV_PATH_ESCAPE` | PENDING | path outside `directory` |
| `ERR_HSRV_FILE_UNREADABLE` | PENDING | file open/read failed |
| `ERR_HSRV_CLIENT_GONE` | PENDING | peer closed mid-response |
| `ERR_HSRV_TIMEOUT` | PENDING | handler or socket timeout |
| `ERR_HSRV_COOKIE_ILLEGAL_KEY` | PENDING | illegal cookie key |
| `ERR_HSRV_COOKIE_BAD_ATTR` | PENDING | invalid cookie attribute |
| `ERR_HSRV_COOKIE_PARSE` | PENDING | `load` malformed |
| `ERR_HSRV_WSGI_INVALID` | PENDING | `validator` assertion |
| `ERR_HSRV_WSGI_HEADERS_SENT` | PENDING | `start_response` after body without `exc_info` |
| `ERR_HSRV_WSGI_BAD_APP_RESULT` | PENDING | result not iterable of bytes |
| `ERR_HSRV_RPC_PARSE` | PENDING | malformed XML-RPC (code -32700) |
| `ERR_HSRV_RPC_INVALID` | PENDING | invalid request (-32600) |
| `ERR_HSRV_RPC_METHOD_NOT_FOUND` | PENDING | (-32601) |
| `ERR_HSRV_RPC_BAD_PARAMS` | PENDING | (-32602) |
| `ERR_HSRV_RPC_INTERNAL` | PENDING | (-32603) |
| `ERR_HSRV_RPC_FAULT` | PENDING | carries `RpcFault` |
| `ERR_HSRV_RPC_PROTOCOL` | PENDING | non-200 reply; carries `RpcProtocolFailure` |
| `ERR_HSRV_RPC_TOO_LARGE` | PENDING | gzip over `max_decode` |
| `ERR_HSRV_RPC_UNSUPPORTED_TYPE` | PENDING | value not marshallable, or `None` without `allow_none` |
| `ERR_HSRV_RPC_INT_RANGE` | PENDING | `int` outside `MININT..MAXINT` |
| `ERR_HSRV_FLOAT_GATE` | PENDING | `Double` with floats disabled |
| `ERR_HSRV_PLATFORM_UNSUPPORTED` | PENDING | fork or `nobody_uid` on Windows |
| `ERR_HSRV_TLS` | PENDING | TLS handshake or context failure |

## 12. Decisions

| Item | Decision |
| :--- | :--- |
| `cgi`, `cgitb`, `CGIHTTPRequestHandler` | removed in Python 3.13 and 3.15; not provided; `wsgiref` CGI handlers remain because WSGI defines them |
| `HTTPStatus`/`HTTPMethod` | single shared definitions; the client doc references this section for the full member list |
| Blocking handler style | handlers are written synchronously inside a routine per connection (`$await` points are implicit I/O suspension), no OS thread per request |
| `ForkingMixin` | process pool with explicit spawn, never copy-on-write `fork` of a running runtime; unavailable on Windows |
| Default bind | `127.0.0.1` for `serve_test` and `SimpleHTTPRequestHandler` convenience entry (Python default is all interfaces; Vetra is safer); `0.0.0.0` must be explicit |
| `SimpleHTTPRequestHandler` safety | no symlink escape, no dot-file serving unless `serve_hidden`, `Content-Disposition` unchanged |
| XML-RPC security | no DTD, no external entities, max body 1 MiB default (`max_body`), gzip `max_decode` 20 MiB |
| `register_instance` dotted names | `allow_dotted_names` default false and not recommended |
| Attribute-style `ServerProxy` | `$proxy` sugar over `call` |
| `http.client` constants | stay in `std-net-library.md` |

## 13. Examples

```vetra
$import: $std::http_servers;
$cls: "Hello" : BaseHTTPRequestHandler {
    $fn:"do_get"(&mut self) -> $handle[Result[$void, HttpServerError]] {
        self.send_response(HttpStatus::OK.value(), Option::None);
        self.send_header("Content-Type", "text/plain")?;
        self.end_headers()?;
        $ret self.wfile.write_all("hello\n".bytes());
    }
}
$fn:"main"() -> $handle[Result[$void, HttpServerError]] {
    $var: ThreadingHttpServer srv <- ThreadingHttpServer::new(SocketAddr::parse("127.0.0.1:8080")?, Hello::factory(), true)?;
    $ret srv.serve_forever(Duration::from_millis(500u));
}
```

## 14. Test list

| Area | Cases |
| :--- | :--- |
| enums | every `HttpStatus` code, phrase, description, class predicates; `HttpMethodName` round trip with client enum |
| request parsing | HTTP/0.9, 1.0, 1.1; bad lines; header and line caps; `Expect: 100-continue`; keep-alive and `close_connection` |
| response | `send_response`/`send_header`/`end_headers` order, header injection reject, bodyless statuses, HEAD |
| `SimpleHTTPRequestHandler` | file, directory listing, index pages, `If-Modified-Since`, range absent, traversal and symlink escapes, `translate_path` table |
| cookies | quote/unquote round trip, every attribute, `load` malformed, `output` order, `SameSite`, `partitioned` |
| socketserver | TCP/UDP/Unix echo, threading and forking variants, `shutdown` from other routine, deadlock error, `timeout`, `handle_error`, `finish` always runs |
| wsgiref | `make_server` with `demo_app`, `validator` negative cases, `shift_path_info`, `request_uri`, `setup_testing_defaults`, `FileWrapper`, `WsgiHeaders`, CGI handlers |
| xmlrpc | `dumps`/`loads` for every type, int range, `allow_none`, datetime and binary, `multicall`, introspection, fault codes, gzip bomb cap, client against own server |
| errors | each `ERR_HSRV_*` |

## Container adapters

The unified value container (`docs/conventions/unified-value-container-format.md`) is the common format for sending and storing the messages of this module. Part `container` adds adapters; the public API above is unchanged. Each record is one sequential struct: schema name (text), version (uint 1), then the fields. Decoding verifies the whole value with the limits of the receiver first; wrong schema, wrong field kind, truncation and trailing children are refused. Sealing and encryption use the envelope of the container (`seal_value`, `open_value`, `encrypt_value`, `decrypt_value` in `std/crypto/secure_transport`).

| Functions | Schema | Fields in order |
| :--- | :--- | :--- |
| `http_servers_container_request_encode` / `_decode` | `http_servers_request` version 1 | method (text), target (text), minor (uint), close_connection (uint), head (bytes), body (bytes) |
| `http_servers_container_response_encode` / `_decode` | `http_servers_response` version 1 | status (uint), minor (uint), close_connection (uint), head (bytes), body (bytes) |
