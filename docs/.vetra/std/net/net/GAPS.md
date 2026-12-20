# net: status of the document sections

Rigorous tests still to write: IPv4 and IPv6 parse corpora (Python `ipaddress` and `inet_pton` comparison on generated text), canonical form round trips, CIDR containment on random pairs, DNS wire corpus with compression loops and truncation, socket address edge cases, every error code reachable.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2.1 IP addressing | subset | parse, RFC 5952 format, classification, CIDR network, contains, overlaps, netmask, socket addresses; no `hosts`, `subnets`, `supernet` iterators (see net_automation ipnet); mapped addresses print in hex form |
| 2.2 TCP, 2.3 UDP, 2.4 Unix sockets | subset | `loopback`: in-memory hub, byte pipes, async client and server, handler trait, `NetResult[T]`; socket listen, bind, shutdown, close, resolve for literals are real state logic; open, connect, accept, send, recv, TLS wrap, interface listing are real over the OS; QUIC is in `http_client/quic.vtra` and `quic_server.vtra` |
| RTT timer | done | `net_rtt_*` float64 RFC 6298 |
| 2.5 DNS | subset | name rules, wire encode and decode with compression, query builder, response header and record walker, A and AAAA rdata, reverse names, type table; no resolver, no cache, no DNSSEC |
| 2.6 interfaces and routes | blocked | stub |
| 2.7 constants | subset | families and socket kinds; option and message flag constants are not defined |
| 2B TLS, 2C to 2E socket, Twisted, Scapy | blocked | `net_tls_wrap` stub only |
| 3 DPDK and AF_XDP, 5 netpoller | blocked | DPDK and AF_XDP need privileged devices; no netpoller |
| 4 QUIC | subset | `quic.vtra`: version 1 with Retry (client side), loss recovery, NewReno, both flow control levels, key update, session resumption, 0-RTT and connection migration; `quic_server.vtra`: a listener for many connections; not built: path MTU probing, ECN, preferred_address, and on the server Retry and stateless reset |
| 8.1 error taxonomy | subset | NetError band complete; QuicError and DpdkError bands not defined |

| constant tables (socket_constants:socket) | vars | built | data tables added by the constants pass |

## http_client (parts `http_client_common`, `http_client_cookie`, `http_client_date`, `http_client_entry`, `http_client_headers`, `http_client_message`, `http_client_policy`, `http_client_status`, `http_client_transport`, `http_client_url`, `http_client_proxy`, `http_client_h2`, `http_client_h2_session`)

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
| 7.3 proxies | done | `proxy.vtra`: URL and environment configuration (NO_PROXY with names, suffixes, addresses, CIDR blocks, ports), HTTP forward, CONNECT, HTTPS proxy with TLS inside TLS, SOCKS4, 4a, 5, 5h; credentials are sent with the first CONNECT or request (no 407 round trip); `hc_pool_acquire_via` keys the pool on origin and proxy |
| 7.4 cookies | subset | parse, jar, ordering, prefixes, caps; short built in public suffix list; SameSite not enforced (as the document); Netscape file format blocked |
| 7.5 HSTS | subset | header parse and a four host store with subdomain lookup |
| 7.6 caching | subset | Cache-Control parse, current age, freshness lifetime; no store, no Vary, no revalidation |
| 7.7 authentication | subset | Basic; Digest, Bearer flows and NTLM blocked (MD5 not imported here) |
| 7.8 compression, charset, multipart, URLs | subset | URL parts, `hc_param_get` for charset and boundary; compression and multipart blocked; percent coding is `$sc::encoding` |
| 7.9 HTTP/2 | subset | `h2.vtra` (protocol engine), `h2_session.vtra` and `client.vtra`: ALPN h2 with HTTP/1.1 fallback and h2c, direct or through a proxy, many streams, flow control, streaming bodies both ways, RFC 9218 priorities, automatic reissue (REFUSED_STREAM, GOAWAY, HTTP_1_1_REQUIRED, 421, 429 and 502 to 504), connection reuse across host names; the reset rate is capped per connection rather than per second |
| 7.10 HTTP/3, 7.11 Happy Eyeballs | subset | `h3.vtra` over `quic.vtra`, with QPACK without a dynamic table; Happy Eyeballs for TCP in `socket/core.vtra` with the resolver of `resolver.vtra`; see the limits below |
| 7.12 WebSocket | subset | accept key, frame write and read with masking (`client`) |
| 8 pool | done | `client`: four slot pool, async fetch future; fingerprint machine blocked |
| 10 error taxonomy | done | all 30 codes and names |
| 12 edge cases | subset | CL and TE conflicts, duplicate lengths, redirect method rewrite, credential stripping, header injection, retry-after, HEAD framing, IPv6 brackets, HTTP/2 protocol violations; 100-continue rows blocked |
| 13 security | subset | SSRF guard for literal addresses (`hc_host_blocked`); name resolution checks need the resolver |

