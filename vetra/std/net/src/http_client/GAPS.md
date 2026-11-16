# http_client: status of the document sections

Rigorous tests still to write: RFC 3986 section 5.4 full vector table plus the abnormal examples, URL parser corpus (WHATWG and RFC 3986 differences, IPv6 literals, percent edge cases), header block and chunked decoder fuzz corpus including request smuggling cases, Set-Cookie corpus (curl and Public Suffix List test files), HTTP date round trip over the whole range, redirect and retry tables from httpwg, cache age arithmetic, `status` table against the IANA registry.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2.1 methods | done | table of safe, idempotent, cacheable, body |
| 2.2 and 4.1 status codes | done | reason phrases and every alias of the table; generated once from the document |
| 2.3 framing | subset | status line, header block (obs-fold, bare LF, space before colon), Content-Length rules, Transfer-Encoding, chunked decode and encode; trailers are skipped, not returned; request parsing for servers is not built |
| 2.4 connection management | subset | reuse decision only |
| 3 native `$std::http`, 5 httpx, 6 urllib3 and curl_cffi | subset | `client`: transport trait, mock, retrying execute with sleep closure; real sockets, sessions, multipart, fingerprints blocked |
| 4 requests parity | blocked | names only through the status table |
| 7.1 redirects, 7.2 retries | subset | decisions and backoff schedule (integer milliseconds); no execution |
| 7.3 proxies | subset | `hc_no_proxy_match`; CONNECT and SOCKS blocked |
| 7.4 cookies | subset | parse, jar, ordering, prefixes, caps; short built in public suffix list; SameSite not enforced (as the document); Netscape file format blocked |
| 7.5 HSTS | subset | header parse and a four host store with subdomain lookup |
| 7.6 caching | subset | Cache-Control parse, current age, freshness lifetime; no store, no Vary, no revalidation |
| 7.7 authentication | subset | Basic; Digest, Bearer flows and NTLM blocked (MD5 not imported here) |
| 7.8 compression, charset, multipart, URLs | subset | URL parts, `hc_param_get` for charset and boundary; compression and multipart blocked; percent coding is `$sc::encoding` |
| 7.9 to 7.11 HTTP/2, HTTP/3, Happy Eyeballs | blocked | stubs |
| 7.12 WebSocket | subset | accept key, frame write and read with masking (`client`) |
| 8 pool | done | `client`: four slot pool, async fetch future; fingerprint machine blocked |
| 10 error taxonomy | done | all 30 codes and names |
| 12 edge cases | subset | CL and TE conflicts, duplicate lengths, redirect method rewrite, credential stripping, header injection, retry-after, HEAD framing, IPv6 brackets; HTTP/2 and 100-continue rows blocked |
| 13 security | subset | SSRF guard for literal addresses (`hc_host_blocked`); name resolution checks need the resolver |
