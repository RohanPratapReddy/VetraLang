# net module: interfaces and conventions

Facade `../net.vtra`, parts `common`, `bytes`, `ip`, `dns`, `socket`. Import `$import: $sn::net;` (compile with `--root sn=<vetra>/std/net/src`). Language level 9 (part `loopback`; the other parts need level 1). Names are `net_*`, `ERR_NET_*`, `DNS_*`, `AF_*`, `SOCK_*`.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, NetError]`, `NetError` enum (7300 .. 7329) | status `int64` (0 or the band number), `net_error_name` | payload enums and generics |
| `Ipv4Addr`, `Ipv6Addr`, `IpAddr`, `IpNet`, `SocketAddr` | family (4 or 6) plus 16 bytes; `net_ip_*`, `net_cidr_*`, `net_sockaddr_*` | records with methods |
| `Resolver`, `DnsRecord` | `net_dns_*` over message bytes; no resolver | async handles |
| `TcpStream`, `UdpSocket`, TLS, QUIC, DPDK | `net_socket_*` stubs returning `ERR_NET_UNSUPPORTED_PLATFORM` | OS and network access |

`bytes.vtra` holds the byte helpers (output cursor `NetOut`, comparisons, decimal and hex) that the other three net modules import as `../net/bytes`. Nothing in this module reads a file or the network.

Part `loopback` (language level 9): generics, traits, closures, async and float64 models over in-memory transports; see GAPS.md.