## automation (parts `automation_common`, `automation_entry`, `automation_ipnet`, `automation_platform`, `automation_session`, `automation_ssh`)

Rigorous tests still to write: `ipaddress` comparison on generated networks (collapse, exclude, summarize, supernet), IPv6 range summaries, algorithm negotiation corpus from OpenSSH, prompt and paging corpora per platform from captured sessions, secret redaction corpus, NETCONF framing round trips and RFC 6242 examples, rpc-error corpus of RFC 6241.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 paramiko SSH2 and SFTP | subset | `automation_ssh_client`: SSH 2 client over TCP, see the SSH client section below; SFTP not built |
| 3A Netmiko | subset | platform table (12 detailed platforms, 47 extended names), prompt and paging handling, error line detection, redaction; connection over `SshTransport` (exec channel, not an interactive shell); file transfer not built |
| mock device, runner, Nornir style runner, NETCONF session machine, async session, table cells | done | `automation` (trait, closures, async, float64 retry schedule); real transports stay stubs |
| 3B NAPALM | subset | driver name map and the transaction state machine; getters, compare, commit blocked |
| 4 Nornir, scrapli, TextFSM | subset | Nornir style runner with closures done; TextFSM engine and scrapli blocked (cell split only) |
| 4 NETCONF | subset | both framings, framing choice, rpc text for lock, unlock, get-config, commit, discard-changes, close-session, rpc-error classification; capabilities, notifications, sessions blocked |
| 4B SSH algorithm policy | subset | default and legacy lists, FIPS profile, filtering, negotiation, strict kex marker, host key decisions, RSA size; certificates, forwarding, SFTP extensions blocked |
| 4C ipaddress depth | done | IpAddress and IpNetwork operations, collapse, exclude, summarize range, reverse pointer, mapped, reserved; `hosts_iter`, `subnets` iterators and `IpInterface` not built |
| 5 transaction FSM | done | four transitions, commit failure rollback |
| 7.1 error taxonomy | done | all 20 codes and names |
| 7.4 edge cases | subset | strict network parse, prompt and error handling rows; timeouts, keepalive, Nornir rows blocked |

## browser_scraping (parts `browser_scraping_common`, `browser_scraping_crawl`, `browser_scraping_driver`, `browser_scraping_extract`, `browser_scraping_robots`, `browser_scraping_selector`)

Rigorous tests still to write: selector conformance corpus (web-platform-tests selectors subset, comparison with an HTML5 engine on generated documents), robots.txt corpus of RFC 9309 and the Google parser tests, canonical URL comparison with `w3lib` on generated URLs, frontier ordering and duplicate filtering under load, Scrapy `request_fingerprint` known answers.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 Playwright | subset | `browser`: page over fetcher trait, strict locators, click, fill; screenshots, tracing, network blocked |
| 3 Selenium | subset | `By` to CSS mapping and element reads; link text and XPath blocked; sessions blocked |
| 4A Scrapy | subset | `::text` and `::attr()` field extraction, link extraction against a base, canonical URL, fingerprint, frontier with priority, depth and duplicate filter, robots.txt; spiders, pipelines, middlewares, feeds, XPath blocked |
| 4B Crawlee | subset | request queue behaviour of the frontier; sessions, proxies, autoscaling blocked |
| 5 scheduler state machine | done | `bs_sched_next`, `bs_crawl_run` with pipeline closure |
| 7.1 error taxonomy | subset | 9 codes plus 7269 for an invalid selector |
| CSS features | subset | type, universal, id, class, attribute operators, first-child, last-child, only-child, empty, nth-child with a number, odd or even; `:not`, `:has`, `:is`, `an+b`, pseudo elements, escapes, namespaces not built |

## Container adapters (part `container`)

