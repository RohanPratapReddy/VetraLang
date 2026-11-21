# net module: interfaces and conventions

Facade `../net.vtra`, parts `common`, `bytes`, `ip`, `dns`, `socket`. Import `$import: $sn::net;` (compile with `--root sn=<vetra>/std/net`). Language level 9 (part `loopback`; the other parts need level 1). Names are `net_*`, `ERR_NET_*`, `DNS_*`, `AF_*`, `SOCK_*`.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, NetError]`, `NetError` enum (7300 .. 7329) | status `int64` (0 or the band number), `net_error_name` | payload enums and generics |
| `Ipv4Addr`, `Ipv6Addr`, `IpAddr`, `IpNet`, `SocketAddr` | family (4 or 6) plus 16 bytes; `net_ip_*`, `net_cidr_*`, `net_sockaddr_*` | records with methods |
| `Resolver`, `DnsRecord` | `net_dns_*` over message bytes; no resolver | async handles |
| `TcpStream`, `UdpSocket`, TLS, QUIC, DPDK | `net_socket_*` stubs returning `ERR_NET_UNSUPPORTED_PLATFORM` | OS and network access |

`bytes.vtra` holds the byte helpers (output cursor `NetOut`, comparisons, decimal and hex) that the other three net modules import as `../net/bytes`. Nothing in this module reads a file or the network.

Part `loopback` (language level 9): generics, traits, closures, async and float64 models over in-memory transports; see GAPS.md.

## http_client (parts `http_client_common`, `http_client_cookie`, `http_client_date`, `http_client_entry`, `http_client_headers`, `http_client_message`, `http_client_policy`, `http_client_status`, `http_client_transport`, `http_client_url`)

Facade `../http_client.vtra`, parts `common`, `status`, `url`, `headers`, `message`, `cookie`, `date`, `policy`, `transport`. Import `$import: $sn::net;` (compile with `--root sn=<vetra>/std/net --root sc=<vetra>/std/core --root cr=<vetra>/std/crypto`). Language level 1. Names are `hc_*`, `ERR_HTTP_*`, `HC_*`. `policy` uses `$sc::encoding` (Base64) and the `sha1` part of `$cr::primitives`.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, HttpClientError]` (7230 .. 7259) | status `int64`, `hc_error_name` | payload enums and generics |
| `Url`, `HttpResponse`, `CookieStore`, `HttpCache` | `HcUrl` (ranges of the source text), `HcResponse`, `HcJar` (caller tables), `HcCache` (parsed directives) | classes |
| `HttpMethod` enum | `HC_GET` .. `HC_PATCH` constants | enums |
| `HttpClient`, `Session`, `HttpxClient`, `MockTransport`, pools, HTTP/2 and HTTP/3 | none; `hc_connect`, `hc_send`, ... return `ERR_HTTP_NOT_BUILT` (the protocol error 7242) | sockets and TLS |

Every parser works on a byte slice and reports offsets; headers, cookies and the frontier use tables that the caller passes in. No function allocates or touches the network.

Part `client` (language level 9): generics, traits, closures, async and float64 models over in-memory transports; see GAPS.md.

## automation (parts `automation_common`, `automation_entry`, `automation_ipnet`, `automation_platform`, `automation_session`, `automation_ssh`)

Facade `../automation.vtra`, parts `common`, `ipnet`, `ssh`, `platform`, `session`. Import `$import: $sn::net;` (compile with `--root sn=<vetra>/std/net --root sf=<vetra>/std/file`). Language level 1. Names are `na_*`, `NaNet`, `ERR_NETAUTO_*`, `NA_*`. `ipnet` builds on the net module (`../net/ip`, `../net/dns`); `session` parses NETCONF replies with `$sf::xml_html`.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, NetAutoError]` (7330 .. 7349) | status `int64`, `na_error_name` | payload enums and generics |
| `IpAddress` (u128), `IpNetwork`, `IpInterface` | `NaNet` (family, prefix, 16 bytes) | 128 bit integers, classes |
| `SshAlgorithmPolicy`, `SshHostKeyPolicyKind` | comma lists in `na_ssh_default_list` and `na_ssh_legacy_list`, `NA_HK_*` | lists and enums |
| `DevicePlatform`, NAPALM drivers | a text table in `platform.vtra`, `na_platform_field` | records |
| `net_device_config_transaction_fsm` | `na_tx_step` over `NA_TX_*` states and `NA_EV_*` events | `$stmac` |
| SSH, SFTP, Netmiko, NAPALM, NETCONF, Nornir clients | `na_ssh_connect`, `na_device_connect`, ... return `ERR_NETAUTO_CAPABILITY_MISSING` after checking the host and port | sockets and SSH transport |

No function in this module reads a file or the network.

Part `automation` (language level 9): generics, traits, closures, async and float64 models over in-memory transports; see GAPS.md.

## browser_scraping (parts `browser_scraping_common`, `browser_scraping_crawl`, `browser_scraping_driver`, `browser_scraping_extract`, `browser_scraping_robots`, `browser_scraping_selector`)

Facade `../browser_scraping.vtra`, parts `common`, `selector`, `extract`, `robots`, `crawl`. Import `$import: $sn::net;` (compile with `--root sn=<vetra>/std/net --root sf=<vetra>/std/file --root sc=<vetra>/std/core --root cr=<vetra>/std/crypto`). Language level 1. Names are `bs_*`, `css_*`, `ERR_BROWSER_*`, `BS_*`.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, BrowserCrawlError]` (7260 .. 7268) | status `int64`; `ERR_BROWSER_SELECTOR_INVALID` 7269 added in the free part of the band | payload enums; registry row for 7269 |
| Playwright `Locator`, Selenium `By`, Scrapy `Selector`, Crawlee request queue | `CssSel` over an `xml_html` tree (`XDoc`), `bs_by_to_css`, `bs_extract_field`, `BsFrontier` | classes |
| `Page`, `Browser`, `WebDriver` | `bs_page_*`, `bs_browser_launch`, `bs_webdriver_new_session` stubs returning `ERR_BROWSER_NAVIGATION_FAILED` | a browser process |

Documents are parsed by `std/file` `xml_html` (`$sf::xml_html`), not by a second parser. The selector tables, the extraction buffers and the frontier tables are passed in by the caller.

Part `browser` (language level 9): generics, traits, closures, async and float64 models over in-memory transports; see GAPS.md.

## Container adapters (part `container`)

Names `net_container_<record>_encode` and `net_container_<record>_decode` for http_request, http_response, dns_rr, socket, socket_address, cookie, automation_result, scrape_page; helpers `net_container_schema_put` and `net_container_schema_check`. Encode takes the profile `&ValueLimits`, the fields, a scratch body buffer, the destination, the start bit and `&end`; decode takes the profile, the buffer, the start bit, one out per field (byte and text fields give a slice and `<field>_len`) and `&end`. Statuses are `ERR_VALUE_CONTAINER_*`. Imports are the submodules `$sc::value_container::base::errors`, `::limits`, `::record` (compile with `--root sc=<std/core>`; the tests also need `--root cr=<std/crypto>`).
