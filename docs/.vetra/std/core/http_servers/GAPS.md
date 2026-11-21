# http_servers: status of the document sections

Rigorous tests still to write: request parser corpus (smuggling, obs-fold, oversize lines), `translate_path` traversal corpus, error page against `http.server` output, Morsel quoting corpus from CPython tests, XML-RPC marshal and parse corpus from `xmlrpc` tests, WSGI `validator` cases (PEP 3333), directory listing escaping.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 enums | subset | phrases through http_client table; descriptions for common codes only; method phrases |
| 3 constants and functions | subset | error page, content type, log and date strings; `serve_test`, `nobody_uid`, `best_family` blocked |
| 4.1 HTTPServer | blocked | `HsServer` defaults only |
| 4.2 BaseHTTPRequestHandler | subset | request line and header parsing with 400/414/431/505 codes, response writing, header injection check, send_error, dates; logging sinks, `Expect: 100-continue`, dispatch table beyond `hs_method_slot` blocked |
| 4.3 SimpleHTTPRequestHandler | subset | translate_path, guess_type, If-Modified-Since, directory listing text (caller sorts names); file reading blocked |
| 5 cookies | subset | key rules, quote and unquote, Morsel attributes, output, js_output, load; `BaseCookie` table mapping and `value_decode` hooks blocked |
| 6 socketserver | blocked | configuration model and shutdown rules only |
| 7 wsgiref | subset | util functions, header add with params, validator checks (status, headers, content type, start_response); servers, handlers and `FileWrapper` blocked |
| 8 xmlrpc.client | subset | escaping, writers for int, long, bool, string, nil, base64, array, struct, fault document; pull parser; Double gated (`ERR_HSRV_FLOAT_GATE`); `ServerProxy`, `Transport`, `MultiCall`, `DateTime`, gzip blocked |
| 9 xmlrpc.server | subset | method registry, name rules, system methods, path check, fault codes; dispatcher call and doc servers blocked |
| 10 cgi | done | not provided by decision |
| 11 error band | done | provisional numbers E7830 .. E7865 (`ERR_HSRV_SHORT_BUFFER`, `ERR_HSRV_NOT_BUILT` are additions) |

## Container adapters (part `container`)

| Topic | Status | Notes |
| :--- | :--- | :--- |
| adapters (request, response) | done | flat field lists over `value_container/record`; first children schema name and version |
| seal and encryption | done | through the value container envelope; tests flip every bit |
| adapters taking the offset based structs of this module directly | subset | the adapters take logical fields; callers pass slices of their buffers |
| streaming of bodies above the struct body limit (2^24 bits) | specified | refused with `ERR_VALUE_CONTAINER_LIMIT_EXCEEDED`; chunked bodies are for a later extension |