| Topic | Status | Notes |
| :--- | :--- | :--- |
| adapters (http_request, http_response, dns_rr, socket, socket_address, cookie, automation_result, scrape_page) | done | flat field lists over `value_container/record`; first children schema name and version |
| seal and encryption | done | through the value container envelope; tests flip every bit |
| adapters taking the offset based structs of this module directly | subset | the adapters take logical fields; callers pass slices of their buffers |
| streaming of bodies above the struct body limit (2^24 bits) | specified | refused with `ERR_VALUE_CONTAINER_LIMIT_EXCEEDED`; chunked bodies are for a later extension |

## SSH client (`automation/ssh_client.vtra`, test `tests/vdk/vlib_run/ssh_client_test.vtra`)

Built: version exchange, algorithm lists, curve25519-sha256 key exchange with the strict kex extension, ssh-ed25519 host key (signature verified, pinned key or policy), aes256-ctr and aes128-ctr, hmac-sha2-256 (encrypt and MAC), packets in both directions with sequence numbers, MAC checks, ignore, debug and extension info messages passed over; password and Ed25519 public key authentication; exec channels (several one after another on one connection), standard output and standard error, exit status, window adjustment for large output; `SshTransport` as the `NaTransport` of the device runner. Checked against OpenSSH 10.2 on loopback (the session part of the test runs only when an sshd listens on 127.0.0.1:22222 and says so when it is skipped).

Not built: interactive shells and pseudo terminals (so no prompt driven Netmiko sessions: `na_run_command` still strips the prompt of the mock device), SFTP, port forwarding, agent forwarding, keyboard interactive authentication, RSA and ECDSA keys, certificates, chacha20-poly1305 and the GCM ciphers, curve448, ecdh-nistp, diffie-hellman groups, sha1 macs, compression, re-keying during a session (a server that asks for it is not answered), known_hosts file parsing, encrypted or OpenSSH-format private key files (the Ed25519 key is passed as its 32 byte seed), IPv6 and host names (the socket layer takes dotted IPv4 or `localhost`), keep-alives. A packet's AES key schedule is recomputed for every packet (slow for bulk data: 300 KB took well under a second here, not tuned).

## HTTP/2, HTTP/3 and proxies

Tests in `tests/vdk/vlib_run`: `http_h2_proxy_test.vtra` with `data/http_h2_proxy_check.py` (node's HTTP/1.1, HTTP/2 and CONNECT servers, forward and SOCKS proxies, 95 cases), `http_h2_engine_test.vtra` (hostile and damaged bytes, priorities, flow control), `net_resolver_test.vtra` with `data/net_resolver_check.py` (12 cases), and `http_h3_test.vtra` with `data/http_h3_check.py` (OpenSSL's QUIC server, directly, with Retry and through a relay that loses, duplicates and reorders datagrams, 51 cases). QUIC itself: `quic_echo_test.vtra` with `data/quic_echo_check.py` (this server against this client and OpenSSL's, resumption, 0-RTT accepted and refused, migration, a changed source port, loss, 29 cases). Limits:

- Any number of TLS and QUIC connections can be open at once; each has its state in mapped memory of its own.
- `HcClient` switches to HTTP/3 from `Alt-Svc`, falls back to TCP, takes HTTP/3 through SOCKS5 and CONNECT-UDP proxies, and sends priorities. There are no HTTPS/SVCB DNS records, Happy Eyeballs does not apply to QUIC (addresses are tried one after another), and there is no HTTP/3 server.
- HTTP/3 reconnections of one `HcH3` resume the TLS session. They send no request as 0-RTT data: that is offered only on the QUIC interface (`quic_begin`), because early data can be replayed.
- A QUIC server accepts 0-RTT data only with a fresh ticket and a ClientHello it has not seen (the last 256 are remembered, in memory); streams that carried any are marked `early`. Tickets and that memory do not survive the listener, and are not shared between processes.
- AES-GCM in vlib is constant-time software: a few MB/s (about 7 MB/s for an HTTPS download here). ChaCha20-Poly1305 is faster, but the server picks the suite.
- Seen once and not reproduced in several hundred further runs: a 3 MB HTTP/3 download through a CONNECT-UDP proxy stopped at about 1.7 MB and ended with `ERR_HTTP_READ_TIMEOUT`. The cause is not known.
- The compiler does not free lists held by a struct that is returned or is an element of a list. These libraries release theirs explicitly; a caller must call `hc_reply_release`, `hc_client_close` and `hc_h3_close`.
