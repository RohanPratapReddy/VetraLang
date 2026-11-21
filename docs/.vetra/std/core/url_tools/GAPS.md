# url_tools: status of the document sections

Rigorous tests still to write: RFC 3986 section 5.4 vectors for `urljoin`, `urlsplit` corpus against the Python reference (IPv6, control bytes, scheme case, empty parts), `quote` and `unquote` round trips with invalid UTF-8, `parse_qsl` strict and blank cases, robots.txt corpora (Google test vectors, wildcards, ties), mime tables against `mimetypes.types_map`, password manager `reduce_uri` corpus.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 constants | subset | scheme sets as `ut_in_set`; `SCHEME_CHARS` as `ut_scheme_chars_ok`; `MAX_CACHE_SIZE` |
| 3 parse functions | subset | split, parse, unsplit, unparse, defrag, join, unwrap, quote family, unquote family, urlencode pair, parse_qs(l) iteration, split_* helpers (positional); no `replace`, no bytes result classes, no `encode`/`decode`; U+FFFD replacement of invalid UTF-8 not done |
| 4 result classes, netloc accessors | subset | username, password, hostname, port |
| 5 request functions | subset | pathname2url, url2pathname, proxy bypass (no CIDR), parse_http_list, keqv lookup; `urlopen`, `urlretrieve` validate and return `ERR_URL_TRANSPORT`; `getproxies` returns `ERR_URL_PLATFORM_UNSUPPORTED` |
| 6 request classes | subset | redirect decisions, password managers (default realm, prior auth), scheme policy; handlers, opener, Basic and Digest handlers, cookie processor, FTP handlers blocked; no Digest |
| 7 response, 8 error classes | subset | `UtResponse`, status failure code; bodies and `fp` blocked |
| 9 robotparser | done | parse, status rules, can_fetch (longest match, `*`, `$`), crawl delay, request rate, sitemaps; `read` returns `ERR_URL_TRANSPORT` |
| 10 mimetypes | subset | strict and common type tables (about 130 extensions), suffix and encoding maps, guess_type, guess_extension, guess_all_extensions, add_type check, line split; no file reading, no runtime `add_type` table |
| 11 webbrowser | subset | scheme rule, BROWSER list split, `%s` substitution; every browser class and `get`/`open` blocked |
| 14 error band | done | provisional numbers E7800 .. E7826; the registry row is still to be added in `error-handling-and-diagnostics.md` |

## Known divergences found by the differential run (tests/stdlib/network_protocols/rigor_url)

* `ut_urljoin` resolves through `hc_url_resolve` (RFC 3986 section 5.2, std/net): it answers `ERR_URL_INVALID` for a base that is not a plain absolute URL (control bytes, spaces, empty host with port), for a same-scheme reference such as `http:g`, and does not apply Python's rules for non hierarchical schemes (`tel:`, `urn:`), empty path segments, or scheme case. Python 3.14 `urljoin` accepts all of these.
* `ut_urlsplit` checks only that brackets are balanced; Python 3.11.4 and later also rejects a bracketed host that is not an IP literal and text after the closing bracket (`ftp://[::1]a/b`, `x://[a]/`).
* `ut_urlunsplit` follows Python before 3.12.4: `////x` unsplits to `//x`, and `HTTP:` to `HTTP://`.

## Container adapters (part `container`)

| Topic | Status | Notes |
| :--- | :--- | :--- |
| adapters (parts, response) | done | flat field lists over `value_container/record`; first children schema name and version |
| seal and encryption | done | through the value container envelope; tests flip every bit |
| adapters taking the offset based structs of this module directly | subset | the adapters take logical fields; callers pass slices of their buffers |
| streaming of bodies above the struct body limit (2^24 bits) | specified | refused with `ERR_VALUE_CONTAINER_LIMIT_EXCEEDED`; chunked bodies are for a later extension |
