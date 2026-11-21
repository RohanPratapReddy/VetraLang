# NETWORK SOCKETS & DPDK PACKET ACCELERATION STANDARD LIBRARY SPECIFICATION ($std::net)

- **NOTE**: This specification defines the architecture, socket interfaces, QUIC v1 endpoint/connection API and state machine, and kernel-bypass DPDK (Data Plane Development Kit) / AF_XDP packet ring bindings for `$std::net`, powered at runtime by [`network-engine.md`](../../engines/network-engine.md) (`IoUringWaitFreeReactor`, `HierarchicalTimingWheel`, `ZeroCopyPacketRing`). For high-level HTTP/1.1–3, FastAPI/GraphQL/gRPC routers, and full-stack Next.js/Django application servers built atop these sockets, see [`$std::backend`](../backend/std-backend-library.md); HTTP clients are in [`std-net-library.md`](std-net-library.md); TLS is in [`../crypto/std-crypto-secure-transport-library.md`](../crypto/std-crypto-secure-transport-library.md); network automation (SSH/NETCONF) in [`std-net-library.md`](std-net-library.md).
- **NOTE (execution model)**: Vetra is Hyper-Async. **Every operation that can wait on the network is `ASYNC`**: it returns `$handle[Result[T, NetError]]` (or `$handle[T]`) and completes via `$intr`/`$intr_cycle` when the reactor (`io_uring` completion, `epoll`/`kqueue` readiness, IOCP packet, or DPDK poll loop) signals; no call blocks an OS thread. Pure operations (address parsing and formatting, `htons`/`ntohl`, option getters/setters that are single `setsockopt`-style register writes, `local_addr`, `peer_addr`, packet building) are `COMPUTE`. `close()` is `COMPUTE` (immediate fd release; pending operations complete with `ERR_NET_CONNECTION_ABORTED`); `shutdown()` is `ASYNC` (waits for FIN/ACK when `linger` is on). The only SYNC-GATEs in this library are the backend gates it relies on and does not own: *top-half ISR acknowledgement* when `$std::net::dpdk` runs in interrupt mode (the bottom half is a normal `$routine`), and the *capability trap* raised when a raw/privileged operation is attempted without `$cap_net_raw` / `$cap_net_admin`. Each API group below states its class.
- **NOTE (memory tiers)**: socket buffers and `RecordBatch`-style packet buffers are `$tier2_dram`; DPDK/AF_XDP packet memory pools are pinned huge-page `$tier2_dram` mapped for NIC DMA (or `$tier3_cxl` when the NIC supports CXL.cache); GPUDirect receive lands directly in `$tier1_vram`; ring metadata that is touched per packet is kept in `$tier0_cache` (cache-line aligned, one ring per core). Tier aliases follow [`containers-and-constants.md`](../../conventions/containers-and-constants.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

## Table of contents

1. Architecture & sub-namespace layout
2. TCP, UDP, Unix-domain sockets, IP addressing, options, DNS, interfaces (`2.1`–`2.9`); TLS wrappers (`2B`); Python `socket`/`socketserver` parity (`2C`); Twisted (`2D`); Scapy (`2E`); execution classes of 2C–2E (`2F`)
3. Kernel-bypass: DPDK and AF_XDP
4. QUIC v1: endpoint, connection, streams, datagrams, lifecycle state machine
5. Async net poller & parallel nano-routine packet pipeline
6. Export declarations
7. Practical examples
8. Errors, ownership, edge cases, cross-language map, tests & benchmarks

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$std::net` spans both standard OS socket networking and high-performance kernel-bypass line-rate packet processing:

| Sub-Namespace | Description | Memory Tier Binding | Exec class |
| :--- | :--- | :--- | :--- |
| **`$std::net::ip`** | `IpAddr`/`Ipv4Addr`/`Ipv6Addr`/`IpNet` types, parsing, classification, interface and route queries | `COMPUTE` structs | COMPUTE (enumeration ASYNC) |
| **`$std::net::tcp`** | Stream-oriented connection sockets, keepalive, nodelay options, split halves, zero-copy send | `$vmem.$tier2_dram` | ASYNC I/O |
| **`$std::net::udp`** | Connectionless datagrams, broadcast, IP multicast groups, batched `recvmmsg`/`sendmmsg`, GSO/GRO | `$vmem.$tier2_dram` | ASYNC I/O |
| **`$std::net::unix`** | `AF_UNIX` stream/datagram/seqpacket, fd passing, abstract namespace | `$vmem.$tier2_dram` | ASYNC I/O |
| **`$std::net::dns`** | `lookup_host`, `getaddrinfo`, `Resolver` with search domains | `$tier2_dram` cache | ASYNC |
| **`$std::net::socket`** | Python `socket` & `socketserver` stdlib (`Socket`, `AddressFamily`, `SocketKind`, `getaddrinfo`, `TCPServer`) | `$vmem.$tier2_dram` | ASYNC I/O (shims) |
| **`$std::net::tls`** | TLS 1.2/1.3 & mTLS encrypted socket wrappers backed by [`$std::ssl`](../crypto/std-crypto-secure-transport-library.md) (normative API: `TlsConnector`/`TlsAcceptor`/`TlsStream` in the TLS doc §4) | `$vmem.$tier2_dram` | ASYNC |
| **`$std::net::twisted`** | Event-driven reactors, `Deferred`, `Protocol`/`Factory`, endpoints (`Twisted` parity) | `$vmem.$tier2_dram` / `$routine` | ASYNC (reactor) |
| **`$std::net::scapy`** | Interactive packet crafting (`Ether`/`IP`/`TCP`/`UDP`/`DNS`), L2/L3 send/sniff/`pcap` (`Scapy` parity) | Raw Socket / L2 Ring | COMPUTE (build/parse), ASYNC (send/sniff) |
| **`$std::net::quic`** | QUIC v1 encrypted multiplexed streams, 0-RTT resumption, connection migration, datagrams | `$vmem.$tier2_dram` | ASYNC |
| **`$std::net::dpdk`** | Kernel-bypass direct NIC packet rings (100GbE+ line rate) | DMA Packet Memory Pools | COMPUTE poll / ASYNC control |
| **`$std::net::xdp`** | AF_XDP (UMEM + fill/completion/RX/TX rings) | UMEM `$tier2_dram` (huge pages) | COMPUTE poll / ASYNC wakeup |

- **NIC MSI-X & NAPI Interrupt Coalescing Bridge**: Per-queue NIC RX/TX MSI-X IRQ affinity (`MsiXTable`) and NAPI poll budget throttling (`SoftIrqDispatcher::poll_budget`, `CustomInterruptConfig::coalesce_budget`) coordinate cleanly with [`$std::interrupts`](../systems/std-interrupts-library.md) so that the interrupt top half stays a SYNC-GATE ack and packet processing runs as an async bottom half on the pinned queue's `$routine`.

---

# 2. LOW-LEVEL TCP, UDP, UNIX SOCKETS & IP ADDRESSING ($std::net)

## 2.1 IP addressing types (`$std::net::ip`)

```vetra
$struct: Ipv4Addr { $buf[u8, 4] octets;
    $static $fn:"new"(u8 a, u8 b, u8 c, u8 d) -> Ipv4Addr;
    $static $fn:"parse"(&str s) -> Result[Ipv4Addr, NetError];                       # strict dotted-quad: no leading zeros ("010" rejected, avoids octal ambiguity), no whitespace; ERR_NET_ADDR_PARSE
    $fn:"is_loopback"() -> bool;  $fn:"is_private"() -> bool;             # 127/8; 10/8, 172.16/12, 192.168/16
    $fn:"is_link_local"() -> bool;  $fn:"is_multicast"() -> bool;         # 169.254/16; 224/4
    $fn:"is_broadcast"() -> bool;  $fn:"is_unspecified"() -> bool;  $fn:"is_documentation"() -> bool;   # 255.255.255.255; 0.0.0.0; 192.0.2/24, 198.51.100/24, 203.0.113/24
    $fn:"is_global"() -> bool;                                                 # not private/loopback/link-local/CGNAT 100.64/10/benchmarking 198.18/15/reserved 240/4
    $fn:"to_ipv6_mapped"() -> Ipv6Addr;                                        # ::ffff:a.b.c.d
    $fn:"to_u32_be"() -> u32;
    $fn:"to_string"() -> string;
}
$struct: Ipv6Addr { $buf[u8, 16] octets;
    $static $fn:"parse"(&str s) -> Result[Ipv6Addr, NetError];                       # RFC 5952 canonical output; accepts "::", embedded IPv4 tail, rejects zone ids (carried by SocketAddr.scope_id)
    $fn:"is_loopback"() -> bool;  $fn:"is_unspecified"() -> bool;  $fn:"is_multicast"() -> bool;
    $fn:"is_unique_local"() -> bool;  $fn:"is_unicast_link_local"() -> bool;          # fc00::/7 ; fe80::/10
    $fn:"to_ipv4_mapped"() -> Option[Ipv4Addr];
    $fn:"segments"() -> $arr[u16, 8];
    $fn:"to_string"() -> string;
}
$enum: IpAddr { V4(Ipv4Addr), V6(Ipv6Addr) }
$struct: IpNet { IpAddr addr; u8 prefix_len;
    $static $fn:"parse"(&str cidr) -> Result[IpNet, NetError];                       # "10.0.0.0/8", "2001:db8::/32"
    $fn:"contains"(&IpAddr a) -> bool;
    $fn:"network"() -> IpAddr;  $fn:"broadcast"() -> Option[IpAddr];  $fn:"netmask"() -> IpAddr;
    $fn:"hosts"() -> $iter[IpAddr];                                            # generator; skips network/broadcast for IPv4 prefixes <= /30
    $fn:"subnets"(u8 new_prefix) -> Result[$iter[IpNet], NetError];
    $fn:"supernet"() -> Option[IpNet];
    $fn:"overlaps"(&IpNet o) -> bool;
}
$fn:"aggregate_cidrs"(&$list[IpNet] nets) -> $list[IpNet];                          # collapse/merge adjacent and covered prefixes (Python ipaddress.collapse_addresses)

$struct: SocketAddr {
    string ip_address;
    u16 port;
    $field: Option[u32] scope_id;        # IPv6 zone / interface index (fe80::1%eth0)
    $field: Option[u32] flowinfo;
    $static $fn:"parse"(&str s) -> Result[SocketAddr, NetError];                    # "1.2.3.4:80", "[::1]:443", "[fe80::1%2]:22"
    $fn:"ip"() -> IpAddr;
    $fn:"is_ipv6"() -> bool;
}
```

All `COMPUTE`, `Copy`, `Send + Sync`. `SocketAddr` retains the string `ip_address` field of earlier drafts for source compatibility; `ip()` returns the typed form.

## 2.2 TCP (`TcpStream`, `TcpListener`)

```vetra
$class: "TcpStream" {
    $static $fn:"connect"(SocketAddr addr) -> $handle[Result[TcpStream, NetError]];                                   # ASYNC
    $static $fn:"connect_timeout"(SocketAddr addr, u64 timeout_ms) -> $handle[Result[TcpStream, NetError]];           # ASYNC; ERR_NET_TIMED_OUT
    $static $fn:"connect_host"(&str host, u16 port, ConnectOptions opts <- ConnectOptions::default()) -> $handle[Result[TcpStream, NetError]];   # ASYNC: resolve + Happy Eyeballs v2 (RFC 8305: IPv6 first, 250 ms stagger, resolution delay 50 ms)
    $fn:"read"(&mut $buf[u8] buffer) -> $handle[Result[u64, NetError]];                                    # ASYNC; Ok(0) = peer FIN
    $fn:"read_exact"(&mut $buf[u8] buffer) -> $handle[Result[$void, NetError]];                            # ASYNC; ERR_NET_UNEXPECTED_EOF if FIN first
    $fn:"read_vectored"(&mut $list[$buf[u8]] bufs) -> $handle[Result[u64, NetError]];                      # readv / io_uring READV
    $fn:"peek"(&mut $buf[u8] buffer) -> $handle[Result[u64, NetError]];                                        # MSG_PEEK
    $fn:"write"(&$buf[u8] buffer) -> $handle[Result[u64, NetError]];                                       # ASYNC; may write fewer bytes than buffer.len()
    $fn:"write_all"(&$buf[u8] buffer) -> $handle[Result[$void, NetError]];                                 # ASYNC; loops until done
    $fn:"write_vectored"(&$list[$buf[u8]] bufs) -> $handle[Result[u64, NetError]];                         # writev
    $fn:"send_zerocopy"(&$buf[u8] buffer) -> $handle[Result[$void, NetError]];                             # ASYNC: MSG_ZEROCOPY / io_uring SEND_ZC; completes when the NIC no longer references the pages (buffer must stay alive: the handle owns a borrow token)
    $fn:"sendfile"(&FileHandle file, u64 offset, u64 count) -> $handle[Result[u64, NetError]];             # ASYNC: sendfile(2)/splice; kernel-side copy
    $fn:"flush"() -> $handle[Result[$void, NetError]];                                                       # drains user-space write queue (not an fsync of the peer)
    $fn:"shutdown"(ShutdownHow how) -> $handle[Result[$void, NetError]];                                   # ASYNC
    $fn:"split"() -> (TcpReadHalf, TcpWriteHalf);                                                                 # COMPUTE; independent full-duplex halves
    $fn:"close"() -> void;                                                                                        # COMPUTE: immediate release
    $fn:"local_addr"() -> Result[SocketAddr, NetError];                                                          # COMPUTE
    $fn:"peer_addr"() -> Result[SocketAddr, NetError];
    $fn:"set_nodelay"(bool enable) -> Result[$void, NetError];                                             # TCP_NODELAY (COMPUTE: one setsockopt)
    $fn:"set_keepalive"(Option[KeepAlive] ka) -> Result[$void, NetError];
    $fn:"set_linger"(Option[u32] seconds) -> Result[$void, NetError];
    $fn:"set_recv_buffer_size"(u32 bytes) -> Result[$void, NetError];
    $fn:"set_send_buffer_size"(u32 bytes) -> Result[$void, NetError];
    $fn:"set_user_timeout"(u32 ms) -> Result[$void, NetError];                                             # TCP_USER_TIMEOUT (Linux)
    $fn:"set_congestion_control"(&str algo) -> Result[$void, NetError];                                    # "cubic", "bbr", "reno"
    $fn:"set_tos"(u8 tos) -> Result[$void, NetError];                                                      # DSCP/ECN
    $fn:"set_ttl"(u32 ttl) -> Result[$void, NetError];
    $fn:"set_quickack"(bool on) -> Result[$void, NetError];
    $fn:"set_cork"(bool on) -> Result[$void, NetError];                                                    # TCP_CORK / TCP_NOPUSH
    $fn:"set_fastopen_connect"(bool on) -> Result[$void, NetError];
    $fn:"tcp_info"() -> Result[TcpInfo, NetError];                                                               # TCP_INFO (rtt, cwnd, retrans...)
    $fn:"take_error"() -> Option[NetError];                                                                  # SO_ERROR
}
$struct: ConnectOptions { u64 connect_timeout_ms <- 10000u64; Option[SocketAddr] bind_local; Option[string] bind_device; bool happy_eyeballs <- true; bool fastopen <- false; bool mptcp <- false; }
$struct: KeepAlive { u32 idle_secs <- 7200u32; u32 interval_secs <- 75u32; u32 probes <- 9u32; }
$enum: ShutdownHow : u8 { Read = 0, Write = 1, Both = 2 }
$struct: TcpInfo { u32 rtt_us; u32 rttvar_us; u32 snd_cwnd; u32 snd_mss; u32 retransmits; u32 total_retrans; u64 bytes_acked; u64 bytes_received; u32 delivery_rate_bps_lo; }

$class: "TcpListener" {
    $static $fn:"bind"(SocketAddr addr) -> Result[TcpListener, NetError];                                             # COMPUTE: bind + listen (backlog 128)
    $static $fn:"bind_with"(SocketAddr addr, ListenOptions opts) -> Result[TcpListener, NetError];
    $fn:"accept"() -> $handle[Result[(TcpStream, SocketAddr), NetError]];                                        # ASYNC; accept4(SOCK_NONBLOCK|SOCK_CLOEXEC)
    $fn:"accept_multishot"() -> $handle[$stream[Result[(TcpStream, SocketAddr), NetError]]];                     # ASYNC: one io_uring multishot-accept SQE feeds a stream
    $fn:"incoming"() -> $stream[Result[TcpStream, NetError]];
    $fn:"local_addr"() -> Result[SocketAddr, NetError];
    $fn:"local_port"() -> u16;
}
$struct: ListenOptions { i32 backlog <- 128; bool reuse_addr <- true; bool reuse_port <- false; bool only_v6 <- false; bool defer_accept <- false; bool fastopen <- false; Option[string] bind_device; }
```

Execution classes: `connect*`, `read*`, `write*`, `send_zerocopy`, `sendfile`, `shutdown`, `accept*`, `flush` = `ASYNC`; getters/setters, `split`, `close`, `local_addr`/`peer_addr`, `bind` = `COMPUTE`. Thread-safety: `read` and `write` from different tasks on one `TcpStream` is safe through `split()`; concurrent same-direction use requires `&mut` (single owner). Complexity per call: one SQE (io_uring) or one syscall (epoll). `SIGPIPE` is never raised (`MSG_NOSIGNAL`/`SO_NOSIGPIPE`).

## 2.3 UDP (`UdpSocket`)

```vetra
$class: "UdpSocket" {
    $static $fn:"bind"(SocketAddr addr) -> Result[UdpSocket, NetError];                                               # COMPUTE
    $static $fn:"bind_with"(SocketAddr addr, UdpOptions opts) -> Result[UdpSocket, NetError];
    $fn:"connect"(SocketAddr peer) -> Result[$void, NetError];                                             # COMPUTE: sets default peer + kernel filters other sources
    $fn:"send_to"(&$buf[u8] data, SocketAddr target) -> $handle[Result[u64, NetError]];                        # ASYNC; datagram is atomic: all or nothing
    $fn:"recv_from"(&mut $buf[u8] buffer) -> $handle[Result[(u64, SocketAddr), NetError]];                     # ASYNC; datagram larger than buffer is truncated (MSG_TRUNC reported by recv_msg)
    $fn:"send"(&$buf[u8] data) -> $handle[Result[u64, NetError]];                                              # connected socket
    $fn:"recv"(&mut $buf[u8] buffer) -> $handle[Result[u64, NetError]];
    $fn:"recv_msg"(&mut $buf[u8] buffer, &mut RecvMeta meta) -> $handle[Result[u64, NetError]];                # recvmsg with ancillary data (pktinfo, ECN, TTL, timestamp, truncation flag)
    $fn:"send_batch"(&$list[UdpPacket] pkts) -> $handle[Result[u32, NetError]];                                # sendmmsg / io_uring batch; returns number sent
    $fn:"recv_batch"(&mut $list[UdpPacket] pkts) -> $handle[Result[u32, NetError]];                            # recvmmsg
    $fn:"send_gso"(&$buf[u8] data, u16 segment_size, SocketAddr target) -> $handle[Result[u64, NetError]];     # UDP_SEGMENT: one syscall, N wire datagrams
    $fn:"set_gro"(bool on) -> Result[$void, NetError];                                                     # UDP_GRO receive coalescing
    $fn:"set_broadcast"(bool on) -> Result[$void, NetError];
    $fn:"join_multicast_v4"(Ipv4Addr group, Ipv4Addr iface) -> Result[$void, NetError];
    $fn:"leave_multicast_v4"(Ipv4Addr group, Ipv4Addr iface) -> Result[$void, NetError];
    $fn:"join_multicast_v6"(Ipv6Addr group, u32 iface_index) -> Result[$void, NetError];
    $fn:"leave_multicast_v6"(Ipv6Addr group, u32 iface_index) -> Result[$void, NetError];
    $fn:"set_multicast_loop"(bool on) -> Result[$void, NetError];
    $fn:"set_multicast_ttl"(u32 ttl) -> Result[$void, NetError];
    $fn:"set_recv_ecn"(bool on) -> Result[$void, NetError];
    $fn:"set_dont_fragment"(bool on) -> Result[$void, NetError];                                           # IP_MTU_DISCOVER=DO / IPV6_DONTFRAG (QUIC PMTU)
    $fn:"local_addr"() -> Result[SocketAddr, NetError];
    $fn:"local_port"() -> u16;
}
$struct: UdpOptions { bool reuse_addr <- false; bool reuse_port <- false; u32 recv_buffer <- 4194304u32; u32 send_buffer <- 4194304u32; bool only_v6 <- false; Option[string] bind_device; }
$struct: UdpPacket { $buf[u8] data; SocketAddr peer; Option[u16] segment_size; }
$struct: RecvMeta { Option[IpAddr] dst_ip; Option[u32] if_index; Option[u8] ecn; Option[u8] ttl; Option[u64] timestamp_ns; bool truncated; Option[u16] gro_segment_size; }
```

Max UDP payload 65507 B (IPv4) / 65527 B (IPv6, jumbograms excluded); practical datagram size = path MTU − 28 (IPv4) or − 48 (IPv6). `recv_from` into a buffer smaller than the datagram silently truncates (like POSIX) — use `recv_msg` and check `meta.truncated`. Multicast loopback default on; TTL default 1.

## 2.4 Unix-domain sockets (`$std::net::unix`)

```vetra
$struct: UnixAddr { Option[string] path; Option[$buf[u8]] abstract_name; }                    # abstract namespace on Linux (leading NUL), path limit 107 B (sun_path)
$class: "UnixStream" {
    $static $fn:"connect"(&UnixAddr addr) -> $handle[Result[UnixStream, NetError]];
    $static $fn:"pair"() -> Result[(UnixStream, UnixStream), NetError];                         # socketpair
    $fn:"read"(&mut $buf[u8] b) -> $handle[Result[u64, NetError]];
    $fn:"write"(&$buf[u8] b) -> $handle[Result[u64, NetError]];
    $fn:"send_fds"(&$buf[u8] data, &$list[FileHandle] fds) -> $handle[Result[u64, NetError]];        # SCM_RIGHTS
    $fn:"recv_fds"(&mut $buf[u8] data, usize max_fds) -> $handle[Result[(u64, $list[FileHandle]), NetError]];
    $fn:"peer_cred"() -> Result[PeerCred, NetError];                                                      # SO_PEERCRED / LOCAL_PEERCRED: pid, uid, gid
}
$struct: PeerCred { u32 pid; u32 uid; u32 gid; }
$class: "UnixListener" { $static $fn:"bind"(&UnixAddr addr) -> Result[UnixListener, NetError]; $fn:"accept"() -> $handle[Result[(UnixStream, UnixAddr), NetError]]; }
$class: "UnixDatagram" { $static $fn:"bind"(&UnixAddr addr) -> Result[UnixDatagram, NetError]; $fn:"send_to"(&$buf[u8] d, &UnixAddr t) -> $handle[Result[u64, NetError]]; $fn:"recv_from"(&mut $buf[u8] b) -> $handle[Result[(u64, UnixAddr), NetError]]; }
$class: "UnixSeqPacket" { $static $fn:"connect"(&UnixAddr a) -> $handle[Result[UnixSeqPacket, NetError]]; $fn:"send"(&$buf[u8] m) -> $handle[Result[u64, NetError]]; $fn:"recv"(&mut $buf[u8] b) -> $handle[Result[u64, NetError]]; }   # message boundaries preserved
```
Windows maps `UnixStream`/`UnixListener` to `AF_UNIX` (Windows 10 1803+); fd passing is Unix-only (`ERR_NET_UNSUPPORTED_PLATFORM`).

## 2.5 DNS (`$std::net::dns`)

```vetra
$fn:"lookup_host"(&str host, u16 port) -> $handle[Result[$list[SocketAddr], NetError]];                  # ASYNC: getaddrinfo-compatible (RFC 6724 ordering); uses the system resolver or the built-in stub
$class: "Resolver" {
    $static $fn:"system"() -> Result[Resolver, NetError];                                                # /etc/resolv.conf, nsswitch, search domains, ndots
    $static $fn:"new"(ResolverConfig cfg) -> Resolver;
    $fn:"resolve_ip"(&str name) -> $handle[Result[$list[IpAddr], NetError]];                      # A + AAAA in parallel
    $fn:"query"(&str name, DnsRecordType t) -> $handle[Result[$list[DnsRecord], NetError]];       # A, AAAA, CNAME, MX, TXT, SRV, NS, PTR, CAA, HTTPS/SVCB, SOA
    $fn:"reverse"(IpAddr ip) -> $handle[Result[$list[string], NetError]];
    $fn:"flush_cache"() -> void;
}
$struct: ResolverConfig { $list[SocketAddr] nameservers; $list[string] search; u8 ndots <- 1u8; u64 timeout_ms <- 5000u64; u8 attempts <- 2u8; bool use_tcp_fallback <- true; DnsTransport transport <- DnsTransport::Udp; bool cache <- true; u32 cache_size <- 1024u32; bool validate_dnssec <- false; }
$enum: DnsTransport : u8 { Udp = 0, Tcp = 1, Tls = 2, Https = 3 }       # DoT (RFC 7858), DoH (RFC 8484)
$enum: DnsRecordType : u16 { A = 1, NS = 2, CNAME = 5, SOA = 6, PTR = 12, MX = 15, TXT = 16, AAAA = 28, SRV = 33, SVCB = 64, HTTPS = 65, CAA = 257 }
$struct: DnsRecord { string name; DnsRecordType rtype; u32 ttl; $buf[u8] rdata; }
```
Negative caching follows RFC 2308 (SOA minimum); TTL clamps `[1 s, 1 day]`; case-randomised queries (0x20) enabled for UDP; source-port randomisation always on.

## 2.6 Network interfaces and routes

```vetra
$struct: NetworkInterface { string name; u32 index; $list[IpNet] addrs; Option[$buf[u8, 6]] mac; u32 mtu; bool up; bool loopback; bool multicast; bool running; u64 rx_bytes; u64 tx_bytes; }
$fn:"list_interfaces"() -> $handle[Result[$list[NetworkInterface], NetError]];                 # ASYNC (netlink RTM_GETLINK/GETADDR, GetAdaptersAddresses, getifaddrs)
$fn:"default_route"() -> $handle[Result[Option[RouteEntry], NetError]];
$struct: RouteEntry { IpNet dst; Option[IpAddr] gateway; u32 if_index; u32 metric; }
```
Mutating interfaces/routes needs `$cap_net_admin` and lives in the `senvirt`-style system docs (not here).

## 2.7 Socket-level constants

| Constant group | Values exposed |
| :--- | :--- |
| `AddressFamily` | `AF_UNSPEC`, `AF_INET`, `AF_INET6`, `AF_UNIX`, `AF_PACKET`, `AF_NETLINK`, `AF_XDP`, `AF_VSOCK` |
| `SocketKind` | `SOCK_STREAM`, `SOCK_DGRAM`, `SOCK_RAW`, `SOCK_RDM`, `SOCK_SEQPACKET` (+ flags `SOCK_NONBLOCK`, `SOCK_CLOEXEC` always set by the library) |
| `SocketOptionLevel` | `SOL_SOCKET` (`SO_REUSEADDR`, `SO_REUSEPORT`, `SO_KEEPALIVE`, `SO_LINGER`, `SO_RCVBUF`, `SO_SNDBUF`, `SO_RCVTIMEO` (ignored: timeouts are per-operation), `SO_BROADCAST`, `SO_BINDTODEVICE`, `SO_BUSY_POLL`, `SO_INCOMING_CPU`, `SO_ZEROCOPY`, `SO_TIMESTAMPING`), `IPPROTO_TCP`, `IPPROTO_IP`, `IPPROTO_IPV6`, `IPPROTO_UDP` |
| `MsgFlags` | `MSG_PEEK`, `MSG_OOB`, `MSG_DONTWAIT`, `MSG_WAITALL`, `MSG_TRUNC`, `MSG_NOSIGNAL`, `MSG_ZEROCOPY` |

## 2.8 Worked example — async TCP echo server and client with split halves and backpressure

```vetra
at $env:$path::$default <- "std.net" get { "TcpListener", "TcpStream", "SocketAddr" }

$async $fn:"echo_conn"(TcpStream s) -> Result[$void, NetError] {
    s.set_nodelay(true)?;
    $var: $buf[u8, 16384] buf <- [0u8; 16384];
    $loop {
        $var: u64 n <- $await s.read(&mut buf)?;
        if (n == 0u64) { $break; }
        $await s.write_all(&buf[0..(n as usize)])?;      # suspends under peer backpressure; never buffers unboundedly
    }
    $await s.shutdown(ShutdownHow::Write)?;
    $ret Ok(());
}

$async $fn:"echo_server"(u16 port) -> Result[$void, NetError] {
    $var: TcpListener l <- TcpListener::bind_with(SocketAddr { ip_address: "0.0.0.0", port: port }, ListenOptions { reuse_port: true, backlog: 1024 })?;
    $loop {
        $var: (TcpStream s, SocketAddr peer) <- $await l.accept()?;
        $spawn echo_conn(s);                              # one $micro_routine per connection
    }
}

$async $fn:"echo_client"(&str host, u16 port, &$buf[u8] msg) -> Result[$buf[u8], NetError] {
    $var: TcpStream c <- $await TcpStream::connect_host(host, port, ConnectOptions::default())?;
    $await c.write_all(msg)?;
    $var: $buf[u8] reply <- $buf[u8]::zeroed(msg.len());
    $await c.read_exact(&mut reply)?;
    $ret Ok(reply);
}
```

## 2.9 Worked example — UDP multicast listener with batched receive

```vetra
$async $fn:"multicast_listener"(Ipv4Addr group, u16 port) -> Result[$void, NetError] {
    $var: UdpSocket sock <- UdpSocket::bind_with(SocketAddr { ip_address: "0.0.0.0", port: port }, UdpOptions { reuse_addr: true, reuse_port: true })?;
    sock.join_multicast_v4(group, Ipv4Addr::new(0u8, 0u8, 0u8, 0u8))?;
    sock.set_multicast_loop(false)?;
    $var: $list[UdpPacket] batch <- UdpPacket::pool(64usize, 1500usize);
    $loop {
        $var: u32 n <- $await sock.recv_batch(&mut batch)?;
        $for: i in 0u32..n { handle_datagram(&batch[i as usize].data, &batch[i as usize].peer); }
    }
}
```

---

## 2B. TLS SOCKET WRAPPERS (`$std::net::tls`, backed by `$std::ssl` & `$std::openssl`)

`TlsConnector`, `TlsAcceptor` and `TlsStream` are **defined normatively in [`std-crypto-secure-transport-library.md`](../crypto/std-crypto-secure-transport-library.md) §4.2** (async `connect`/`accept`/`read`/`write`/`shutdown`, configs, resumption, 0-RTT, ECH). This document re-exports them under `$std::net::tls` and does not define a second copy (one owner per symbol). The previous draft's `TlsConnector::from_ssl_context(SSLContext)` / `TlsAcceptor::from_ssl_context(SSLContext)` constructors are retained for source compatibility as thin adapters declared in the TLS document; their `connect`/`accept` are `ASYNC`. Typical use over the sockets above:

```vetra
at $env:$path::$default <- "std.net.tls" get { "TlsConnector", "TlsClientConfig", "TlsProfile" }

$async $fn:"https_connect"(&str host) -> Result[TlsStream, TlsError] {
    $var: TlsConnector c <- TlsConnector::new(TlsClientConfig::builder(TlsProfile::INTERMEDIATE).build()?);
    $var: TcpStream tcp <- $await TcpStream::connect_host(host, 443u16, ConnectOptions::default())?;
    $ret $await c.connect(host, tcp);
}
```

## 2C-2E. PYTHON `socket`/`socketserver` (2C), TWISTED (2D) AND SCAPY (2E) PARITY SURFACES

```vetra
# ==========================================
# 2C. Python socket & socketserver Stdlib Parity ($std::net::socket)
# ==========================================
$enum: AddressFamily { AF_UNSPEC, AF_INET, AF_INET6, AF_UNIX, AF_PACKET, AF_NETLINK }
$enum: SocketKind    { SOCK_STREAM, SOCK_DGRAM, SOCK_RAW, SOCK_RDM, SOCK_SEQPACKET }
$enum: MsgFlags      { MSG_PEEK, MSG_OOB, MSG_DONTWAIT, MSG_WAITALL }
$enum: SocketOptionLevel { SOL_SOCKET, IPPROTO_TCP, IPPROTO_IP, IPPROTO_IPV6, IPPROTO_UDP }

$struct: AddrInfo {
    AddressFamily family;
    SocketKind socktype;
    u32 proto;
    str canonname;
    SocketAddr sockaddr;
}

$cls: "Socket" {
    $static $method: "new"(AddressFamily family <- AddressFamily::AF_INET, SocketKind kind <- SocketKind::SOCK_STREAM, u32 proto <- 0u32) -> Result[Socket, SocketTimeoutError];
    $mtd:"bind"(SocketAddr addr) -> Result[$void, SocketTimeoutError];
    $mtd:"listen"(i32 backlog <- 128) -> Result[$void, SocketTimeoutError];
    $mtd:"accept"() -> Result[(Socket, SocketAddr), SocketTimeoutError];
    $mtd:"connect"(SocketAddr addr) -> Result[$void, SocketTimeoutError];
    $mtd:"connect_ex"(SocketAddr addr) -> i32;
    $mtd:"send"(&$buf[u8] data, u32 flags <- 0u32) -> Result[usize, SocketTimeoutError];
    $mtd:"sendall"(&$buf[u8] data, u32 flags <- 0u32) -> Result[$void, SocketTimeoutError];
    $mtd:"recv"(usize bufsize, u32 flags <- 0u32) -> Result[$buf[u8], SocketTimeoutError];
    $mtd:"recvfrom"(usize bufsize, u32 flags <- 0u32) -> Result[($buf[u8], SocketAddr), SocketTimeoutError];
    $mtd:"sendto"(&$buf[u8] data, SocketAddr addr) -> Result[usize, SocketTimeoutError];
    $mtd:"setsockopt"(SocketOptionLevel level, u32 optname, i32 value) -> Result[$void, NetError];
    $mtd:"getsockopt"(SocketOptionLevel level, u32 optname) -> Result[i32, NetError];
    $mtd:"settimeout"(Option[f64] timeout_secs) -> void;
    $mtd:"setblocking"(bool flag) -> void;
    $mtd:"shutdown"(i32 how) -> void;
    $mtd:"close"() -> void;
}

$cls: "TCPServer"          { $static $method: "new"(SocketAddr addr, Any handler_cls) -> Result[TCPServer, NetError]; $mtd:"serve_forever"() -> void; $mtd:"shutdown"() -> void; }
$cls: "UDPServer"          { $static $method: "new"(SocketAddr addr, Any handler_cls) -> Result[UDPServer, NetError]; $mtd:"serve_forever"() -> void; }
$cls: "ThreadingTCPServer" { $static $method: "new"(SocketAddr addr, Any handler_cls) -> Result[ThreadingTCPServer, NetError]; $mtd:"serve_forever"() -> void; }
$trait: StreamRequestHandler   { $fn:"handle"() -> void; }
$trait: DatagramRequestHandler { $fn:"handle"() -> void; }

$fn:"create_connection"(SocketAddr addr, Option[f64] timeout <- None, Option[SocketAddr] source_address <- None) -> Result[Socket, SocketTimeoutError];
$fn:"create_server"(SocketAddr addr, AddressFamily family <- AddressFamily::AF_INET, i32 backlog <- 128, bool reuse_port <- false) -> Result[Socket, NetError];
$fn:"socketpair"(AddressFamily family <- AddressFamily::AF_UNIX, SocketKind kind <- SocketKind::SOCK_STREAM) -> Result[(Socket, Socket), NetError];
$fn:"getaddrinfo"(str host, u16 port, AddressFamily family <- AddressFamily::AF_UNSPEC) -> Result[$list[AddrInfo], NetError];
$fn:"getnameinfo"(SocketAddr sockaddr, i32 flags <- 0) -> Result[(str, str), NetError];
$fn:"getfqdn"(Option[str] name <- None) -> str;
$fn:"gethostname"() -> str;
$fn:"gethostbyname"(str hostname) -> Result[str, NetError];
$fn:"inet_pton"(AddressFamily family, str ip_string) -> Result[$buf[u8], NetError];
$fn:"inet_ntop"(AddressFamily family, &$buf[u8] packed_ip) -> Result[str, NetError];
$fn:"htonl"(u32 x) -> u32;
$fn:"htons"(u16 x) -> u16;
$fn:"ntohl"(u32 x) -> u32;
$fn:"ntohs"(u16 x) -> u16;

# ==========================================
# 2D. Twisted Event-Driven Networking ($std::net::twisted)
# ==========================================
$cls: "TwistedFailure" { $field: str error_type; $field: str message; $mtd:"getErrorMessage"() -> str; }

$cls: "Deferred"[T] {
    $static $method: "new"() -> Deferred[T];
    $mtd:"addCallback"(fn(T) -> Any cb) -> Self;
    $mtd:"addErrback"(fn(&TwistedFailure) -> Any eb) -> Self;
    $mtd:"addBoth"(fn(Any) -> Any cb) -> Self;
    $mtd:"callback"(T result) -> void;
    $mtd:"errback"(TwistedFailure fail) -> void;
}

$cls: "DeferredList" {
    $static $method: "new"(&$list[Deferred[Any]] deferreds, bool fireOnOneCallback <- false, bool fireOnOneErrback <- false) -> Deferred[$list[(bool, Any)]];
}

$trait: TwistedProtocol {
    $fn:"connectionMade"() -> void;
    $fn:"dataReceived"(&$buf[u8] data) -> void;
    $fn:"connectionLost"(Option[TwistedFailure] reason <- None) -> void;
}

$cls: "LineReceiver"        $impl TwistedProtocol { $mtd:"sendLine"(&$buf[u8] line) -> void; $mtd:"lineReceived"(&$buf[u8] line) -> void; $mtd:"connectionMade"() -> void; $mtd:"dataReceived"(&$buf[u8] d) -> void; $mtd:"connectionLost"(Option[TwistedFailure] r <- None) -> void; }
$cls: "NetstringReceiver"   $impl TwistedProtocol { $mtd:"sendString"(&$buf[u8] s) -> void; $mtd:"stringReceived"(&$buf[u8] s) -> void; $mtd:"connectionMade"() -> void; $mtd:"dataReceived"(&$buf[u8] d) -> void; $mtd:"connectionLost"(Option[TwistedFailure] r <- None) -> void; }
$cls: "Int32StringReceiver" $impl TwistedProtocol { $mtd:"sendString"(&$buf[u8] s) -> void; $mtd:"stringReceived"(&$buf[u8] s) -> void; $mtd:"connectionMade"() -> void; $mtd:"dataReceived"(&$buf[u8] d) -> void; $mtd:"connectionLost"(Option[TwistedFailure] r <- None) -> void; }

$cls: "TwistedFactory"            { $mtd:"buildProtocol"(SocketAddr addr) -> Box[$dyn TwistedProtocol]; }
$cls: "ServerFactory"             { $mtd:"buildProtocol"(SocketAddr addr) -> Box[$dyn TwistedProtocol]; }
$cls: "ClientFactory"             { $mtd:"buildProtocol"(SocketAddr addr) -> Box[$dyn TwistedProtocol]; $mtd:"clientConnectionFailed"(TwistedFailure reason) -> void; }
$cls: "ReconnectingClientFactory" { $field: f64 delay; $field: f64 maxDelay; $mtd:"resetDelay"() -> void; }

$cls: "TCP4ServerEndpoint" { $static $method: "new"(&Reactor reactor, u16 port, str interface <- "") -> TCP4ServerEndpoint; $mtd:"listen"(&ServerFactory protocolFactory) -> Deferred[Any]; }
$cls: "TCP4ClientEndpoint" { $static $method: "new"(&Reactor reactor, str host, u16 port, f64 timeout <- 30.0) -> TCP4ClientEndpoint; $mtd:"connect"(&ClientFactory protocolFactory) -> Deferred[Box[$dyn TwistedProtocol]]; }
$cls: "SSL4ServerEndpoint" { $static $method: "new"(&Reactor reactor, u16 port, &SSLContext ctx) -> SSL4ServerEndpoint; $mtd:"listen"(&ServerFactory protocolFactory) -> Deferred[Any]; }
$cls: "SSL4ClientEndpoint" { $static $method: "new"(&Reactor reactor, str host, u16 port, &SSLContext ctx) -> SSL4ClientEndpoint; $mtd:"connect"(&ClientFactory protocolFactory) -> Deferred[Box[$dyn TwistedProtocol]]; }

$cls: "LoopingCall" { $static $method: "new"(fn() -> void f) -> LoopingCall; $mtd:"start"(f64 interval, bool now <- true) -> Deferred[void]; $mtd:"stop"() -> void; }

$cls: "Reactor" {
    $static $method: "default"() -> Reactor;
    $mtd:"listenTCP"(u16 port, &ServerFactory factory, str interface <- "") -> void;
    $mtd:"connectTCP"(str host, u16 port, &ClientFactory factory) -> void;
    $mtd:"listenUDP"(u16 port, Box[$dyn TwistedProtocol] protocol) -> void;
    $mtd:"callLater"(f64 delay, fn() -> void callable) -> void;
    $mtd:"run"() -> void;
    $mtd:"stop"() -> void;
}
$cls: "SelectReactor" { $static $method: "new"() -> Reactor; }
$cls: "EpollReactor"  { $static $method: "new"() -> Reactor; }
$cls: "IOCPReactor"   { $static $method: "new"() -> Reactor; }

# ==========================================
# 2E. Scapy Packet Manipulation, Crafting & Sniffing ($std::net::scapy)
# ==========================================
$trait: Packet {
    $fn:"build"() -> $buf[u8];
    $fn:"show"() -> str;
    $fn:"summary"() -> str;
    $fn:"stack"(Box[$dyn Packet] upper) -> PacketStack;
}

$cls: "PacketStack" $impl Packet { $mtd:"build"() -> $buf[u8]; $mtd:"show"() -> str; $mtd:"summary"() -> str; $mtd:"stack"(Box[$dyn Packet] upper) -> PacketStack; }
$cls: "Ether"   $impl Packet { $field: str dst; $field: str src; $field: u16 type_id; $static $method: "new"(str dst <- "ff:ff:ff:ff:ff:ff", str src <- "") -> Ether; }
$cls: "Dot1Q"   $impl Packet { $field: u16 vlan; $field: u8 prio; $static $method: "new"(u16 vlan <- 1u16) -> Dot1Q; }
$cls: "ARP"     $impl Packet { $field: u16 op; $field: str hwsrc; $field: str psrc; $field: str hwdst; $field: str pdst; $static $method: "new"(str pdst <- "", u16 op <- 1u16) -> ARP; }
$cls: "IP"      $impl Packet { $field: str src; $field: str dst; $field: u8 ttl; $field: u8 proto; $static $method: "new"(str dst <- "127.0.0.1", Option[str] src <- None, u8 ttl <- 64u8) -> IP; }
$cls: "IPv6"    $impl Packet { $field: str src; $field: str dst; $field: u8 hlim; $static $method: "new"(str dst <- "::1", Option[str] src <- None, u8 hlim <- 64u8) -> IPv6; }
$cls: "ICMP"    $impl Packet { $field: u8 type_id; $field: u8 code; $field: u16 id; $field: u16 seq; $static $method: "new"(u8 type_id <- 8u8, u8 code <- 0u8) -> ICMP; }
$cls: "ICMPv6EchoRequest" { $field: u16 id; $field: u16 seq; $field: $buf[u8] data; $static $method: "new"() -> ICMPv6EchoRequest; }
$cls: "TCP"     $impl Packet { $field: u16 sport; $field: u16 dport; $field: u32 seq; $field: u32 ack; $field: str flags; $field: u16 window; $static $method: "new"(u16 dport <- 80u16, u16 sport <- 20u16, str flags <- "S") -> TCP; }
$cls: "UDP"     $impl Packet { $field: u16 sport; $field: u16 dport; $static $method: "new"(u16 dport <- 53u16, u16 sport <- 53u16) -> UDP; }
$cls: "DNSQR"   { $field: str qname; $field: u16 qtype; $static $method: "new"(str qname <- "example.com", u16 qtype <- 1u16) -> DNSQR; }
$cls: "DNSRR"   { $field: str rrname; $field: str rdata; $field: u32 ttl; }
$cls: "DNS"     $impl Packet { $field: u16 id; $field: u8 rd; $field: Option[DNSQR] qd; $field: Option[DNSRR] an; $static $method: "new"(u8 rd <- 1u8, Option[DNSQR] qd <- None) -> DNS; }
$cls: "BOOTP"   $impl Packet { $field: u8 op; $field: str chaddr; $static $method: "new"() -> BOOTP; }
$cls: "DHCP"    $impl Packet { $field: $list[(str, Any)] options; $static $method: "new"() -> DHCP; }
$cls: "Raw"     $impl Packet { $field: $buf[u8] load; $static $method: "new"(&$buf[u8] load) -> Raw; }

$cls: "PacketList"  { $field: $list[Box[$dyn Packet]] res; $mtd:"summary"() -> str; $mtd:"filter"(fn(&$dyn Packet) -> bool pred) -> PacketList; }
$cls: "SndRcvList"  { $field: $list[(Box[$dyn Packet], Box[$dyn Packet])] pairs; $mtd:"summary"() -> str; }
$cls: "AsyncSniffer" {
    $static $method: "new"(str filter <- "", Option[str] iface <- None, Option[fn(&$dyn Packet) -> void] prn <- None, bool store <- true) -> AsyncSniffer;
    $mtd:"start"() -> Result[void, ScapyInterfaceError];
    $mtd:"stop"(bool join <- true) -> PacketList;
}

$fn:"scapy_send"(&$dyn Packet pkt, Option[str] iface <- None, u32 count <- 1u32, f64 inter <- 0.0) -> Result[void, ScapyInterfaceError];
$fn:"scapy_sendp"(&$dyn Packet pkt, Option[str] iface <- None, u32 count <- 1u32) -> Result[void, ScapyInterfaceError];
$fn:"scapy_sr"(&$dyn Packet pkt, f64 timeout <- 2.0, u32 retry <- 0u32, Option[str] iface <- None) -> Result[(SndRcvList, PacketList), ScapyInterfaceError];
$fn:"scapy_sr1"(&$dyn Packet pkt, f64 timeout <- 2.0, u32 retry <- 0u32, Option[str] iface <- None) -> Result[Option[Box[$dyn Packet]], ScapyInterfaceError];
$fn:"scapy_srp"(&$dyn Packet pkt, f64 timeout <- 2.0, Option[str] iface <- None) -> Result[(SndRcvList, PacketList), ScapyInterfaceError];
$fn:"scapy_srp1"(&$dyn Packet pkt, f64 timeout <- 2.0, Option[str] iface <- None) -> Result[Option[Box[$dyn Packet]], ScapyInterfaceError];
$fn:"scapy_sniff"(u32 count <- 0u32, str filter <- "", Option[str] iface <- None, Option[f64] timeout <- None) -> Result[PacketList, ScapyInterfaceError];
$fn:"scapy_wrpcap"(str filename, &PacketList pkt) -> Result[void, ScapyInterfaceError];
$fn:"scapy_rdpcap"(str filename, i32 count <- -1) -> Result[PacketList, ScapyInterfaceError];
$fn:"scapy_arping"(str net, f64 timeout <- 2.0, Option[str] iface <- None) -> Result[(SndRcvList, PacketList), ScapyInterfaceError];
$fn:"scapy_traceroute"(&$list[str] target, u16 dport <- 80u16, u8 maxttl <- 30u8) -> Result[(SndRcvList, PacketList), ScapyInterfaceError];
$fn:"scapy_ls"() -> $list[str];

$struct: $state_scapy_crafted   { $id: 20; str protocol_stack; }
$struct: $state_scapy_transmitted { $id: 21; u64 tx_packets; }
$struct: $state_scapy_answered  { $id: 22; u64 rx_matched; f64 rtt_ms; }

$stmac: ($name <- "scapy_packet_txrx_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_scapy_crafted;
    $transition: ($from <- &$state_scapy_crafted, $to <- &$state_scapy_transmitted, $guard <- (raw_socket_tx_ok == true)) { $current_state <- &$state_scapy_transmitted; }
    $transition: ($from <- &$state_scapy_transmitted, $to <- &$state_scapy_answered, $guard <- (bpf_filter_matched == true)) { $current_state <- &$state_scapy_answered; }
}
```

## 2F. Execution classes and semantics of 2C–2E (compat surfaces)

| Surface | Class | Rule |
| :--- | :--- | :--- |
| `Socket` (`connect`, `accept`, `send`, `sendall`, `recv`, `recvfrom`, `sendto`, `shutdown`) | `ASYNC` | Python-style method names are shims that `$await` the async core; legal only in `$async` contexts. With `settimeout(Some(t))` the per-operation timeout is applied and expiry yields `SocketTimeoutError` (`E7201`-set legacy struct, maps to `ERR_NET_TIMED_OUT`). `setblocking(false)` is accepted for parity and means "return `ERR_NET_WOULD_BLOCK` instead of suspending" |
| `Socket::bind`, `listen`, `setsockopt`, `getsockopt`, `settimeout`, `close` | `COMPUTE` | single kernel register/option writes |
| `getaddrinfo`, `getnameinfo`, `gethostbyname`, `getfqdn`, `create_connection`, `create_server`, `socketpair` | `ASYNC` (`create_server`, `socketpair`: `COMPUTE`) | resolution/connect suspend |
| `inet_pton`, `inet_ntop`, `htonl`, `htons`, `ntohl`, `ntohs`, `gethostname` | `COMPUTE` | |
| `TCPServer`/`UDPServer`/`ThreadingTCPServer` `serve_forever` | `ASYNC` | runs the accept loop as a `$routine`; `ThreadingTCPServer` spawns a `$micro_routine` per request (there are no OS threads in the model) |
| Twisted `Reactor::run`, `callLater`, `LoopingCall`, `Deferred` callbacks | `ASYNC` | `Deferred[T]` is a single-assignment completion cell that is also a `$handle[T]`; `addCallback` chains run on the reactor `$routine`; `$await deferred` is allowed |
| Twisted endpoints `listen`/`connect` | `ASYNC` | return `Deferred` |
| Scapy `build`, `show`, `summary`, `stack`, `scapy_rdpcap`/`scapy_wrpcap` on in-memory lists, `scapy_ls` | `COMPUTE` | pcap file I/O is `ASYNC` (`scapy_rdpcap`, `scapy_wrpcap`) |
| Scapy `scapy_send*`, `scapy_sr*`, `scapy_sniff`, `scapy_arping`, `scapy_traceroute`, `AsyncSniffer` | `ASYNC` | require `$cap_net_raw` (capability trap otherwise) |

Reads `Result[void, ...]` in the Python-parity signatures above mean `Result[$void, ...]`; the error type `string` of earlier drafts is replaced by `NetError`; `SocketTimeoutError` and `ScapyInterfaceError` are the registered legacy structs of the NETCLIENT block (`E7201`–`E7220`) and convert into `NetError` (`ERR_NET_TIMED_OUT`, `ERR_NET_INTERFACE_ERROR`) via `From`.

---

# 3. KERNEL-BYPASS PACKET PROCESSING: DPDK ($std::net::dpdk) & AF_XDP ($std::net::xdp)

Enables poll-mode direct NIC packet ingestion for microsecond-latency network pipelines. Burst RX/TX are non-blocking ring operations: class `COMPUTE` (they never wait; an empty ring returns 0). Control-plane operations (EAL init, port configure/start/stop, flow-rule install, hugepage setup) are `ASYNC`. Capabilities: `$cap_net_raw` + `$cap_dma` (VFIO/IOMMU group ownership); without them `ERR_DPDK_PERMISSION_DENIED`.

```vetra
$struct: DpdkPacketHeader {
    u64 timestamp_cycles;
    u16 packet_length;
    u16 port_id;
    u32 rss_hash;
    u16 vlan_tci;
    u32 ol_flags;            # RX offload flags: IP/L4 checksum good/bad, RSS hash valid, VLAN stripped, timestamp valid
    u8 l3_type;              # 4 / 6 / 0
    u8 l4_proto;
    u32 data_off;            # offset of frame inside the mbuf data room
}

$struct: DpdkPortConfig {
    u16 rx_queues; u16 tx_queues;
    u16 rx_ring_size   <- 1024u16;     # descriptors per RX ring (power of two)
    u16 tx_ring_size   <- 1024u16;
    u32 mbuf_count     <- 16383u32;    # mempool size 2^n - 1
    u16 mbuf_data_room <- 2176u16;     # 2048 + 128 headroom
    u32 mbuf_cache     <- 250u32;      # per-core mempool cache
    u16 mtu            <- 1500u16;
    bool rss           <- true;
    u64 rss_hf         <- 0x3ffcu64;   # IPv4/IPv6/TCP/UDP hash fields
    bool rx_checksum_offload <- true;
    bool tx_checksum_offload <- true;
    bool tso           <- false;
    bool lro           <- false;
    bool vlan_strip    <- false;
    bool promiscuous   <- false;
    bool hw_timestamp  <- false;
    bool interrupt_mode <- false;      # rx-interrupt (bottom half = $routine) instead of busy poll
}

$class: "DpdkPort" {
    $field: u16 port_id;
    $field: $buf[u8] rx_ring;
    $field: $buf[u8] tx_ring;

    $static $fn:"init"(u16 port, u16 rx_queues, u16 tx_queues) -> $handle[Result[DpdkPort, DpdkError]];            # ASYNC (legacy form; default DpdkPortConfig)
    $static $fn:"init_with"(u16 port, DpdkPortConfig cfg) -> $handle[Result[DpdkPort, DpdkError]];                  # ASYNC: EAL + mempool + queue setup + start; link-up wait is an async handle
    $fn:"burst_rx"(&mut $arr[DpdkPacketHeader, [32]] packets) -> u16;                                    # COMPUTE: non-blocking poll, returns 0..32
    $fn:"burst_rx_queue"(u16 queue, &mut $arr[DpdkPacketHeader, [32]] packets) -> u16;
    $fn:"burst_tx"(&$arr[DpdkPacketHeader, [32]] packets) -> u16;                                        # COMPUTE: returns number accepted by the TX ring; caller retries the rest
    $fn:"packet_data"(&DpdkPacketHeader h) -> &$buf[u8];                                                     # zero-copy view into the mbuf
    $fn:"alloc_mbufs"(u16 n, &mut $list[MbufRef] out) -> u16;
    $fn:"free_mbufs"(&$list[MbufRef] mb) -> void;
    $fn:"stats"() -> DpdkStats;                                                                                # COMPUTE; counters (ipackets, opackets, ibytes, obytes, imissed, ierrors, oerrors, rx_nombuf)
    $fn:"link_status"() -> $handle[DpdkLinkStatus];                                                            # ASYNC
    $fn:"install_flow_rule"(FlowRule rule) -> $handle[Result[FlowHandle, DpdkError]];                    # ASYNC: rte_flow (match eth/ip/udp/tcp fields -> queue/drop/mark/RSS)
    $fn:"remove_flow_rule"(FlowHandle h) -> $handle[Result[$void, DpdkError]];
    $fn:"set_promiscuous"(bool on) -> $handle[Result[$void, DpdkError]];
    $fn:"stop"() -> $handle[Result[$void, DpdkError]];                                                     # ASYNC: drains queues, releases DMA mappings (strict ordering)
}
$struct: DpdkStats { u64 ipackets; u64 opackets; u64 ibytes; u64 obytes; u64 imissed; u64 ierrors; u64 oerrors; u64 rx_nombuf; }
$struct: DpdkLinkStatus { u32 speed_mbps; bool full_duplex; bool up; bool autoneg; }
$struct: FlowRule { FlowMatch match; FlowAction action; u32 priority; bool ingress; }
$struct: FlowMatch { Option[$buf[u8, 6]] eth_dst; Option[u16] ether_type; Option[u16] vlan_id; Option[IpNet] src_ip; Option[IpNet] dst_ip; Option[u8] ip_proto; Option[(u16, u16)] src_port_range; Option[(u16, u16)] dst_port_range; }
$enum: FlowAction { Queue(u16), Drop, Mark(u32), Rss($list[u16]), Count, Jump(u32) }
$struct: FlowHandle { u64 id; }
$struct: MbufRef { u64 addr; u16 len; }
```

Normative behaviour: one `(port, queue)` pair is owned by exactly one `$nano_routine` / lcore (lock-free SPSC descriptor ring; two owners is a compile-time capability violation `E_CAP_EXCLUSIVE`); `burst_rx` returns at most 32 packets per call (`RTE_ETH_RX_BURST` default; `DpdkPacketHeader` array length is the maximum burst); mbuf memory is returned to the mempool when the `DpdkPacketHeader` slot is passed to `burst_tx` (ownership transfer) or `free_mbufs`; packets not accepted by `burst_tx` remain owned by the caller. DMA memory is IOMMU-mapped (VFIO) so a faulty NIC cannot write outside the pool; hugepage-backed `$tier2_dram`.

## 3.1 AF_XDP (`$std::net::xdp`)

```vetra
$struct: XdpConfig { u32 frame_size <- 4096u32; u32 frame_count <- 4096u32; u32 fill_ring <- 2048u32; u32 comp_ring <- 2048u32; u32 rx_ring <- 2048u32; u32 tx_ring <- 2048u32; XdpMode mode <- XdpMode::Native; bool zero_copy <- true; bool need_wakeup <- true; u16 queue_id <- 0u16; bool shared_umem <- false; }
$enum: XdpMode : u8 { Generic = 0, Native = 1, Offload = 2 }
$class: "XdpSocket" {
    $static $fn:"create"(&str ifname, XdpConfig cfg) -> $handle[Result[XdpSocket, DpdkError]];                      # ASYNC: UMEM registration, ring mmap, bind; loads default XDP redirect program or the supplied one
    $fn:"rx_burst"(&mut $list[XdpFrame] out, u16 max) -> u16;                                           # COMPUTE: consumes RX ring, refills fill ring
    $fn:"tx_burst"(&$list[XdpFrame] frames) -> u16;                                                      # COMPUTE: produces TX ring
    $fn:"kick"() -> $handle[Result[$void, DpdkError]];                                                         # ASYNC: sendto() wakeup when need_wakeup flag set (the only syscall on the data path)
    $fn:"reclaim"() -> u32;                                                                                # COMPUTE: completion ring -> free frames
    $fn:"stats"() -> XdpStats;
}
$struct: XdpFrame { u64 umem_offset; u32 len; }
$struct: XdpStats { u64 rx_dropped; u64 rx_invalid_descs; u64 tx_invalid_descs; u64 rx_ring_full; u64 rx_fill_ring_empty; u64 tx_ring_empty; }
```
Loading custom XDP/eBPF programs (`XDP_PASS`, `XDP_DROP`, `XDP_TX`, `XDP_REDIRECT` to `XSKMAP`) goes through the eBPF loader of [`../systems/std-engine-library.md`](../systems/std-engine-library.md) (verifier-checked); this library only attaches the default redirect program.

---

# 4. QUIC v1 ($std::net::quic) — ENDPOINT, CONNECTION, STREAMS, DATAGRAMS & LIFECYCLE STATE MACHINE

QUIC (RFC 9000 transport, RFC 9001 TLS 1.3 integration through `QuicTlsSession` of the TLS doc §4.6, RFC 9002 loss detection/congestion control, RFC 9221 unreliable datagrams, RFC 9368/9369 version negotiation/QUIC v2) runs in user space on top of [`UdpSocket`](#23-udp-udpsocket) (GSO/GRO, ECN, DF-bit PMTUD) or `XdpSocket`. All I/O is `ASYNC`; protocol machinery (packet protection, ACK processing, loss detection) is `COMPUTE` on the endpoint's `$routine`. The endpoint multiplexes many connections on one UDP socket by destination connection ID.

```vetra
$struct: QuicConfig {
    $list[u32] versions                    <- [1u32, 0x6b3343cfu32];       # v1, v2
    $list[string] alpn;                                                    # e.g. ["h3"]
    u64 initial_max_data                   <- 16777216u64;                 # connection flow-control window
    u64 initial_max_stream_data_bidi_local <- 1048576u64;
    u64 initial_max_stream_data_bidi_remote<- 1048576u64;
    u64 initial_max_stream_data_uni        <- 1048576u64;
    u64 initial_max_streams_bidi           <- 100u64;
    u64 initial_max_streams_uni            <- 100u64;
    u64 max_idle_timeout_ms                <- 30000u64;
    u16 max_udp_payload_size               <- 1452u16;                     # <= path MTU - headers; min 1200
    u8  ack_delay_exponent                 <- 3u8;
    u64 max_ack_delay_ms                   <- 25u64;
    bool disable_active_migration          <- false;
    u64 active_connection_id_limit         <- 4u64;
    CongestionController congestion        <- CongestionController::Cubic;
    bool enable_datagrams                  <- false;                        # RFC 9221 max_datagram_frame_size
    u64 max_datagram_frame_size            <- 65527u64;
    bool enable_0rtt                       <- false;
    bool enable_spin_bit                   <- false;
    bool grease                            <- true;                         # reserved transport params / versions (RFC 9287)
    Option[Shared[TlsClientConfig]] client_tls;
    Option[Shared[TlsServerConfig]] server_tls;
    bool retry_tokens                      <- true;                         # address validation under load (server)
    u64 retry_token_lifetime_ms            <- 10000u64;
    Option[Shared[StatelessResetKey]] reset_key;
    Option[Shared[QlogSink]] qlog;                                          # qlog (JSON-SEQ) event stream
}
$enum: CongestionController : u8 { NewReno = 0, Cubic = 1, Bbr = 2, BbrV2 = 3 }

$class: "QuicEndpoint" {
    $static $fn:"client"(SocketAddr bind, Shared[QuicConfig] cfg) -> Result[QuicEndpoint, QuicError];               # COMPUTE: binds UDP socket
    $static $fn:"server"(SocketAddr bind, Shared[QuicConfig] cfg) -> Result[QuicEndpoint, QuicError];
    $fn:"connect"(SocketAddr remote, &str server_name) -> $handle[Result[QuicConnection, QuicError]];       # ASYNC: completes at handshake confirmation (or at 0-RTT availability with connect_0rtt)
    $fn:"connect_0rtt"(SocketAddr remote, &str server_name) -> $handle[Result[(QuicConnection, bool), QuicError]];   # ASYNC: bool = early data accepted-able (ticket present)
    $fn:"accept"() -> $handle[Result[Option[QuicConnection], QuicError]];                                      # ASYNC; None after close()
    $fn:"local_addr"() -> Result[SocketAddr, QuicError];
    $fn:"set_server_config"(Shared[QuicConfig] cfg) -> void;                                                 # hot reload for new connections
    $fn:"close"(u64 error_code, &str reason) -> $handle[Result[$void, QuicError]];                           # ASYNC: stop accepting, CONNECTION_CLOSE to all, wait for drain
    $fn:"stats"() -> QuicEndpointStats;
}

$class: "QuicConnection" {
    $fn:"open_bi"() -> $handle[Result[(QuicSendStream, QuicRecvStream), QuicError]];                           # ASYNC: waits for MAX_STREAMS credit
    $fn:"open_uni"() -> $handle[Result[QuicSendStream, QuicError]];
    $fn:"accept_bi"() -> $handle[Result[(QuicSendStream, QuicRecvStream), QuicError]];                         # ASYNC: next peer-initiated bidirectional stream
    $fn:"accept_uni"() -> $handle[Result[QuicRecvStream, QuicError]];
    $fn:"send_datagram"(&$buf[u8] data) -> Result[$void, QuicError];                                         # COMPUTE: enqueue; ERR_QUIC_DATAGRAM_TOO_LARGE if > max_datagram_size(); may be dropped under congestion
    $fn:"recv_datagram"() -> $handle[Result[$buf[u8], QuicError]];                                             # ASYNC
    $fn:"max_datagram_size"() -> Option[u16];
    $fn:"remote_addr"() -> SocketAddr;
    $fn:"rtt"() -> u64;                                                                                        # smoothed RTT in microseconds
    $fn:"stats"() -> QuicConnStats;
    $fn:"alpn"() -> Option[string];
    $fn:"peer_transport_params"() -> &QuicTransportParams;
    $fn:"export_keying_material"(&$buf[u8] label, &$buf[u8] context, usize len) -> Result[Zeroizing[$buf[u8]], QuicError];
    $fn:"migrate"(SocketAddr new_local) -> $handle[Result[$void, QuicError]];                                # ASYNC: path validation (PATH_CHALLENGE/RESPONSE) before switching
    $fn:"rebind"() -> $handle[Result[$void, QuicError]];                                                       # NAT rebinding probe
    $fn:"update_keys"() -> $handle[Result[$void, QuicError]];                                                  # 1-RTT key update (RFC 9001 6)
    $fn:"close"(u64 error_code, &str reason) -> void;                                                        # COMPUTE: queues CONNECTION_CLOSE; enters closing/draining
    $fn:"closed"() -> $handle[QuicCloseReason];                                                                # ASYNC: resolves at the end of the drain period (3 x PTO)
}

$class: "QuicSendStream" {
    $fn:"write"(&$buf[u8] data) -> $handle[Result[u64, QuicError]];                                      # ASYNC: completes when accepted into the send buffer (stream + connection flow control)
    $fn:"write_all"(&$buf[u8] data) -> $handle[Result[$void, QuicError]];
    $fn:"finish"() -> Result[$void, QuicError];                                                            # COMPUTE: queues FIN
    $fn:"reset"(u64 error_code) -> void;                                                                 # RESET_STREAM
    $fn:"stopped"() -> $handle[Option[u64]];                                                                   # ASYNC: peer STOP_SENDING error code
    $fn:"set_priority"(i32 priority) -> void;                                                            # RFC 9218 urgency 0..7 + incremental
    $fn:"id"() -> u64;
}
$class: "QuicRecvStream" {
    $fn:"read"(&mut $buf[u8] buf) -> $handle[Result[Option[u64], QuicError]];                            # ASYNC; None = FIN received
    $fn:"read_chunk"(usize max) -> $handle[Result[Option[QuicChunk], QuicError]];                        # zero-copy: chunk holds a refcounted slab of packet payload
    $fn:"read_to_end"(usize limit) -> $handle[Result[$buf[u8], QuicError]];                              # ERR_QUIC_STREAM_LIMIT if > limit
    $fn:"stop"(u64 error_code) -> void;                                                                  # STOP_SENDING
    $fn:"id"() -> u64;
}
$struct: QuicChunk { u64 offset; $buf[u8] data; }
$struct: QuicTransportParams { u64 max_idle_timeout_ms; u16 max_udp_payload_size; u64 initial_max_data; u64 initial_max_streams_bidi; u64 initial_max_streams_uni; Option[u64] max_datagram_frame_size; bool disable_active_migration; }
$struct: QuicConnStats { u64 bytes_sent; u64 bytes_recv; u64 packets_sent; u64 packets_lost; u64 packets_recv; u64 cwnd; u64 smoothed_rtt_us; u64 min_rtt_us; u64 path_mtu; u32 key_updates; u32 migrations; }
$struct: QuicEndpointStats { u64 connections_active; u64 handshakes_ok; u64 handshakes_failed; u64 retries_sent; u64 stateless_resets_sent; u64 version_negotiations_sent; u64 udp_dropped; }
$struct: QuicCloseReason { bool by_peer; bool application; u64 error_code; string reason; bool idle_timeout; bool stateless_reset; }
```

Flow control (normative): a sender never exceeds `min(stream_credit, connection_credit)`; `MAX_DATA`/`MAX_STREAM_DATA` are advanced when the application *consumes* data, not on receipt (so a slow `QuicRecvStream` back-pressures the peer); `write` suspends (never buffers unboundedly) once the send buffer reaches `initial_max_stream_data` worth of unacked bytes. Loss detection: packet threshold 3, time threshold `9/8 · max(smoothed_rtt, latest_rtt)`, PTO `= srtt + max(4·rttvar, 1 ms) + max_ack_delay` with exponential backoff; initial RTT 333 ms; initial congestion window `min(10·max_datagram_size, max(2·max_datagram_size, 14720))`; minimum window `2·max_datagram_size`; persistent congestion after PTO span of 3. Anti-amplification: a server sends at most `3×` the bytes received from an unvalidated address; Initial datagrams are padded to 1200 B. Connection IDs are 8–20 bytes (default 8 random); stateless reset tokens derive from `HMAC(reset_key, cid)`.

## 4.1 Lifecycle state machine (`quic_connection_lifecycle_fsm`)

The complete lifecycle of a QUIC connection is governed by `quic_connection_lifecycle_fsm`:
- **Strict Invariant**: Every individual state MUST strictly be defined as an individual `$struct`.

```vetra
# Definition of individual state structs
$struct: $state_quic_initial {
    $id: 0;
    $name: "QUIC_INITIAL";
}

$struct: $state_quic_handshaking {
    $id: 1;
    $name: "QUIC_HANDSHAKING";
}

$struct: $state_quic_connected_1rtt {
    $id: 2;
    $name: "QUIC_CONNECTED_1RTT";
}

$struct: $state_quic_draining {
    $id: 3;
    $name: "QUIC_DRAINING";
}

$struct: $state_quic_closed {
    $id: 4;
    $name: "QUIC_CLOSED";
}

$struct: $state_quic_0rtt_resumed {
    $id: 5;
    $name: "QUIC_0RTT_EARLY_DATA_ACTIVE";
}

$struct: $state_quic_closing {
    $id: 6;
    $name: "QUIC_CLOSING";                  # local CONNECTION_CLOSE sent, retransmitting on incoming packets for 3 x PTO
}

$struct: $state_quic_migrating {
    $id: 7;
    $name: "QUIC_PATH_VALIDATING";          # PATH_CHALLENGE outstanding on a new path
}

# State machine declaration
$stmac: ($name <- "quic_connection_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_quic_initial;

    $transition: ($from <- &$state_quic_initial, $to <- &$state_quic_handshaking, $guard <- (client_hello_sent == true)) {
        $current_state <- &$state_quic_handshaking;
    }

    $transition: ($from <- &$state_quic_initial, $to <- &$state_quic_0rtt_resumed, $guard <- (session_ticket_valid == true)) {
        $current_state <- &$state_quic_0rtt_resumed;
    }

    $transition: ($from <- &$state_quic_0rtt_resumed, $to <- &$state_quic_connected_1rtt, $guard <- (tls_handshake_success == true)) {
        $current_state <- &$state_quic_connected_1rtt;
    }

    $transition: ($from <- &$state_quic_handshaking, $to <- &$state_quic_connected_1rtt, $guard <- (tls_handshake_success == true)) {
        $current_state <- &$state_quic_connected_1rtt;
    }

    $transition: ($from <- &$state_quic_connected_1rtt, $to <- &$state_quic_migrating, $guard <- (new_path_observed == true)) {
        $current_state <- &$state_quic_migrating;
    }

    $transition: ($from <- &$state_quic_migrating, $to <- &$state_quic_connected_1rtt, $guard <- (path_validated == true || path_validation_timeout == true)) {
        $current_state <- &$state_quic_connected_1rtt;
    }

    $transition: ($from <- &$state_quic_connected_1rtt, $to <- &$state_quic_closing, $guard <- (local_close_requested == true || idle_timeout == true)) {
        $current_state <- &$state_quic_closing;
    }

    $transition: ($from <- &$state_quic_closing, $to <- &$state_quic_draining, $guard <- (connection_close_received == true)) {
        $current_state <- &$state_quic_draining;
    }

    $transition: ($from <- &$state_quic_closing, $to <- &$state_quic_closed, $guard <- (drain_timer_expired == true)) {
        $current_state <- &$state_quic_closed;
    }

    $transition: ($from <- &$state_quic_connected_1rtt, $to <- &$state_quic_draining, $guard <- (connection_close_received == true)) {
        $current_state <- &$state_quic_draining;
    }

    $transition: ($from <- &$state_quic_handshaking, $to <- &$state_quic_closed, $guard <- (handshake_failed == true || stateless_reset_received == true)) {
        $current_state <- &$state_quic_closed;
    }

    $transition: ($from <- &$state_quic_draining, $to <- &$state_quic_closed, $guard <- (drain_timer_expired == true)) {
        $current_state <- &$state_quic_closed;
    }
}
```

## 4.2 Worked example — QUIC echo with 0-RTT-safe request and datagram telemetry

```vetra
at $env:$path::$default <- "std.net.quic" get { "QuicEndpoint", "QuicConfig", "CongestionController" }

$async $fn:"quic_request"(SocketAddr server, &str sni, &$buf[u8] req, Shared[TlsClientConfig] tls) -> Result[$buf[u8], QuicError] {
    $var: Shared[QuicConfig] cfg <- Shared::new(QuicConfig { alpn: ["echo/1"], client_tls: Some(tls), enable_datagrams: true,
                                                          congestion: CongestionController::Bbr });
    $var: QuicEndpoint ep <- QuicEndpoint::client(SocketAddr { ip_address: "0.0.0.0", port: 0u16 }, cfg)?;
    $var: QuicConnection conn <- $await ep.connect(server, sni)?;
    $var: (QuicSendStream tx, QuicRecvStream rx) <- $await conn.open_bi()?;
    $await tx.write_all(req)?;
    tx.finish()?;
    conn.send_datagram(b"rtt-probe")?;                              # unreliable side channel
    $var: $buf[u8] reply <- $await rx.read_to_end(1048576usize)?;
    conn.close(0u64, "done");
    $await conn.closed();
    $ret Ok(reply);
}
```

---

# 5. ASYNC NETPOLLER & PARALLEL NANO-ROUTINE PACKET PIPELINE

Adds native Go-style `$netpoller` multiplexing and hardware DPDK parallel `$nano_routine` packet pipelines to `$std::net`:

- **`AsyncNetPoller`**: Wraps `io_uring` / `epoll` / `kqueue` / `IOCP` readiness events into wakeups delivered directly to `$tc` `$p1` queues for parked `$routine` and `$micro_routine` sockets. Class: `poll_once` is `COMPUTE` (one non-blocking harvest of completions; the reactor's wait itself is the scheduler's idle `$yield`).
- **`RoutinePerConnectionServer`**: Spawns one isolated `$micro_routine` per active TCP/QUIC session, automatically shedding excess accepts via `$tc` backpressure above `$high_watermark`. Class: `serve` is `ASYNC`.
- **`DpdkNanoPacketPipeline`**: Executes `W`-wide parallel superscalar `$nano_routine` burst processing over `DpdkPort` RX rings pinned per SMT hyperthread. Class: `run_burst_workers` is `ASYNC` (long-running; yields cooperatively between bursts).

```vetra
$class: "AsyncNetPoller" {
    $attr: backend: string;   # "io_uring" | "epoll" | "kqueue" | "iocp" | "dpdk_pmd"
    $fn:"poll_once"(u32 timeout_us) -> u32;               # number of completions harvested; 0 timeout = pure poll
    $fn:"register"(&RawHandle h, Interest interest) -> Result[PollToken, NetError];
    $fn:"deregister"(PollToken t) -> Result[$void, NetError];
}
$struct: Interest { bool readable; bool writable; bool priority; bool error; }
$struct: PollToken { u64 id; }

$class: "RoutinePerConnectionServer" {
    $attr: worker_pool_name: string;
    $attr: max_concurrent_routines: u64;
    $attr: high_watermark: u64;           # accepts are shed above this (default 90 % of max)
    $fn:"serve"(TcpListener listener) -> $handle[Result[$void, NetError]];
    $fn:"stats"() -> ServerStats;
}
$struct: ServerStats { u64 active; u64 accepted; u64 shed; u64 completed; }

$class: "DpdkNanoPacketPipeline" {
    $attr: port: DpdkPort;
    $attr: pipeline_width: u8;
    $fn:"run_burst_workers"(u16 rss_queue) -> $handle[Result[$void, DpdkError]];
}
```

---

# 6. EXPORT DECLARATIONS ($export)

```vetra
$export: {
    $enum: { AddressFamily, SocketKind, MsgFlags, SocketOptionLevel, ShutdownHow, IpAddr, DnsTransport, DnsRecordType, XdpMode, FlowAction,
             CongestionController, NetError, QuicError, DpdkError },
    $trait: { StreamRequestHandler, DatagramRequestHandler, TwistedProtocol, Packet },
    $obj: {
        TcpStream, TcpListener, UdpSocket, UnixStream, UnixListener, UnixDatagram, UnixSeqPacket, Resolver,
        Socket, TCPServer, UDPServer, ThreadingTCPServer,
        TwistedFailure, Deferred, DeferredList, LineReceiver, NetstringReceiver, Int32StringReceiver,
        TwistedFactory, ServerFactory, ClientFactory, ReconnectingClientFactory,
        TCP4ServerEndpoint, TCP4ClientEndpoint, SSL4ServerEndpoint, SSL4ClientEndpoint,
        LoopingCall, Reactor, SelectReactor, EpollReactor, IOCPReactor,
        PacketStack, Ether, Dot1Q, ARP, IP, IPv6, ICMP, ICMPv6EchoRequest, TCP, UDP, DNSQR, DNSRR, DNS, BOOTP, DHCP, Raw,
        PacketList, SndRcvList, AsyncSniffer,
        DpdkPort, XdpSocket, QuicEndpoint, QuicConnection, QuicSendStream, QuicRecvStream,
        AsyncNetPoller, RoutinePerConnectionServer, DpdkNanoPacketPipeline
    },
    $struct: {
        SocketAddr, AddrInfo, Ipv4Addr, Ipv6Addr, IpNet, ConnectOptions, KeepAlive, TcpInfo, ListenOptions, UdpOptions, UdpPacket, RecvMeta,
        UnixAddr, PeerCred, ResolverConfig, DnsRecord, NetworkInterface, RouteEntry,
        DpdkPacketHeader, DpdkPortConfig, DpdkStats, DpdkLinkStatus, FlowRule, FlowMatch, FlowHandle, MbufRef,
        XdpConfig, XdpFrame, XdpStats,
        QuicConfig, QuicChunk, QuicTransportParams, QuicConnStats, QuicEndpointStats, QuicCloseReason,
        Interest, PollToken, ServerStats,
        $state_quic_initial, $state_quic_handshaking, $state_quic_connected_1rtt,
        $state_quic_draining, $state_quic_closed, $state_quic_0rtt_resumed, $state_quic_closing, $state_quic_migrating,
        $state_scapy_crafted, $state_scapy_transmitted, $state_scapy_answered
    },
    $fn: {
        create_connection, create_server, socketpair, getaddrinfo, getnameinfo, getfqdn, gethostname, gethostbyname,
        inet_pton, inet_ntop, htonl, htons, ntohl, ntohs, lookup_host, list_interfaces, default_route, aggregate_cidrs,
        scapy_send, scapy_sendp, scapy_sr, scapy_sr1, scapy_srp, scapy_srp1,
        scapy_sniff, scapy_wrpcap, scapy_rdpcap, scapy_arping, scapy_traceroute, scapy_ls
    },
    $stmac: { quic_connection_lifecycle_fsm, scapy_packet_txrx_fsm }
}
```

`TlsStream`, `TlsConnector`, `TlsAcceptor` are re-exported from `$std::net::tls` (owner: [`std-crypto-secure-transport-library.md`](../crypto/std-crypto-secure-transport-library.md)); they are intentionally not listed in this block to avoid duplicate symbol ownership.

---

# 7. PRACTICAL QUIC & DPDK ZERO-COPY USAGE EXAMPLES

## 7.1 Edge ingress with per-connection micro-routines

```vetra
at $env:$path::$default <- "std.net" get { "TcpListener", "SocketAddr", "RoutinePerConnectionServer" }

$async $fn:"start_edge_ingress"() -> Result[$void, NetError] {
    $var: SocketAddr addr <- SocketAddr { ip_address: "127.0.0.1", port: 8443u16 };
    $var: TcpListener listener <- TcpListener::bind(addr)?;
    $var: RoutinePerConnectionServer srv <- RoutinePerConnectionServer { worker_pool_name: "net_p1", max_concurrent_routines: 65536u64, high_watermark: 58982u64 };
    $await srv.serve(listener)?;
    $ret Ok(());
}
```

## 7.2 DPDK L3 forwarder (one queue per `$nano_routine`, zero syscalls on the data path)

```vetra
at $env:$path::$default <- "std.net.dpdk" get { "DpdkPort", "DpdkPortConfig", "DpdkPacketHeader" }

$async $fn:"l3_forward"(u16 rx_port, u16 tx_port, u16 queue) -> Result[$void, DpdkError] {
    $var: DpdkPort rx <- $await DpdkPort::init_with(rx_port, DpdkPortConfig { rx_queues: 4u16, tx_queues: 4u16, rss: true })?;
    $var: DpdkPort tx <- $await DpdkPort::init_with(tx_port, DpdkPortConfig { rx_queues: 4u16, tx_queues: 4u16 })?;
    $var: $arr[DpdkPacketHeader, [32]] burst <- [DpdkPacketHeader::zero(); 32];
    $loop {
        $var: u16 n <- rx.burst_rx_queue(queue, &mut burst);
        if (n == 0u16) { $yield; $continue; }                    # cooperative yield only (never blocks the thread)
        $for: i in 0u16..n { rewrite_ethernet_and_ttl(rx.packet_data(&burst[i as usize])); }
        $var: u16 sent <- tx.burst_tx(&burst);
        if (sent < n) { tx.free_mbufs_range(&burst, sent, n); }  # drop what the TX ring refused
    }
}
```

---

# 8. SUPPLEMENTAL REFERENCE: ERROR TAXONOMY, OWNERSHIP, EDGE CASES, CROSS-LANGUAGE MAP & TEST/BENCH GUIDANCE (`$std::net`)

## 8.1 Error Taxonomy (`NetError`, `QuicError`, `DpdkError`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `NetError` -> `@error_band("E7300..E7329")`, `QuicError` -> `@error_band("E7350..E7379")`, `DpdkError` -> `@error_band("E7380..E7399")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E7300..E7329")
$enum: NetError : u16 {
    ERR_NET_CONNECTION_REFUSED   = 7300,   # ECONNREFUSED
    ERR_NET_CONNECTION_RESET     = 7301,   # ECONNRESET / EPIPE
    ERR_NET_CONNECTION_ABORTED   = 7302,   # ECONNABORTED (also: pending ops of a closed socket)
    ERR_NET_TIMED_OUT            = 7303,   # ETIMEDOUT / SocketTimeoutError
    ERR_NET_ADDR_IN_USE          = 7304,   # EADDRINUSE
    ERR_NET_ADDR_NOT_AVAILABLE   = 7305,   # EADDRNOTAVAIL
    ERR_NET_WOULD_BLOCK          = 7306,   # EAGAIN / EWOULDBLOCK (setblocking(false) compat)
    ERR_NET_HOST_UNREACHABLE     = 7307,   # EHOSTUNREACH / ENETUNREACH
    ERR_NET_DNS_RESOLVE_FAILED   = 7308,   # gaierror / EAI_NONAME / EAI_AGAIN
    ERR_NET_PERMISSION_DENIED    = 7309,   # EACCES / EPERM (privileged port <1024, raw socket, DPDK VFIO)
    ERR_NET_UNEXPECTED_EOF       = 7310,   # 0-byte read before expected framing end
    ERR_NET_ADDR_PARSE           = 7311,   # Ipv4Addr/Ipv6Addr/IpNet/SocketAddr parse failure
    ERR_NET_INVALID_ARGUMENT     = 7312,   # EINVAL: bad option value, bad prefix length, zero-size buffer
    ERR_NET_MESSAGE_TOO_LONG     = 7313,   # EMSGSIZE: datagram > MTU with DF set / > 65507
    ERR_NET_NOT_CONNECTED        = 7314,   # ENOTCONN
    ERR_NET_ALREADY_CONNECTED    = 7315,   # EISCONN
    ERR_NET_NETWORK_DOWN         = 7316,   # ENETDOWN / interface down
    ERR_NET_TOO_MANY_OPEN_FILES  = 7317,   # EMFILE / ENFILE
    ERR_NET_NO_BUFFER_SPACE      = 7318,   # ENOBUFS / ENOMEM from the stack
    ERR_NET_UNSUPPORTED_PLATFORM = 7319,   # fd passing on Windows, GSO on kernels < 4.18, MPTCP absent
    ERR_NET_PROTOCOL_ERROR       = 7320,   # EPROTO / malformed framing at socket layer
    ERR_NET_ADDR_FAMILY_MISMATCH = 7321,   # EAFNOSUPPORT / v4 socket + v6 address
    ERR_NET_CANCELLED            = 7322,   # operation cancelled by dropping/cancelling the handle
    ERR_NET_INTERFACE_ERROR      = 7323,   # ScapyInterfaceError conversion: unknown iface, no CAP_NET_RAW iface open failure
    ERR_NET_DNS_SERVFAIL         = 7324,   # RCODE 2
    ERR_NET_DNS_NXDOMAIN         = 7325,   # RCODE 3 (distinct from timeout)
    ERR_NET_DNS_TRUNCATED        = 7326,   # TC bit and TCP fallback disabled
    ERR_NET_DNS_BAD_RESPONSE     = 7327,   # id/question mismatch, compression loop, malformed RR (spoofing defence)
    ERR_NET_SOCKET_OPTION        = 7328,   # ENOPROTOOPT / option unsupported on this socket type
    ERR_NET_SHUTDOWN             = 7329    # ESHUTDOWN: write after shutdown(Write)
}

@error_band("E7350..E7379")
$enum: QuicError : u16 {
    ERR_QUIC_HANDSHAKE_FAILED       = 7350,   # TLS failure inside CRYPTO frames (alert attached)
    ERR_QUIC_VERSION_MISMATCH       = 7351,   # version negotiation found no common version
    ERR_QUIC_IDLE_TIMEOUT           = 7352,   # no packet for max_idle_timeout
    ERR_QUIC_CONNECTION_CLOSED      = 7353,   # operation on a closed/draining connection (payload: QuicCloseReason)
    ERR_QUIC_STREAM_RESET           = 7354,   # peer RESET_STREAM (application error code attached)
    ERR_QUIC_STREAM_STOPPED         = 7355,   # peer STOP_SENDING
    ERR_QUIC_STREAM_LIMIT           = 7356,   # exceeded MAX_STREAMS / read_to_end limit
    ERR_QUIC_FLOW_CONTROL           = 7357,   # peer violated flow control (FLOW_CONTROL_ERROR 0x3)
    ERR_QUIC_PROTOCOL_VIOLATION     = 7358,   # PROTOCOL_VIOLATION 0xA / FRAME_ENCODING_ERROR 0x7
    ERR_QUIC_TRANSPORT_PARAMETER    = 7359,   # TRANSPORT_PARAMETER_ERROR 0x8
    ERR_QUIC_CONNECTION_ID_LIMIT    = 7360,   # CONNECTION_ID_LIMIT_ERROR 0x9
    ERR_QUIC_INVALID_TOKEN          = 7361,   # INVALID_TOKEN 0xB (Retry/NEW_TOKEN)
    ERR_QUIC_KEY_UPDATE_ERROR       = 7362,   # KEY_UPDATE_ERROR 0xE
    ERR_QUIC_AEAD_LIMIT_REACHED     = 7363,   # AEAD_LIMIT_REACHED 0xF
    ERR_QUIC_NO_VIABLE_PATH         = 7364,   # NO_VIABLE_PATH 0x10: path validation failed
    ERR_QUIC_CRYPTO_BUFFER_EXCEEDED = 7365,   # CRYPTO_BUFFER_EXCEEDED 0xD
    ERR_QUIC_DATAGRAM_TOO_LARGE     = 7366,   # RFC 9221 datagram does not fit one packet
    ERR_QUIC_DATAGRAM_UNSUPPORTED   = 7367,   # peer did not advertise max_datagram_frame_size
    ERR_QUIC_STATELESS_RESET        = 7368,   # stateless reset token matched
    ERR_QUIC_APPLICATION_ERROR      = 7369,   # CONNECTION_CLOSE (type 0x1d) with application code
    ERR_QUIC_ZERO_RTT_REJECTED      = 7370,   # early data rejected: resend after handshake
    ERR_QUIC_INTERNAL_ERROR         = 7371,   # INTERNAL_ERROR 0x1
    ERR_QUIC_STREAM_STATE_ERROR     = 7372,   # STREAM_STATE_ERROR 0x5 / FINAL_SIZE_ERROR 0x6
    ERR_QUIC_ENDPOINT_CLOSED        = 7373,
    ERR_QUIC_CONFIG_INVALID         = 7374    # contradictory QuicConfig (e.g. max_udp_payload_size < 1200)
}

@error_band("E7380..E7399")
$enum: DpdkError : u16 {
    ERR_DPDK_PERMISSION_DENIED   = 7380,   # missing $cap_net_raw/$cap_dma, VFIO group not owned
    ERR_DPDK_EAL_INIT_FAILED     = 7381,   # hugepages absent, lcore mask invalid
    ERR_DPDK_NO_DEVICE           = 7382,   # port id out of range / device not bound to vfio-pci/uio
    ERR_DPDK_MEMPOOL_EXHAUSTED   = 7383,   # mbuf allocation failure (rx_nombuf)
    ERR_DPDK_QUEUE_SETUP_FAILED  = 7384,   # ring size unsupported by the PMD
    ERR_DPDK_LINK_DOWN           = 7385,
    ERR_DPDK_FLOW_RULE_REJECTED  = 7386,   # rte_flow validate/create failed (pattern or action unsupported)
    ERR_DPDK_OFFLOAD_UNSUPPORTED = 7387,   # TSO/LRO/checksum/timestamp not supported by the PMD
    ERR_DPDK_XDP_ATTACH_FAILED   = 7388,   # AF_XDP bind/attach (driver lacks native/zero-copy mode)
    ERR_DPDK_UMEM_REGISTER       = 7389,   # UMEM size/alignment invalid
    ERR_DPDK_RING_OWNERSHIP      = 7390,   # second owner of the same (port, queue)
    ERR_DPDK_INVALID_CONFIG      = 7391,   # non power-of-two ring, mtu > max_rx_pktlen
    ERR_DPDK_DMA_MAP_FAILED      = 7392,   # IOMMU mapping failed
    ERR_DPDK_NOT_STARTED         = 7393
}
```

## 8.2 Ownership, Thread-Safety & Complexity

| Type / Class | Ownership & Resources | Thread-Safety | Complexity / Cost | Exec class | Notes |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `TcpStream` / `Socket` | Owns OS file descriptor / handle; closes on `$drop` | Concurrent `read` + `write` from 2 tasks is safe via `split()`; concurrent same-direction requires `&mut` or lock | O(len) syscall or `io_uring` SQE | ASYNC | `SIGPIPE` disabled (`MSG_NOSIGNAL` / `SO_NOSIGPIPE`) |
| `TcpListener` | Owns listening FD; closes on `$drop` | `accept` safe across workers (`SO_REUSEPORT` supported) | O(1) per accept | ASYNC | Default backlog 128 |
| `UdpSocket` | Owns datagram FD | `Send + Sync`; `send_to`/`recv_from` atomic per datagram | O(len); batch O(n) per syscall | ASYNC | Max UDP payload 65507 B (IPv4) |
| `Unix*` | Owns FD (+ path unlinked on listener `$drop` unless `abstract`) | as TCP | O(len) | ASYNC | fds received are owned `FileHandle`s |
| `Resolver` | Cache `$tier2_dram` (default 1024 entries, LRU, TTL-aware) | `Send + Sync` | one RTT per cache miss | ASYNC | |
| `TlsStream` | see TLS doc | mutating operations for `read`/`write` | O(len) | ASYNC | Backed by `$std::ssl` |
| `Deferred[T]` | Single-assignment async callback chain | Reactor-thread affine (`$routine` safe) | O(callbacks) | ASYNC | Cancelling fires `CancelledError` errback |
| `QuicEndpoint` | Owns UDP socket(s), connection table (hash by CID), retry/reset keys | `Send + Sync` (internal sharding by CID) | O(1) per packet demux | ASYNC | one `$routine` per connection |
| `QuicConnection` / streams | Owns packet-number spaces, send/recv buffers (bounded by flow-control windows), TLS session | read-only methods are thread-safe; stream halves `&mut` single owner | AEAD per packet; loss detection O(sent packets in flight) | ASYNC | memory bounded by `initial_max_data` |
| `DpdkPort` | Owns NIC RX/TX descriptor rings & DMA mempool | One lcore / `$nano_routine` per `(port, queue_id)` (lock-free) | O(burst_size), zero syscalls | COMPUTE poll / ASYNC control | Requires hugepages + VFIO/UIO |
| `XdpSocket` | UMEM + 4 rings | single owner per queue | O(burst); one `kick` syscall if need_wakeup | COMPUTE / ASYNC | |

## 8.3 Edge Cases & Normative Behaviors

| Case | Required Behavior |
| :--- | :--- |
| `EINTR` during `read`/`write`/`accept`/`connect` | Automatically retried internally by `$std::net`; never surfaced as transient failure |
| Partial `write()` vs `write_all()`/`sendall()` | `TcpStream::write` may write `< buf.len()` bytes and returns count written; `write_all`/`Socket::sendall` loops until all bytes written or error |
| `read()` returning `0` | Clean EOF (peer closed write half); does **not** return `WouldBlock` |
| `connect()` with `setblocking(false)` | Returns `Err(ERR_NET_WOULD_BLOCK)` compat result; the native form simply suspends |
| `getaddrinfo` IPv4/IPv6 dual-stack | Returns IPv6 + IPv4 `AddrInfo` in RFC 6724 order; `create_connection`/`connect_host` attempt Happy Eyeballs |
| `SocketAddr` port `0` on `bind` | OS assigns an ephemeral port; readable via `local_addr()` |
| `scapy_sniff` / `DpdkPort` without `CAP_NET_RAW` | Fails immediately with `Err(ERR_NET_PERMISSION_DENIED)` / `ERR_DPDK_PERMISSION_DENIED` |
| Closing a socket with pending async operations | each pending handle resolves `ERR_NET_CONNECTION_ABORTED`; kernel buffers discarded unless `set_linger` |
| `send_zerocopy` buffer reuse | the handle holds the buffer borrow until the kernel's completion notification; mutating earlier is a compile-time borrow error |
| IPv6 link-local connect without scope id | `ERR_NET_ADDR_NOT_AVAILABLE`; callers supply `scope_id` |
| `UdpSocket::recv_from` into too-small buffer | truncates silently; `recv_msg` sets `meta.truncated` |
| QUIC 0-RTT data | may be replayed; only idempotent requests are sent in early data (`connect_0rtt` returns the flag); on rejection data is resent after the handshake and `ERR_QUIC_ZERO_RTT_REJECTED` is reported only if the application opted out of replay |
| QUIC datagram bigger than path MTU | `ERR_QUIC_DATAGRAM_TOO_LARGE` (never fragmented) |
| Version negotiation downgrade | transport parameters echo `version_information` (RFC 9368); mismatch aborts the handshake |
| DPDK `burst_tx` returns fewer than `n` | caller owns the remainder; not retried automatically |
| `DpdkPort` hot-unplug | handles resolve `ERR_DPDK_NO_DEVICE`; mempool drained safely |

## 8.4 Cross-Language Equivalence Map

| Concept | Vetra (`$std::net`) | C (`POSIX` / `liburing`) | C++ (`Boost.Asio`) | Python (`socket` / `Twisted`) | Rust (`std::net` / `tokio`) | Java (`java.net` / `nio`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| TCP client/server | `TcpStream`, `TcpListener` | `socket`/`connect`/`accept` | `ip::tcp::socket`/`acceptor` | `socket.socket` | `TcpStream`, `TcpListener` | `Socket`, `ServerSocket`, `AsynchronousSocketChannel` |
| UDP socket | `UdpSocket` | `SOCK_DGRAM`, `sendto`/`recvfrom`, `recvmmsg` | `ip::udp::socket` | `socket(AF_INET, SOCK_DGRAM)` | `UdpSocket` | `DatagramSocket`, `DatagramChannel` |
| Unix sockets | `UnixStream` etc. | `AF_UNIX` | `local::stream_protocol` | `socket.AF_UNIX` | `UnixStream` | `UnixDomainSocketAddress` (16+) |
| IP types / CIDR | `IpAddr`, `IpNet` | `inet_pton`, `struct in_addr` | `ip::address` | `ipaddress` | `std::net::IpAddr`, `ipnet` | `InetAddress` |
| DNS resolution | `getaddrinfo`, `Resolver` | `getaddrinfo(3)`, `c-ares` | `ip::tcp::resolver` | `socket.getaddrinfo`, `dnspython` | `ToSocketAddrs`, `hickory-resolver` | `InetAddress.getAllByName` |
| Async poller | `AsyncNetPoller`, `Reactor` | `epoll` / `io_uring` | `io_context` | `selectors` / `twisted.internet.reactor` | `mio` / `tokio::runtime` | `Selector` |
| Interfaces | `list_interfaces` | `getifaddrs` | - | `psutil.net_if_addrs` | `if-addrs` | `NetworkInterface` |
| QUIC | `QuicEndpoint` | `ngtcp2`, `msquic`, `quiche` | `quicly` | `aioquic` | `quinn`, `quiche` | `netty-incubator-codec-quic` |
| Kernel bypass | `DpdkPort`, `XdpSocket` | `rte_eth_rx_burst`, `libxdp` | `seastar` | - | `dpdk-rs`, `xsk-rs` | - |
| Packet crafting | `$std::net::scapy` | `libpcap` / `AF_PACKET` | `libtins` | `scapy` | `pnet` | `pcap4j` |

## 8.5 Platform Notes & Test / Benchmark Guidance

- **Linux**: `AsyncNetPoller` defaults to `io_uring` (kernel >= 5.10; multishot accept/recv >= 5.19; `SEND_ZC` >= 6.0) with `epoll` fallback; `SO_REUSEPORT` distributes accepts across `$routine` workers; `UDP_SEGMENT` >= 4.18, `UDP_GRO` >= 5.0, `memfd`-free.
- **macOS / BSD**: uses `kqueue` and `SO_NOSIGPIPE`; no `SO_REUSEPORT` load balancing on macOS; no GSO.
- **Windows**: uses Winsock2 (`WSAStartup` managed automatically by runtime) and `IOCPReactor` (RIO for high-rate UDP); `AF_UNIX` since Windows 10 1803.
- **x86-64 / ARM64**: checksum/CRC offload falls back to AVX2/NEON software paths; DPDK burst loops prefetch descriptors (`prefetcht0`/`prfm pldl1keep`).

```vetra
$test: "tcp_loopback_echo_smoke" {
    $var: SocketAddr addr <- SocketAddr { ip_address: "127.0.0.1", port: 0u16 };
    $var: TcpListener srv <- TcpListener::bind(addr)?;
    assert_true(srv.local_port() > 0u16);
}

$test: "ip_parse_and_classify" {
    assert_true(Ipv4Addr::parse("10.1.2.3")?.is_private());
    assert_true(Ipv4Addr::parse("010.1.2.3").is_err());                   # leading zero rejected
    assert_eq(Ipv6Addr::parse("2001:db8::1")?.to_string(), "2001:db8::1");
    assert_true(IpNet::parse("10.0.0.0/8")?.contains(&IpAddr::V4(Ipv4Addr::new(10u8, 9u8, 8u8, 7u8))));
}

$test: "cidr_aggregate" {
    $var: $list[IpNet] n <- [IpNet::parse("10.0.0.0/25")?, IpNet::parse("10.0.0.128/25")?];
    assert_eq(aggregate_cidrs(&n), [IpNet::parse("10.0.0.0/24")?]);
}

$test: "quic_loopback_stream_roundtrip" {
    $var: (QuicEndpoint srv, QuicEndpoint cli, SocketAddr srv_addr) <- test_quic_pair()?;
    $var: QuicConnection c <- $await cli.connect(srv_addr, "localhost")?;
    $var: (QuicSendStream tx, QuicRecvStream rx) <- $await c.open_bi()?;
    $await tx.write_all(b"ping")?;
    tx.finish()?;
    $var: QuicConnection s <- $await srv.accept()?.unwrap();
    $var: (QuicSendStream stx, QuicRecvStream srx) <- $await s.accept_bi()?;
    assert_eq($await srx.read_to_end(16usize)?, b"ping");
}

$bench: "udp_loopback_64b_datagram" {
    $var: UdpSocket sock <- UdpSocket::bind(SocketAddr { ip_address: "127.0.0.1", port: 0u16 })?;
    $var: $buf[u8, 64] pkt <- [0x42u8; 64];
    $var: u64 sent <- $await sock.send_to(&pkt, sock.local_addr()?)?;
    assert_eq(sent, 64u64);
}

$bench: "tcp_loopback_1mib_stream"(iterations: 200, warmup: 10) {
    $await tcp_stream_1mib_bench()?;
}
```

## 8.6 Migration table

| Source | Vetra |
| :--- | :--- |
| C `socket()/connect()/read()/write()` | `$await TcpStream::connect(addr)?`, `$await s.read(&mut buf)?`, `$await s.write_all(&buf)?` |
| C `epoll_wait` loop | `AsyncNetPoller` / tasks awaiting handles |
| C++ `asio::async_read(sock, buf, handler)` | `$await s.read_exact(&mut buf)?` |
| Python `socket.create_connection((h, p), timeout=t)` | `$await create_connection(addr, Some(t), None)?` |
| Python `asyncio.start_server(cb, h, p)` | `TcpListener::bind` + `$spawn` per accepted stream |
| Python `ipaddress.ip_network("10.0.0.0/8")` | `IpNet::parse("10.0.0.0/8")?` |
| Rust `tokio::net::TcpStream::connect` | `TcpStream::connect` |
| Rust `quinn::Endpoint::client` | `QuicEndpoint::client` |
| Java `AsynchronousServerSocketChannel.accept` | `TcpListener::accept` |
| Go `net.Dial("tcp", addr)` | `TcpStream::connect_host(...)` |

---

# 9. PYTHON `socket` AND `ipaddress` GAPS (ADD-ONLY EXTENSION)

Names missing from the sections above; module surface also reachable as `$std::net::socket` and `$std::net::ip`. Timeouts are `Duration` (no float API). Error type `NetError`; new names in 9.4.

## 9.1 `socket`: module functions and constants

| Python | Vetra | Signature | Notes |
| :--- | :--- | :--- | :--- |
| `inet_aton(s)` | `inet_aton` | `(&str s) -> Result[uint8[4], NetError]` | legacy forms (`1.2`, hex, octal) accepted here only |
| `inet_ntoa(packed)` | `inet_ntoa` | `(&uint8[4] packed) -> str` | |
| `inet_pton(family, s)` | `inet_pton` | `(AddressFamily f, &str s) -> Result[uint8[], NetError]` | strict |
| `inet_ntop(family, packed)` | `inet_ntop` | `(AddressFamily f, &uint8[] packed) -> Result[str, NetError]` | |
| `fromfd(fd, family, type, proto=0)` | `socket_fromfd` | `(int32 fd, AddressFamily f, SocketKind k, int32 proto) -> Result[Socket, NetError]` | dups the descriptor |
| `fromshare(data)` | `socket_fromshare` | `(&uint8[] data) -> Result[Socket, NetError]` | Windows only; `ERR_NET_PLATFORM_UNSUPPORTED` elsewhere |
| `setdefaulttimeout(t)` / `getdefaulttimeout()` | `set_default_timeout` / `get_default_timeout` | `(Option[Duration]) -> $void` / `() -> Option[Duration]` | process-wide default for new sockets |
| `if_nameindex()` | `if_nameindex` | `() -> Result[(uint32, str)[], NetError]` | |
| `if_nametoindex(name)` | `if_nametoindex` | `(&str name) -> Result[uint32, NetError]` | |
| `if_indextoname(index)` | `if_indextoname` | `(uint32 index) -> Result[str, NetError]` | |
| `gethostbyname`, `gethostbyname_ex`, `gethostbyaddr` | `gethostbyname`, `gethostbyname_ex`, `gethostbyaddr` | `-> $handle[Result[...]]` | `_ex` returns `(str name, str[] aliases, str[] addrs)` |
| `getnameinfo(sockaddr, flags)` | `getnameinfo` | `(SocketAddr a, uint32 flags) -> $handle[Result[(str, str), NetError]]` | |
| `getfqdn(name="")` | `getfqdn` | `(&str name) -> $handle[str]` | |
| `getprotobyname`, `getservbyname`, `getservbyport` | same snake names | `(&str) -> Result[int32, NetError]` etc. | |
| `sethostname(name)` | `sethostname` | `(&str name) -> Result[$void, NetError]` | privileged |
| `has_ipv6`, `has_dualstack_ipv6()` | `HAS_IPV6`, `has_dualstack_ipv6` | `bool`, `() -> bool` | |
| `ntohs`, `ntohl`, `htons`, `htonl` | same | `(uint16/uint32) -> uint16/uint32` | |
| `CMSG_LEN(n)`, `CMSG_SPACE(n)` | `cmsg_len`, `cmsg_space` | `(uint32 n) -> uint32` | |
| `send_fds(sock, buffers, fds)`, `recv_fds(sock, bufsize, maxfds)` | `send_fds`, `recv_fds` | `-> $handle[Result[...]]` | `SCM_RIGHTS`; Unix only |
| `close(fd)`, `dup(fd)` | `socket_close`, `socket_dup` | `(int32) -> Result[...]` | |
| `create_server(address, *, family, backlog, reuse_port, dualstack_ipv6)` | `create_server` | `(SocketAddr a, ServerOpts o) -> Result[Socket, NetError]` | |
| `SocketType`, `error`, `herror`, `gaierror`, `timeout` | `Socket`, `NetError`, `ERR_NET_HOST_NOT_FOUND`, `ERR_NET_GAI_FAILED`, `ERR_NET_TIMEOUT` | | names carried as `NetError` variants |
| `Socket` methods to verify | `accept`, `bind`, `close`, `connect`, `connect_ex`, `detach`, `dup`, `fileno`, `get_inheritable`, `set_inheritable`, `getpeername`, `getsockname`, `getsockopt`, `setsockopt`, `getblocking`, `setblocking`, `gettimeout`, `settimeout`, `listen`, `makefile`, `recv`, `recv_into`, `recvfrom`, `recvfrom_into`, `recvmsg`, `recvmsg_into`, `send`, `sendall`, `sendto`, `sendmsg`, `sendfile`, `shutdown`, `family`, `type`, `proto`, `ioctl` | each present with Python semantics or added as `ASYNC` method returning `$handle[Result[...]]` | `makefile` returns `BufReader`/`BufWriter` pair |
| `AddressFamily`, `SocketKind`, `MsgFlag`, `AddressInfo` enums | complete IntEnum/IntFlag member lists | `AF_*`, `SOCK_*`, `MSG_*`, `AI_*`, `SO_*`, `IPPROTO_*`, `TCP_*`, `SOL_*`, `SHUT_*`, `NI_*`, `INADDR_*` as `$const` families | platform-only members behind `$cfg` |

## 9.2 `ipaddress`: functions, constants, classes

| Python | Vetra | Signature | Notes |
| :--- | :--- | :--- | :--- |
| `IPV4LENGTH`, `IPV6LENGTH` | `IPV4_LENGTH`, `IPV6_LENGTH` | `uint8` (32, 128) | |
| `ip_address(addr)` | `ip_address` | `(&str s) -> Result[IpAddr, NetError]` | |
| `ip_network(addr, strict=True)` | `ip_network` | `(&str s, bool strict) -> Result[IpNet, NetError]` | `ERR_NET_HOST_BITS_SET` when strict |
| `ip_interface(addr)` | `ip_interface` | `(&str s) -> Result[IpInterface, NetError]` | |
| `v4_int_to_packed`, `v6_int_to_packed` | same | `(uint32/uint128) -> Result[uint8[], NetError]` | |
| `summarize_address_range(first, last)` | `summarize_address_range` | `(IpAddr a, IpAddr b) -> Result[IpNet[], NetError]` | `ERR_NET_ADDR_MIXED_VERSION` |
| `collapse_addresses(addresses)` | `collapse_addresses` | `(&IpNet[] nets) -> IpNet[]` | alias of `aggregate_cidrs` |
| `get_mixed_type_key(obj)` | `get_mixed_type_key` | `(&IpAny o) -> (uint8, uint128, uint8)` | sort key |
| `AddressValueError`, `NetmaskValueError` | `ERR_NET_ADDR_PARSE`, `ERR_NET_NETMASK_INVALID` | | |
| `IPv4Address`, `IPv6Address` | `Ipv4Addr`, `Ipv6Addr` | add: `new_from_int(uint32)`, `new_from_packed`, `packed`, `max_prefixlen`, `version`, `exploded`, `compressed`, `reverse_pointer`, `is_multicast`, `is_private`, `is_global`, `is_unspecified`, `is_reserved`, `is_loopback`, `is_link_local`, `ipv4_mapped`, `sixtofour`, `teredo`, `scope_id`, `is_site_local`, `to_int`, ordering and hash | `ipv6 str(%scope)` accepted |
| `IPv4Network`, `IPv6Network` | `Ipv4Net`, `Ipv6Net` | `network_address`, `broadcast_address`, `netmask`, `hostmask`, `with_prefixlen`, `with_netmask`, `with_hostmask`, `num_addresses`, `prefixlen`, `is_*` predicates, `overlaps`, `address_exclude(&IpNet) -> Result[$iter[IpNet], NetError]`, `subnet_of`, `supernet_of`, `compare_networks`, `subnets(prefixlen_diff, new_prefix)`, `supernet(prefixlen_diff, new_prefix)`, `hosts`, indexing and `contains` | |
| `IPv4Interface`, `IPv6Interface` | `Ipv4Interface`, `Ipv6Interface` (`IpInterface`) | `ip`, `network`, `netmask`, `hostmask`, `with_prefixlen`, `with_netmask`, `with_hostmask`, `is_*` | |

## 9.3 Decisions

| Item | Decision |
| :--- | :--- |
| `settimeout(float)` | Vetra takes `Option[Duration]`; Python float literals map at the source conversion tool |
| `socketserver`, `http.server` | live in `std-http-servers-library.md`; this doc owns only the socket layer |
| `fromshare`, `ioctl(SIO_*)` | Windows only |
| Legacy `inet_aton` forms | accepted only by `inet_aton`; all other parsers stay strict |

## 9.4 New error names (add-only, numbers PENDING)

`ERR_NET_HOST_BITS_SET`, `ERR_NET_ADDR_MIXED_VERSION`, `ERR_NET_NETMASK_INVALID`, `ERR_NET_HOST_NOT_FOUND`, `ERR_NET_GAI_FAILED`, `ERR_NET_PLATFORM_UNSUPPORTED`; the others named above already exist.

## 9.5 Test list

1. `inet_aton` legacy forms and failures; `inet_pton`/`inet_ntop` round trips both families.
2. `set_default_timeout` affects new sockets only; override per socket.
3. `if_nameindex` consistent with `if_nametoindex`/`if_indextoname`.
4. `ip_network` strict and non-strict, `address_exclude`, `subnet_of`, `summarize_address_range`, mixed version errors.
5. `IpInterface` properties and ordering; `get_mixed_type_key` sort of mixed lists.
6. `send_fds`/`recv_fds` round trip over a Unix socket pair (Unix only).


## Additional source libraries: network packets (add-only mapping rows)

Libraries of the same function that were not yet named in this document. Each maps to the existing public names of this module family; no new module is created.

| Source library | What it does | Vetra equivalent |
| :--- | :--- | :--- |
| `pyasn1` | ASN.1 types and codecs | encoding module der and ber codecs of the x509 module |
| `libevent` | event loop library | net module event loop and selectors |
| `grpc-go` | rpc framework for Go | net module rpc layer over http two |
| `connect-go` | rpc protocol compatible with several transports | net module rpc layer |


## Added constant tables (add-only)

Integer constants that were listed as missing names, added as data tables in the module (`$pub $module`, Linux values taken from a CPython 3.14 run on Linux, names as in the source module; names already defined elsewhere in the library tree were skipped).

| Table file | Source module | Constants added |
| :--- | :--- | :--- |
| `net/net/socket/constants.vtra` | socket | 447 |

# 10. HTTP CLIENTS, CONNECTION POOLS AND TLS FINGERPRINTS ($std::http)

- **NOTE**: This specification defines **`$std::http`** (the native, builder-based HTTP/1.1, HTTP/2 and HTTP/3 client every facade is layered on: pooling, redirects, retries, proxies, cookies, HSTS, caching, decompression, auth, interceptors, tracing), **`$std::requests`** (Python `requests` parity), **`$std::httpx`** (sync/async HTTP/1.1 & HTTP/2 `httpx` parity), **`$std::urllib3`** (`PoolManager`, `ProxyManager`, `Retry`, thread-safe connection pools), and **`$std::curl_cffi`** (browser TLS/JA3/JA4/HTTP/2 fingerprint impersonation & WebSockets), registered natively in **`$default`** (spec `#110`).
- **NOTE**: Reuses TLS/SSL contexts from [`$std::ssl`](../crypto/std-crypto-secure-transport-library.md) and [`$std::openssl`](../crypto/std-crypto-secure-transport-library.md), raw sockets and QUIC from [`$std::net`](std-net-library.md), structured errors (`E7201`–`E7204`) from [`$std::errors`](../core/std-errors-library.md), and the `O(1)` Swiss-table connection pool + SIMD zero-copy HTTP frame scanner from [`network-engine.md`](../../engines/network-engine.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$async`, `$const_time`). Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*` (E4001).
- **NOTE (execution model)**: every operation that opens a socket, resolves a name, performs a TLS/QUIC handshake, sends a request or reads a body is **ASYNC** (returns `$handle[Result[T, E]]`, completes through `$intr`/`$intr_cycle`). The Python-shaped *synchronous* facades (`requests`, `httpx.Client`, `urllib3.PoolManager`, `CurlCffiSession`) keep their call shape; each blocking-looking method is an ASYNC operation awaited at the call site (awaited form of [`std-db-library.md`](../db/std-db-library.md) section 8.1, R2-F4-02), never an OS-thread park. **COMPUTE** covers URL parsing/joining, header and cookie algebra, cache freshness arithmetic, redirect/retry decisions, multipart/form encoding and digest computation. **SYNC-GATE** is limited to constant-time zeroization of credentials, tokens, TLS session secrets and proxy passwords on drop.
- **NOTE (memory tiers)**: request/response buffers and the pool live on `$tier2_dram`; the HTTP cache may spill bodies to `$tier5_storage` (`HttpCacheConfig::disk`) and keep metadata on `$tier2_dram`; credentials and TLS session tickets never leave `$tier1_secure_sram`/mlock-ed `$tier2_dram`.
- **NOTE**: the pre-existing facade code blocks carry no explicit receiver (R3-1: the instance is reached through `$cslf`) and keep their `Box[dyn ...]`/`&dyn` trait-object forms (R2-F4-01, R2-A5-02); new blocks follow the same dominant forms.

## 10.0 Sub-table of contents

11. Sub-Module Architecture, Upstream Parity Matrix & Defaults
12. HTTP Semantics Reference (RFC 9110, 9111, 9112, 9113, 9114): methods, status codes, framing, connections
13. Native `$std::http`: Builder, Requests, Bodies, Responses, Policies, Interceptors, Events
14. `$std::requests` Parity (existing surface, additions, status-code table)
15. `$std::httpx` Parity (existing surface, additions)
16. `$std::urllib3` & `$std::curl_cffi` Parity (existing surface, additions)
17. Shared Services: Redirects, Retries, Proxies, Cookies (RFC 6265), HSTS (RFC 6797), Caching (RFC 9111), Auth, Compression, Multipart, URLs, Happy Eyeballs, HTTP/2 & HTTP/3, WebSocket upgrade
18. Connection Pool & Fingerprint State Machine (`$stmac`)
19. End-to-End Worked Examples
20. Error Taxonomy (`HttpClientError`)
21. Ownership, Thread-Safety, Complexity & Resource Limits
22. HTTP Edge Cases & Normative Behaviours
23. Security Notes
24. Known-Answer Vectors, Tests & Benchmarks
25. Cross-Language Equivalence & Migration Map
26. Complete `$export` Manifest
27. Cross-References

---

# 11. SUB-MODULE ARCHITECTURE, UPSTREAM PARITY MATRIX & DEFAULTS

| Sub-Namespace | Python Library | Primary Capabilities | Memory Tier Binding |
| :--- | :--- | :--- | :--- |
| **`$std::http`** | (native) | `HttpClient`, `HttpClientBuilder`, `HttpRequest`, `HttpResponse`, `Body`, redirect/retry/proxy/TLS/pool policies, interceptors, cookie store, HSTS store, HTTP cache, events | `$vmem.$tier2_dram` (cache spill `$tier5_storage`) |
| **`$std::requests`** | `requests` | `Session`, `Request`, `PreparedRequest`, `RequestsResponse`, `HTTPAdapter`, `RequestsCookieJar`, Basic/Digest/Proxy auth, auto JSON/charset decode | `$vmem.$tier2_dram` |
| **`$std::httpx`** | `httpx` | `HttpxClient`, `AsyncClient` (`$async`), HTTP/2 multiplexing, `Limits`, `Timeout`, `URL`, `Headers`, `QueryParams`, `WSGITransport`/`ASGITransport`/`MockTransport`, streaming | `$vmem.$tier2_dram` / `$routine` |
| **`$std::urllib3`** | `urllib3` | `PoolManager`, `ProxyManager`, `HTTPConnectionPool`, `HTTPSConnectionPool`, `Retry` exponential backoff, thread-safe pool eviction, multipart encoding | `$vmem.$tier2_dram` |
| **`$std::curl_cffi`** | `curl_cffi` | `BrowserType` impersonation (`chrome*`, `safari*`, `firefox*`, `edge*`), `Ja3Fingerprint`, `Http2Settings`, `ExtraFp` (GREASE/ALPS/Brotli cert), `CurlCffiSession`/`AsyncSession`, `CurlWebsocket` | `$vmem.$tier2_dram` / `$routine` |

Upstream surfaces triaged: `requests`, `httpx`, `urllib3` (v2), `aiohttp` (`ClientSession`, `TCPConnector`, `ClientTimeout`, `TraceConfig`), `curl_cffi`, libcurl (`CURLOPT_*` families, easy/multi/share), Rust `reqwest` and `hyper`, Java `java.net.http.HttpClient`, `OkHttp`, Apache HttpClient 5, C++ `cpr`/Boost.Beast, Go `net/http`. The decisive differences are the *defaults*; Vetra's native defaults follow the safest column:

| Setting | requests | httpx | urllib3 2 | aiohttp | reqwest | java.net.http | OkHttp | Apache HC5 | libcurl | **`$std::http` default** |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Timeouts | none (can hang forever) | 5 s each (connect/read/write/pool) | none | total 300 s, sock_connect 30 s | none | none | connect/read/write 10 s | none | none (`CONNECTTIMEOUT` 300 s) | connect 10 s, tls 10 s, first-byte 30 s, read-idle 30 s, total none, pool-acquire 30 s |
| Follow redirects | yes (30 hops) | **no** | yes (3 on `Retry`) | yes (10) | yes (10) | **never** | yes (20) | yes (50) | no (`FOLLOWLOCATION`), max unlimited | yes, **10** hops, same-scheme-or-upgrade only |
| Pool | 10 pools x 10 conns | 100 total, 20 keepalive, 5 s expiry | 10 pools x 1 conn | limit 100, per-host unlimited | idle 90 s, unlimited per host | HTTP/2 multiplex, pool unbounded | 5 idle conns, 5 min | 25 total, 5 per route | `MAXCONNECTS` 5 | 100 total, 10 idle per host, idle 90 s, lifetime 10 min |
| Retries | 0 (adapter) | 0 (transport) | 3 | none | none | none | retry once on connection failure | 1 for idempotent | none | 0 by default (opt-in `RetryPolicy`) |
| HTTP version | 1.1 | 1.1 (h2 opt-in) | 1.1 | 1.1 | h1+h2 via ALPN | h2 with h1.1 fallback | h2 via ALPN | 1.1 / h2 | per `HTTP_VERSION` | ALPN h2/h1.1; h3 opt-in |
| Cookies | session jar | opt-in jar | none | `CookieJar` | opt-in | `CookieHandler` none | none | yes | `COOKIEFILE` | **off** (explicit `CookieStore`) |
| Decompression | gzip, deflate (+br, zstd if installed) | gzip, deflate (+br, zstd) | yes | yes | feature flags | none | gzip transparently | yes | `ACCEPT_ENCODING ""` | gzip, deflate, br, zstd (bomb-limited) |
| Cert verification | on | on | on | on | on | on | on | on | on | on (no silent `verify=false` fallback) |

---

# 12. HTTP SEMANTICS REFERENCE

## 12.1 Method Properties (RFC 9110 section 9)

| Method | Safe | Idempotent | Cacheable | Request body | Notes |
| :--- | :-: | :-: | :-: | :-: | :--- |
| `GET` | yes | yes | yes | no semantics | |
| `HEAD` | yes | yes | yes | no | response has no body but same headers as `GET` |
| `OPTIONS` | yes | yes | no | optional | `*` form allowed (`OPTIONS * HTTP/1.1`) |
| `TRACE` | yes | yes | no | no | disabled by default (XST) |
| `PUT` | no | yes | no | yes | |
| `DELETE` | no | yes | no | optional | |
| `POST` | no | no | only with explicit freshness | yes | |
| `PATCH` (RFC 5789) | no | no | no | yes | |
| `CONNECT` | no | no | no | tunnel | `authority-form` target; used for proxies |

Retry and redirect-replay decisions use *idempotent* (retry without user opt-in only for `GET HEAD OPTIONS TRACE PUT DELETE`) and *replayable body* (a streaming body that cannot be rewound is not replayed: `ERR_HTTP_BODY_REPLAY`).

## 12.2 Status Codes and Client Behaviour (IANA registry)

| Class / code | Meaning | Client behaviour in `$std::http` |
| :--- | :--- | :--- |
| `100 Continue` | interim | sent only after `Expect: 100-continue` on bodies >= `expect_continue_threshold` (default 1 MiB); client waits `expect_continue_timeout` (default 1 s) then sends body anyway |
| `101 Switching Protocols` | upgrade | WebSocket/h2c upgrade only when requested; otherwise `ERR_HTTP_PROTOCOL` |
| `103 Early Hints` | interim `Link: <..>; rel=preload` | surfaced to `on_informational`; never treated as final |
| `200 OK`, `203`, `204 No Content`, `205 Reset Content`, `206 Partial Content`, `207`, `208`, `226` | success | `204`/`205`/`304`/`1xx`/HEAD responses have no body; `206` only valid for range requests |
| `300 Multiple Choices` | | no automatic follow |
| `301 Moved Permanently`, `308 Permanent Redirect` | permanent redirect | `301`: `POST` becomes `GET` (historic); `308` preserves method/body; both cacheable |
| `302 Found`, `303 See Other` | temporary redirect | `303` always becomes `GET` (except `HEAD`); `302`: `POST` becomes `GET` (historic) |
| `307 Temporary Redirect` | | preserves method and body (body must be replayable) |
| `304 Not Modified` | revalidation success | cache updates stored headers; without cache it is returned as-is |
| `305 Use Proxy`, `306` | obsolete | never followed |
| `400 Bad Request`, `404 Not Found`, `405`, `406`, `410 Gone`, `411`, `412`, `413 Content Too Large`, `414 URI Too Long`, `415`, `416 Range Not Satisfiable`, `417 Expectation Failed`, `421 Misdirected Request`, `422`, `423`, `424`, `426 Upgrade Required`, `428`, `431`, `451` | client error | returned; `421` on a coalesced HTTP/2 connection triggers one retry on a fresh connection to that origin; `417` retried once without `Expect` |
| `401 Unauthorized` | challenge | auth schemes answer once per challenge (`ERR_HTTP_AUTH_FAILED` on a second 401 with the same credentials) |
| `407 Proxy Authentication Required` | proxy challenge | `Proxy-Authorization` once |
| `408 Request Timeout` | server gave up on idle connection | retried automatically on a *reused* connection when the request was not yet processed (RFC 9110 15.5.9) |
| `425 Too Early` | 0-RTT replay rejected | retried once outside early data |
| `429 Too Many Requests`, `503 Service Unavailable` | back-pressure | `Retry-After` (delta-seconds or HTTP-date) honoured by `RetryPolicy`; capped by `retry_after_max` (default 120 s) |
| `500`, `501`, `502 Bad Gateway`, `504 Gateway Timeout`, `505`, `506`, `507`, `508`, `510`, `511` | server error | `502`/`503`/`504` are the default `retry_on_status` set for idempotent methods when retries are enabled |
| `418` | "unused" (RFC 9110) | returned as ordinary 4xx |

Heuristically cacheable status codes (RFC 9110 section 15.1): `200 203 204 206 300 301 308 404 405 410 414 501`.

## 12.3 Message Framing (RFC 9112 section 6) and Smuggling Defences

Body length is determined in this order: (1) response to `HEAD`, any `1xx`, `204`, `304`, or a `2xx` response to `CONNECT`: no body; (2) `Transfer-Encoding` present: `chunked` must be the final coding, the body is the chunked stream and **`Content-Length` is ignored (and the message rejected when received from a server over HTTP/1.1 together with TE on a reused connection under `strict_framing`)**; (3) otherwise a single valid `Content-Length` (multiple differing values, a list, a sign or non-digit characters are `ERR_HTTP_PROTOCOL`); (4) otherwise the response body runs until the server closes the connection (such a connection is never reused). Chunked decoding: `chunk-size` hex digits, optional `;ext`, CRLF, data, CRLF, terminated by `0` chunk, optional trailer fields, final CRLF; chunk-size above 2^63 or non-hex is `ERR_HTTP_PROTOCOL`. Header names are tokens (`!#$%&'*+-.^_`|~` and alphanumerics); obs-fold (line folding) is rejected; bare `LF` line endings are rejected in strict mode; a request line or header containing NUL, CR or LF in a *value* supplied by the caller is `ERR_HTTP_INVALID_HEADER` (header injection defence).

## 12.4 Connection Management

HTTP/1.1 connections are persistent by default; reuse requires the previous response fully consumed or drained within `drain_limit` (default 64 KiB; beyond it the connection is closed). `Connection: close` in either direction, HTTP/1.0 without `keep-alive`, or an undelimited body ends reuse. A reused idle connection can race with a server-side close: a request that fails *before any response byte* on a reused connection is replayed once on a fresh connection if the method is idempotent or the body is replayable-and-the-request-was-never-written (the client tracks "request bytes fully flushed"). HTTP/2 (RFC 9113) multiplexes streams on one connection per origin (or per coalesced origin set sharing a certificate and resolving to the same IP); HTTP/3 (RFC 9114) does the same over QUIC. See section 7.9-7.10 for protocol details.

---

# 13. NATIVE `$std::http`

```vetra
$enum: HttpVersion { Http10, Http11, Http2, Http3 }
$enum: HttpVersionPolicy { Http11Only, Http2PriorKnowledge, Auto, PreferHttp3 }       # Auto = ALPN h2 then http/1.1; PreferHttp3 = Alt-Svc / HTTPS RR driven with TCP fallback
$enum: HttpMethod { Get, Head, Post, Put, Delete, Patch, Options, Trace, Connect, Custom(str) }
$enum: Jitter { None, Full, Equal, Decorrelated }                                    # AWS backoff taxonomy
$enum: VerifyMode { Full, HostnameOnly, None }                                       # None emits $warn(insecure_tls_request) per request and is refused under the `fips_only` profile
$enum: ProxyKind { Http, Https, Socks4, Socks4a, Socks5, Socks5h }

$struct: HttpTimeouts {
    $field: Option[f64] dns_secs;            # default 5
    $field: Option[f64] connect_secs;        # per address attempt budget, default 10 (overall bounded by Happy Eyeballs)
    $field: Option[f64] tls_handshake_secs;  # default 10
    $field: Option[f64] write_secs;          # whole request write, default 60
    $field: Option[f64] first_byte_secs;     # time to first response byte, default 30
    $field: Option[f64] read_idle_secs;      # max gap between body chunks, default 30
    $field: Option[f64] total_secs;          # whole call including redirects/retries, default None
    $field: Option[f64] pool_acquire_secs;   # wait for a pool slot, default 30
}

$struct: RedirectPolicy {
    $field: u32 max_redirects;               # default 10; 0 disables following
    $field: bool allow_https_downgrade;      # https -> http, default false (ERR_HTTP_REDIRECT_BLOCKED)
    $field: bool keep_auth_cross_origin;     # default false: Authorization/Proxy-Authorization/Cookie stripped on origin change
    $field: bool rewrite_post_to_get;        # 301/302 historic behaviour, default true
    $field: bool referer;                    # add Referer, default false
    $field: $list[str] allowed_schemes;      # default ["http", "https"]
}

$struct: Backoff { $field: f64 base_secs; $field: f64 factor; $field: f64 max_secs; $field: Jitter jitter; }
$struct: RetryPolicy {
    $field: u32 max_attempts;                # total attempts including the first; default 1 (no retry)
    $field: Backoff backoff;                 # default base 0.2 s, factor 2.0, max 30 s, Full jitter
    $field: $list[u16] retry_on_status;      # default [429, 502, 503, 504]
    $field: bool retry_on_connect_error;     # default true when max_attempts > 1
    $field: bool retry_on_timeout;           # default false (a timed-out request may have executed)
    $field: bool retry_non_idempotent;       # default false
    $field: bool honor_retry_after;          # default true, capped by retry_after_max_secs
    $field: f64 retry_after_max_secs;        # default 120
    $field: f64 budget_ratio;                # retries may not exceed this fraction of recent requests (token bucket), default 0.2
}

$struct: PoolConfig {
    $field: u32 max_total;                   # default 100
    $field: u32 max_idle_per_host;           # default 10
    $field: f64 idle_timeout_secs;           # default 90
    $field: f64 max_lifetime_secs;           # default 600
    $field: u32 h2_max_concurrent_streams;   # client-side cap; effective = min(this, server SETTINGS_MAX_CONCURRENT_STREAMS)
    $field: f64 h2_keepalive_interval_secs;  # PING interval while idle, default 30
    $field: f64 h2_keepalive_timeout_secs;   # default 10
    $field: bool h2_adaptive_window;         # BDP-based flow-control window growth
    $field: usize max_header_bytes;          # response header limit, default 64 KiB
}

$struct: ProxyConfig {
    $field: ProxyKind kind;
    $field: str url;
    $field: Option[($secret str, $secret str)] auth;
    $field: $list[str] no_proxy;             # hosts, domain suffixes (".example.com"), IP/CIDR, "*", optional ":port"
    $field: Option[$list[(str, str)]] connect_headers;
    $field: bool from_env;                   # read HTTP_PROXY/HTTPS_PROXY/ALL_PROXY/NO_PROXY (and lowercase)
}

$struct: TlsClientConfig {
    $field: VerifyMode verify;
    $field: Option[str] min_version;         # "1.2" default, "1.3" under strict profile
    $field: $list[str] alpn;                 # default ["h2", "http/1.1"]
    $field: Option[str] ca_bundle_path;
    $field: Option[(str, $secret str)] client_cert;   # (cert chain PEM path, key path/password)
    $field: $list[$buf[u8, 32]] pinned_spki_sha256;   # SPKI pins (RFC 7469 style), any match passes; mismatch -> ERR_HTTP_PIN_MISMATCH
    $field: Option[str] sni_override;
    $field: bool require_ocsp_staple;
    $field: bool session_resumption;         # default true (tickets in secure memory)
    $field: bool early_data;                 # 0-RTT: only for safe methods, default false
}

$struct: HttpClientBuilder {
    $field: HttpVersionPolicy version;
    $field: HttpTimeouts timeouts;
    $field: RedirectPolicy redirects;
    $field: RetryPolicy retry;
    $field: PoolConfig pool;
    $field: Option[ProxyConfig] proxy;
    $field: TlsClientConfig tls;
    $field: Option[str] user_agent;          # default "vetra-http/<version>"
    $field: $list[(str, str)] default_headers;
    $field: bool decompress;                 # default true
    $field: usize max_response_bytes;        # default 256 MiB buffered; streaming unlimited
    $field: usize max_decompressed_ratio;    # default 100 (decompression-bomb guard)
    $field: bool strict_framing;
    $field: bool https_only;                 # reject http:// URLs
    $field: bool block_private_addresses;    # SSRF defence: loopback/link-local/RFC 1918/ULA after DNS resolution and after every redirect
    $field: Option[CookieStore] cookies;
    $field: Option[HstsStore] hsts;
    $field: Option[HttpCacheConfig] cache;
    $field: u16 local_port_hint;             # 0 = ephemeral
    $field: Option[str] bind_interface_or_addr;
    $field: bool tcp_nodelay;                # default true
    $field: Option[f64] tcp_keepalive_secs;  # default 60
}

$cls: "HttpClientBuilderOps" {
    $static $method: "new"() -> HttpClientBuilder;                                   # COMPUTE; defaults as in section 1
    $static $method: "build"(HttpClientBuilder b) -> Result[HttpClient, HttpClientError];    # validates (e.g. Http2PriorKnowledge + proxy Http is rejected)
    $static $method: "add_interceptor"(&mut HttpClientBuilder b, Box[dyn Interceptor] i) -> void;
    $static $method: "add_listener"(&mut HttpClientBuilder b, Box[dyn HttpEventListener] l) -> void;
    $static $method: "resolver"(&mut HttpClientBuilder b, Box[dyn Resolver] r) -> void;            # custom DNS (DoH, static map, SRV)
    $static $method: "connector"(&mut HttpClientBuilder b, Box[dyn Connector] c) -> void;          # custom transport (unix socket, vsock, test pipe)
}

$enum: Body {
    Empty,
    Bytes($buf[u8]),
    Text(str),
    Form($list[(str, str)]),                                   # application/x-www-form-urlencoded
    Json(str),                                                 # pre-serialized JSON text; sets Content-Type
    Multipart(MultipartForm),
    File(str path, u64 offset, Option[u64] len),               # streamed from disk, replayable
    Stream($stream[$buf[u8]], Option[u64] len)                 # chunked when len is None; not replayable ($stream per R2-G2-01)
}

$struct: HttpRequest {
    $field: HttpMethod method;
    $field: str url;
    $field: $list[(str, str)] headers;                         # multi-valued, order preserved, names case-insensitive
    $field: Body body;
    $field: Option[HttpTimeouts] timeouts;                     # per-request override
    $field: Option[HttpVersion] version;
    $field: Option[Box[dyn AuthBase]] auth;
    $field: $dict[str, str] extensions;                        # opaque per-request tags for interceptors/listeners
}

$struct: HttpTimings { $field: f64 dns; $field: f64 connect; $field: f64 tls; $field: f64 request_sent; $field: f64 first_byte; $field: f64 body; $field: f64 total; $field: u32 redirects; $field: u32 retries; }
$struct: TlsInfo { $field: str version; $field: str cipher; $field: str alpn; $field: bool resumed; $field: bool early_data_accepted; $field: $buf[u8, 32] peer_spki_sha256; $field: str peer_subject; }

$struct: HttpResponse {
    $field: u16 status;
    $field: str reason;
    $field: HttpVersion version;
    $field: $list[(str, str)] headers;
    $field: str url;                                            # final URL after redirects
    $field: $list[HttpResponse] history;                        # redirect chain (bodies dropped)
    $field: Option[str] remote_addr;
    $field: Option[TlsInfo] tls;
    $field: HttpTimings timings;
    $field: bool from_cache;
}

$cls: "HttpClient" {
    $mtd:"execute"(HttpRequest req) -> $handle[Result[HttpResponse, HttpClientError]];                 # ASYNC; body streamed lazily
    $mtd:"send_buffered"(HttpRequest req) -> $handle[Result[(HttpResponse, $buf[u8]), HttpClientError]];   # ASYNC; reads body up to max_response_bytes
    $mtd:"get"(str url) -> $handle[Result[HttpResponse, HttpClientError]];
    $mtd:"head"(str url) -> $handle[Result[HttpResponse, HttpClientError]];
    $mtd:"post_json"(str url, str json_text) -> $handle[Result[HttpResponse, HttpClientError]];
    $mtd:"post_form"(str url, $list[(str, str)] fields) -> $handle[Result[HttpResponse, HttpClientError]];
    $mtd:"put_bytes"(str url, $buf[u8] data) -> $handle[Result[HttpResponse, HttpClientError]];
    $mtd:"delete"(str url) -> $handle[Result[HttpResponse, HttpClientError]];
    $mtd:"download_to_file"(str url, str path, bool resume) -> $handle[Result[u64, HttpClientError]];   # ASYNC; Range resume with If-Range validator, atomic rename on success
    $mtd:"upload_file"(HttpMethod method, str url, str path) -> $handle[Result[HttpResponse, HttpClientError]];
    $mtd:"ws_connect"(str url, $list[str] subprotocols) -> $handle[Result[WebSocketConn, HttpClientError]];   # RFC 6455 over h1, RFC 8441 over h2
    $mtd:"pool_stats"() -> PoolStats;                                                                    # COMPUTE
    $mtd:"close_idle"() -> u32;
    $mtd:"close"() -> $handle[Result[$void, HttpClientError]];                                       # graceful: GOAWAY / close_notify
}

$cls: "HttpResponseBody" {
    $mtd:"bytes"() -> $handle[Result[$buf[u8], HttpClientError]];                       # ASYNC; honours max_response_bytes
    $mtd:"text"() -> $handle[Result[str, HttpClientError]];                             # charset: Content-Type param > BOM > UTF-8; legacy text/* ISO-8859-1 only with legacy_latin1_text
    $mtd:"json_text"() -> $handle[Result[str, HttpClientError]];                        # validates application/json or +json suffix when strict_content_type
    $mtd:"chunks"() -> $stream[$buf[u8]];                                               # ASYNC per chunk, decompressed unless raw
    $mtd:"lines"() -> $stream[str];
    $mtd:"sse_events"() -> $stream[SseEvent];                                           # text/event-stream parser (data/event/id/retry fields)
    $mtd:"drain"() -> $handle[Result[$void, HttpClientError]];                          # return connection to pool if cheap, else close
    $mtd:"trailers"() -> $list[(str, str)];
}

$struct: SseEvent { $field: Option[str] event; $field: str data; $field: Option[str] id; $field: Option[u64] retry_ms; }
$struct: PoolStats { $field: u32 active; $field: u32 idle; $field: u32 waiting; $field: u32 h2_connections; $field: u32 h2_streams_open; $field: u64 total_requests; $field: u64 reused_connections; }

$trait: Interceptor {                                                 # OkHttp/reqwest-middleware style chain
    $async $fn:"intercept"(HttpRequest req, &mut NextHandler next) -> Result[HttpResponse, HttpClientError];
}
$cls: "NextHandler" { $async $mtd:"proceed"(HttpRequest req) -> Result[HttpResponse, HttpClientError]; }

$enum: HttpEvent {                                                    # OkHttp EventListener / libcurl CURLINFO timing parity
    CallStart, DnsStart(str host), DnsEnd(str host, $list[str] addrs), ConnectStart(str addr), ConnectEnd(str addr, str proto), ConnectFailed(str addr, str err),
    TlsStart, TlsEnd(TlsInfo info), ConnectionAcquired(bool reused), RequestHeadersEnd, RequestBodyEnd(u64 bytes), ResponseHeadersStart,
    ResponseHeadersEnd(u16 status), ResponseBodyEnd(u64 bytes), Redirect(str from, str to, u16 status), Retry(u32 attempt, f64 delay_secs), CacheHit(bool revalidated), CallEnd, CallFailed(str err)
}
$trait: HttpEventListener { $fn:"on_event"(&str call_id, HttpEvent ev) -> void; }       # must not block; COMPUTE budget 50 microseconds
$trait: Resolver { $async $fn:"resolve"(str host, u16 port) -> Result[$list[str], HttpClientError]; }
$trait: Connector { $async $fn:"connect"(str addr, &TlsClientConfig tls) -> Result[Box[dyn HttpTransportStream], HttpClientError]; }
$trait: HttpTransportStream { $async $fn:"read"(&mut $buf[u8] dst) -> Result[usize, HttpClientError]; $async $fn:"write"(&$buf[u8] src) -> Result[usize, HttpClientError]; $fn:"close"() -> void; }

$cls: "WebSocketConn" {
    $async $mtd:"recv"() -> Result[(WsOpcode, $buf[u8]), HttpClientError];
    $async $mtd:"send"(WsOpcode op, &$buf[u8] payload) -> Result[$void, HttpClientError];
    $async $mtd:"close"(u16 code, str reason) -> Result[$void, HttpClientError];
    $mtd:"subprotocol"() -> Option[str];
}
$enum: WsOpcode : u8 { Continuation = 0x0, Text = 0x1, Binary = 0x2, Close = 0x8, Ping = 0x9, Pong = 0xA }
```

Semantics: `execute` resolves the URL (IDNA, default ports), consults HSTS (upgrade `http` to `https` for known hosts), checks the cache, picks or opens a connection (pool key = scheme, host, port, proxy, TLS config hash, version), applies interceptors in order (outermost first), writes the request, reads response headers, then runs redirect/retry/auth/cache logic; the returned `HttpResponse` owns the live body, which must be consumed, drained or dropped (`$drop` closes or returns the connection). `total_secs` is a deadline for the entire call, enforced with a single timer cancelled on completion; per-phase timeouts are enforced by the same timer wheel (no thread per timeout).

Worked example (typed JSON GET with retries, explicit limits and an interceptor adding a request id):

```vetra
$struct: RequestIdInterceptor { $field: str prefix; }
$cls: "RequestIdInterceptorImpl" $impl Interceptor {
    $async $mtd:"intercept"(HttpRequest req, &mut NextHandler next) -> Result[HttpResponse, HttpClientError] {
        req.headers.push(("x-request-id", new_request_id()));
        $ret next.proceed(req).await;
    }
}

$async $fn:"fetch_user"(HttpClient client, str base, u64 id) -> Result[str, HttpClientError] {
    $var: HttpRequest req <- HttpRequest { method: HttpMethod::Get, url: base + "/v1/users/" + id.to_str(), headers: [("accept", "application/json")],
                                           body: Body::Empty, timeouts: None, version: None, auth: None, extensions: {} };
    $var: (HttpResponse resp, $buf[u8] bytes) <-- client.send_buffered(req).await?;
    $if (resp.status >= 400u16) { $ret Err(HttpClientError::ERR_HTTP_STATUS); }
    $ret Ok(utf8_decode(&bytes)?);
}
```

---

# 14. `$std::requests` PARITY

Semantics follow `requests` 2.3x: `Session` merges per-request settings with session defaults (`headers` dict-merge with `None` removing a key; `params`, `cookies`, `auth`, `proxies`, `verify`, `cert`, `hooks`); `trust_env` reads proxy variables, `.netrc` credentials and `REQUESTS_CA_BUNDLE`/`CURL_CA_BUNDLE`; default `max_redirects = 30`; **no default timeout in `requests`**, but the Vetra facade applies the native defaults of section 1 unless `timeout = None` is passed *explicitly* (then only `total` is unbounded and a `$warn(no_timeout)` is emitted); redirect handling rewrites the method per `rebuild_method` (`303` non-HEAD to `GET`, `302` non-HEAD to `GET`, `301` `POST` to `GET`) and `rebuild_auth` strips `Authorization` when the host or port changes (an `http` to `https` upgrade on the same host with default ports keeps it); `Response.text` uses `encoding` from `Content-Type`, falling back to `ISO-8859-1` for `text/*` without charset (RFC 2616 legacy) **only** when `legacy_latin1_text` is set (default: `apparent_encoding` detection, then UTF-8); `Response.json()` raises `JSONDecodeError`-equivalent as `RequestException` with `ERR_HTTP_DECODE`.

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
    $fn:"apply_auth"(&mut PreparedRequest req) -> void;
}

$cls: "HTTPBasicAuth" $impl AuthBase {
    $static $method: "new"(str username, str password) -> HTTPBasicAuth;
    $mtd:"apply_auth"(&mut PreparedRequest req) -> void;
}

$cls: "HTTPDigestAuth" $impl AuthBase {
    $static $method: "new"(str username, str password) -> HTTPDigestAuth;
    $mtd:"apply_auth"(&mut PreparedRequest req) -> void;
}

$cls: "HTTPProxyAuth" $impl AuthBase {
    $static $method: "new"(str username, str password) -> HTTPProxyAuth;
    $mtd:"apply_auth"(&mut PreparedRequest req) -> void;
}

$cls: "RequestsCookieJar" {
    $static $method: "new"() -> RequestsCookieJar;
    $mtd:"set"(str name, str value, Option[str] domain <- None, str path <- "/", bool secure <- false, Option[i64] expires <- None) -> void;
    $mtd:"get"(str name, Option[str] default_val <- None, Option[str] domain <- None, Option[str] path <- None) -> Option[str];
    $mtd:"get_dict"(Option[str] domain <- None, Option[str] path <- None) -> $dict[str, str];
    $mtd:"clear"(Option[str] domain <- None, Option[str] path <- None, Option[str] name <- None) -> void;
    $mtd:"update"(&RequestsCookieJar other) -> void;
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
    $mtd:"prepare"() -> PreparedRequest;
}

$cls: "PreparedRequest" {
    $field: str method;
    $field: str url;
    $field: $dict[str, str] headers;
    $field: Option[$buf[u8]] body;
    $mtd:"prepare_url"(str url, &$dict[str, str] params) -> void;
    $mtd:"prepare_headers"(&$dict[str, str] headers) -> void;
    $mtd:"prepare_body"(Option[$buf[u8]] data, Option[Any] json) -> void;
    $mtd:"prepare_auth"(&dyn AuthBase auth) -> void;
    $mtd:"prepare_cookies"(&RequestsCookieJar cookies) -> void;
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

    $mtd:"ok"() -> bool;
    $mtd:"is_redirect"() -> bool;
    $mtd:"content"() -> $buf[u8];
    $mtd:"text"() -> str;
    $mtd:"json"() -> Result[Any, RequestException];
    $mtd:"raise_for_status"() -> Result[void, HttpStatusError];
    $mtd:"iter_content"(usize chunk_size <- 8192usize, bool decode_unicode <- false) -> $list[$buf[u8]];
    $mtd:"iter_lines"(usize chunk_size <- 512usize, bool decode_unicode <- true) -> $list[str];
    $mtd:"close"() -> void;
}

$cls: "HTTPAdapter" {
    $static $method: "new"(u32 pool_connections <- 10u32, u32 pool_maxsize <- 10u32, Option[Retry] max_retries <- None, bool pool_block <- false) -> HTTPAdapter;
    $mtd:"send"(&PreparedRequest request, bool stream <- false, f64 timeout_secs <- 30.0, Option[SSLContext] verify <- None, Option[str] cert <- None, Option[$dict[str, str]] proxies <- None) -> Result[RequestsResponse, RequestException];
    $mtd:"get_connection_with_tls_context"(&PreparedRequest request, bool verify <- true) -> Result[HTTPSConnectionPool, RequestException];
    $mtd:"close"() -> void;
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
    $mtd:"mount"(str prefix, HTTPAdapter adapter) -> void;
    $mtd:"prepare_request"(&Request req) -> PreparedRequest;
    $mtd:"send"(&PreparedRequest request, Option[f64] timeout <- None, bool allow_redirects <- true, bool stream <- false) -> Result[RequestsResponse, RequestException];
    $mtd:"request"(str method, str url, Option[$dict[str, str]] params <- None, Option[$buf[u8]] data <- None, Option[Any] json <- None, Option[$dict[str, str]] headers <- None, Option[f64] timeout <- None, bool allow_redirects <- true) -> Result[RequestsResponse, RequestException];
    $mtd:"get"(str url, Option[$dict[str, str]] params <- None) -> Result[RequestsResponse, RequestException];
    $mtd:"options"(str url) -> Result[RequestsResponse, RequestException];
    $mtd:"head"(str url) -> Result[RequestsResponse, RequestException];
    $mtd:"post"(str url, Option[$buf[u8]] data <- None, Option[Any] json <- None) -> Result[RequestsResponse, RequestException];
    $mtd:"put"(str url, Option[$buf[u8]] data <- None, Option[Any] json <- None) -> Result[RequestsResponse, RequestException];
    $mtd:"patch"(str url, Option[$buf[u8]] data <- None, Option[Any] json <- None) -> Result[RequestsResponse, RequestException];
    $mtd:"delete"(str url) -> Result[RequestsResponse, RequestException];
    $mtd:"close"() -> void;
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

Additions (all `$std::requests`, each ASYNC in awaited form unless COMPUTE):

```vetra
$struct: RequestsHooks { $field: $list[fn(&mut RequestsResponse) -> void] response; }            # only the `response` hook exists upstream

$cls: "SessionExt" {
    $mtd:"merge_environment_settings"(str url, &$dict[str, str] proxies, Option[bool] stream, Option[bool] verify, Option[str] cert) -> $dict[str, Any];   # COMPUTE: env proxies, NO_PROXY, CA bundle env vars
    $mtd:"get_adapter"(str url) -> Option[&HTTPAdapter];                                 # longest-prefix mount match
    $mtd:"rebuild_auth"(&mut PreparedRequest prepared, &RequestsResponse response) -> void;
    $mtd:"rebuild_proxies"(&PreparedRequest prepared, &$dict[str, str] proxies) -> $dict[str, str];
    $mtd:"rebuild_method"(&mut PreparedRequest prepared, &RequestsResponse response) -> void;
    $mtd:"resolve_redirects"(&RequestsResponse resp, &PreparedRequest req, bool stream, Option[f64] timeout, bool yield_requests) -> Result[$list[RequestsResponse], RequestException];
    $mtd:"should_strip_auth"(str old_url, str new_url) -> bool;
    $mtd:"get_redirect_target"(&RequestsResponse resp) -> Option[str];
}
$cls: "RequestsResponseExt" {
    $mtd:"links"() -> $dict[str, $dict[str, str]];                                         # parsed RFC 8288 Link header keyed by rel
    $mtd:"next"() -> Option[PreparedRequest];                                              # prepared follow-up when allow_redirects=false
    $mtd:"is_permanent_redirect"() -> bool;                                               # 301 or 308
    $mtd:"raw"() -> Box[dyn SyncByteStream];                                               # un-decoded stream (stream=true)
    $mtd:"num_bytes_downloaded"() -> u64;
}
$fn:"requests_dict_from_cookiejar"(&RequestsCookieJar jar) -> $dict[str, str];
$fn:"requests_cookiejar_from_dict"(&$dict[str, str] d) -> RequestsCookieJar;
$fn:"requests_get_netrc_auth"(str url, Option[str] netrc_path) -> Option[(str, str)];            # ~/.netrc or _netrc; only when trust_env
$fn:"requests_get_environ_proxies"(str url, Option[str] no_proxy) -> $dict[str, str];
$fn:"requests_should_bypass_proxies"(str url, Option[str] no_proxy) -> bool;                      # NO_PROXY suffix / CIDR / '*' rules
$fn:"requests_requote_uri"(str uri) -> str;                                                       # unquote unreserved, quote illegal, keep reserved
$fn:"requests_parse_dict_header"(str value) -> $dict[str, str];                                   # key="v", key=v lists (digest challenge parsing)
$fn:"requests_default_headers"() -> $dict[str, str];                                               # User-Agent, Accept-Encoding, Accept: */*, Connection: keep-alive
$fn:"requests_codes_name"(u16 status) -> str;                                                      # reason phrase from the table below
```

`HTTPAdapter` also exposes `pool_connections` (number of pools = distinct hosts) and `pool_maxsize` (connections per pool); `pool_block = true` makes an exhausted pool wait up to `pool_acquire_secs` rather than open a throw-away connection (the `requests` default of `false` discards the excess connection after use; Vetra instead returns `ERR_HTTP_POOL_TIMEOUT` semantics through the existing `PoolTimeout` variant). `Retry` is shared with `$std::urllib3` (section 6).

## 14.1 Complete Status-Code Table (`requests.codes` / `httpx.codes` names)

| Code | Reason phrase (IANA) | Aliases (`codes.<name>`) |
| :-: | :--- | :--- |
| 100 | Continue | `continue` |
| 101 | Switching Protocols | `switching_protocols` |
| 102 | Processing | `processing` |
| 103 | Early Hints | `early_hints` |
| 200 | OK | `ok`, `okay`, `all_ok`, `all_okay`, `all_good` |
| 201 | Created | `created` |
| 202 | Accepted | `accepted` |
| 203 | Non-Authoritative Information | `non_authoritative_info` |
| 204 | No Content | `no_content` |
| 205 | Reset Content | `reset_content`, `reset` |
| 206 | Partial Content | `partial_content`, `partial` |
| 207 | Multi-Status | `multi_status`, `multiple_status`, `multi_stati`, `multiple_stati` |
| 208 | Already Reported | `already_reported` |
| 226 | IM Used | `im_used` |
| 300 | Multiple Choices | `multiple_choices` |
| 301 | Moved Permanently | `moved_permanently`, `moved` |
| 302 | Found | `found` |
| 303 | See Other | `see_other`, `other` |
| 304 | Not Modified | `not_modified` |
| 305 | Use Proxy | `use_proxy` |
| 307 | Temporary Redirect | `temporary_redirect`, `temporary_moved`, `temporary` |
| 308 | Permanent Redirect | `permanent_redirect` |
| 400 | Bad Request | `bad_request`, `bad` |
| 401 | Unauthorized | `unauthorized` |
| 402 | Payment Required | `payment_required`, `payment` |
| 403 | Forbidden | `forbidden` |
| 404 | Not Found | `not_found` |
| 405 | Method Not Allowed | `method_not_allowed`, `not_allowed` |
| 406 | Not Acceptable | `not_acceptable` |
| 407 | Proxy Authentication Required | `proxy_authentication_required`, `proxy_auth`, `proxy_authentication` |
| 408 | Request Timeout | `request_timeout`, `timeout` |
| 409 | Conflict | `conflict` |
| 410 | Gone | `gone` |
| 411 | Length Required | `length_required` |
| 412 | Precondition Failed | `precondition_failed`, `precondition` |
| 413 | Content Too Large | `request_entity_too_large`, `payload_too_large` |
| 414 | URI Too Long | `request_uri_too_large`, `uri_too_long` |
| 415 | Unsupported Media Type | `unsupported_media_type`, `unsupported_media` |
| 416 | Range Not Satisfiable | `requested_range_not_satisfiable`, `range_not_satisfiable` |
| 417 | Expectation Failed | `expectation_failed` |
| 418 | I'm a Teapot (unused) | `im_a_teapot`, `teapot`, `i_am_a_teapot` |
| 421 | Misdirected Request | `misdirected_request` |
| 422 | Unprocessable Content | `unprocessable_entity`, `unprocessable_content`, `unprocessable` |
| 423 | Locked | `locked` |
| 424 | Failed Dependency | `failed_dependency`, `dependency` |
| 425 | Too Early | `too_early` |
| 426 | Upgrade Required | `upgrade_required`, `upgrade` |
| 428 | Precondition Required | `precondition_required` |
| 429 | Too Many Requests | `too_many_requests`, `too_many` |
| 431 | Request Header Fields Too Large | `header_fields_too_large`, `request_header_fields_too_large` |
| 451 | Unavailable For Legal Reasons | `unavailable_for_legal_reasons`, `legal_reasons` |
| 500 | Internal Server Error | `internal_server_error`, `server_error` |
| 501 | Not Implemented | `not_implemented` |
| 502 | Bad Gateway | `bad_gateway` |
| 503 | Service Unavailable | `service_unavailable`, `unavailable` |
| 504 | Gateway Timeout | `gateway_timeout` |
| 505 | HTTP Version Not Supported | `http_version_not_supported`, `http_version` |
| 506 | Variant Also Negotiates | `variant_also_negotiates` |
| 507 | Insufficient Storage | `insufficient_storage` |
| 508 | Loop Detected | `loop_detected` |
| 510 | Not Extended | `not_extended` |
| 511 | Network Authentication Required | `network_authentication_required`, `network_auth`, `network_authentication` |

The `RequestsCodes` struct above holds the most-used subset as constants; the full table is available as `requests_codes_name`. `requests.codes` also defines `\o/` and `✓` for 200 (not provided: non-identifier aliases are N-A).

---

# 15. `$std::httpx` PARITY

Semantics follow `httpx` 0.27+: default timeout 5 s for each of connect/read/write/pool (the facade applies this default; the native client's different defaults are used only through `HttpClientBuilder`), `follow_redirects = false` by default (opposite of `requests`), `max_redirects = 20`, `Limits(max_connections = 100, max_keepalive_connections = 20, keepalive_expiry = 5.0)`; redirect method rewriting follows `requests` (`303` and `302` non-HEAD to `GET`, `301` `POST` to `GET`); `Client.stream(...)` yields a response whose body is read lazily; `Response.encoding` is taken from `Content-Type`, else decoded as UTF-8 with detection fallback; `Response.json()` accepts any JSON; `raise_for_status()` raises on `4xx/5xx` only, `1xx/3xx` are returned (`redirect` statuses raise `HttpStatusError` when `follow_redirects = false` *and* `raise_for_status` is called, matching httpx's "Redirect response" message); `AsyncClient` shares the connection pool across tasks and multiplexes HTTP/2 streams on one connection per origin.

```vetra
$cls: "HttpxURL" {
    $field: str scheme;
    $field: str host;
    $field: Option[u16] port;
    $field: str path;
    $field: str query;
    $field: str fragment;
    $static $method: "new"(str url) -> Result[HttpxURL, RequestException];
    $mtd:"copy_with"(Option[str] path <- None, Option[str] query <- None, Option[u16] port <- None) -> HttpxURL;
    $mtd:"join"(str relative_url) -> HttpxURL;
    $mtd:"to_str"() -> str;
}

$cls: "HttpxHeaders" {
    $static $method: "new"(Option[$dict[str, str]] init <- None) -> HttpxHeaders;
    $mtd:"get"(str key, Option[str] default_val <- None) -> Option[str];
    $mtd:"get_list"(str key, bool split_commas <- false) -> $list[str];
    $mtd:"set"(str key, str value) -> void;
    $mtd:"multi_items"() -> $list[(str, str)];
}

$cls: "QueryParams" {
    $static $method: "new"(Option[$dict[str, str]] init <- None) -> QueryParams;
    $mtd:"get"(str key) -> Option[str];
    $mtd:"get_list"(str key) -> $list[str];
    $mtd:"set"(str key, str value) -> QueryParams;
    $mtd:"merge"(&QueryParams other) -> QueryParams;
}

$cls: "HttpxCookies" {
    $static $method: "new"() -> HttpxCookies;
    $mtd:"set"(str name, str value, str domain <- "", str path <- "/") -> void;
    $mtd:"get"(str name, Option[str] domain <- None, Option[str] path <- None) -> Option[str];
    $mtd:"clear"() -> void;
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
    $fn:"auth_flow"(&mut HttpxRequest req) -> void;
}

$cls: "HttpxBasicAuth"  $impl HttpxAuth { $static $method: "new"(str username, str password) -> HttpxBasicAuth; $mtd:"auth_flow"(&mut HttpxRequest req) -> void; }
$cls: "HttpxDigestAuth" $impl HttpxAuth { $static $method: "new"(str username, str password) -> HttpxDigestAuth; $mtd:"auth_flow"(&mut HttpxRequest req) -> void; }
$cls: "NetRCAuth"       $impl HttpxAuth { $static $method: "new"(Option[str] file <- None) -> NetRCAuth; $mtd:"auth_flow"(&mut HttpxRequest req) -> void; }
$cls: "FunctionAuth"    $impl HttpxAuth { $static $method: "new"(fn(&mut HttpxRequest) -> void func) -> FunctionAuth; $mtd:"auth_flow"(&mut HttpxRequest req) -> void; }

$trait: SyncByteStream  { $fn:"iter_bytes"() -> $list[$buf[u8]]; $fn:"close"() -> void; }
$trait: AsyncByteStream { $async $fn:"aiter_bytes"() -> $list[$buf[u8]]; $async $fn:"aclose"() -> void; }

$trait: BaseTransport {
    $fn:"handle_request"(&HttpxRequest request) -> Result[HttpxResponse, RequestException];
    $fn:"close"() -> void;
}

$trait: AsyncBaseTransport {
    $async $fn:"handle_async_request"(&HttpxRequest request) -> Result[HttpxResponse, RequestException];
    $async $fn:"aclose"() -> void;
}

$cls: "HTTPTransport"      $impl BaseTransport      { $static $method: "new"(bool http2 <- false, u32 retries <- 0u32, Option[HttpxLimits] limits <- None, Option[SSLContext] verify <- None) -> HTTPTransport; $mtd:"handle_request"(&HttpxRequest req) -> Result[HttpxResponse, RequestException]; $mtd:"close"() -> void; }
$cls: "AsyncHTTPTransport" $impl AsyncBaseTransport { $static $method: "new"(bool http2 <- false, u32 retries <- 0u32, Option[HttpxLimits] limits <- None, Option[SSLContext] verify <- None) -> AsyncHTTPTransport; $async $mtd:"handle_async_request"(&HttpxRequest req) -> Result[HttpxResponse, RequestException]; $async $mtd:"aclose"() -> void; }
$cls: "MockTransport"      $impl BaseTransport, AsyncBaseTransport { $static $method: "new"(fn(&HttpxRequest) -> HttpxResponse handler) -> MockTransport; $mtd:"handle_request"(&HttpxRequest req) -> Result[HttpxResponse, RequestException]; $async $mtd:"handle_async_request"(&HttpxRequest req) -> Result[HttpxResponse, RequestException]; $mtd:"close"() -> void; $async $mtd:"aclose"() -> void; }
$cls: "WSGITransport"      $impl BaseTransport      { $static $method: "new"(Any wsgi_app) -> WSGITransport; $mtd:"handle_request"(&HttpxRequest req) -> Result[HttpxResponse, RequestException]; $mtd:"close"() -> void; }
$cls: "ASGITransport"      $impl AsyncBaseTransport { $static $method: "new"(Any asgi_app, str root_path <- "") -> ASGITransport; $async $mtd:"handle_async_request"(&HttpxRequest req) -> Result[HttpxResponse, RequestException]; $async $mtd:"aclose"() -> void; }

$cls: "HttpxRequest" {
    $field: str method;
    $field: HttpxURL url;
    $field: HttpxHeaders headers;
    $field: $buf[u8] content;
    $static $method: "new"(str method, str url, Option[HttpxHeaders] headers <- None, Option[$buf[u8]] content <- None) -> Result[HttpxRequest, RequestException];
    $mtd:"read"() -> $buf[u8];
    $async $mtd:"aread"() -> $buf[u8];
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

    $mtd:"read"() -> Result[$buf[u8], RequestException];
    $async $mtd:"aread"() -> Result[$buf[u8], RequestException];
    $mtd:"text"() -> str;
    $mtd:"json"() -> Result[Any, RequestException];
    $mtd:"raise_for_status"() -> Result[void, HttpStatusError];
    $mtd:"iter_bytes"(Option[usize] chunk_size <- None) -> $list[$buf[u8]];
    $mtd:"iter_text"(Option[usize] chunk_size <- None) -> $list[str];
    $mtd:"iter_lines"() -> $list[str];
    $async $mtd:"aiter_bytes"(Option[usize] chunk_size <- None) -> $list[$buf[u8]];
    $async $mtd:"aiter_lines"() -> $list[str];
    $mtd:"close"() -> void;
    $async $mtd:"aclose"() -> void;
}

$cls: "HttpxClient" {
    $static $method: "new"(Option[str] base_url <- None, bool http2 <- false, Option[HttpxTimeout] timeout <- None, Option[HttpxLimits] limits <- None, Option[Box[dyn BaseTransport]] transport <- None, bool follow_redirects <- false) -> HttpxClient;
    $mtd:"build_request"(str method, str url, Option[Any] json <- None, Option[QueryParams] params <- None) -> Result[HttpxRequest, RequestException];
    $mtd:"send"(&HttpxRequest request, bool stream <- false) -> Result[HttpxResponse, RequestException];
    $mtd:"request"(str method, str url, Option[Any] json <- None, Option[QueryParams] params <- None, bool stream <- false) -> Result[HttpxResponse, RequestException];
    $mtd:"get"(str url, Option[QueryParams] params <- None) -> Result[HttpxResponse, RequestException];
    $mtd:"post"(str url, Option[Any] json <- None, Option[$buf[u8]] content <- None) -> Result[HttpxResponse, RequestException];
    $mtd:"stream"(str method, str url) -> Result[HttpxResponse, RequestException];
    $mtd:"close"() -> void;
}

$cls: "AsyncClient" {
    $static $method: "new"(Option[str] base_url <- None, bool http2 <- true, Option[HttpxTimeout] timeout <- None, Option[HttpxLimits] limits <- None, Option[Box[dyn AsyncBaseTransport]] transport <- None, bool follow_redirects <- false) -> AsyncClient;
    $async $mtd:"send"(&HttpxRequest request, bool stream <- false) -> Result[HttpxResponse, RequestException];
    $async $mtd:"request"(str method, str url, Option[Any] json <- None, Option[QueryParams] params <- None, bool stream <- false) -> Result[HttpxResponse, RequestException];
    $async $mtd:"get"(str url, Option[QueryParams] params <- None) -> Result[HttpxResponse, RequestException];
    $async $mtd:"post"(str url, Option[Any] json <- None, Option[$buf[u8]] content <- None) -> Result[HttpxResponse, RequestException];
    $async $mtd:"put"(str url, Option[Any] json <- None) -> Result[HttpxResponse, RequestException];
    $async $mtd:"patch"(str url, Option[Any] json <- None) -> Result[HttpxResponse, RequestException];
    $async $mtd:"delete"(str url) -> Result[HttpxResponse, RequestException];
    $async $mtd:"stream"(str method, str url) -> Result[HttpxResponse, RequestException];
    $async $mtd:"aclose"() -> void;
}

$fn:"httpx_request"(str method, str url, Option[HttpxTimeout] timeout <- None, Option[bool] follow_redirects <- None) -> Result[HttpxResponse, RequestException];
$fn:"httpx_get"(str url, Option[QueryParams] params <- None, Option[$dict[str, str]] headers <- None) -> Result[HttpxResponse, RequestException];
$fn:"httpx_post"(str url, Option[Any] json <- None, Option[$buf[u8]] content <- None) -> Result[HttpxResponse, RequestException];
$fn:"httpx_put"(str url, Option[Any] json <- None) -> Result[HttpxResponse, RequestException];
$fn:"httpx_patch"(str url, Option[Any] json <- None) -> Result[HttpxResponse, RequestException];
$fn:"httpx_delete"(str url) -> Result[HttpxResponse, RequestException];
```

Additions:

```vetra
$struct: HttpxEventHooks { $field: $list[fn(&mut HttpxRequest) -> void] request; $field: $list[fn(&mut HttpxResponse) -> void] response; }
$struct: HttpxMultipartField { $field: str name; $field: Option[str] filename; $field: Option[str] content_type; $field: $buf[u8] data; }

$cls: "HttpxResponseExt" {
    $static $method: "json"(u16 status_code, Any value) -> HttpxResponse;                       # test/mocking constructors
    $static $method: "bytes"(u16 status_code, $buf[u8] body) -> HttpxResponse;
    $static $method: "text"(u16 status_code, str body) -> HttpxResponse;
    $mtd:"num_bytes_downloaded"() -> u64;
    $mtd:"next_request"() -> Option[HttpxRequest];
    $mtd:"has_redirect_location"() -> bool;
    $mtd:"links"() -> $dict[str, $dict[str, str]];
    $mtd:"charset_encoding"() -> Option[str];
    $mtd:"iter_raw"(Option[usize] chunk_size <- None) -> $list[$buf[u8]];             # without Content-Encoding decoding
    $async $mtd:"aiter_raw"(Option[usize] chunk_size <- None) -> $list[$buf[u8]];
}
$cls: "HttpxClientExt" {
    $static $method: "with_transport"(Box[dyn BaseTransport] t) -> HttpxClient;
    $static $method: "with_event_hooks"(HttpxEventHooks hooks) -> HttpxClient;
    $mtd:"put"(str url, Option[Any] json <- None) -> Result[HttpxResponse, RequestException];
    $mtd:"patch"(str url, Option[Any] json <- None) -> Result[HttpxResponse, RequestException];
    $mtd:"delete"(str url) -> Result[HttpxResponse, RequestException];
    $mtd:"head"(str url) -> Result[HttpxResponse, RequestException];
    $mtd:"options"(str url) -> Result[HttpxResponse, RequestException];
    $mtd:"mounts"() -> $list[(str, str)];                                                   # URL-pattern -> transport routing ("all://*.example.com", "https://")
    $mtd:"mount"(str pattern, Box[dyn BaseTransport] t) -> void;
}
$cls: "HttpxURLExt" {
    $mtd:"raw_path"() -> str;
    $mtd:"netloc"() -> str;
    $mtd:"userinfo"() -> Option[(str, str)];
    $mtd:"is_absolute_url"() -> bool;
    $mtd:"is_relative_url"() -> bool;
    $mtd:"copy_add_param"(str key, str value) -> HttpxURL;
    $mtd:"copy_merge_params"(&QueryParams p) -> HttpxURL;
    $mtd:"copy_remove_param"(str key) -> HttpxURL;
    $mtd:"host_idna"() -> str;                                                         # punycode form
}
```

`HttpxTimeout` semantics: `connect` covers TCP + TLS, `read` is the max wait for a chunk, `write` the max wait to send a chunk, `pool` the wait for a free connection; `None` disables that phase. The `HttpxProxy` fields map to `ProxyConfig`; `HttpxTransport` mounts use the `all://`, `http://`, `https://` and `scheme://host:port` patterns with `*.example.com` (subdomain only) and `*example.com` (domain and subdomains) wildcards, most specific pattern first.

---

# 16. `$std::urllib3` & `$std::curl_cffi` PARITY

`urllib3` 2.x semantics preserved by this facade: `Retry` defaults `total = 10`, `connect = None`, `read = None`, `redirect = None`, `other = None`, `status = None`; `allowed_methods = {HEAD, GET, PUT, DELETE, OPTIONS, TRACE}` (so `POST` and `PATCH` are *not* retried); `RETRY_AFTER_STATUS_CODES = {413, 429, 503}`; `DEFAULT_BACKOFF_MAX = 120`; `REMOVE_HEADERS_ON_REDIRECT = {Cookie, Authorization, Proxy-Authorization}`; backoff sleeps `backoff_factor * 2^(n-1)` for the n-th consecutive error, with **no sleep before the first retry** (`n <= 1 -> 0`) so a factor of 0.1 sleeps `[0.0, 0.2, 0.4, 0.8, ...]`, capped by `backoff_max`; `respect_retry_after_header = true`; `raise_on_status = true` raises `MaxRetryError` (`ERR_HTTP_RETRY_EXHAUSTED`) when the status is exhausted, `false` returns the last response. `PoolManager(num_pools = 10)` keeps an LRU of pools keyed by (scheme, host, port, TLS settings); each pool defaults to `maxsize = 1`, `block = false` (excess connections opened and discarded). The Vetra facade keeps those *defaults for source compatibility* but raises the pool default to the native `PoolConfig` only through the explicit `PoolManager::with_pool_config`.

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
    $mtd:"get_backoff_time"() -> f64;
    $mtd:"is_retry"(str method, u16 status_code, bool has_retry_after <- false) -> bool;
    $mtd:"increment"(Option[str] method <- None, Option[str] url <- None) -> Result[Retry, RequestException];
}

$cls: "BaseHTTPResponse" {
    $field: u16 status;
    $field: str reason;
    $field: $dict[str, str] headers;
    $mtd:"data"() -> $buf[u8];
    $mtd:"json"() -> Result[Any, RequestException];
}

$cls: "Urllib3HTTPResponse" {
    $field: u16 status;
    $field: str reason;
    $field: $dict[str, str] headers;
    $mtd:"read"(Option[usize] amt <- None, bool decode_content <- true) -> $buf[u8];
    $mtd:"stream"(usize amt <- 65536usize, bool decode_content <- true) -> $list[$buf[u8]];
    $mtd:"release_conn"() -> void;
    $mtd:"drain_conn"() -> void;
}

$cls: "RequestField" {
    $static $method: "from_tuples"(str fieldname, str value) -> RequestField;
    $mtd:"make_multipart"(Option[str] content_disposition <- None, Option[str] content_type <- None) -> void;
}

$cls: "HTTPConnectionPool" {
    $static $method: "new"(str host, u16 port <- 80u16, u32 maxsize <- 10u32, bool block <- false, Option[Urllib3Timeout] timeout <- None) -> HTTPConnectionPool;
    $mtd:"request"(str method, str url, Option[$dict[str, str]] fields <- None, Option[$dict[str, str]] headers <- None, Option[Retry] retries <- None) -> Result[Urllib3HTTPResponse, RequestException];
    $mtd:"close"() -> void;
}

$cls: "HTTPSConnectionPool" {
    $static $method: "new"(str host, u16 port <- 443u16, u32 maxsize <- 10u32, Option[SSLContext] ssl_context <- None, Option[str] assert_hostname <- None) -> HTTPSConnectionPool;
    $mtd:"request"(str method, str url, Option[$dict[str, str]] fields <- None, Option[$dict[str, str]] headers <- None, Option[Retry] retries <- None) -> Result[Urllib3HTTPResponse, RequestException];
    $mtd:"close"() -> void;
}

$cls: "PoolManager" {
    $static $method: "new"(u32 num_pools <- 10u32, Option[SSLContext] ssl_context <- None, Option[Retry] retries <- None) -> PoolManager;
    $mtd:"connection_from_url"(str url) -> Result[HTTPSConnectionPool, RequestException];
    $mtd:"request"(str method, str url, Option[$dict[str, str]] fields <- None, Option[$buf[u8]] body <- None, Option[$dict[str, str]] headers <- None, bool preload_content <- true) -> Result[Urllib3HTTPResponse, RequestException];
    $mtd:"clear"() -> void;
}

$cls: "ProxyManager" {
    $static $method: "new"(str proxy_url, u32 num_pools <- 10u32, Option[$dict[str, str]] proxy_headers <- None, Option[SSLContext] proxy_ssl_context <- None) -> Result[ProxyManager, RequestException];
    $mtd:"request"(str method, str url, Option[$dict[str, str]] headers <- None) -> Result[Urllib3HTTPResponse, RequestException];
    $mtd:"clear"() -> void;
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
    $mtd:"addpart"(str name, Option[str] content_type <- None, Option[str] filename <- None, Option[$buf[u8]] data <- None) -> void;
}

$cls: "CurlWebsocket" {
    $mtd:"recv"() -> Result[($buf[u8], u8), CurlFingerprintError];
    $async $mtd:"arecv"() -> Result[($buf[u8], u8), CurlFingerprintError];
    $mtd:"send"(&$buf[u8] payload, u8 flags <- 1u8) -> Result[void, CurlFingerprintError];
    $async $mtd:"asend"(&$buf[u8] payload, u8 flags <- 1u8) -> Result[void, CurlFingerprintError];
    $mtd:"close"(u16 code <- 1000u16, str reason <- "") -> void;
}

$cls: "CurlCffiResponse" {
    $field: u16 status_code;
    $field: str url;
    $field: $dict[str, str] headers;
    $field: $buf[u8] content;
    $field: str text;
    $field: RequestsCookieJar cookies;
    $field: f64 elapsed;
    $mtd:"json"() -> Result[Any, RequestException];
    $mtd:"raise_for_status"() -> Result[void, HttpStatusError];
}

$cls: "CurlCffiSession" {
    $static $method: "new"(Option[BrowserType] impersonate <- None, Option[Ja3Fingerprint] ja3 <- None, Option[str] akamai <- None, Option[ExtraFp] extra_fp <- None, bool verify <- true) -> CurlCffiSession;
    $mtd:"request"(str method, str url, Option[$dict[str, str]] params <- None, Option[$buf[u8]] data <- None, Option[Any] json <- None, Option[$dict[str, str]] headers <- None, Option[CurlMime] multipart <- None, Option[BrowserType] impersonate <- None, Option[f64] timeout <- None) -> Result[CurlCffiResponse, CurlFingerprintError];
    $mtd:"get"(str url) -> Result[CurlCffiResponse, CurlFingerprintError];
    $mtd:"post"(str url, Option[Any] json <- None) -> Result[CurlCffiResponse, CurlFingerprintError];
    $mtd:"ws_connect"(str url) -> Result[CurlWebsocket, CurlFingerprintError];
    $mtd:"close"() -> void;
}

$cls: "CurlCffiAsyncSession" {
    $static $method: "new"(Option[BrowserType] impersonate <- None, Option[ExtraFp] extra_fp <- None, u32 max_clients <- 16u32) -> CurlCffiAsyncSession;
    $async $mtd:"request"(str method, str url, Option[$dict[str, str]] headers <- None, Option[Any] json <- None, Option[BrowserType] impersonate <- None) -> Result[CurlCffiResponse, CurlFingerprintError];
    $async $mtd:"get"(str url) -> Result[CurlCffiResponse, CurlFingerprintError];
    $async $mtd:"post"(str url, Option[Any] json <- None) -> Result[CurlCffiResponse, CurlFingerprintError];
    $async $mtd:"ws_connect"(str url) -> Result[CurlWebsocket, CurlFingerprintError];
    $async $mtd:"aclose"() -> void;
}

$fn:"curl_requests_request"(str method, str url, Option[BrowserType] impersonate <- None, Option[$dict[str, str]] headers <- None) -> Result[CurlCffiResponse, CurlFingerprintError];
$fn:"curl_requests_get"(str url, Option[BrowserType] impersonate <- None) -> Result[CurlCffiResponse, CurlFingerprintError];
$fn:"curl_requests_post"(str url, Option[Any] json <- None, Option[BrowserType] impersonate <- None) -> Result[CurlCffiResponse, CurlFingerprintError];
```

Additions:

```vetra
$cls: "RetryExt" {
    $static $method: "default_retry"() -> Retry;                                                  # Retry.DEFAULT: total 3
    $mtd:"new_with"(Option[u32] total, Option[u32] connect, Option[u32] read, Option[u32] redirect, Option[u32] status, Option[u32] other) -> Retry;
    $mtd:"sleep_for_retry"(Option[&BaseHTTPResponse] response) -> $handle[bool];       # ASYNC; honours Retry-After; true if it slept
    $mtd:"parse_retry_after"(str value) -> Result[f64, RequestException];                # delta-seconds or HTTP-date; negative -> 0
    $mtd:"is_exhausted"() -> bool;
    $mtd:"remove_headers_on_redirect"() -> $list[str];
}
$cls: "PoolManagerExt" {
    $static $method: "with_pool_config"(PoolConfig cfg, Option[SSLContext] ssl_context <- None, Option[Retry] retries <- None) -> PoolManager;
    $mtd:"urlopen"(str method, str url, bool redirect <- true, Option[Retry] retries <- None, Option[Urllib3Timeout] timeout <- None, bool preload_content <- true) -> Result[Urllib3HTTPResponse, RequestException];
    $mtd:"request_encode_url"(str method, str url, Option[&$dict[str, str]] fields <- None) -> Result[Urllib3HTTPResponse, RequestException];
    $mtd:"request_encode_body"(str method, str url, Option[&$dict[str, str]] fields <- None, bool encode_multipart <- true) -> Result[Urllib3HTTPResponse, RequestException];
}
$cls: "Urllib3HTTPResponseExt" {
    $mtd:"geturl"() -> Option[str];
    $mtd:"retries"() -> Option[Retry];
    $mtd:"get_redirect_location"() -> Option[str];                                       # None when status is not 301/302/303/307/308
    $mtd:"read_chunked"(Option[usize] amt <- None) -> $list[$buf[u8]];
    $mtd:"length_remaining"() -> Option[u64];
    $mtd:"version_string"() -> str;                                                       # "HTTP/1.1"
}
$cls: "Urllib3Url" {
    $static $method: "parse"(str url) -> Result[Urllib3Url, RequestException];                    # parse_url: scheme, auth, host, port, path, query, fragment (RFC 3986)
    $mtd:"url"() -> str;
    $mtd:"netloc"() -> str;
    $mtd:"request_uri"() -> str;                                                          # path?query for the request line
}
$fn:"urllib3_disable_warnings"() -> void;                                                            # N-A (no warnings subsystem); retained as a no-op that returns an `InsecureRequestWarning` count in debug builds
$fn:"urllib3_proxy_from_url"(str url, Option[$dict[str, str]] proxy_headers) -> Result[ProxyManager, RequestException];
$fn:"urllib3_make_headers_basic"(str user, str password) -> str;                                      # Basic base64(user:pass)
```

`curl_cffi` semantics preserved: `impersonate` selects a built-in profile (TLS ClientHello with the browser's cipher order, extension order or permutation, GREASE values, ALPS, certificate-compression list, supported groups incl. the X25519MLKEM768 hybrid for current Chrome profiles, ALPN, HTTP/2 SETTINGS, window update, pseudo-header order, header order/default headers), `ja3` and `akamai` accept explicit fingerprint strings (JA3 = `TLSVersion,Ciphers,Extensions,EllipticCurves,EllipticCurvePointFormats` hashed with MD5; Akamai HTTP/2 fingerprint = `SETTINGS|WINDOW_UPDATE|PRIORITY|pseudo-header order`), `extra_fp` tunes GREASE/ALPS/permutation/signature algorithms. Fingerprint impersonation exists to keep **interoperability** with servers that reject unknown TLS stacks; it is subject to the usage constraints of section 13 (no use to evade abuse or rate-limit controls; recorded in `$audit` when enabled).

```vetra
$cls: "CurlCffiSessionExt" {
    $mtd:"put"(str url, Option[Any] json <- None) -> Result[CurlCffiResponse, CurlFingerprintError];
    $mtd:"patch"(str url, Option[Any] json <- None) -> Result[CurlCffiResponse, CurlFingerprintError];
    $mtd:"delete"(str url) -> Result[CurlCffiResponse, CurlFingerprintError];
    $mtd:"head"(str url) -> Result[CurlCffiResponse, CurlFingerprintError];
    $mtd:"options"(str url) -> Result[CurlCffiResponse, CurlFingerprintError];
    $mtd:"set_curl_option"(CurlOpt opt, Any value) -> Result[$void, CurlFingerprintError];   # restricted to the CurlOpt enum; an option the active TLS backend cannot honour -> ERR_HTTP_FINGERPRINT_MISMATCH
    $mtd:"get_info"(CurlInfo info) -> Option[Any];
    $mtd:"ja3_string"() -> Option[str];                                                          # the effective JA3 of the last handshake
    $mtd:"ja3_hash"() -> Option[str];                                                            # lowercase hex MD5 of the JA3 string
    $mtd:"akamai_string"() -> Option[str];
    $mtd:"ja4_string"() -> Option[str];                                                          # JA4 (sorted, hashed form; stable under extension permutation)
    $mtd:"stream"(str method, str url) -> Result[CurlCffiResponse, CurlFingerprintError];
}
$fn:"curl_ja3_from_client_hello"(&$buf[u8] client_hello_record) -> Result[(str, str), CurlFingerprintError];   # (ja3 string, ja3 md5 hex); GREASE values removed per the JA3 definition
```

JA3 rule: GREASE values (`0x0a0a`, `0x1a1a`, ..., `0xfafa`, i.e. both bytes equal with low nibble `a`) are dropped from each of the five lists; fields are decimal values joined by `-`, the five fields joined by `,`, then MD5 hex. JA3 is not stable for browsers that permute extensions (Chrome 110+): `ExtraFp::tls_permute_extensions` reproduces that, and the newer JA4 form (sorted, hashed) is exposed by `ja4_string`.

---

# 17. SHARED SERVICES

## 17.1 Redirects

Decision order for a response with status `301 302 303 307 308` and a `Location`: (1) resolve `Location` against the request URL (RFC 3986 section 5, fragment inherited if absent); (2) enforce `max_redirects`, `allowed_schemes`, HTTPS-downgrade and SSRF checks (`ERR_HTTP_TOO_MANY_REDIRECTS` / `ERR_HTTP_REDIRECT_BLOCKED` / `ERR_HTTP_SSRF_BLOCKED`); (3) pick the method per section 2.2 (`303` -> `GET`, `301`/`302` `POST` -> `GET` when `rewrite_post_to_get`, `307`/`308` keep); (4) a method change to `GET` drops the body and `Content-Length`/`Content-Type`/`Transfer-Encoding`; keeping the method requires a replayable body (`ERR_HTTP_BODY_REPLAY` otherwise); (5) when the origin (scheme, host, effective port) differs, strip `Authorization`, `Proxy-Authorization`, `Cookie` (and any header in `sensitive_headers`) unless `keep_auth_cross_origin`; the `Cookie` header is rebuilt from the cookie store for the new origin; (6) loop detection: the same (method, URL) pair visited three times is `ERR_HTTP_TOO_MANY_REDIRECTS`; (7) `Referer` per policy; (8) the response chain is recorded in `history`.

## 17.2 Retries

A failed attempt is retried iff the `RetryPolicy` allows it *and* it is safe: the error happened before any request byte reached the wire (connect failure, DNS failure, TLS handshake failure, pool reset of a reused connection, HTTP/2 `REFUSED_STREAM` or a `GOAWAY` with `last_stream_id` below the stream id, HTTP/3 `H3_REQUEST_REJECTED`), **or** the method is idempotent (or `retry_non_idempotent`) **and** the failure is a retryable status/timeout per policy. Delays: `Jitter::None` `min(max, base * factor^(n-1))`; `Full` uniform in `[0, that]`; `Equal` `that/2 + uniform[0, that/2]`; `Decorrelated` `min(max, uniform[base, previous_delay * 3])`; a `Retry-After` header takes precedence when larger than the computed delay (up to `retry_after_max_secs`). The `budget_ratio` token bucket (refill 1 token per request, each retry costs 1/ratio) prevents retry storms. Each attempt emits `HttpEvent::Retry`; exhaustion returns `ERR_HTTP_RETRY_EXHAUSTED` carrying the last error/response.

## 17.3 Proxies

Environment: `HTTP_PROXY`, `HTTPS_PROXY`, `ALL_PROXY`, `NO_PROXY` and lowercase forms (lowercase wins, as in curl; `HTTP_PROXY` uppercase is ignored when `REQUEST_METHOD` is set, the CGI "httpoxy" mitigation). `NO_PROXY` entries: `*` (everything), exact host, `.suffix` / `suffix` (domain and subdomains), IP literal, CIDR (`10.0.0.0/8`), optional `:port`; matching is case-insensitive on hosts. Proxy kinds: **HTTP** forward proxy for `http://` URLs (absolute-form request target, `Proxy-Authorization`); **HTTP CONNECT** tunnel for `https://` (`CONNECT host:443 HTTP/1.1`, `Host`, optional `Proxy-Authorization`, success is any `2xx`, body ignored, then TLS inside the tunnel; a proxy that responds `407` is answered once with credentials); **SOCKS4/4a**; **SOCKS5** (RFC 1928; methods `0x00` none, `0x02` username/password RFC 1929; `CONNECT` command; address types IPv4 `0x01`, domain `0x03`, IPv6 `0x04`) with `Socks5h` meaning the proxy resolves names. HTTPS proxies (TLS to the proxy) are supported for `ProxyKind::Https` with separate `TlsClientConfig`. Pool keys include the proxy, so a request never reuses a direct connection through a proxy.

## 17.4 Cookies (RFC 6265 / 6265bis)

```vetra
$enum: SameSite { Strict, Lax, None, Unspecified }
$struct: Cookie { $field: str name; $field: str value; $field: str domain; $field: bool host_only; $field: str path; $field: Option[i64] expires_unix; $field: bool secure; $field: bool http_only; $field: SameSite same_site; $field: i64 created_unix; $field: i64 last_access_unix; }
$struct: CookiePolicy { $field: bool use_public_suffix_list; $field: bool enforce_prefixes; $field: usize max_per_domain; $field: usize max_total; $field: usize max_cookie_bytes; $field: bool block_third_party; }   # defaults: true, true, 50, 3000, 4096, false

$cls: "CookieStore" {
    $static $method: "new"(CookiePolicy policy) -> CookieStore;
    $mtd:"store_response_cookies"(&str request_url, &$list[str] set_cookie_headers, i64 now_unix) -> $list[Result[$void, HttpClientError]];   # per header; ERR_HTTP_COOKIE_REJECTED with reason
    $mtd:"cookie_header"(&str request_url, bool is_top_level_navigation, i64 now_unix) -> Option[str];     # "a=1; b=2"
    $mtd:"remove_expired"(i64 now_unix) -> usize;
    $mtd:"clear"(Option[str] domain) -> void;
    $mtd:"to_netscape_file"() -> str;                                                                         # curl cookies.txt (tab-separated, #HttpOnly_ prefix)
    $static $method: "from_netscape_file"(str text, CookiePolicy policy) -> Result[CookieStore, HttpClientError];
    $mtd:"persistent"() -> $list[Cookie];                                                                     # session cookies (no Expires/Max-Age) excluded
}
```

Rules: `Max-Age` wins over `Expires`; `Max-Age <= 0` deletes; a `Domain` attribute must domain-match the request host and must not be a public suffix (unless it equals the host); no `Domain` = host-only; default `Path` is the request path up to (excluding) the last `/` (`/` if only one); path-match: cookie path equals request path, or is a prefix ending in `/`, or the next request-path char is `/`; `Secure` cookies are only sent/stored over secure schemes (a `Secure` cookie from an insecure origin is rejected, 6265bis); `__Secure-` prefix requires `Secure`, `__Host-` requires `Secure`, no `Domain`, `Path=/`; `SameSite` is enforced only when `is_top_level_navigation` info is supplied (libraries are not browsers: default is send); ordering in the `Cookie` header: longer paths first, then earlier creation time; a cookie larger than `max_cookie_bytes`, or when the per-domain/total cap is hit (oldest-by-last-access evicted), follows the RFC 6265 section 6.1 minimum capacities (4096 bytes, 50 per domain, 3000 total).

## 17.5 HSTS (RFC 6797)

`Strict-Transport-Security: max-age=<seconds>[; includeSubDomains][; preload]` is honoured **only on responses received over validated TLS**; `max-age=0` removes the entry; the host is stored normalized (lowercase, IDNA); lookups match the host and, for `includeSubDomains`, any parent; an `http://` URL (or `ws://`) for a known host is rewritten to `https://` (default port 443) before connecting, with no port translation for explicit non-default ports beyond the scheme change per RFC 6797 section 8.3; a certificate error on an HSTS host is never overridable (`VerifyMode::None` is ignored for HSTS hosts); IP-literal hosts are never stored; an optional bundled preload list seeds the store.

```vetra
$struct: HstsEntry { $field: str host; $field: i64 expires_unix; $field: bool include_subdomains; }
$cls: "HstsStore" {
    $static $method: "new"(bool use_preload_list) -> HstsStore;
    $mtd:"observe"(&str host, &str header_value, bool over_secure_transport, i64 now_unix) -> Result[$void, HttpClientError];
    $mtd:"must_upgrade"(&str host, i64 now_unix) -> bool;
    $mtd:"entries"() -> $list[HstsEntry];
    $mtd:"to_file"() -> str;
    $static $method: "from_file"(str text) -> Result[HstsStore, HttpClientError];
}
```

## 17.6 HTTP Caching (RFC 9111)

```vetra
$struct: HttpCacheConfig { $field: bool shared; $field: usize max_memory_bytes; $field: Option[str] disk_path; $field: usize max_disk_bytes; $field: usize max_entry_bytes; $field: bool heuristic_freshness; $field: f64 heuristic_fraction; $field: bool serve_stale_on_error; }   # shared=false (private cache), 64 MiB mem, heuristic 0.1
$cls: "HttpCache" {
    $static $method: "new"(HttpCacheConfig cfg) -> HttpCache;
    $mtd:"lookup"(&HttpRequest req, i64 now_unix) -> CacheLookup;                          # COMPUTE
    $mtd:"store"(&HttpRequest req, &HttpResponse resp, &$buf[u8] body, i64 request_time, i64 response_time) -> bool;
    $mtd:"invalidate_for_unsafe_method"(&HttpRequest req, &HttpResponse resp) -> u32;
    $mtd:"freshness_lifetime"(&HttpResponse resp) -> Option[i64];
    $mtd:"current_age"(&HttpResponse resp, i64 request_time, i64 response_time, i64 now_unix) -> i64;
}
$enum: CacheLookup { Miss, Fresh(HttpResponse, $buf[u8]), Stale(HttpResponse, $buf[u8], Option[str] etag, Option[str] last_modified), MustRevalidate(Option[str] etag, Option[str] last_modified) }
```

Algorithms: *storing* requires a cacheable method (`GET`/`HEAD`; `POST` only with explicit freshness and `Content-Location`), a final status that is understood and (heuristically) cacheable or has explicit freshness, no `no-store`, and (shared cache) no `private` / `Authorization` unless `public`/`s-maxage`/`must-revalidate`; `Vary` selects the stored variant (`Vary: *` never matches); *freshness lifetime* = `s-maxage` (shared only) else `max-age` else `Expires - Date` else heuristic `heuristic_fraction * (Date - Last-Modified)` (cap 24 h unless the response is `immutable`); *current age*: `apparent_age = max(0, response_time - Date)`, `corrected_age = Age + (response_time - request_time)`, `corrected_initial_age = max(apparent_age, corrected_age)`, `current_age = corrected_initial_age + (now - response_time)`; a response is fresh when `current_age < freshness_lifetime`; `no-cache` requires revalidation on every use; `must-revalidate` forbids serving stale; `stale-while-revalidate=N` serves stale for N seconds while an async revalidation runs; `stale-if-error=N` serves stale on 5xx/network errors (RFC 5861); revalidation sends `If-None-Match` (strong ETag preferred; weak comparison for `GET`) and/or `If-Modified-Since`, a `304` refreshes stored headers (merged per RFC 9111 section 4.3.4), `Range` requests bypass the cache (partial storage is not provided); a non-error response to `POST/PUT/DELETE/PATCH` invalidates the target URI and `Location`/`Content-Location` URIs of the same origin.

## 17.7 Authentication

| Scheme | Spec | Behaviour |
| :--- | :--- | :--- |
| Basic | RFC 7617 | `Authorization: Basic base64(userid ":" password)` with UTF-8 (`charset="UTF-8"` challenge parameter honoured); `Aladdin:open sesame` encodes to `QWxhZGRpbjpvcGVuIHNlc2FtZQ==`; sent preemptively only when `preemptive_basic` is set (default: only after a `401` challenge, except when credentials come from the URL userinfo or `HTTPBasicAuth` explicitly) |
| Digest | RFC 7616 | algorithms `MD5`, `MD5-sess`, `SHA-256`, `SHA-256-sess`, `SHA-512-256`; `qop` `auth` (and `auth-int` when the body is replayable); `HA1 = H(user:realm:password)`, `HA2 = H(method:digest-uri)`, `response = H(HA1:nonce:nc:cnonce:qop:HA2)` (no-qop form `H(HA1:nonce:HA2)`); `nc` is 8 lowercase hex digits incremented per nonce reuse; `cnonce` random 16 hex; `stale=true` retries with the new nonce silently; `userhash` supported; `MD5` offered only when `allow_md5_digest` (default true for compatibility, warned) |
| Bearer | RFC 6750 | `Authorization: Bearer <token>`; token never logged (`$secret`); `TokenProvider` trait refreshes on `401` with `WWW-Authenticate: Bearer error="invalid_token"` once |
| Negotiate / NTLM | RFC 4559 | pluggable `AuthScheme` provider (SSPI/GSSAPI) outside the core; the core defines the multi-round-trip state (`WWW-Authenticate: Negotiate <b64>`) only |
| Proxy auth | RFC 9110 11.7 | same schemes with `Proxy-Authorization` / `Proxy-Authenticate`, answered once per proxy challenge |
| `.netrc` | curl/ftp format | `machine`, `login`, `password`, `default`; only with `trust_env`; file mode must be `0600` or credentials are ignored with a warning |

```vetra
$trait: TokenProvider { $async $fn:"token"(bool force_refresh) -> Result[$secret str, HttpClientError]; }
$struct: DigestChallenge { $field: str realm; $field: str nonce; $field: Option[str] opaque; $field: Option[str] algorithm; $field: $list[str] qop; $field: bool stale; $field: Option[str] charset; $field: bool userhash; }
$cls: "DigestComputer" {
    $static $method: "parse_challenge"(str www_authenticate) -> Result[DigestChallenge, HttpClientError];                          # COMPUTE
    $static $method: "authorization"(&DigestChallenge c, str user, &$secret str pass, str method, str uri, Option[&$buf[u8]] body, u32 nc, str cnonce) -> Result[str, HttpClientError];   # COMPUTE
}
```

## 17.8 Compression, Charset, Multipart, URLs

*Content-Encoding*: `gzip` (RFC 1952), `deflate` (RFC 1950 zlib-wrapped; raw RFC 1951 tolerated as many servers send it), `br` (RFC 7932), `zstd` (RFC 8878); `identity` pass-through; stacked encodings applied in reverse order; unknown encoding on a response the caller requested raw is passed through, otherwise `ERR_HTTP_UNSUPPORTED_ENCODING`; **bomb guard**: decoded size is bounded by `max_response_bytes` and by `max_decompressed_ratio` x compressed bytes consumed (default 100x) -> `ERR_HTTP_BODY_TOO_LARGE`; `Content-Length` and `Content-Encoding` of a decoded response are removed from the user-visible headers (`raw_headers` keeps them). `Accept-Encoding` default: `gzip, deflate, br, zstd` (as supported at build time), omitted when a `Range` request is made (to keep byte offsets meaningful).

*Charset for `text()`*: `Content-Type` `charset` parameter, else BOM, else UTF-8 (with invalid sequences replaced and flagged `text_lossy = true`), `legacy_latin1_text` restores the RFC 2616 `text/*` => ISO-8859-1 default for Python-compat.

*Multipart (RFC 7578)*: boundary 1-70 chars of `[0-9A-Za-z'()+_,-./:=?]` (not ending in space); each part `Content-Disposition: form-data; name="x"[; filename="y"]` plus optional `Content-Type` (default `application/octet-stream` for files, none for plain fields); name/filename escaping per the HTML living standard (`"` -> `%22`, CR -> `%0D`, LF -> `%0A`), non-ASCII sent as raw UTF-8; the boundary must not occur in any part body (random 24-hex boundary; collision check on in-memory parts); files streamed with known total length when all parts are sized, chunked otherwise.

```vetra
$struct: MultipartPart { $field: str name; $field: Option[str] filename; $field: Option[str] content_type; $field: MultipartSource source; $field: $list[(str, str)] extra_headers; }
$enum: MultipartSource { Bytes($buf[u8]), Text(str), File(str path) }
$struct: MultipartForm { $field: str boundary; $field: $list[MultipartPart] parts; }
$cls: "MultipartBuilder" {
    $static $method: "new"() -> MultipartForm;
    $static $method: "text"(&mut MultipartForm f, str name, str value) -> void;
    $static $method: "bytes"(&mut MultipartForm f, str name, str filename, str content_type, $buf[u8] data) -> void;
    $static $method: "file"(&mut MultipartForm f, str name, str path, Option[str] content_type) -> Result[$void, HttpClientError];    # content type guessed from extension when None
    $static $method: "content_length"(&MultipartForm f) -> Option[u64];                                                      # None when a part has unknown size
    $static $method: "encode_to_buffer"(&MultipartForm f) -> Result[($buf[u8], str), HttpClientError];                      # (body, content-type header value)
}
```

*URLs*: parsing follows RFC 3986 with WHATWG-compatible leniency where servers expect it (backslash in path normalized only in `lenient_url` mode); scheme and host lower-cased; host IDNA 2008 (UTS #46 processing, punycode `xn--`) with rejection of mixed-script confusables in `strict_idna`; default ports (80/443) elided; dot segments removed (RFC 3986 section 5.2.4); percent-encoding: normalizes hex case to uppercase, decodes unreserved characters, never decodes `%2F` in paths; query encoding of `QueryParams`: `application/x-www-form-urlencoded` (space -> `+`) by default, `%20` with `space_as_percent20`; list values repeat the key (`a=1&a=2`), `None` values omitted; fragments are never sent; userinfo in the URL is converted to a Basic `Authorization` and removed from the request target and logs. IPv6 literals in brackets; zone ids rejected.

## 17.9 HTTP/2 (RFC 9113)

Connection preface `PRI * HTTP/2.0\r\n\r\nSM\r\n\r\n` followed by `SETTINGS`. Client defaults: `SETTINGS_ENABLE_PUSH = 0`, `SETTINGS_INITIAL_WINDOW_SIZE` 65535 (raised to 1 MiB-16 MiB per stream with adaptive windows) plus connection `WINDOW_UPDATE`, `SETTINGS_MAX_FRAME_SIZE` 16384 (valid range 16384..16777215), `SETTINGS_HEADER_TABLE_SIZE` 4096, `SETTINGS_MAX_HEADER_LIST_SIZE` 64 KiB advertised. Frame types: `DATA 0x0, HEADERS 0x1, PRIORITY 0x2, RST_STREAM 0x3, SETTINGS 0x4, PUSH_PROMISE 0x5, PING 0x6, GOAWAY 0x7, WINDOW_UPDATE 0x8, CONTINUATION 0x9`. Error codes: `NO_ERROR 0x0, PROTOCOL_ERROR 0x1, INTERNAL_ERROR 0x2, FLOW_CONTROL_ERROR 0x3, SETTINGS_TIMEOUT 0x4, STREAM_CLOSED 0x5, FRAME_SIZE_ERROR 0x6, REFUSED_STREAM 0x7, CANCEL 0x8, COMPRESSION_ERROR 0x9, CONNECT_ERROR 0xa, ENHANCE_YOUR_CALM 0xb, INADEQUATE_SECURITY 0xc, HTTP_1_1_REQUIRED 0xd`. Requests use pseudo-headers `:method :scheme :authority :path` first, lowercase header names, no connection-specific headers (`Connection`, `Keep-Alive`, `Proxy-Connection`, `Transfer-Encoding`, `Upgrade`), `TE: trailers` only; client stream ids are odd and increase monotonically (limit 2^31-1: open a new connection before exhausting). HPACK (RFC 7541) with dynamic-table size capped by the peer; sensitive headers (`Authorization`, `Cookie`, `Set-Cookie`) are encoded *never-indexed*. `GOAWAY(last_stream_id)`: streams above the id were not processed and are retried per section 7.2; the connection is drained then closed. `RST_STREAM(REFUSED_STREAM)` is safe to retry; `HTTP_1_1_REQUIRED` re-issues over HTTP/1.1 once. Connection coalescing: a connection may serve another origin when the DNS result intersects and the certificate covers the host (RFC 9110 section 4.3.3); a `421 Misdirected Request` un-coalesces. Abuse limits (rapid reset CVE-2023-44487, CONTINUATION flood CVE-2024-27316, PING/SETTINGS floods): at most 100 `RST_STREAM` per second per connection counted from the *peer*, header block continuation capped at `max_header_bytes`, empty-frame floods and unsolicited `PING` rate limited, violations close with `ENHANCE_YOUR_CALM` (`ERR_HTTP_H2_GOAWAY`).

## 17.10 HTTP/3 (RFC 9114) and Alternative Services

HTTP/3 runs on QUIC (RFC 9000/9001, [`std-net-library.md`](std-net-library.md)); frames `DATA 0x0, HEADERS 0x1, CANCEL_PUSH 0x3, SETTINGS 0x4, PUSH_PROMISE 0x5, GOAWAY 0x7, MAX_PUSH_ID 0xd`; header compression is QPACK (RFC 9204, encoder/decoder streams, `QPACK_MAX_TABLE_CAPACITY` default 0 for clients unless enabled, blocked-streams limit 16). Discovery: `Alt-Svc: h3=":443"; ma=86400` (RFC 7838) cached per origin, or the HTTPS DNS record (`alpn=h3`, RFC 9460); first contact uses TCP, later requests race HTTP/3 against TCP with a 250 ms head start for QUIC (Happy Eyeballs style) and a persisted "h3 broken" mark (5 minutes, doubling) on failure so firewalls dropping UDP do not slow every request. 0-RTT is used only when `early_data` is enabled and the method is safe; `425 Too Early` forces a retry outside early data. Error codes: `H3_NO_ERROR 0x0100`, `H3_GENERAL_PROTOCOL_ERROR 0x0101`, `H3_INTERNAL_ERROR 0x0102`, `H3_STREAM_CREATION_ERROR 0x0103`, `H3_CLOSED_CRITICAL_STREAM 0x0104`, `H3_FRAME_UNEXPECTED 0x0105`, `H3_FRAME_ERROR 0x0106`, `H3_EXCESSIVE_LOAD 0x0107`, `H3_ID_ERROR 0x0108`, `H3_SETTINGS_ERROR 0x0109`, `H3_MISSING_SETTINGS 0x010a`, `H3_REQUEST_REJECTED 0x010b`, `H3_REQUEST_CANCELLED 0x010c`, `H3_REQUEST_INCOMPLETE 0x010d`, `H3_MESSAGE_ERROR 0x010e`, `H3_CONNECT_ERROR 0x010f`, `H3_VERSION_FALLBACK 0x0110` (mapped to `ERR_HTTP_H3_ERROR`).

## 17.11 Happy Eyeballs (RFC 8305), DNS, Connection Establishment

Resolution queries `AAAA` and `A` (and `HTTPS`/`SVCB` for ALPN/ECH hints) in parallel; the client starts connecting as soon as the first answer arrives, preferring IPv6 but waiting up to the **resolution delay of 50 ms** for `AAAA` when `A` arrives first; address list interleaves families (first IPv6, then IPv4, ...); each next attempt starts after the **connection attempt delay of 250 ms** (clamped to 100 ms..2 s, adaptively) or immediately when the previous attempt fails; the first successful TCP+TLS handshake wins and the losers are cancelled; negative results are cached per `dns_negative_ttl` (default 30 s); resolved addresses honour DNS TTL clamped to `[5 s, 300 s]`; a custom `Resolver` can supply DoH/DoT/static maps; SSRF screening (`block_private_addresses`) applies to *every* resolved address and again after each redirect and before reusing a pooled connection to a different address (DNS rebinding defence: the connection is pinned to the screened IP).

## 17.12 WebSocket Upgrade

Handshake (RFC 6455): `GET` with `Upgrade: websocket`, `Connection: Upgrade`, `Sec-WebSocket-Key` (16 random bytes, base64), `Sec-WebSocket-Version: 13`, optional `Sec-WebSocket-Protocol`, `Sec-WebSocket-Extensions: permessage-deflate`; the server's `Sec-WebSocket-Accept` must equal `base64(SHA-1(key + "258EAFA5-E914-47DA-95CA-C5AB0DC85B11"))` (key `dGhlIHNhbXBsZSBub25jZQ==` yields `s3pPLMBiTxaQ9kYGzzhZRbK+xOo=`); client frames are always masked with a fresh 4-byte key; control frames (`Close`, `Ping`, `Pong`) are at most 125 bytes and unfragmented; invalid UTF-8 in a text message closes with 1007; `Close` handshake codes 1000, 1001, 1002, 1003, 1007, 1008, 1009, 1011; over HTTP/2 the extended CONNECT of RFC 8441 (`:protocol = websocket`) is used when the server sent `SETTINGS_ENABLE_CONNECT_PROTOCOL = 1`. Message and fragment size limits default to 16 MiB.

---

# 18. CONNECTION POOL & FINGERPRINT STATE MACHINE (`$stmac`)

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
```

The pool state machine models one connection lifecycle (`idle -> [tls fingerprint shaped] -> in-flight -> retry/backoff | idle -> closed`); per-stream HTTP/2 and HTTP/3 states are internal to the transport and not exported. Additional per-call states needed by interceptors (`redirecting`, `revalidating`, `authenticating`) are tracked in the call context (`HttpEvent` stream) rather than as exported `$state_*` structs.

---

# 19. END-TO-END WORKED EXAMPLES

```vetra
at $env:$path::$default <- "std.curl_cffi" get { "CurlCffiSession", "BrowserType" }

$fn:"fetch_with_chrome_tls_fp"(str url) -> Result[Any, RequestException] {
    $var: CurlCffiSession sess <- CurlCffiSession.new(Some(BrowserType::chrome124), None, None, None, true);
    $var: CurlCffiResponse resp <- sess.get(url)?;
    resp.raise_for_status()?;
    $ret resp.json();
}
```

Worked example: resumable, validated download with progress and bounded retries.

```vetra
$async $fn:"download_resumable"(HttpClient client, str url, str dest, fn(u64, Option[u64]) -> void progress) -> Result[u64, HttpClientError] {
    $var: u64 have <- file_size_or_zero(&dest);                                # caller-defined; 0 when the file is absent
    $var: $list[(str, str)] hdrs <- [];
    $if (have > 0u64) { hdrs.push(("range", "bytes=" + have.to_str() + "-")); }    # If-Range with the stored validator would be added by download_to_file
    $var: HttpRequest req <- HttpRequest { method: HttpMethod::Get, url: url, headers: hdrs, body: Body::Empty, timeouts: None, version: None, auth: None, extensions: {} };
    $var: HttpResponse resp <- client.execute(req).await?;
    $match resp.status {
        206u16 => { },                                                           # server honoured the range: append
        200u16 => { have <- 0u64; },                                             # server ignored Range: restart from zero
        416u16 => { $ret Ok(have); },                                            # already complete
        _      => { $ret Err(HttpClientError::ERR_HTTP_STATUS); }
    }
    $var: u64 total <- 0u64;
    $for chunk in resp.body_stream() {
        append_to_file(&dest, &chunk?, have == 0u64 && total == 0u64).await?;    # truncates on the first chunk of a restart
        total <- total + chunk_len();
        progress(have + total, resp_content_length(&resp));
    }
    $ret Ok(have + total);
}
```

Worked example: API client with cache, cookies, HSTS and bounded retries.

```vetra
$async $fn:"build_api_client"() -> Result[HttpClient, HttpClientError] {
    $var: HttpClientBuilder b <- HttpClientBuilderOps::new();
    b.version <- HttpVersionPolicy::Auto;
    b.retry <- RetryPolicy { max_attempts: 3u32, backoff: Backoff { base_secs: 0.2, factor: 2.0, max_secs: 10.0, jitter: Jitter::Full },
                             retry_on_status: [429u16, 503u16], retry_on_connect_error: true, retry_on_timeout: false,
                             retry_non_idempotent: false, honor_retry_after: true, retry_after_max_secs: 60.0, budget_ratio: 0.2 };
    b.cookies <- Some(CookieStore::new(CookiePolicy { use_public_suffix_list: true, enforce_prefixes: true, max_per_domain: 50usize, max_total: 3000usize, max_cookie_bytes: 4096usize, block_third_party: false }));
    b.hsts <- Some(HstsStore::new(true));
    b.cache <- Some(HttpCacheConfig { shared: false, max_memory_bytes: 67_108_864usize, disk_path: None, max_disk_bytes: 0usize, max_entry_bytes: 8_388_608usize, heuristic_freshness: true, heuristic_fraction: 0.1, serve_stale_on_error: true });
    b.https_only <- true;
    b.block_private_addresses <- true;
    HttpClientBuilderOps::add_interceptor(&mut b, Box::new(RequestIdInterceptorImpl { prefix: "api" }));
    $ret HttpClientBuilderOps::build(b);
}
```

---

# 20. ERROR TAXONOMY (`HttpClientError`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `HttpClientError` -> `@error_band("E7230..E7259")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start (absolute discriminants); band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8. The band is now 30 of 30 used (the first eleven variants were previously spelled `InvalidUrl`, `ConnectTimeout`, ..., `FingerprintMismatch`; codes and meanings are unchanged); further variants need a registry band extension (gap R2-B-11). The Python-shaped exception structs of the legacy set (`RequestException` `E7201`, `HttpStatusError` `E7202`, `TooManyRedirects` `E7203`, `CurlFingerprintError` `E7204`) remain the types returned by the facades; each carries the symbolic `HttpClientError` as `kind()`. `ERR_NETE_SSRF_BLOCKED` of the network engine maps to `ERR_HTTP_SSRF_BLOCKED`.

```vetra
@error_band("E7230..E7259")
$enum: HttpClientError : u16 {
    ERR_HTTP_INVALID_URL          = 7230,   # Missing scheme, malformed host/port, or invalid percent-encoding
    ERR_HTTP_CONNECT_TIMEOUT      = 7231,   # TCP/QUIC connect exceeded HttpxTimeout.connect
    ERR_HTTP_READ_TIMEOUT         = 7232,   # Socket read stalled past HttpxTimeout.read
    ERR_HTTP_WRITE_TIMEOUT        = 7233,   # Socket write stalled past HttpxTimeout.write
    ERR_HTTP_POOL_TIMEOUT         = 7234,   # Connection pool exhausted past HttpxTimeout.pool
    ERR_HTTP_TOO_MANY_REDIRECTS   = 7235,   # Redirect hops > max_redirects (default 30), or redirect loop detected
    ERR_HTTP_STATUS               = 7236,   # 4xx/5xx raised by raise_for_status()
    ERR_HTTP_TLS_VERIFY           = 7237,   # Certificate or hostname verification failed
    ERR_HTTP_PROXY                = 7238,   # CONNECT tunnel or SOCKS5 handshake failed
    ERR_HTTP_DECODE               = 7239,   # Invalid gzip/br/zstd stream or UTF-8/JSON parse failure
    ERR_HTTP_FINGERPRINT_MISMATCH = 7240,   # Requested JA3/HTTP2 profile unsupported by TLS backend
    ERR_HTTP_DNS_FAILED           = 7241,   # name resolution failed or returned only blocked addresses
    ERR_HTTP_PROTOCOL             = 7242,   # malformed response, invalid framing (CL/TE conflict), unexpected 101/1xx, HTTP/2 PROTOCOL_ERROR
    ERR_HTTP_BODY_TOO_LARGE       = 7243,   # max_response_bytes or decompression ratio exceeded
    ERR_HTTP_HEADER_TOO_LARGE     = 7244,   # response header block over max_header_bytes
    ERR_HTTP_UNSUPPORTED_ENCODING = 7245,   # Content-Encoding / Transfer-Encoding not supported
    ERR_HTTP_RETRY_EXHAUSTED      = 7246,   # RetryPolicy / urllib3 Retry exhausted (last error attached)
    ERR_HTTP_REDIRECT_BLOCKED     = 7247,   # https->http downgrade, disallowed scheme, or cross-origin policy violation
    ERR_HTTP_CANCELLED            = 7248,   # call cancelled by the caller or by total timeout cancellation
    ERR_HTTP_H2_GOAWAY            = 7249,   # peer GOAWAY with error / ENHANCE_YOUR_CALM abuse close / stream ids exhausted
    ERR_HTTP_H2_RST_STREAM        = 7250,   # peer reset the stream (error code attached)
    ERR_HTTP_H3_ERROR             = 7251,   # QUIC/HTTP/3 connection or stream error (H3_* code attached)
    ERR_HTTP_COOKIE_REJECTED      = 7252,   # Set-Cookie rejected (public suffix, prefix rules, size, domain mismatch)
    ERR_HTTP_PIN_MISMATCH         = 7253,   # peer SPKI hash matches none of pinned_spki_sha256
    ERR_HTTP_AUTH_FAILED          = 7254,   # repeated 401/407, unsupported scheme, or credential provider failure
    ERR_HTTP_MULTIPART            = 7255,   # invalid multipart form (boundary collision, unreadable file, bad name)
    ERR_HTTP_BODY_REPLAY          = 7256,   # redirect/retry needs a replayable body but the body was a one-shot stream
    ERR_HTTP_INVALID_HEADER       = 7257,   # illegal header name/value (CR/LF/NUL injection attempt, obs-fold)
    ERR_HTTP_SSRF_BLOCKED         = 7258,   # destination resolves to a blocked (private/loopback/link-local) address
    ERR_HTTP_CACHE                = 7259    # cache storage failure or corrupt entry (entry is dropped; request proceeds uncached)
}
```

---

# 21. OWNERSHIP, THREAD-SAFETY, COMPLEXITY & RESOURCE LIMITS

| Type / Class | Ownership & Pool Lifecycle | Thread-Safety | Complexity / Notes |
| :--- | :--- | :--- | :--- |
| `HttpClient` / `Session` / `HttpxClient` | Owns the pool + cookies/HSTS/cache stores; closes idle sockets on `$drop` | Thread-safe connection pool; cookie jar/HSTS/cache synchronized internally (`Send + Sync`) | Reuses TCP+TLS+HTTP/2 sessions (amortized 0-RTT/1-RTT); pool lookup O(1) (Swiss table keyed by origin) |
| `AsyncClient` / `CurlCffiAsyncSession` | Owns async `$netpoller` pool (`max_clients` / `HttpxLimits`) | `Send`; multiplexes HTTP/2 streams over 1 TLS conn | O(1) stream open on warm H2 connection |
| `RequestsResponse` / `HttpxResponse` / `HttpResponse` | Owns body buffer (or streaming `SyncByteStream` / `AsyncByteStream`) | Immutable once buffered; streaming reader is mutating operations | Streaming mode is O(1) memory for arbitrary payload sizes |
| `MockTransport` | Owns closure handler; zero network I/O | `Send + Sync` | Deterministic unit testing |
| `CookieStore` / `HstsStore` / `HttpCache` | Owned by the builder, shared by `Arc`-style handle | internally locked (per-domain sharded) | cookie lookup O(log n + matches); cache lookup O(1) |
| `Interceptor` chain | ordered, immutable after `build` | handlers must be `Send + Sync` | each interceptor adds O(1) per call |

Resource limits (all configurable): response headers 64 KiB (`ERR_HTTP_HEADER_TOO_LARGE`), header count 200, request line / URL 64 KiB, buffered body 256 MiB, decompression ratio 100x, redirects 10, retry attempts per call 10, cookies per `Set-Cookie` header 100 values, pool 100 connections / 10 idle per host, HTTP/2 streams per connection min(peer limit, 250), concurrent in-flight calls per client 10 000 (excess queue on `pool_acquire_secs`), WebSocket message 16 MiB.

---

# 22. HTTP EDGE CASES & NORMATIVE BEHAVIOURS

| Case | Required Behavior |
| :--- | :--- |
| Cross-origin `3xx` redirect | Strips `Authorization`, `Proxy-Authorization`, and `Cookie` headers unless explicitly preserved |
| `301`/`302`/`303` vs `307`/`308` | `303` (and `301`/`302` for `POST`) rewrites method to `GET` and drops body; `307`/`308` preserve method and body |
| `Retry` backoff | Retries only idempotent methods (`GET`, `HEAD`, `OPTIONS`, `PUT`, `DELETE`, `TRACE`) by default; `POST` requires explicit `allowed_methods` / `retry_non_idempotent` |
| `raise_for_status()` | Returns `Ok(())` for `1xx..3xx`, `Err(HttpStatusError)` for `400..599` |
| `stream = true` | Defers body read until `.iter_bytes()` / `.iter_lines()` / `.read()`; caller must `.close()` or `$drop` to return socket to pool |
| `verify = false` | Disables X.509 verification and emits `$warn(insecure_tls_request)`; ignored for HSTS hosts and under `fips_only` |
| Both `Transfer-Encoding` and `Content-Length` in a response | `Content-Length` ignored per RFC 9112; under `strict_framing` the message is `ERR_HTTP_PROTOCOL` and the connection closed |
| Duplicate/conflicting `Content-Length` values | `ERR_HTTP_PROTOCOL`; identical duplicates (`5, 5`) tolerated and collapsed |
| `Content-Length` shorter body (connection closed early) | `ERR_HTTP_PROTOCOL` (incomplete message), connection not reused; partial data discarded unless `allow_partial` |
| Response to `HEAD` with `Content-Length` | no body read; length is metadata only |
| `100-continue` rejected with 4xx before body sent | body not sent; response returned; connection closed if the request body would desynchronize it |
| Reused connection closed by server (`ECONNRESET` before first response byte) | one transparent retry on a fresh connection when safe (section 2.4) |
| `Set-Cookie` with `Domain=com` | rejected (public suffix) unless host equals the domain |
| `Location` relative with `..` beyond root | resolved per RFC 3986 (extra `..` dropped), not an error |
| `Location` pointing to `file://`, `ftp://`, `gopher://` | `ERR_HTTP_REDIRECT_BLOCKED` (not in `allowed_schemes`) |
| URL userinfo + redirect to another host | credentials not forwarded |
| Request header value with `\r\n` | `ERR_HTTP_INVALID_HEADER` (never sent) |
| Chunked response with trailers | trailers available via `trailers()` after the body is drained; `Content-Length` trailer ignored |
| HTTP/2 server sends `SETTINGS_MAX_CONCURRENT_STREAMS = 0` | no streams opened; requests queue then open a new connection after `pool_acquire_secs` |
| HTTP/2 `GOAWAY` mid-flight | in-flight streams <= last_stream_id complete; others retried per policy; new requests use a new connection |
| `Retry-After` HTTP-date in the past | treated as 0 s |
| Cache `Vary: Accept-Encoding` with different `Accept-Encoding` | separate cached variants |
| Conditional request `304` without validators stored | treated as `ERR_HTTP_PROTOCOL` (unsolicited) |
| Proxy returns `200` to `CONNECT` with a body | body ignored; bytes after the headers belong to the tunnel |
| `NO_PROXY=*` | no proxy for any URL |
| IPv6 literal URL `http://[::1]:8080/` | brackets stripped for connect, kept in `Host`; zone id rejected |
| `Accept-Encoding` with `Range` | `identity` only, so byte ranges address the representation |
| JSON body decode error | `ERR_HTTP_DECODE` including byte offset |

---

# 23. SECURITY NOTES

- **TLS**: certificate chain and hostname verification are always on (`verify = false` is explicit, warned, never persistent, and ignored for HSTS hosts); minimum TLS 1.2 (1.3 under `strict` profile); SPKI pinning via `pinned_spki_sha256` (base64 form of RFC 7469 hashes accepted by the parser); session tickets stored in secure memory and zeroized; hostname for verification is the URL host (or `sni_override` only when explicitly set); post-quantum hybrid key exchange `X25519MLKEM768` is offered by default when the TLS backend supports it ([`std-crypto-advanced-schemes-library.md`](../crypto/std-crypto-advanced-schemes-library.md)).
- **SSRF**: `block_private_addresses` (default on for server-side builds) blocks loopback (`127.0.0.0/8`, `::1`), link-local (`169.254.0.0/16` incl. cloud metadata `169.254.169.254`, `fe80::/10`), RFC 1918, CGNAT `100.64.0.0/10`, ULA `fc00::/7`, multicast and unspecified addresses, IPv4-mapped IPv6 forms of those, after DNS resolution *and after every redirect*; connection is pinned to the screened address (DNS rebinding); `ERR_HTTP_SSRF_BLOCKED`.
- **Header injection / request smuggling**: caller-supplied header names/values are validated (token / visible ASCII + obs-text without CR, LF, NUL); outgoing messages never contain both `Content-Length` and `Transfer-Encoding`; response parsing follows the strict rules of section 2.3; HTTP/2 downgrades never copy illegal characters.
- **Credential hygiene**: `Authorization`, `Proxy-Authorization`, `Cookie`, `Set-Cookie`, tokens and proxy passwords are `$secret` in `Debug`/events/`$audit` output; stripped on cross-origin redirects; never put in URLs by the library; Basic over plain `http://` emits `$warn(basic_over_http)`; `.netrc` must be mode `0600`.
- **Decompression bombs and slow-loris**: bounded ratio and absolute size; `read_idle_secs` and `first_byte_secs` bound slow responders; header/trailer limits; HTTP/2 rapid-reset and CONTINUATION-flood defences (section 7.9).
- **Cookies**: public-suffix and prefix enforcement; `Secure` only over TLS; no cookie jar by default (explicit opt-in avoids cross-request ambient authority); third-party blocking optional.
- **Fingerprint impersonation**: `curl_cffi` profiles exist for interoperability testing and for talking to services that gate on client TLS shape; the library records impersonation use in `$audit`, never rotates profiles automatically, and refuses to combine impersonation with `block_private_addresses = false` in server profiles. It must not be used to evade rate limits, bot defences or terms of service.
- **Cache poisoning**: shared caches key on method, URL and `Vary` request headers; `Host`, `X-Forwarded-*` are not cache keys; responses with `Set-Cookie` are not stored by shared caches; the unkeyed-input hazard is documented for `Vary` omission; cached entries from different `TlsClientConfig`/proxy contexts are not mixed.
- **Redirect/URL confusion**: userinfo (`http://good.com@evil.com/`) is parsed per RFC 3986 and the real host used for policy decisions; backslash and Unicode-dot host tricks are normalized before checks; IDN homograph warning in `strict_idna`.
- **Logging**: URLs are logged without userinfo and with sensitive query keys (`token`, `key`, `signature`, `password`, `access_token`, `X-Amz-Signature`) masked.

---

# 24. KNOWN-ANSWER VECTORS, TESTS & BENCHMARKS

| Component | Input | Expected |
| :--- | :--- | :--- |
| Basic (RFC 7617) | `Aladdin` / `open sesame` | `Authorization: Basic QWxhZGRpbjpvcGVuIHNlc2FtZQ==` |
| Digest MD5 (RFC 2617 section 3.5 example) | user `Mufasa`, password `Circle Of Life`, realm `testrealm@host.com`, nonce `dcd98b7102dd2f0e8b11d0f600bfb0c093`, `GET /dir/index.html`, `qop=auth`, `nc=00000001`, cnonce `0a4f113b` | `response="6629fae49393a05397450978507c4ef1"` |
| URL resolution (RFC 3986 section 5.4, base `http://a/b/c/d;p?q`) | `g` / `../g` / `//g` / `?y` / `g?y#s` / `../../../g` / `./g/.` / `g;x=1/../y` | `http://a/b/c/g` / `http://a/b/g` / `http://g` / `http://a/b/c/d;p?y` / `http://a/b/c/g?y#s` / `http://a/g` / `http://a/b/c/g/` / `http://a/b/c/y` |
| Chunked (RFC 9112 7.1) | `4\r\nWiki\r\n5\r\npedia\r\n0\r\n\r\n` | body `Wikipedia` |
| HPACK (RFC 7541 C.2.4 / C.3.1) | `:method: GET` indexed | `82`; request `GET http://www.example.com/` first-request block `82 86 84 41 0f 77 77 77 2e 65 78 61 6d 70 6c 65 2e 63 6f 6d` |
| WebSocket accept (RFC 6455 1.3) | key `dGhlIHNhbXBsZSBub25jZQ==` | `s3pPLMBiTxaQ9kYGzzhZRbK+xOo=` |
| urllib3 backoff | `backoff_factor = 0.1`, five consecutive errors | sleeps `0.0, 0.2, 0.4, 0.8` seconds then `1.6` (first retry immediate) |
| Cache age (RFC 9111 4.2.3) | `Date` = T, `Age` = 10, request_time = T+1, response_time = T+3, now = T+13 | `apparent_age = 0`, `corrected_age = 10 + 2 = 12`, `current_age = 12 + 10 = 22` |
| Cookie ordering | cookies `a` (path `/x`, created 1), `b` (path `/`, created 0) for `/x/y` | `Cookie: a=...; b=...` (longer path first) |
| Retry-After | `Retry-After: 120` / HTTP-date in the past | 120 s / 0 s |
| JA3 | JA3 string `771,4865-4866-4867,0-23-65281-10-11,29-23-24,0` | MD5 of that exact ASCII string (computed in `$test`, GREASE entries excluded) |

Required corpora: the `h2spec` (HTTP/2) and `h3spec` conformance suites, the `httpwg` cache/redirect tests, Web Platform Tests `fetch` subset relevant to non-browser clients, `curl`'s test suite cases for proxies/cookies/redirects (`tests/data`), `urllib3`/`requests`/`httpx` test vectors for retry, redirect and cookie semantics, Project Wycheproof is not applicable here, the Public Suffix List test file for cookie domains, and the HTTP request-smuggling corpus of `PortSwigger`/`http-garden`.

```vetra
$test: "httpx_mock_transport_redirect_and_json" {
    $var: MockTransport mock <- MockTransport::new(|&HttpxRequest req| -> HttpxResponse {
        $ret HttpxResponse::json(200u16, { "ok": true, "path": req.url.path });
    });
    $var: HttpxClient client <- HttpxClient::with_transport(mock);
    $var: HttpxResponse resp <- client.get("https://api.vetra.local/v1/health")?;
    assert_eq(resp.status_code, 200u16);
}

$test: "basic_and_digest_known_answers" {
    assert_eq(urllib3_make_headers_basic("Aladdin", "open sesame"), "Basic QWxhZGRpbjpvcGVuIHNlc2FtZQ==");
    $var: DigestChallenge c <- DigestChallenge { realm: "testrealm@host.com", nonce: "dcd98b7102dd2f0e8b11d0f600bfb0c093", opaque: Some("5ccc069c403ebaf9f0171e9517f40e41"), algorithm: Some("MD5"), qop: ["auth"], stale: false, charset: None, userhash: false };
    $var: str h <- DigestComputer::authorization(&c, "Mufasa", &"Circle Of Life", "GET", "/dir/index.html", None, 1u32, "0a4f113b")?;
    assert_true(h.contains("response=\"6629fae49393a05397450978507c4ef1\""));
}

$test: "redirect_policy_methods_and_auth_stripping" {
    $var: HttpClient client <- scripted_client([
        resp(303u16, [("location", "https://other.example/next")]),
        resp(200u16, [])
    ]);
    $var: (HttpResponse r, $buf[u8] _b) <-- client.send_buffered(post_with_auth("https://a.example/start")).await?;
    assert_eq(r.history.len(), 1usize);
    assert_eq(recorded_request(1).method, HttpMethod::Get);                     # 303 -> GET
    assert_false(recorded_request(1).has_header("authorization"));              # cross-origin: stripped
}

$test: "urllib3_backoff_schedule_and_allowed_methods" {
    $var: Retry r <- Retry::new(10u32, 3u32, 3u32, 0.1, None);
    assert_false(r.is_retry("POST", 503u16, false));                             # POST not in allowed_methods
    assert_true(r.is_retry("GET", 503u16, false));
}

$test: "cache_age_and_freshness_arithmetic" {
    $var: HttpCache cache <- HttpCache::new(HttpCacheConfig { shared: false, max_memory_bytes: 1_048_576usize, disk_path: None, max_disk_bytes: 0usize, max_entry_bytes: 65_536usize, heuristic_freshness: true, heuristic_fraction: 0.1, serve_stale_on_error: false });
    $var: HttpResponse resp <- test_response(200u16, [("date", "Mon, 01 Jan 2024 00:00:00 GMT"), ("age", "10"), ("cache-control", "max-age=30")]);
    $var: i64 t <- 1704067200I64;                                                # 2024-01-01T00:00:00Z
    assert_eq(cache.current_age(&resp, t + 1I64, t + 3I64, t + 13I64), 22I64);
    assert_eq(cache.freshness_lifetime(&resp), Some(30I64));
}

$test: "cookie_domain_path_and_prefix_rules" {
    $var: CookieStore s <- CookieStore::new(CookiePolicy { use_public_suffix_list: true, enforce_prefixes: true, max_per_domain: 50usize, max_total: 3000usize, max_cookie_bytes: 4096usize, block_third_party: false });
    $var: $list[Result[$void, HttpClientError]] r <- s.store_response_cookies("https://www.example.com/x/", ["a=1; Path=/x", "b=2; Domain=com", "__Host-c=3; Secure; Path=/", "__Host-d=4; Domain=example.com; Secure; Path=/"], 0I64);
    assert_true(r[0].is_ok());
    assert_eq(r[1].unwrap_err(), HttpClientError::ERR_HTTP_COOKIE_REJECTED);     # public suffix
    assert_true(r[2].is_ok());
    assert_eq(r[3].unwrap_err(), HttpClientError::ERR_HTTP_COOKIE_REJECTED);     # __Host- must not carry Domain
}

$test: "header_injection_and_ssrf_are_rejected" {
    $var: HttpClient client <- HttpClientBuilderOps::build(HttpClientBuilderOps::new())?;
    assert_eq(client.get("https://example.com/\r\nHost: evil").await.unwrap_err(), HttpClientError::ERR_HTTP_INVALID_URL);
    $var: HttpClient strict <- strict_server_client()?;                             # block_private_addresses = true
    assert_eq(strict.get("http://169.254.169.254/latest/meta-data/").await.unwrap_err(), HttpClientError::ERR_HTTP_SSRF_BLOCKED);
}

$test: "framing_cl_te_conflict_and_chunked" {
    assert_eq(decode_chunked(b"4\r\nWiki\r\n5\r\npedia\r\n0\r\n\r\n")?, b"Wikipedia");
    assert_eq(parse_response_strict(b"HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\nContent-Length: 4\r\n\r\n").unwrap_err(), HttpClientError::ERR_HTTP_PROTOCOL);
}

$test: "websocket_accept_key" {
    assert_eq(ws_accept_key("dGhlIHNhbXBsZSBub25jZQ=="), "s3pPLMBiTxaQ9kYGzzhZRbK+xOo=");
}

$bench: "httpx_mock_throughput" {
    $var: MockTransport mock <- MockTransport::new($lambda(&_req): HttpxResponse::bytes(200u16, b"pong"));
    $var: HttpxClient client <- HttpxClient::with_transport(mock);
    $var: HttpxResponse _ <- client.get("https://bench.local/ping")?;
}

$bench: "h2_multiplexed_get_1k_streams"(iterations: 20, warmup: 3) {
    $measure: [ "req_per_s", "p99_latency_ms", "streams_per_conn" ];
    $var: $list[$handle[Result[HttpResponse, HttpClientError]]] hs <- [];
    $for i in 0u32..1000u32 { hs.push(bench_client.get(bench_url_n(i))); }       # one TLS connection, up to min(peer MAX_CONCURRENT_STREAMS, 250) in flight
    join_all(hs).await;
}

$bench: "pool_lookup_and_header_encode"(iterations: 1_000_000, warmup: 10_000) {
    $measure: [ "ns_per_op", "allocs" ];
    black_box(bench_client.pool_stats());
    black_box(hpack_encode_request(&bench_req));
}
```

Platform notes: HTTP/1.x header scanning uses SIMD (SSE4.2 `pcmpestri`, AVX2/AVX-512 `vpcmpeqb`, ARM NEON/SVE2) to locate `\r\n` and `:`; HPACK Huffman decoding uses table-driven 8-bit lookups with AVX2 shuffles where available; TLS record AEAD uses AES-NI/VAES or ARMv8 crypto extensions ([`std-crypto-primitives-library.md`](../crypto/std-crypto-primitives-library.md)); decompression (gzip/zstd/brotli) is worker-pool offloaded for bodies above 64 KiB so the `$netpoller` stays latency-bound; none of the paths use GPU/TPU. Results are bit-identical across backends.

---

# 25. CROSS-LANGUAGE EQUIVALENCE & MIGRATION MAP

| Concept | Vetra (`$std::http` / `requests` / `httpx` / `curl_cffi`) | C (`libcurl`) | C++ (`cpr` / `Beast`) | Python (`requests` / `httpx` / `aiohttp`) | Rust (`reqwest` / `hyper`) | Java (`java.net.http` / `OkHttp` / Apache HC5) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Pooled client | `HttpClient`, `Session`, `HttpxClient` | `CURLM*` + `CURLSH*` | `cpr::Session` | `requests.Session`, `httpx.Client`, `aiohttp.ClientSession` | `reqwest::blocking::Client` | `HttpClient` / `OkHttpClient` / `CloseableHttpClient` |
| Async client | `AsyncClient`, `CurlCffiAsyncSession`, `HttpClient::execute` | `curl_multi_socket_action` | `Beast` async | `httpx.AsyncClient`, `aiohttp` | `reqwest::Client` | `HttpClient.sendAsync` / `OkHttp enqueue` |
| Retry & pool | `Retry`, `PoolManager`, `RetryPolicy`, `PoolConfig` | Custom / `CURLOPT_MAXCONNECTS` | Custom | `urllib3.Retry`, `PoolManager`, `TCPConnector(limit)` | `tower::retry`, `pool_max_idle_per_host` | `OkHttp` `RetryAndFollowUp`, `PoolingHttpClientConnectionManager` |
| Timeouts | `HttpTimeouts`, `HttpxTimeout`, `Urllib3Timeout` | `CURLOPT_CONNECTTIMEOUT`, `TIMEOUT`, `LOW_SPEED_*` | `cpr::Timeout` | `timeout=` / `Timeout` / `ClientTimeout` | `ClientBuilder::timeout/connect_timeout/read_timeout` | `HttpClient.connectTimeout`, `HttpRequest.timeout`, OkHttp `callTimeout` |
| Redirects | `RedirectPolicy` | `FOLLOWLOCATION`, `MAXREDIRS`, `POSTREDIR` | `cpr::Redirect` | `allow_redirects`, `follow_redirects`, `max_redirects` | `redirect::Policy` | `HttpClient.Redirect`, `followRedirects` |
| Proxy | `ProxyConfig` | `CURLOPT_PROXY*`, `NOPROXY` | `cpr::Proxies` | `proxies=`, `trust_env` | `Proxy::all/http/https`, `NoProxy` | `ProxySelector`, `Proxy` |
| Cookies | `CookieStore` | `COOKIEFILE/COOKIEJAR` | `cpr::Cookies` | `RequestsCookieJar`, `httpx.Cookies`, `CookieJar` | `reqwest::cookie::Jar` | `CookieHandler`, `CookieJar` |
| HSTS | `HstsStore` | `CURLOPT_HSTS` | N/A | N/A (browsers) | `reqwest` N/A | OkHttp N/A |
| HTTP cache | `HttpCache` | N/A | N/A | `cachecontrol`, `hishel` | `http-cache-reqwest` | OkHttp `Cache`, Apache `CachingHttpClient` |
| TLS pinning | `pinned_spki_sha256` | `CURLOPT_PINNEDPUBLICKEY` | N/A | `ssl.SSLContext` hooks | `rustls` verifier | `CertificatePinner` (OkHttp) |
| Interceptors | `Interceptor` | callbacks | N/A | transports/auth flows, event hooks | `reqwest-middleware` | OkHttp `Interceptor`, Apache `HttpRequestInterceptor` |
| Tracing | `HttpEventListener` | `CURLOPT_DEBUGFUNCTION`, `CURLINFO_*_TIME` | N/A | `aiohttp.TraceConfig` | `tracing` spans | OkHttp `EventListener` |
| TLS fingerprint | `CurlCffiSession(impersonate)` | `curl-impersonate` | N/A | `curl_cffi.Session` | `rquest` | N/A |
| HTTP/3 | `HttpVersionPolicy::PreferHttp3` | `CURL_HTTP_VERSION_3` | N/A | `httpx` (no), `aioquic` | `reqwest` (unstable h3) | OkHttp (no), JDK 24 `HttpClient` (no) |

Migration notes: `requests.get(url)` without a timeout hangs forever in CPython; the Vetra facade bounds it (pass `timeout=None` explicitly to opt out); `requests.post(url, json=obj)` -> `Body::Json` (set `Content-Type: application/json`, UTF-8, no ASCII-escape); `httpx.Client()` defaults (`follow_redirects=False`) are preserved in `$std::httpx` but the native client follows 10 redirects; `urllib3.PoolManager().request("POST", ...)` is *not* retried (`allowed_methods`); `aiohttp.ClientSession` maps to `HttpClient` with `PoolConfig::max_total = limit`; `OkHttp` interceptors map to `Interceptor` (application) while network interceptors have no equivalent (the chain runs once per logical call; use `HttpEventListener` for per-attempt events); `libcurl` `CURLOPT_SSL_VERIFYPEER = 0` has no one-line equivalent: use `VerifyMode::None` and accept the warning; `java.net.http` `HttpClient.Redirect.NORMAL` = `RedirectPolicy { allow_https_downgrade: false }`.

---

# 26. COMPLETE `$export` MANIFEST

```vetra
$export: {
    HttpVersion, HttpVersionPolicy, HttpMethod, Jitter, VerifyMode, ProxyKind, WsOpcode, SameSite, CacheLookup, Body, HttpEvent, MultipartSource,
    HttpTimeouts, RedirectPolicy, Backoff, RetryPolicy, PoolConfig, ProxyConfig, TlsClientConfig, HttpClientBuilder, HttpRequest, HttpTimings, TlsInfo, HttpResponse,
    SseEvent, PoolStats, Cookie, CookiePolicy, HstsEntry, HttpCacheConfig, DigestChallenge, MultipartPart, MultipartForm,
    Interceptor, NextHandler, HttpEventListener, Resolver, Connector, HttpTransportStream, TokenProvider,
    HttpClientBuilderOps, HttpClient, HttpResponseBody, WebSocketConn, CookieStore, HstsStore, HttpCache, DigestComputer, MultipartBuilder,
    RequestIdInterceptorImpl, RequestIdInterceptor, build_api_client, fetch_user, download_resumable,
    RequestsCodes, AuthBase, HTTPBasicAuth, HTTPDigestAuth, HTTPProxyAuth,
    RequestsCookieJar, Request, PreparedRequest, RequestsResponse, HTTPAdapter, Session,
    RequestsHooks, SessionExt, RequestsResponseExt,
    requests_request, requests_get, requests_post, requests_put, requests_patch, requests_delete, requests_head, requests_options,
    requests_dict_from_cookiejar, requests_cookiejar_from_dict, requests_get_netrc_auth, requests_get_environ_proxies, requests_should_bypass_proxies,
    requests_requote_uri, requests_parse_dict_header, requests_default_headers, requests_codes_name,
    HttpxURL, HttpxHeaders, QueryParams, HttpxCookies, HttpxLimits, HttpxTimeout, HttpxProxy,
    HttpxAuth, HttpxBasicAuth, HttpxDigestAuth, NetRCAuth, FunctionAuth,
    SyncByteStream, AsyncByteStream, BaseTransport, AsyncBaseTransport,
    HTTPTransport, AsyncHTTPTransport, MockTransport, WSGITransport, ASGITransport,
    HttpxRequest, HttpxResponse, HttpxClient, AsyncClient,
    HttpxEventHooks, HttpxMultipartField, HttpxResponseExt, HttpxClientExt, HttpxURLExt,
    httpx_request, httpx_get, httpx_post, httpx_put, httpx_patch, httpx_delete,
    Urllib3Timeout, Retry, BaseHTTPResponse, Urllib3HTTPResponse, RequestField,
    HTTPConnectionPool, HTTPSConnectionPool, PoolManager, ProxyManager,
    RetryExt, PoolManagerExt, Urllib3HTTPResponseExt, Urllib3Url,
    encode_multipart_formdata, make_headers, urllib3_disable_warnings, urllib3_proxy_from_url, urllib3_make_headers_basic,
    BrowserType, CurlOpt, CurlInfo, Ja3Fingerprint, Http2Settings, ExtraFp,
    CurlMime, CurlWebsocket, CurlCffiResponse, CurlCffiSession, CurlCffiAsyncSession, CurlCffiSessionExt,
    curl_requests_request, curl_requests_get, curl_requests_post, curl_ja3_from_client_hello,
    $state_http_pool_idle, $state_http_tls_fp_shaped, $state_http_inflight,
    $state_http_retry_backoff, $state_http_closed,
    http_client_pool_and_fingerprint_fsm,
    HttpClientError
};
```

---

# 27. CROSS-REFERENCES

- [`std-net-library.md`](std-net-library.md) - sockets, QUIC, DNS, `NetError`; [`std-net-library.md`](std-net-library.md) - SSH/NAPALM clients; [`std-net-library.md`](std-net-library.md) - scraping frameworks built on this client.
- [`std-crypto-secure-transport-library.md`](../crypto/std-crypto-secure-transport-library.md) - TLS contexts and verification; [`std-crypto-secure-transport-library.md`](../crypto/std-crypto-secure-transport-library.md) - chain validation, OCSP; [`std-crypto-advanced-schemes-library.md`](../crypto/std-crypto-advanced-schemes-library.md) - hybrid key exchange and the TLS 1.3 FSM.
- [`std-compress-library.md`](../core/std-compress-library.md) - gzip/deflate/brotli/zstd; [`std-file-json-jsonl-library.md`](../file/std-file-json-jsonl-library.md) - JSON bodies; [`std-file-text-markdown-library.md`](../file/std-file-text-markdown-library.md) - charset handling.
- [`network-engine.md`](../../engines/network-engine.md) - `$netpoller`, io_uring/IOCP/kqueue back-ends, SSRF screening; [`std-errors-library.md`](../core/std-errors-library.md) - legacy `E7201`-`E7204` structs and retry/circuit-breaker primitives; [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) section 8.

---

# 28. PYTHON `http.client` AND `http.cookiejar` GAPS (ADD-ONLY EXTENSION)

Names missing from the sections above. Status/method enums are defined in [`std-http-servers-library.md`](../core/std-http-servers-library.md) section 2. Timeouts are `Duration`.

## 28.1 `http.client`

| Python | Vetra | Signature | Notes |
| :--- | :--- | :--- | :--- |
| `HTTPConnection(host, port=None, timeout, source_address=None, blocksize=8192)` | `HttpConnection` (`$cls`) | `new(&str host, Option[uint16] port, Option[Duration] timeout, Option[SocketAddr] source, uint32 blocksize) -> Result[HttpConnection, HttpClientError]` | single-connection API under the pool |
| `HTTPSConnection(..., context, check_hostname)` | `HttpsConnection` | adds `Option[TlsContext] context` | |
| `connect()`, `close()` | `connect`, `close` | `() -> $handle[Result[$void, HttpClientError]]` / `() -> $void` | |
| `request(method, url, body=None, headers={}, *, encode_chunked=False)` | `request` | `(&str method, &str url, Option[HttpBody] body, HeaderMap headers, bool encode_chunked) -> $handle[Result[$void, HttpClientError]]` | `HttpBody = uint8[] \| Reader \| str` |
| `getresponse()` | `getresponse` | `() -> $handle[Result[HttpResponseHandle, HttpClientError]]` | `ERR_HTTP_RESPONSE_NOT_READY` order errors |
| `set_tunnel(host, port=None, headers=None)` | `set_tunnel` | `(&str host, Option[uint16] port, Option[HeaderMap] headers) -> Result[$void, HttpClientError]` | |
| `set_debuglevel(level)` | `set_debuglevel` | `(uint8 level) -> $void` | |
| `putrequest(method, url, skip_host=False, skip_accept_encoding=False)`, `putheader`, `endheaders(message_body=None, *, encode_chunked=False)`, `send(data)` | `putrequest`, `putheader`, `endheaders`, `send` | stepwise request API; `ERR_HTTP_CANNOT_SEND`, `ERR_HTTP_REQUEST_STATE` | |
| `auto_open`, `debuglevel`, `default_port`, `response_class`, `timeout`, `host`, `port`, `sock` | same fields | | |
| `HTTPResponse` | `HttpResponseHandle` | `read(Option[uint64] n)`, `read1`, `readinto`, `readinto1`, `readline`, `peek`, `fileno`, `getheader(name, default)`, `getheaders`, `get_url`, `geturl`, `getcode`, `info`, `isclosed` as `is_closed`, `status`, `reason`, `version`, `msg`, `headers`, `closed`, `chunked`, `length`, `will_close`, iteration, `__enter__/__exit__` | |
| `HTTPMessage` | `HttpMessage` | `get_all(name, failobj)`, `getallmatchingheaders`, and `HeaderMap` methods | |
| `parse_headers(fp, _class)` | `parse_headers` | `(&mut Reader fp) -> Result[HttpMessage, HttpClientError]` | caps `_MAXLINE` 65536, `_MAXHEADERS` 100 |
| `responses` | `RESPONSES` | `$map[uint16, str]` | |
| `HTTP_PORT`, `HTTPS_PORT` | `HTTP_PORT`, `HTTPS_PORT` | `uint16` 80, 443 | |
| status constants (`OK`, `NOT_FOUND`, ...; 3.5 and earlier export names) | `HTTP_STATUS_*` aliases of `HttpStatus` | | |
| `HTTPException`, `NotConnected`, `InvalidURL`, `UnknownProtocol`, `UnknownTransferEncoding`, `UnimplementedFileMode`, `IncompleteRead`, `ImproperConnectionState`, `CannotSendRequest`, `CannotSendHeader`, `ResponseNotReady`, `BadStatusLine`, `LineTooLong`, `RemoteDisconnected` | `ERR_HTTP_NOT_CONNECTED`, `ERR_HTTP_INVALID_URL`, `ERR_HTTP_UNKNOWN_PROTOCOL`, `ERR_HTTP_UNKNOWN_TRANSFER_ENCODING`, `ERR_HTTP_INCOMPLETE_READ` (carries `partial`, `expected`), `ERR_HTTP_IMPROPER_STATE`, `ERR_HTTP_CANNOT_SEND`, `ERR_HTTP_CANNOT_SEND_HEADER`, `ERR_HTTP_RESPONSE_NOT_READY`, `ERR_HTTP_BAD_STATUS_LINE`, `ERR_HTTP_LINE_TOO_LONG`, `ERR_HTTP_REMOTE_DISCONNECTED` | numbers PENDING; any already defined in section 10 are reused |

## 28.2 `http.cookiejar`

Existing `CookieStore`/`CookiePolicy` map onto the Python names; the Python-named surface is added as a facade.

| Python | Vetra | Signature | Notes |
| :--- | :--- | :--- | :--- |
| `CookieJar(policy=None)` | `CookieJar` | `new(Option[CookiePolicyDyn] policy)` | wraps `CookieStore` |
| `CookieJar.add_cookie_header(request)` | `add_cookie_header` | `(&mut HttpRequest r) -> $void` | |
| `extract_cookies(response, request)` | `extract_cookies` | `(&HttpResponse r, &HttpRequest q) -> $void` | |
| `set_policy(policy)`, `make_cookies(response, request)`, `set_cookie_if_ok(cookie, request)`, `set_cookie(cookie)`, `clear(domain, path, name)`, `clear_session_cookies()`, `clear_expired_cookies()`, `__iter__`, `__len__` | `set_policy`, `make_cookies`, `set_cookie_if_ok`, `set_cookie`, `clear`, `clear_session_cookies`, `clear_expired_cookies`, `iter`, `len` | `clear` errors `ERR_HTTP_COOKIE_NOT_FOUND` | |
| `FileCookieJar(filename=None, delayload=False, policy=None)` | `FileCookieJar` (`$trait`) | `filename`, `delayload`, `save(Option[&str] f, bool ignore_discard, bool ignore_expires)`, `load(...)`, `revert(...)` | `ERR_HTTP_COOKIE_FILE` |
| `MozillaCookieJar` | `MozillaCookieJar` | Netscape format (`from_netscape_file` exists); `header`, `magic_re` | |
| `LWPCookieJar` | `LwpCookieJar` | `Set-Cookie3` format; `as_lwp_str(ignore_discard, ignore_expires)` | |
| `LoadError` | `ERR_HTTP_COOKIE_LOAD` | | |
| `CookiePolicy` (base) | `CookiePolicyDyn` (`$trait`) | `set_ok(cookie, request)`, `return_ok(cookie, request)`, `domain_return_ok(domain, request)`, `path_return_ok(path, request)`, attributes `netscape`, `rfc2965`, `hide_cookie2` | existing struct `CookiePolicy` is the default policy data |
| `DefaultCookiePolicy(blocked_domains, allowed_domains, netscape, rfc2965, rfc2109_as_netscape, hide_cookie2, strict_domain, strict_rfc2965_unverifiable, strict_ns_unverifiable, strict_ns_domain, strict_ns_set_initial_dollar, strict_ns_set_path, secure_protocols, ...)` | `DefaultCookiePolicy` | `blocked_domains() -> str[]`, `set_blocked_domains`, `is_blocked(domain)`, `allowed_domains()`, `set_allowed_domains`, `is_not_allowed(domain)`, `DomainStrictNoDots`, `DomainStrictNonDomain`, `DomainRFC2965Match`, `DomainLiberal`, `DomainStrict` as `DOMAIN_STRICT_NO_DOTS`, `DOMAIN_STRICT_NON_DOMAIN`, `DOMAIN_RFC_MATCH`, `DOMAIN_LIBERAL`, `DOMAIN_STRICT` flag constants (`uint8`) | `rfc2965` default false |
| `Cookie(version, name, value, port, port_specified, domain, domain_specified, domain_initial_dot, path, path_specified, secure, expires, discard, comment, comment_url, rest, rfc2109=False)` | `Cookie` (`$struct`) | all fields; `has_nonstandard_attr`, `get_nonstandard_attr`, `set_nonstandard_attr`, `is_expired(Option[int64] now)` | |
| `time2isoz(t)`, `time2netscape(t)` | `time_to_isoz`, `time_to_netscape` | `(Option[int64] unix_secs) -> str` | |

## 28.3 New error names (add-only, numbers PENDING)

`ERR_HTTP_COOKIE_NOT_FOUND`, `ERR_HTTP_COOKIE_FILE`, `ERR_HTTP_COOKIE_LOAD`, plus the `ERR_HTTP_*` connection-state names in 18.1.

## 28.4 Test list

1. `HttpConnection` stepwise API order errors; `getresponse` before `request`; pipelined misuse.
2. Chunked request body with `encode_chunked`; `IncompleteRead` carries partial data.
3. `parse_headers` caps, folded headers.
4. `CookieJar` add/extract with `DefaultCookiePolicy` flags; each `DOMAIN_*` mode.
5. Mozilla and LWP save/load round trip, `ignore_discard`, `ignore_expires`, bad file.


## Additional source libraries: http client (add-only mapping rows)

Libraries of the same function that were not yet named in this document. Each maps to the existing public names of this module family; no new module is created.

| Source library | What it does | Vetra equivalent |
| :--- | :--- | :--- |
| `cpp-httplib` | single header http client and server | http client module and the http servers module |
| `ureq` | blocking http client for Rust | http client module (blocking calls) |
| `Retrofit` | typed http client from interfaces for Java | http client module typed endpoints (trait per api) |
| `axios` | promise based http client for JavaScript | http client module requests with interceptors (middleware list) |
| `undici` | fast http client for Node | http client module connection pool |

# 29. NETWORK INFRASTRUCTURE AUTOMATION AND SSH/NETCONF ($std::net::automation)

- **NOTE**: This specification defines **`$std::net::automation`**, **`$std::ssh`** (full Python `paramiko` SSH2/SFTP parity), **`$std::netmiko`** (multi-vendor CLI automation over SSH/Serial), **`$std::napalm`** (unified multi-vendor configuration transaction & getter API), **`$std::nornir`** (threaded inventory runner), **`$std::netconf`** (`ncclient` RPCs), and **`TextFsmTemplate`/`ScrapliDriver`/`IpNetwork`**, registered natively in **`$default`** (spec `#112`).
- **NOTE**: Reuses cryptographic primitives from [`$std::crypto`](../crypto/std-crypto-library.md), raw sockets from [`$std::net`](std-net-library.md), SSH/device exception types (`E7216`–`E7220`) from [`$std::errors`](../core/std-errors-library.md), and the multiplexed reactor / `$tier1_secure_sram` SSH key handling from [`network-engine.md`](../../engines/network-engine.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$const_time`, `$secure_zero`). Traditional dunder syntax is strictly forbidden.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

- **NOTE (round 2)**: execution classes and awaited-form signatures are defined at the head of section 4B (gap `R2-F4-02`); owned trait objects are written `$own dyn Trait` (gap `R2-F4-01`; no `Box[dyn]`); methods carry no explicit receiver (R3-1; `$cslf` in bodies). Errors: the legacy protocol structs `SSHException`..`NetconfRpcError` (`E7216`-`E7220`) plus the typed enum `NetAutoError` (section 7.1).

> **PENDING CONVENTION (R2-F4-01)**: owned trait-object notation (`$own dyn Trait`) replaces Rust's `Box[dyn Trait]`; conventions define `dyn Trait` but no owning spelling.

> **PENDING CONVENTION (R2-F4-02)**: awaited-form signatures for I/O methods of non-`Async*` classes (see section 4B header).

## 29.0 Sub-table of contents

30. Sub-module architecture; 2. paramiko SSH2/SFTP; 3. Netmiko and NAPALM; 4. Nornir, NETCONF, Scrapli, TextFSM, IP addressing; 4B. SSH2 protocol depth (algorithm policy, auth methods, certificates, forwarding, SFTP extensions); 4C. Netmiko/Scrapli/NAPALM/NETCONF/Nornir/TextFSM/ipaddress depth; 5. device-transaction FSM and `$export`; 6. worked example; 7. extended reference (7.1 `NetAutoError`, 7.2 security, 7.3 ownership, 7.4 edge cases, 7.5 platform, 7.6 migration, 7.7 tests, 7.8 links)

---

# 30. SUB-MODULE ARCHITECTURE

| Sub-Namespace | Python Equivalent | Primary Responsibilities | Memory Tier Binding |
| :--- | :--- | :--- | :--- |
| **`$std::ssh`** | `paramiko` | `SSHClient`, `AutoAddPolicy`/`RejectPolicy`/`WarningPolicy`, `RSAKey`/`Ed25519Key`/`ECDSAKey`, `SSHTransport`, `SSHChannel`, `SFTPClient`, `SSHAgent`, `ProxyCommand`, `SSHConfig` | `$vmem.$tier2_dram` / `$tier1_secure_sram` |
| **`$std::netmiko`** | `netmiko` | `ConnectHandler`, `BaseConnection`, `DevicePlatform` (Cisco IOS/XE/NX-OS/XR, Juniper, Arista), `SSHDetect`, `NetmikoFileTransfer`, `send_command`, `send_config_set`, TextFSM/Genie | `$vmem.$tier2_dram` |
| **`$std::napalm`** | `napalm` | `NetworkDriver`, `get_network_driver`, `get_facts`/`interfaces`/`bgp`/`lldp`/`arp`/`route_to`, `load_merge_candidate`, `load_replace_candidate`, `compare_config`, `commit_config`, `rollback` | `$vmem.$tier2_dram` |
| **`$std::nornir` / `$std::netconf`** | `nornir`, `ncclient`, `scrapli`, `textfsm`, `ipaddress` | `InitNornir`, `Inventory`, `AggregatedResult`, `NcclientManager` (`get_config`/`edit_config`/`validate`/`commit`), `ScrapliDriver`, `TextFsmTemplate`, `IpNetwork` | `$vmem.$tier2_dram` / `$routine` |

---

# 31. PYTHON `paramiko` SSH2 & SFTP PARITY (`$std::ssh`)

```vetra
$trait: MissingHostKeyPolicy {
    $fn:"missing_host_key"(&SSHClient client, str hostname, &ParamikoPKey key) -> Result[void, SSHException];
}

$cls: "AutoAddPolicy"  $impl MissingHostKeyPolicy { $static $method: "new"() -> AutoAddPolicy;  $mtd:"missing_host_key"(&SSHClient c, str h, &ParamikoPKey k) -> Result[void, SSHException]; }
$cls: "RejectPolicy"   $impl MissingHostKeyPolicy { $static $method: "new"() -> RejectPolicy;   $mtd:"missing_host_key"(&SSHClient c, str h, &ParamikoPKey k) -> Result[void, SSHException]; }
$cls: "WarningPolicy"  $impl MissingHostKeyPolicy { $static $method: "new"() -> WarningPolicy;  $mtd:"missing_host_key"(&SSHClient c, str h, &ParamikoPKey k) -> Result[void, SSHException]; }

$trait: ParamikoPKey {
    $fn:"get_name"() -> str;
    $fn:"get_bits"() -> u32;
    $fn:"get_fingerprint"() -> $buf[u8];
    $fn:"sign_ssh_data"[$const_time](&$buf[u8] data) -> $buf[u8];
    $fn:"verify_ssh_sig"(&$buf[u8] data, &$buf[u8] msg) -> bool;
}

$cls: "RSAKey"     $impl ParamikoPKey { $static $method: "from_private_key_file"(str filename, Option[str] password <- None) -> Result[RSAKey, SSHException]; $static $method: "generate"(u32 bits <- 4096u32) -> RSAKey; $mtd:"get_name"() -> str; $mtd:"get_bits"() -> u32; $mtd:"get_fingerprint"() -> $buf[u8]; $mtd:"sign_ssh_data"(&$buf[u8] d) -> $buf[u8]; $mtd:"verify_ssh_sig"(&$buf[u8] d, &$buf[u8] m) -> bool; }
$cls: "Ed25519Key" $impl ParamikoPKey { $static $method: "from_private_key_file"(str filename, Option[str] password <- None) -> Result[Ed25519Key, SSHException]; $mtd:"get_name"() -> str; $mtd:"get_bits"() -> u32; $mtd:"get_fingerprint"() -> $buf[u8]; $mtd:"sign_ssh_data"(&$buf[u8] d) -> $buf[u8]; $mtd:"verify_ssh_sig"(&$buf[u8] d, &$buf[u8] m) -> bool; }
$cls: "ECDSAKey"   $impl ParamikoPKey { $static $method: "from_private_key_file"(str filename, Option[str] password <- None) -> Result[ECDSAKey, SSHException]; $mtd:"get_name"() -> str; $mtd:"get_bits"() -> u32; $mtd:"get_fingerprint"() -> $buf[u8]; $mtd:"sign_ssh_data"(&$buf[u8] d) -> $buf[u8]; $mtd:"verify_ssh_sig"(&$buf[u8] d, &$buf[u8] m) -> bool; }
$cls: "DSSKey"     $impl ParamikoPKey { $static $method: "from_private_key_file"(str filename, Option[str] password <- None) -> Result[DSSKey, SSHException]; $mtd:"get_name"() -> str; $mtd:"get_bits"() -> u32; $mtd:"get_fingerprint"() -> $buf[u8]; $mtd:"sign_ssh_data"(&$buf[u8] d) -> $buf[u8]; $mtd:"verify_ssh_sig"(&$buf[u8] d, &$buf[u8] m) -> bool; }

$cls: "SSHAgent"     { $static $method: "new"() -> SSHAgent; $mtd:"get_keys"() -> $list[$own dyn ParamikoPKey]; $mtd:"close"() -> void; }
$cls: "HostKeys"     { $static $method: "new"(Option[str] filename <- None) -> HostKeys; $mtd:"load"(str filename) -> Result[void, SSHException]; $mtd:"add"(str hostname, str keytype, &dyn ParamikoPKey key) -> void; }
$cls: "SSHConfig"    { $static $method: "from_path"(str path) -> Result[SSHConfig, SSHException]; $mtd:"lookup"(str hostname) -> $dict[str, Any]; }
$cls: "ProxyCommand" { $static $method: "new"(str command_line) -> ProxyCommand; $mtd:"send"(&$buf[u8] content) -> usize; $mtd:"recv"(usize size) -> $buf[u8]; $mtd:"close"() -> void; }

$cls: "ChannelFile" {
    $mtd:"read"(Option[usize] size <- None) -> $buf[u8];
    $mtd:"readline"() -> str;
    $mtd:"write"(&$buf[u8] data) -> usize;
    $mtd:"close"() -> void;
}

$cls: "SSHChannel" {
    $mtd:"exec_command"(str command) -> Result[void, SSHException];
    $mtd:"invoke_shell"() -> Result[void, SSHException];
    $mtd:"get_pty"(str term <- "vt100", u32 width <- 80u32, u32 height <- 24u32) -> Result[void, SSHException];
    $mtd:"recv_ready"() -> bool;
    $mtd:"send_ready"() -> bool;
    $mtd:"recv"(usize nbytes) -> Result[$buf[u8], SSHException];
    $mtd:"send"(&$buf[u8] s) -> Result[usize, SSHException];
    $mtd:"sendall"(&$buf[u8] s) -> Result[void, SSHException];
    $mtd:"recv_exit_status"() -> i32;
    $mtd:"settimeout"(Option[f64] value) -> void;
    $mtd:"close"() -> void;
}

$cls: "SSHTransport" {
    $static $method: "new"(TcpStream sock) -> Result[SSHTransport, SSHException];
    $mtd:"start_client"() -> Result[void, SSHException];
    $mtd:"auth_publickey"(str username, &dyn ParamikoPKey key) -> Result[void, AuthenticationException];
    $mtd:"auth_password"[$const_time](str username, str password) -> Result[void, AuthenticationException];
    $mtd:"open_session"() -> Result[SSHChannel, SSHException];
    $mtd:"open_channel"(str kind, Option[SocketAddr] dest_addr <- None, Option[SocketAddr] src_addr <- None) -> Result[SSHChannel, SSHException];
    $mtd:"set_keepalive"(u32 interval_secs) -> void;
    $mtd:"close"() -> void;
}

$struct: SFTPAttributes { u64 st_size; u32 st_uid; u32 st_gid; u32 st_mode; i64 st_atime; i64 st_mtime; Option[str] filename; }
$cls: "SFTPFile" { $mtd:"read"(Option[usize] size <- None) -> $buf[u8]; $mtd:"write"(&$buf[u8] data) -> void; $mtd:"close"() -> void; }

$cls: "SFTPClient" {
    $static $method: "from_transport"(&mut SSHTransport t) -> Result[SFTPClient, SSHException];
    $mtd:"get"(str remotepath, str localpath) -> Result[void, SSHException];
    $mtd:"put"(str localpath, str remotepath) -> Result[SFTPAttributes, SSHException];
    $mtd:"open"(str filename, str mode <- "r") -> Result[SFTPFile, SSHException];
    $mtd:"listdir_attr"(str path <- ".") -> Result[$list[SFTPAttributes], SSHException];
    $mtd:"stat"(str path) -> Result[SFTPAttributes, SSHException];
    $mtd:"mkdir"(str path, u32 mode <- 511u32) -> Result[void, SSHException];
    $mtd:"remove"(str path) -> Result[void, SSHException];
    $mtd:"close"() -> void;
}

$cls: "SSHClient" {
    $static $method: "new"() -> SSHClient;
    $mtd:"set_missing_host_key_policy"($own dyn MissingHostKeyPolicy policy) -> void;
    $mtd:"load_system_host_keys"(Option[str] filename <- None) -> void;
    $mtd:"connect"(str hostname, u16 port <- 22u16, Option[str] username <- None, Option[str] password <- None, Option[$own dyn ParamikoPKey] pkey <- None, Option[str] key_filename <- None, Option[f64] timeout <- None, Option[ProxyCommand] sock <- None) -> Result[void, AuthenticationException];
    $mtd:"exec_command"(str command, Option[f64] timeout <- None, bool get_pty <- false) -> Result[(ChannelFile, ChannelFile, ChannelFile), SSHException];
    $mtd:"invoke_shell"(str term <- "vt100", u32 width <- 80u32, u32 height <- 24u32) -> Result[SSHChannel, SSHException];
    $mtd:"open_sftp"() -> Result[SFTPClient, SSHException];
    $mtd:"get_transport"() -> Option[&SSHTransport];
    $mtd:"close"() -> void;
}
```

---

# 32. NETMIKO & NAPALM MULTI-VENDOR DEVICE AUTOMATION (`$std::netmiko`, `$std::napalm`)

```vetra
# ==========================================
# A. Netmiko Multi-Vendor SSH Device Driver
# ==========================================
$enum: DevicePlatform {
    cisco_ios, cisco_xe, cisco_nxos, cisco_xr, cisco_asa,
    juniper_junos, arista_eos, paloalto_panos, fortinet, huawei, linux, autodetect
}

$cls: "BaseConnection" {
    $field: str host;
    $field: DevicePlatform device_type;
    $field: u16 port;
    $mtd:"find_prompt"() -> Result[str, NetmikoTimeoutException];
    $mtd:"enable"(str cmd <- "enable", str pattern <- "ssword") -> Result[void, NetmikoTimeoutException];
    $mtd:"exit_enable_mode"() -> void;
    $mtd:"check_config_mode"() -> bool;
    $mtd:"config_mode"() -> Result[str, NetmikoTimeoutException];
    $mtd:"exit_config_mode"() -> void;
    $mtd:"send_command"(str command_string, Option[str] expect_string <- None, f64 read_timeout <- 10.0, bool use_textfsm <- false, bool use_genie <- false, bool use_ttp <- false) -> Result[Any, NetmikoTimeoutException];
    $mtd:"send_command_timing"(str command_string, f64 delay_factor <- 1.0, f64 read_timeout <- 10.0) -> Result[str, NetmikoTimeoutException];
    $mtd:"send_multiline"(&$list[(str, str)] commands) -> Result[str, NetmikoTimeoutException];
    $mtd:"send_config_set"(&$list[str] config_commands, bool exit_config_mode <- true, bool enter_config_mode <- true) -> Result[str, NetmikoTimeoutException];
    $mtd:"send_config_from_file"(str config_file) -> Result[str, NetmikoTimeoutException];
    $mtd:"commit"(bool confirm <- false, Option[u32] confirm_delay <- None, str comment <- "") -> Result[str, NetmikoTimeoutException];
    $mtd:"save_config"(str cmd <- "write mem") -> Result[str, NetmikoTimeoutException];
    $mtd:"disconnect"() -> void;
}

$cls: "ConnectHandler" {
    $static $method: "connect"(DevicePlatform device_type, str host, str username, Option[str] password <- None, Option[str] secret <- None, u16 port <- 22u16, bool use_keys <- false, Option[str] key_file <- None, f64 timeout <- 100.0) -> Result[BaseConnection, NetmikoTimeoutException];
}

$cls: "SSHDetect" {
    $static $method: "new"(str host, str username, str password) -> Result[SSHDetect, NetmikoTimeoutException];
    $mtd:"autodetect"() -> Option[DevicePlatform];
}

$cls: "NetmikoFileTransfer" {
    $static $method: "file_transfer"(&mut BaseConnection ssh_conn, str source_file, str dest_file, str direction <- "put", bool verify_file <- true, bool overwrite_file <- false) -> Result[$dict[str, bool], SSHException];
}

$fn:"netmiko_redispatch"(&mut BaseConnection connection, DevicePlatform device_type, bool session_prep <- true) -> Result[void, NetmikoTimeoutException];

# ==========================================
# B. NAPALM Unified Network Device Abstraction & Transactional Config
# ==========================================
$struct: NapalmFacts { str hostname; str vendor; str model; str os_version; str serial_number; str fqdn; f64 uptime; $list[str] interface_list; }

$trait: NetworkDriver {
    $fn:"open"() -> Result[void, SSHException];
    $fn:"close"() -> void;
    $fn:"is_alive"() -> bool;
    $fn:"get_facts"() -> Result[NapalmFacts, SSHException];
    $fn:"get_interfaces"() -> Result[$dict[str, Any], SSHException];
    $fn:"get_interfaces_ip"() -> Result[$dict[str, Any], SSHException];
    $fn:"get_interfaces_counters"() -> Result[$dict[str, Any], SSHException];
    $fn:"get_lldp_neighbors"() -> Result[$dict[str, Any], SSHException];
    $fn:"get_lldp_neighbors_detail"() -> Result[$dict[str, Any], SSHException];
    $fn:"get_bgp_neighbors"() -> Result[$dict[str, Any], SSHException];
    $fn:"get_bgp_neighbors_detail"() -> Result[$dict[str, Any], SSHException];
    $fn:"get_arp_table"() -> Result[$list[$dict[str, Any]], SSHException];
    $fn:"get_mac_address_table"() -> Result[$list[$dict[str, Any]], SSHException];
    $fn:"get_route_to"(str destination <- "", str protocol <- "") -> Result[$dict[str, Any], SSHException];
    $fn:"get_environment"() -> Result[$dict[str, Any], SSHException];
    $fn:"get_optics"() -> Result[$dict[str, Any], SSHException];
    $fn:"get_vlans"() -> Result[$dict[str, Any], SSHException];
    $fn:"get_users"() -> Result[$dict[str, Any], SSHException];
    $fn:"get_config"(str retrieve <- "all", bool sanitized <- false) -> Result[$dict[str, str], SSHException];
    $fn:"ping"(str destination, u32 count <- 5u32) -> Result[$dict[str, Any], SSHException];
    $fn:"traceroute"(str destination) -> Result[$dict[str, Any], SSHException];
    $fn:"load_merge_candidate"(Option[str] filename <- None, Option[str] config <- None) -> Result[void, NapalmMergeConfigException];
    $fn:"load_replace_candidate"(Option[str] filename <- None, Option[str] config <- None) -> Result[void, NapalmMergeConfigException];
    $fn:"compare_config"() -> str;
    $fn:"commit_config"(str message <- "", bool revert_in_secs <- false) -> Result[void, NapalmMergeConfigException];
    $fn:"discard_config"() -> void;
    $fn:"rollback"() -> Result[void, NapalmMergeConfigException];
    $fn:"confirm_commit"() -> Result[void, NapalmMergeConfigException];
    $fn:"has_pending_commit"() -> bool;
    $fn:"compliance_report"(str validation_file) -> Result[$dict[str, Any], SSHException];
}

$cls: "IOSDriver"   $impl NetworkDriver { $static $method: "new"(str hostname, str username, str password, u32 timeout <- 60u32) -> IOSDriver; }
$cls: "EOSDriver"   $impl NetworkDriver { $static $method: "new"(str hostname, str username, str password, u32 timeout <- 60u32) -> EOSDriver; }
$cls: "NXOSDriver"  $impl NetworkDriver { $static $method: "new"(str hostname, str username, str password, u32 timeout <- 60u32) -> NXOSDriver; }
$cls: "JunosDriver" $impl NetworkDriver { $static $method: "new"(str hostname, str username, str password, u32 timeout <- 60u32) -> JunosDriver; }
$cls: "IOSXRDriver" $impl NetworkDriver { $static $method: "new"(str hostname, str username, str password, u32 timeout <- 60u32) -> IOSXRDriver; }

$fn:"get_network_driver"(str name) -> Result[$own dyn NetworkDriver, SSHException];
```

---

# 33. NORNIR, NETCONF (`ncclient`), SCRAPLI, TEXTFSM & IP ADDRESSING

```vetra
$cls: "IpNetwork" {
    $static $method: "parse"(str cidr) -> Result[IpNetwork, NetAutoError];
    $mtd:"hosts"() -> $list[str];
    $mtd:"subnets"(u8 new_prefix) -> $list[IpNetwork];
    $mtd:"overlaps"(&IpNetwork other) -> bool;
}

$cls: "TextFsmTemplate" {
    $static $method: "from_file"(str template_path) -> Result[TextFsmTemplate, TextFsmError];
    $mtd:"parse_text"(str raw_cli_output) -> $list[$dict[str, str]];   # list-valued fields: see parse_text_to_dicts
}

$cls: "NcclientManager" {
    $static $method: "connect"(str host, u16 port <- 830u16, str username <- "", str password <- "", bool hostkey_verify <- true) -> Result[NcclientManager, NetconfRpcError];
    $mtd:"get_config"(str source <- "running") -> Result[str, NetconfRpcError];
    $mtd:"edit_config"(str target, str config_xml) -> Result[str, NetconfRpcError];
    $mtd:"validate"(str source <- "candidate") -> Result[str, NetconfRpcError];
    $mtd:"commit"(bool confirmed <- false, u32 timeout <- 600u32) -> Result[str, NetconfRpcError];
    $mtd:"lock"(str target <- "candidate") -> Result[void, NetconfRpcError];
    $mtd:"unlock"(str target <- "candidate") -> Result[void, NetconfRpcError];
    $mtd:"close_session"() -> void;
}

$cls: "ScrapliDriver" {
    $static $method: "new"(str host, str auth_username, str auth_password, str platform) -> ScrapliDriver;
    $mtd:"open"() -> Result[void, SSHException];
    $mtd:"send_command"(str command) -> Result[str, NetmikoTimeoutException];
    $mtd:"send_configs"(&$list[str] configs) -> Result[str, NetmikoTimeoutException];
    $mtd:"close"() -> void;
}

$cls: "NornirHost"       { $field: str name; $field: str hostname; $field: str platform; $field: $dict[str, Any] data; }
$cls: "NornirInventory"  { $field: $dict[str, NornirHost] hosts; $mtd:"filter"(&$dict[str, Any] criteria) -> NornirInventory; }
$cls: "NornirResult"     { $field: NornirHost host; $field: Any result; $field: bool failed; $field: bool changed; }
$cls: "AggregatedResult" { $field: $dict[str, NornirResult] results; $mtd:"failed_hosts"() -> $dict[str, NornirResult]; }
$cls: "NornirRunner"     {
    $static $method: "init"(str config_file <- "config.yaml", u32 num_workers <- 20u32) -> Result[NornirRunner, SSHException];
    $mtd:"run"(fn(&NornirHost) -> NornirResult task) -> AggregatedResult;
}
```

---

# 33B. SSH2 PROTOCOL DEPTH: ALGORITHM POLICY, AUTHENTICATION METHODS, CERTIFICATES, FORWARDING & SFTP EXTENSIONS (`$std::ssh`)

Execution classes for sections 2-4C: every operation that touches a socket, pipe, serial line, SFTP handle or NETCONF session is **ASYNC** (`$handle[Result[T, E]]`, completion via `$intr_cycle` of the network reactor); the non-`Async*` class bodies of this file are written in **awaited form** (gap `R2-F4-02`: a `conn.send_command(...)` in a `$async $fn` is `conn.send_command(...).await?`; the routine parks, the OS thread does not). **COMPUTE**: key parsing and fingerprinting, `sign_ssh_data`/`verify_ssh_sig` (constant-time, `$const_time`), `TextFsmTemplate.parse_text`, `IpNetwork.*`, `SSHConfig.lookup`, `NapalmFacts` normalisation, inventory filtering. **SYNC-GATE**: only the constant-time zeroization of password/key buffers (`$secure_zero`) after authentication and on `$drop`.

```vetra
# ---------- algorithm policy (RFC 4253 section 7, RFC 8308 ext-info, OpenSSH extensions) ----------
$struct: SshAlgorithmPolicy {
    $list[str] kex;                 # default: "curve25519-sha256", "sntrup761x25519-sha512@openssh.com", "ecdh-sha2-nistp256", "ecdh-sha2-nistp384", "ecdh-sha2-nistp521", "diffie-hellman-group-exchange-sha256", "diffie-hellman-group16-sha512", "diffie-hellman-group14-sha256"
    $list[str] host_key;            # default: "ssh-ed25519", "ecdsa-sha2-nistp256/384/521", "rsa-sha2-512", "rsa-sha2-256", "sk-ssh-ed25519@openssh.com", "ssh-ed25519-cert-v01@openssh.com"
    $list[str] ciphers;             # default: "chacha20-poly1305@openssh.com", "aes256-gcm@openssh.com", "aes128-gcm@openssh.com", "aes256-ctr", "aes192-ctr", "aes128-ctr"
    $list[str] macs;                # default (only for non-AEAD ciphers): "hmac-sha2-512-etm@openssh.com", "hmac-sha2-256-etm@openssh.com"
    $list[str] compression;         # default ["none", "zlib@openssh.com"]
    bool strict_kex;                # default true: "kex-strict-c-v00@openssh.com" (Terrapin mitigation: sequence-number reset on NEWKEYS, no unexpected messages during KEX)
    bool allow_legacy;              # default false: enables diffie-hellman-group1-sha1, group14-sha1, ssh-rsa (SHA-1), ssh-dss, 3des-cbc, aes*-cbc, hmac-sha1, hmac-md5 for old network gear
    u32  rekey_bytes;               # default 1 GiB for AEAD/CTR (RFC 4253 section 9 suggests 1 GB), 64 MiB for 64-bit-block ciphers
    f64  rekey_seconds;             # default 3600.0
    u32  min_rsa_bits;              # default 2048 (3072 for FIPS profile)
}
$fn:"ssh_fips_policy"() -> SshAlgorithmPolicy;       # aes-gcm/ctr + hmac-sha2 + ecdh/rsa-sha2 only, RSA >= 3072; no chacha20, no ed25519 unless allowed by the active FIPS module profile

$struct: SshConnectOptions {
    str hostname;  u16 port;  Option[str] username;
    Option[str] password;  Option[$own dyn ParamikoPKey] pkey;  Option[str] key_filename;  Option[str] passphrase;
    bool allow_agent;               # default true: use SSH_AUTH_SOCK / Pageant / Windows OpenSSH pipe
    bool look_for_keys;             # default true: ~/.ssh/id_ed25519, id_ecdsa, id_rsa (never id_dsa unless allow_legacy)
    bool gss_auth;                  # Kerberos GSSAPI (RFC 4462) incl. delegation flag below
    bool gss_deleg_creds;
    Option[f64] timeout;            # TCP connect
    Option[f64] banner_timeout;     # default 15.0
    Option[f64] auth_timeout;       # default 30.0
    Option[f64] channel_timeout;    # default 100.0 for open_session
    Option[ProxyCommand] sock;      # ProxyCommand / ProxyJump socket
    Option[$list[SshJumpHost]] proxy_jump;
    SshAlgorithmPolicy algorithms;
    Option[$list[str]] disabled_algorithms;     # paramiko-compatible per-category switch-off
    u32 keepalive_interval_s;       # 0 = off
    u32 keepalive_count_max;        # default 3: connection declared dead after 3 unanswered global requests
    bool compress;
    Option[str] known_hosts_file;
    SshHostKeyPolicyKind host_key_policy;       # default Reject
}
$enum: SshHostKeyPolicyKind { Reject, Warning, AutoAdd, TrustOnFirstUseWithPin }
$struct: SshJumpHost { str hostname; u16 port; str username; Option[str] key_filename; }

# ---------- authentication methods (RFC 4252, 4256, 4462, OpenSSH certs and FIDO) ----------
$enum: SshAuthMethod { None, Password, PublicKey, KeyboardInteractive, HostBased, GssApiWithMic, GssApiKeyex }
$struct: SshInteractivePrompt { str name; str instructions; $list[(str, bool)] prompts; }       # (text, echo)
$trait: SshInteractiveHandler { $fn:"respond"(SshInteractivePrompt p) -> Result[$list[str], AuthenticationException]; }
$cls: "SshAuthExtras" {
    $mtd:"auth_none"(str username) -> Result[$list[SshAuthMethod], AuthenticationException];     # probe: server's remaining methods
    $mtd:"auth_interactive"(str username, &mut dyn SshInteractiveHandler h) -> Result[void, AuthenticationException];
    $mtd:"auth_gssapi_with_mic"(str username, str gss_host, bool deleg) -> Result[void, AuthenticationException];
    $mtd:"auth_publickey_cert"(str username, &dyn ParamikoPKey key, &SshCertificate cert) -> Result[void, AuthenticationException];
    $mtd:"auth_agent"(str username) -> Result[void, AuthenticationException];                    # tries each agent key
    $mtd:"auth_multi"(str username, &$list[SshAuthMethod] required_sequence) -> Result[void, AuthenticationException];   # AuthenticationMethods "publickey,password" partial success
    $mtd:"remaining_methods"() -> $list[SshAuthMethod];
    $mtd:"is_authenticated"() -> bool;
    $mtd:"get_username"() -> Option[str];
}
$cls: "SshCertificate" {                                                           # OpenSSH user/host certificate (*-cert-v01@openssh.com)
    $static $method: "parse"(&$buf[u8] blob) -> Result[SshCertificate, SSHException];
    $mtd:"key_id"() -> str;   $mtd:"serial"() -> u64;   $mtd:"is_host_cert"() -> bool;
    $mtd:"valid_principals"() -> $list[str];
    $mtd:"valid_after"() -> u64;   $mtd:"valid_before"() -> u64;
    $mtd:"critical_options"() -> $dict[str, str];   $mtd:"extensions"() -> $dict[str, str];
    $mtd:"verify_signed_by"(&dyn ParamikoPKey ca_key) -> bool;
}
$cls: "SkEd25519Key" $impl ParamikoPKey {                                           # FIDO2 resident / non-resident key; signing touches the authenticator
    $static $method: "from_private_key_file"(str filename, Option[str] passphrase <- None) -> Result[SkEd25519Key, SSHException];
    $mtd:"get_name"() -> str;  $mtd:"get_bits"() -> u32;  $mtd:"get_fingerprint"() -> $buf[u8];  $mtd:"sign_ssh_data"(&$buf[u8] d) -> $buf[u8];  $mtd:"verify_ssh_sig"(&$buf[u8] d, &$buf[u8] m) -> bool;
}
$cls: "SshKeyIo" {
    $static $method: "load_openssh_private"(&$buf[u8] pem, Option[str] passphrase) -> Result[$own dyn ParamikoPKey, SSHException];   # "openssh-key-v1", bcrypt_pbkdf + aes256-ctr/chacha20; PKCS#8 and PKCS#1 PEM, PuTTY .ppk v3
    $static $method: "load_public"(str authorized_keys_line) -> Result[$own dyn ParamikoPKey, SSHException];
    $static $method: "export_openssh_private"(&dyn ParamikoPKey k, Option[str] passphrase, u32 bcrypt_rounds <- 16u32) -> Result[$buf[u8], SSHException];
    $static $method: "fingerprint_sha256"(&dyn ParamikoPKey k) -> str;           # "SHA256:" + unpadded base64
    $static $method: "fingerprint_md5"(&dyn ParamikoPKey k) -> str;              # legacy display only
    $static $method: "generate_ed25519"() -> Ed25519Key;
    $static $method: "generate_ecdsa"(u16 curve_bits <- 256u16) -> ECDSAKey;
}
$cls: "KnownHosts" {                                                              # OpenSSH known_hosts: hashed hosts (|1|salt|hash), [host]:port, wildcards, @cert-authority, @revoked
    $static $method: "load"(str path) -> Result[KnownHosts, SSHException];
    $mtd:"check"(str hostname, u16 port, &dyn ParamikoPKey key) -> SshHostKeyCheck;
    $mtd:"add"(str hostname, u16 port, &dyn ParamikoPKey key, bool hash_hostname <- true) -> void;
    $async $mtd:"save_atomic"(str path) -> Result[void, AnyError];
}
$enum: SshHostKeyCheck { Match, Unknown, Mismatch, Revoked, CaTrusted }

# ---------- client/transport additions ----------
$cls: "SSHClientExtras" {
    $async $mtd:"connect_with"(SshConnectOptions opts) -> Result[void, AuthenticationException];       # full option form of SSHClient.connect
    $mtd:"load_host_keys_from"(&KnownHosts kh) -> Result[void, SSHException];
    $mtd:"save_host_keys"(str filename) -> Result[void, SSHException];
    $mtd:"set_algorithm_policy"(SshAlgorithmPolicy p) -> void;
    $mtd:"exec_command_collect"(str command, Option[f64] timeout <- None, usize max_output_bytes <- 67108864usize) -> Result[(i32, $buf[u8], $buf[u8]), SSHException];   # (exit status, stdout, stderr)
}
$cls: "SSHTransportExtras" {
    $mtd:"negotiated_kex"() -> str;   $mtd:"negotiated_cipher"() -> str;   $mtd:"negotiated_mac"() -> Option[str];
    $mtd:"negotiated_host_key_algorithm"() -> str;   $mtd:"remote_version"() -> str;   $mtd:"server_extensions"() -> $list[str];
    $mtd:"rekey_now"() -> Result[void, SSHException];
    $mtd:"bytes_since_rekey"() -> u64;
    $mtd:"get_banner"() -> Option[str];
}

# ---------- channels, forwarding, agent forwarding, window ----------
$cls: "SshForwarding" {
    $async $mtd:"open_direct_tcpip"(str dest_host, u16 dest_port, str src_host, u16 src_port) -> Result[SSHChannel, SSHException];     # ssh -L
    $async $mtd:"request_remote_forward"(str bind_addr, u16 bind_port, fn(SSHChannel, SocketAddr) -> void on_connection) -> Result[u16, SSHException];   # ssh -R, returns the bound port (0 = server picks)
    $async $mtd:"cancel_remote_forward"(str bind_addr, u16 bind_port) -> Result[void, SSHException];
    $async $mtd:"open_direct_streamlocal"(str socket_path) -> Result[SSHChannel, SSHException];                                              # direct-streamlocal@openssh.com
    $async $mtd:"request_agent_forwarding"(&mut SSHChannel ch) -> Result[void, SSHException];                                                  # default off; refuses when the agent has confirm-constrained keys
    $async $mtd:"request_x11"(&mut SSHChannel ch, u32 screen <- 0u32) -> Result[void, SSHException];                                          # N-A on headless targets: returns ERR_NETAUTO_FORWARD_REFUSED
    $async $mtd:"serve_socks5"(SocketAddr listen) -> Result[SocksForwarder, SSHException];                                                     # ssh -D
}
$cls: "SocksForwarder" { $mtd:"local_addr"() -> SocketAddr; $async $mtd:"close"() -> void; }
$struct: SshChannelParams { u32 window_size; u32 max_packet_size; }                  # defaults 2 MiB / 32 KiB (OpenSSH-like); windows adjust at half-consumed
$cls: "SSHChannelExtras" {
    $mtd:"resize_pty"(u32 width, u32 height, u32 px_width <- 0u32, u32 px_height <- 0u32) -> Result[void, SSHException];
    $mtd:"send_stderr"(&$buf[u8] s) -> Result[usize, SSHException];
    $mtd:"recv_stderr"(usize nbytes) -> Result[$buf[u8], SSHException];
    $mtd:"recv_exit_signal"() -> Option[(str, bool, str)];                  # (signal name, core dumped, message)
    $mtd:"set_environment_variable"(str name, str value) -> Result[void, SSHException];       # honoured only if server AcceptEnv allows
    $mtd:"shutdown_write"() -> Result[void, SSHException];                                      # EOF
    $mtd:"request_subsystem"(str name) -> Result[void, SSHException];                        # "sftp", "netconf"
    $mtd:"send_break"(u32 length_ms) -> Result[void, SSHException];
    $mtd:"exit_status_ready"() -> bool;
    $mtd:"closed"() -> bool;
}

# ---------- SFTP depth (draft-ietf-secsh-filexfer-02, protocol v3, OpenSSH extensions) ----------
$enum: SftpStatus : u32 { Ok = 0, Eof = 1, NoSuchFile = 2, PermissionDenied = 3, Failure = 4, BadMessage = 5, NoConnection = 6, ConnectionLost = 7, OpUnsupported = 8 }
$struct: SftpLimits { u64 packet_length; u64 read_length; u64 write_length; u64 open_handles; }            # "limits@openssh.com"
$struct: SftpStatVfs { u64 bsize; u64 frsize; u64 blocks; u64 bfree; u64 bavail; u64 files; u64 ffree; u64 favail; u64 namemax; u64 flag; }
$cls: "SFTPClientExtras" {
    $mtd:"rename"(str oldpath, str newpath) -> Result[void, SSHException];                       # fails if newpath exists
    $mtd:"posix_rename"(str oldpath, str newpath) -> Result[void, SSHException];                 # "posix-rename@openssh.com": atomic overwrite; ERR_NETAUTO_SFTP if extension absent
    $mtd:"chmod"(str path, u32 mode) -> Result[void, SSHException];
    $mtd:"chown"(str path, u32 uid, u32 gid) -> Result[void, SSHException];
    $mtd:"utime"(str path, Option[(i64, i64)] times) -> Result[void, SSHException];
    $mtd:"truncate"(str path, u64 size) -> Result[void, SSHException];
    $mtd:"symlink"(str source, str dest) -> Result[void, SSHException];
    $mtd:"readlink"(str path) -> Result[str, SSHException];
    $mtd:"normalize"(str path) -> Result[str, SSHException];                                     # realpath
    $mtd:"lstat"(str path) -> Result[SFTPAttributes, SSHException];
    $mtd:"rmdir"(str path) -> Result[void, SSHException];
    $mtd:"listdir"(str path <- ".") -> Result[$list[str], SSHException];
    $mtd:"chdir"(Option[str] path) -> Result[void, SSHException];
    $mtd:"getcwd"() -> Option[str];
    $mtd:"getfo"(str remotepath, $own dyn $std::io::Writer sink, Option[fn(u64, u64) -> void] callback <- None, bool prefetch <- true, Option[u32] max_concurrent_prefetch_requests <- None) -> Result[u64, SSHException];
    $mtd:"putfo"($own dyn $std::io::Reader src, str remotepath, Option[u64] file_size <- None, Option[fn(u64, u64) -> void] callback <- None, bool confirm <- true) -> Result[SFTPAttributes, SSHException];
    $mtd:"hardlink"(str oldpath, str newpath) -> Result[void, SSHException];                      # "hardlink@openssh.com"
    $mtd:"statvfs"(str path) -> Result[SftpStatVfs, SSHException];                               # "statvfs@openssh.com"
    $mtd:"fsync"(&SFTPFile f) -> Result[void, SSHException];                                     # "fsync@openssh.com"; SYNC-GATE-equivalent durability fence on the server
    $mtd:"limits"() -> Result[SftpLimits, SSHException];
    $mtd:"set_pipeline_depth"(u32 outstanding_requests) -> void;                                  # default 64 outstanding 32 KiB reads/writes (window-limited)
}
$cls: "SFTPFileExtras" {
    $mtd:"seek"(i64 offset, u8 whence <- 0u8) -> Result[u64, SSHException];
    $mtd:"tell"() -> u64;
    $mtd:"prefetch"(Option[u64] file_size <- None, Option[u32] max_concurrent <- None) -> void;
    $mtd:"readv"(&$list[(u64, u32)] chunks) -> Result[$list[$buf[u8]], SSHException];
    $mtd:"flush"() -> Result[void, SSHException];
    $mtd:"stat"() -> Result[SFTPAttributes, SSHException];
    $mtd:"truncate"(u64 size) -> Result[void, SSHException];
    $mtd:"check"(str hash_algorithm, u64 offset <- 0u64, u64 length <- 0u64, u32 block_size <- 0u32) -> Result[$buf[u8], SSHException];   # check-file extension
}
$cls: "SftpErrorMap" { $static $method: "from_status"(SftpStatus st, str message) -> SSHException; }        # NoSuchFile -> ERR_NETAUTO_SFTP with errno ENOENT, PermissionDenied -> EACCES, ...
```

Table (SFTP status -> mapping): `NoSuchFile` -> `ENOENT`; `PermissionDenied` -> `EACCES`; `Eof` -> end of read (not an error); `OpUnsupported` -> `ENOTSUP` (extension absent); `ConnectionLost`/`NoConnection` -> `ERR_NETAUTO_CHANNEL_CLOSED`; `Failure` -> generic with server text; `BadMessage` -> `ERR_NETAUTO_PROTOCOL_VIOLATION`.

---

# 33C. NETMIKO/SCRAPLI/NAPALM/NETCONF/NORNIR/TEXTFSM/IP-ADDRESSING DEPTH

```vetra
# ---------- Netmiko: full platform list, options, transports ----------
$enum: DevicePlatformExt {
    cisco_s300, cisco_wlc, cisco_ftd, cisco_viptela, cisco_xe_sdwan, aruba_os, aruba_osswitch, avaya_ers, avaya_vsp,
    brocade_fos, brocade_netiron, brocade_vdx, checkpoint_gaia, dell_force10, dell_os10, dell_os9, dell_powerconnect,
    extreme_exos, extreme_netiron, extreme_slx, f5_ltm, f5_tmsh, f5_linux, hp_comware, hp_procurve, huawei_vrp, huawei_smartax,
    juniper_screenos, mikrotik_routeros, mikrotik_switchos, mellanox_mlnxos, nokia_sros, nokia_srl, ubiquiti_edge, ubiquiti_edgeswitch,
    vyos, yamaha, zyxel_os, cumulus_linux, sonic, ruijie_os, ciena_saos, alcatel_aos, alcatel_sros, adtran_os, cdot_cros, netgear_prosafe
}
$enum: NetmikoTransportKind { Ssh, Telnet, Serial }                                  # Telnet requires `allow_insecure_transport: true`; refuses otherwise
$struct: NetmikoOptions {
    NetmikoTransportKind transport;  bool allow_insecure_transport;
    f64 conn_timeout;  f64 auth_timeout;  f64 banner_timeout;  f64 blocking_timeout;  f64 session_timeout;      # defaults 10, 10, 15, 20, 60
    f64 global_delay_factor;  bool fast_cli;                                      # fast_cli default true in v4: delay factor 0.1
    bool session_log_enabled;  bool session_log_record_writes;  $list[str] session_log_redact;              # secrets are masked by redact patterns (enable password, community strings)
    Option[str] ssh_config_file;  bool use_keys;  bool allow_agent;  Option[str] key_file;  Option[str] pass_phrase;
    bool disable_sha2_fix;  Option[str] serial_settings;                           # "9600 8N1" etc.
    bool auto_connect;  bool keepalive;
}
$cls: "BaseConnectionExtras" {
    $mtd:"read_until_pattern"(str pattern, f64 read_timeout <- 10.0, bool re_flags_ignorecase <- false) -> Result[str, NetmikoTimeoutException];
    $mtd:"read_until_prompt"(f64 read_timeout <- 10.0) -> Result[str, NetmikoTimeoutException];
    $mtd:"read_channel"() -> str;
    $mtd:"write_channel"(str out) -> void;
    $mtd:"send_command_expect"(str command_string, Option[str] expect_string <- None) -> Result[str, NetmikoTimeoutException];    # alias of send_command
    $mtd:"strip_prompt"(str output) -> str;
    $mtd:"strip_command"(str command, str output) -> str;
    $mtd:"normalize_linefeeds"(str output) -> str;
    $mtd:"set_terminal_width"(u32 columns <- 511u32) -> Result[void, NetmikoTimeoutException];
    $mtd:"disable_paging"() -> Result[void, NetmikoTimeoutException];        # "terminal length 0", "set cli screen-length 0", "terminal pager 0", ... per platform
    $mtd:"set_base_prompt"() -> Result[str, NetmikoTimeoutException];
    $mtd:"check_enable_mode"() -> bool;
    $mtd:"is_alive"() -> bool;
    $mtd:"remote_conn_close"() -> void;
    $mtd:"run_ttp"(str command, str template) -> Result[Any, TextFsmError];
}
$cls: "NetmikoCiscoFileTransfer" {
    $static $method: "verify"(&mut BaseConnection ssh_conn, str source_file, str dest_file, str file_system <- "flash:", str hash <- "md5") -> Result[bool, SSHException];        # `verify /md5` on the device vs local digest
    $static $method: "disk_space"(&mut BaseConnection ssh_conn, str file_system, u64 needed) -> Result[bool, SSHException];
}

# ---------- Scrapli ----------
$enum: ScrapliTransportKind { System, Native, Telnet, Asyncssh, Serial }                # System = OpenSSH client subprocess with PTY (needs `$proc`); Native = $std::ssh
$struct: ScrapliPrivilegeLevel { str name; str pattern; Option[str] previous_priv; Option[str] deescalate; Option[str] escalate; bool escalate_auth; Option[str] escalate_prompt; }
$cls: "ScrapliChannel" {
    $mtd:"send_input"(str channel_input, bool strip_prompt <- true, bool eager <- false, f64 timeout_ops <- 30.0) -> Result[str, NetmikoTimeoutException];
    $mtd:"send_input_and_read"(str channel_input, f64 timeout_ops <- 30.0) -> Result[str, NetmikoTimeoutException];
    $mtd:"send_inputs_interact"(&$list[(str, str, bool)] events, f64 timeout_ops <- 30.0) -> Result[str, NetmikoTimeoutException];     # (input, expected prompt, hidden response)
    $mtd:"get_prompt"() -> Result[str, NetmikoTimeoutException];
}
$cls: "ScrapliNetworkDriverExtras" {
    $mtd:"acquire_priv"(str target_priv) -> Result[void, SSHException];
    $mtd:"get_prompt"() -> Result[str, NetmikoTimeoutException];
    $mtd:"send_commands"(&$list[str] commands, bool stop_on_failed <- false) -> Result[$list[ScrapliResponse], NetmikoTimeoutException];
    $mtd:"send_config"(str config, bool stop_on_failed <- false) -> Result[ScrapliResponse, NetmikoTimeoutException];
    $mtd:"send_interactive"(&$list[(str, str, bool)] events) -> Result[ScrapliResponse, NetmikoTimeoutException];
    $mtd:"textfsm_parse_output"(&ScrapliResponse r, str template_path) -> Result[$list[$dict[str, str]], TextFsmError];
    $mtd:"register_priv_level"(ScrapliPrivilegeLevel lvl) -> void;
}
$struct: ScrapliResponse { str host; str channel_input; str raw_result; str result; f64 elapsed_s; bool failed; $list[str] failed_when_contains; }

# ---------- NAPALM remaining getters, exceptions and validation ----------
$cls: "NetworkDriverExtras" {
    $mtd:"get_ntp_peers"() -> Result[$dict[str, Any], SSHException];
    $mtd:"get_ntp_servers"() -> Result[$dict[str, Any], SSHException];
    $mtd:"get_ntp_stats"() -> Result[$list[$dict[str, Any]], SSHException];
    $mtd:"get_snmp_information"() -> Result[$dict[str, Any], SSHException];
    $mtd:"get_network_instances"(str name <- "") -> Result[$dict[str, Any], SSHException];
    $mtd:"get_firewall_policies"() -> Result[$dict[str, Any], SSHException];
    $mtd:"get_ipv6_neighbors_table"() -> Result[$list[$dict[str, Any]], SSHException];
    $mtd:"get_probes_config"() -> Result[$dict[str, Any], SSHException];
    $mtd:"get_probes_results"() -> Result[$dict[str, Any], SSHException];
    $mtd:"get_bgp_config"(str group <- "", str neighbor <- "") -> Result[$dict[str, Any], SSHException];
    $mtd:"cli"(&$list[str] commands, bool encoding_text <- true) -> Result[$dict[str, str], SSHException];
    $mtd:"device_config_lock"() -> Result[void, NapalmMergeConfigException];
    $mtd:"load_template"(str template_name, &$dict[str, Any] vars) -> Result[void, NapalmMergeConfigException];       # Jinja2-class templates rendered by $std::template
    $mtd:"commit_confirm_timeout_s"() -> u32;
    $mtd:"validate"(&$dict[str, Any] validation_source) -> Result[$dict[str, Any], SSHException];                         # napalm.base.validate semantics: complies bool + per-getter diff
}
$struct: NapalmValidation { bool complies; $dict[str, Any] skipped; $dict[str, Any] results; }
$enum: NapalmFailureClass { ConnectionException, ConnectionClosedException, ReplaceConfigException, MergeConfigException, CommitConfirmException, CommandErrorException, LockError, UnlockError, ModuleImportError }    # classification only: mapped onto E7216..E7220 structs + NetAutoError

# ---------- NETCONF depth (RFC 6241, 6242, 5277, 8526, 7950 capabilities) ----------
$enum: NetconfFraming { Base10 = 0, Base11 = 1 }                                       # "]]>]]>" vs chunked; negotiated from <hello> capabilities
$struct: NetconfCapabilities {
    $list[str] server;  $list[str] client;
    bool candidate;  bool writable_running;  bool validate_1_1;  bool confirmed_commit_1_1;  bool rollback_on_error;  bool startup;  bool url;  bool xpath;  bool notification;  bool interleave;  bool with_defaults;
    NetconfFraming framing;
}
$cls: "NcclientManagerExtras" {
    $mtd:"server_capabilities"() -> NetconfCapabilities;
    $mtd:"get"(Option[str] filter_xml <- None, Option[str] filter_type <- None, Option[str] with_defaults <- None) -> Result[str, NetconfRpcError];
    $mtd:"get_schema"(str identifier, Option[str] version <- None, Option[str] format <- None) -> Result[str, NetconfRpcError];      # ietf-netconf-monitoring
    $mtd:"copy_config"(str source, str target) -> Result[str, NetconfRpcError];
    $mtd:"delete_config"(str target) -> Result[str, NetconfRpcError];
    $mtd:"discard_changes"() -> Result[str, NetconfRpcError];
    $mtd:"cancel_commit"(Option[str] persist_id <- None) -> Result[str, NetconfRpcError];
    $mtd:"kill_session"(u32 session_id) -> Result[str, NetconfRpcError];
    $mtd:"dispatch"(str rpc_xml) -> Result[str, NetconfRpcError];                                       # arbitrary <rpc>; reply parsed with XmlSecurityPolicy::default_strict
    $mtd:"create_subscription"(Option[str] stream <- None, Option[str] filter_xml <- None, Option[(i64, i64)] window <- None) -> Result[void, NetconfRpcError];
    $async $mtd:"take_notification"(Option[f64] timeout <- None) -> Result[Option[str], NetconfRpcError];
    $mtd:"locked"(str target) -> Result[NetconfLockGuard, NetconfRpcError];                              # RAII lock: unlock on $drop even on error
    $mtd:"timeout"() -> f64;  $mtd:"set_timeout"(f64 s) -> void;                                 # default 30.0
    $mtd:"session_id"() -> u32;
    $mtd:"connected"() -> bool;
}
$cls: "NetconfLockGuard" { $mtd:"target"() -> str; }
$cls: "NetconfErrorTag" { $static $method: "parse"(str xml) -> NetconfRpcError; }                                    # error-type/-tag/-severity/-app-tag/-path/-message/-info

# ---------- Nornir depth ----------
$enum: NornirRunnerKind { Serial, Threaded, TcPool }                                    # Threaded = N worker routines (default 20); TcPool = $tc-scheduled nano-routines
$struct: NornirFilterExpr { str field; str op; Any value; }                              # op: eq | contains | startswith | endswith | any | in | gt | lt (F(site__eq="x") & F(role__contains="core") | ~F(...))
$cls: "NornirFilter" {
    $static $method: "f"(&$dict[str, Any] kwargs) -> NornirFilter;
    $mtd:"and_"(&NornirFilter o) -> NornirFilter;  $mtd:"or_"(&NornirFilter o) -> NornirFilter;  $mtd:"not_"() -> NornirFilter;
}
$cls: "NornirGroup" { $field: str name; $field: $list[str] parents; $field: $dict[str, Any] data; $field: Option[str] platform; $field: Option[str] username; }
$cls: "NornirDefaults" { $field: $dict[str, Any] data; $field: Option[str] platform; $field: Option[str] username; $field: Option[u16] port; }
$cls: "NornirTask" { $field: str name; $field: NornirHost host; $field: $dict[str, Any] params; $mtd:"run"(str sub_name, fn(&mut NornirTask) -> NornirResult sub_task) -> MultiResult; }
$cls: "MultiResult" { $field: $list[NornirResult] results; $mtd:"failed"() -> bool; $mtd:"changed"() -> bool; $mtd:"exception"() -> Option[AnyError]; }
$cls: "NornirRunnerExtras" {
    $mtd:"run_with"(NornirRunnerKind kind, u32 num_workers, fn(&mut NornirTask) -> NornirResult task, bool raise_on_error <- false) -> AggregatedResult;
    $mtd:"filter_with"(NornirFilter f) -> NornirRunner;
    $mtd:"dict"() -> $dict[str, Any];
    $mtd:"close_connections"(bool on_good <- true, bool on_failed <- false) -> void;
    $static $method: "load_inventory_yaml"(str hosts_file, Option[str] groups_file, Option[str] defaults_file) -> Result[NornirInventory, SSHException];     # SimpleInventory; uses $std:$file:yaml (safe loader)
}
$fn:"nornir_print_result"(&AggregatedResult r, str vars <- "result") -> str;

# ---------- TextFSM template language ----------
$enum: TextFsmValueOption { Filldown, Required, List, Key, Fillup }
$enum: TextFsmAction { Next, Continue, Error, Clear, Clearall, Record, NoRecord }          # line action Next|Continue + record action Record|NoRecord|Clear|Clearall; "Error" aborts with message
$struct: TextFsmError { str message; Option[usize] template_line; Option[usize] input_line; }
$cls: "TextFsmTemplateExt" {
    $static $method: "from_str"(str template_text) -> Result[TextFsmTemplate, TextFsmError];           # ERR_NETAUTO_TEXTFSM_PARSE
    $mtd:"header"() -> $list[str];
    $mtd:"reset"() -> void;
    $mtd:"parse_text_to_dicts"(str raw) -> Result[$list[$dict[str, Any]], TextFsmError];      # List values become lists
    $mtd:"states"() -> $list[str];                                                               # "Start" mandatory; "EOF" implicit record unless "EOF" state is defined empty
}
# Template grammar (Google TextFSM): `Value [Option,...] NAME (regex)` lines, blank line, then `State` blocks with rules `^regex -> [LineAction.]RecordAction [NewState]`; $NAME substitution inside regexes; regexes run on the linear-time engine (no backreferences).

# ---------- ipaddress depth ----------
$struct: IpAddress { u128 value; u8 version; Option[u32] scope_id; }
$cls: "IpAddressOps" {
    $static $method: "parse"(str text) -> Result[IpAddress, NetAutoError];
    $mtd:"is_private"() -> bool;  $mtd:"is_global"() -> bool;  $mtd:"is_loopback"() -> bool;  $mtd:"is_link_local"() -> bool;  $mtd:"is_multicast"() -> bool;  $mtd:"is_reserved"() -> bool;
    $mtd:"reverse_pointer"() -> str;  $mtd:"compressed"() -> str;  $mtd:"exploded"() -> str;
    $mtd:"ipv4_mapped"() -> Option[IpAddress];
}
$cls: "IpNetworkExt" {
    $mtd:"contains"(str address) -> bool;
    $mtd:"netmask"() -> IpAddress;  $mtd:"hostmask"() -> IpAddress;  $mtd:"network_address"() -> IpAddress;  $mtd:"broadcast_address"() -> Option[IpAddress];
    $mtd:"prefixlen"() -> u8;  $mtd:"num_addresses"() -> u128;
    $mtd:"supernet"(u8 prefixlen_diff <- 1u8) -> Result[IpNetwork, NetAutoError];
    $mtd:"subnet_of"(&IpNetwork other) -> bool;  $mtd:"supernet_of"(&IpNetwork other) -> bool;
    $mtd:"address_exclude"(&IpNetwork other) -> Result[$list[IpNetwork], NetAutoError];
    $mtd:"hosts_iter"() -> $iter[IpAddress];                                       # /31 and /32 handled per RFC 3021; IPv6 excludes the subnet-router anycast only in hosts()
    $mtd:"with_prefixlen"() -> str;  $mtd:"with_netmask"() -> str;  $mtd:"with_hostmask"() -> str;
}
$struct: IpInterface { IpAddress ip; IpNetwork network; }
$fn:"ip_collapse_addresses"(&$list[IpNetwork] nets) -> $list[IpNetwork];                    # merge adjacent/overlapping
$fn:"ip_summarize_address_range"(IpAddress first, IpAddress last) -> Result[$list[IpNetwork], NetAutoError];
$fn:"ip_network"(str cidr, bool strict <- true) -> Result[IpNetwork, NetAutoError];         # strict: host bits set -> ERR_NETAUTO_ADDRESS_INVALID
```

---

# 34. DEVICE CONFIGURATION TRANSACTION FSM (`$stmac`) & COMPLETE `$export`

```vetra
$struct: $state_netdev_connected        { $id: 0; str host; str platform; }
$struct: $state_netdev_candidate_staged { $id: 1; str candidate_mode; }
$struct: $state_netdev_diff_verified    { $id: 2; str diff_preview; }
$struct: $state_netdev_committed        { $id: 3; u64 commit_epoch; }
$struct: $state_netdev_rolled_back      { $id: 4; str rollback_reason; }

$stmac: ($name <- "net_device_config_transaction_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_netdev_connected;
    $transition: ($from <- &$state_netdev_connected, $to <- &$state_netdev_candidate_staged, $guard <- (candidate_loaded == true)) { $current_state <- &$state_netdev_candidate_staged; }
    $transition: ($from <- &$state_netdev_candidate_staged, $to <- &$state_netdev_diff_verified, $guard <- (compare_config_reviewed == true)) { $current_state <- &$state_netdev_diff_verified; }
    $transition: ($from <- &$state_netdev_diff_verified, $to <- &$state_netdev_committed, $guard <- (commit_confirmed_ok == true)) { $current_state <- &$state_netdev_committed; }
    $transition: ($from <- &$state_netdev_diff_verified, $to <- &$state_netdev_rolled_back, $guard <- (discard_or_revert == true)) { $current_state <- &$state_netdev_rolled_back; }
}

$export: {
    MissingHostKeyPolicy, AutoAddPolicy, RejectPolicy, WarningPolicy,
    ParamikoPKey, RSAKey, Ed25519Key, ECDSAKey, DSSKey,
    SSHAgent, HostKeys, SSHConfig, ProxyCommand, ChannelFile, SSHChannel, SSHTransport,
    SFTPAttributes, SFTPFile, SFTPClient, SSHClient,
    DevicePlatform, BaseConnection, ConnectHandler, SSHDetect, NetmikoFileTransfer, netmiko_redispatch,
    NapalmFacts, NetworkDriver, IOSDriver, EOSDriver, NXOSDriver, JunosDriver, IOSXRDriver, get_network_driver,
    IpNetwork, TextFsmTemplate, NcclientManager, ScrapliDriver,
    NornirHost, NornirInventory, NornirResult, AggregatedResult, NornirRunner,
    $state_netdev_connected, $state_netdev_candidate_staged, $state_netdev_diff_verified,
    $state_netdev_committed, $state_netdev_rolled_back,
    net_device_config_transaction_fsm,
    NetAutoError, SshAlgorithmPolicy, ssh_fips_policy, SshConnectOptions, SshHostKeyPolicyKind, SshJumpHost, SshAuthMethod, SshInteractivePrompt, SshInteractiveHandler,
    SshAuthExtras, SSHClientExtras, SSHTransportExtras, SshCertificate, SkEd25519Key, SshKeyIo, KnownHosts, SshHostKeyCheck, SshForwarding, SocksForwarder, SshChannelParams, SSHChannelExtras,
    SftpStatus, SftpLimits, SftpStatVfs, SFTPClientExtras, SFTPFileExtras, SftpErrorMap,
    DevicePlatformExt, NetmikoTransportKind, NetmikoOptions, BaseConnectionExtras, NetmikoCiscoFileTransfer,
    ScrapliTransportKind, ScrapliPrivilegeLevel, ScrapliChannel, ScrapliNetworkDriverExtras, ScrapliResponse,
    NetworkDriverExtras, NapalmValidation, NapalmFailureClass, NetconfFraming, NetconfCapabilities, NcclientManagerExtras, NetconfLockGuard, NetconfErrorTag,
    NornirRunnerKind, NornirFilterExpr, NornirFilter, NornirGroup, NornirDefaults, NornirTask, MultiResult, NornirRunnerExtras, nornir_print_result,
    TextFsmValueOption, TextFsmAction, TextFsmError, TextFsmTemplateExt, IpAddress, IpAddressOps, IpNetworkExt, IpInterface,
    ip_collapse_addresses, ip_summarize_address_range, ip_network
};
```

---

# 35. END-TO-END WORKED EXAMPLE

```vetra
at $env:$path::$default <- "std.napalm" get { "get_network_driver", "NetworkDriver" }

$async $fn:"safe_bgp_rollout"(str switch_ip, str user, str pass, str snippet) -> Result[str, SSHException] {
    $var: $own dyn NetworkDriver dev <- get_network_driver("eos")?;
    dev.open().await?;
    dev.load_merge_candidate(None, Some(snippet)).await?;
    $var: str diff <- dev.compare_config().await;
    dev.commit_config("automated rollout", true).await?;   # revert_in_secs semantics: confirmed commit
    dev.close().await;
    $ret Ok(diff);
}
```

---

# 36. EXTENDED API REFERENCE: ERRORS, SECURITY, OWNERSHIP, EDGE CASES, PLATFORM, PARITY & TESTS (`$std::ssh`, `netmiko`, `napalm`, `netconf`, `nornir`)

## 36.1 Error enum `NetAutoError` (`E7330..E7349`)

> **Convention (`ERR-RANGE`)**: `NetAutoError` -> `@error_band("E7330..E7349")` (slot of [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) section 8.12, prefix `ERR_NETAUTO_`; registry note: the slot-width table lists the NETCORE block `E7300..E7399`). All 20 slots are used. The protocol-facing exception structs of the NETCLIENT legacy set keep their reserved codes and are what the signatures above return: `SSHException` (`E7216`), `AuthenticationException` (`E7217`), `NetmikoTimeoutException` (`E7218`), `NapalmMergeConfigException` (`E7219`), `NetconfRpcError` (`E7220`) ([`std-errors-library.md`](../core/std-errors-library.md) section 13.4). `NetAutoError` is the symbolic classification (`kind()` on each struct) and the error type of the pure-library operations (`IpAddress.parse`, TextFSM compile, inventory validation).

```vetra
@error_band("E7330..E7349")
$enum: NetAutoError : u16 {
    ERR_NETAUTO_AUTH_FAILED             = 7330,   # password / publickey / keyboard-interactive / GSSAPI authentication failed
    ERR_NETAUTO_HOST_KEY_MISMATCH       = 7331,   # RejectPolicy: server key absent from known_hosts or changed (possible MITM)
    ERR_NETAUTO_CHANNEL_CLOSED          = 7332,   # remote closed SSH/NETCONF channel mid-command; SFTP connection lost
    ERR_NETAUTO_READ_TIMEOUT            = 7333,   # prompt/pattern not seen within read_timeout, or banner/auth timeout
    ERR_NETAUTO_ENABLE_MODE_FAILED      = 7334,   # privilege escalation (enable secret) rejected
    ERR_NETAUTO_COMMIT_FAILED           = 7335,   # candidate commit failed; rollback attempted
    ERR_NETAUTO_NETCONF_RPC_ERROR       = 7336,   # <rpc-error> returned by the NETCONF server
    ERR_NETAUTO_SFTP                    = 7337,   # SFTP status error (ENOENT, EACCES, extension absent, checksum mismatch)
    ERR_NETAUTO_TEXTFSM_PARSE           = 7338,   # TextFSM template syntax invalid, or FSM error action reached
    ERR_NETAUTO_KEX_NEGOTIATION_FAILED  = 7339,   # no common kex/host-key/cipher/mac/compression algorithm under SshAlgorithmPolicy
    ERR_NETAUTO_PROTOCOL_VIOLATION      = 7340,   # malformed packet, MAC failure, strict-kex sequence violation, oversized packet
    ERR_NETAUTO_KEY_FORMAT_INVALID      = 7341,   # unsupported/corrupt private key, wrong passphrase, key below min_rsa_bits
    ERR_NETAUTO_FORWARD_REFUSED         = 7342,   # port/agent/X11/streamlocal forward rejected by server or policy
    ERR_NETAUTO_UNKNOWN_PLATFORM        = 7343,   # DevicePlatform / NAPALM driver / Scrapli platform not registered
    ERR_NETAUTO_CONFIG_LOCKED           = 7344,   # candidate/running lock held by another session, or commit in progress
    ERR_NETAUTO_INVENTORY_INVALID       = 7345,   # Nornir inventory/group cycle, missing host field, bad filter expression
    ERR_NETAUTO_VALIDATION_FAILED       = 7346,   # NAPALM compliance/validate report not compliant (when raise_on_noncompliant)
    ERR_NETAUTO_ADDRESS_INVALID         = 7347,   # IP address/network parse error, host bits set under strict
    ERR_NETAUTO_CAPABILITY_MISSING      = 7348,   # NETCONF capability (:candidate, :confirmed-commit) or SFTP extension not offered
    ERR_NETAUTO_LIMIT_EXCEEDED          = 7349    # output buffer / channel window / inventory size / SOCKS connections cap
}
```

| Legacy variant (round 1) | Now |
| :--- | :--- |
| `AuthFailed`=7330, `HostKeyMismatch`=7331, `ChannelClosed`=7332, `ReadTimeout`=7333, `EnableModeFailed`=7334, `CommitFailed`=7335, `NetconfRpcError`=7336, `SftpError`=7337, `TextFsmParseError`=7338 | `ERR_NETAUTO_*` of the same numbers |

Mapping of the legacy structs: `SSHException` -> `PROTOCOL_VIOLATION | KEX_NEGOTIATION_FAILED | CHANNEL_CLOSED | SFTP | FORWARD_REFUSED`; `AuthenticationException` -> `AUTH_FAILED | KEY_FORMAT_INVALID`; `NetmikoTimeoutException` -> `READ_TIMEOUT`; `NapalmMergeConfigException` -> `COMMIT_FAILED | CONFIG_LOCKED | VALIDATION_FAILED`; `NetconfRpcError` -> `NETCONF_RPC_ERROR | CAPABILITY_MISSING`.

## 36.2 Security contract

| Rule | Behaviour |
| :--- | :--- |
| Host key verification | default `SshHostKeyPolicyKind::Reject`; `AutoAdd` and `Warning` emit a `$warn` diagnostic and are disabled in `$release` profiles unless `allow_insecure_policy` is set in the project manifest; `TrustOnFirstUseWithPin` stores the key fingerprint and rejects any later change |
| Algorithms | defaults exclude every SHA-1, CBC, 3DES, DSS, MD5 and group1/group14-sha1 option; `allow_legacy: true` re-enables them per connection and logs once per host (many legacy network OSes need it) |
| Terrapin (CVE-2023-48795) | `strict_kex` default true: sequence numbers reset at `NEWKEYS`, unexpected messages during key exchange abort with `ERR_NETAUTO_PROTOCOL_VIOLATION`; peers without `kex-strict-s-v00@openssh.com` are still accepted only when ChaCha20-Poly1305 and CBC-ETM are disabled |
| Secrets | passwords, passphrases and private keys live in `Zeroizing` memory in `$tier1_secure_sram` where available, are `$secure_zero`-ed after use and on `$drop`, never appear in logs or `Debug`; Netmiko session logs mask `session_log_redact` patterns and the enable/login secrets |
| Key files | files with group/other-readable permissions on POSIX are refused (`ERR_NETAUTO_KEY_FORMAT_INVALID` with a permission message) |
| Agent | agent forwarding is off unless requested per channel; agent keys with confirm constraint prompt through the agent |
| Telnet/serial | Telnet transport needs `allow_insecure_transport`; serial opens the device exclusively |
| Remote output | device output is untrusted: ANSI/OSC escape sequences are stripped from `send_command` results unless `keep_ansi`; size capped by `max_output_bytes` (default 64 MiB, `ERR_NETAUTO_LIMIT_EXCEEDED`) |
| NETCONF XML | replies parsed with `XmlSecurityPolicy::default_strict` (no DTD, no entities); framing length limited to 64 MiB |

## 36.3 Ownership, tiers, thread-safety & complexity

| Type / Class | Ownership & lifecycle | `$vmem` tier | Thread-safety | Complexity / notes |
| :--- | :--- | :--- | :--- | :--- |
| `SSHClient` / `SSHTransport` | owns TCP socket + cipher state; sends `SSH_MSG_DISCONNECT` on `$drop` | session keys `$tier1_secure_sram`; packet buffers `$tier2_dram` | transport multiplexes channels across routines; one `SSHChannel` is mutating operations | KEX O(1) (curve25519 ~50 us per side), stream O(len); AEAD/AES-NI/ARMv8-crypto accelerated |
| `ParamikoPKey` implementations | private scalar in `Zeroizing`; wiped on `$drop` | `$tier1_secure_sram` | `Sync` (immutable; sign is constant-time) | Ed25519 sign ~50 us, verify ~120 us (reference x86-64) |
| `SFTPClient` | shares the transport's channel; request ids pipelined | read-ahead window `$tier2_dram` (default 64 x 32 KiB = 2 MiB) | mutating operations per client; use several clients for parallel transfers | throughput bounded by min(window/RTT, link) |
| `BaseConnection` / `NetworkDriver` / `ScrapliDriver` | owns one CLI/NETCONF session + candidate lock (released on `$drop`, uncommitted candidate discarded) | `$tier2_dram` | mutating operations per device | read loop is event-driven, no polling sleeps; prompt detection O(new bytes) |
| `NornirRunner` | fans out one routine per host (bounded by `num_workers`) | per-host result arena | results merged into `AggregatedResult` after join; hosts never share a connection | O(hosts / workers x per-host time) |
| `TextFsmTemplate` | immutable compiled; `parse_text` allocates only the result | - | `Sync` | O(lines x rules in state) |
| `IpNetwork` / `IpAddress` | value types | registers | `Sync` | O(1) except `address_exclude`/`collapse` O(n log n) |

## 36.4 Edge cases & normative behaviours

| Case | Required behaviour |
| :--- | :--- |
| Default `MissingHostKeyPolicy` | `RejectPolicy`; `AutoAddPolicy` emits `$warn` |
| Netmiko pagination | paging disabled on connect (`disable_paging`), terminal width set to 511 where supported; if a `---- More ----` prompt is still seen the driver sends space until the prompt returns |
| Netmiko `send_command` prompt detection | waits for the base prompt (or `expect_string`) with `read_timeout`; on timeout returns `ERR_NETAUTO_READ_TIMEOUT` carrying the partial output; never returns a truncated result as success |
| `send_config_set` error detection | after each line the output is scanned for the platform's error regex (`% Invalid input`, `% Ambiguous command`, `syntax error`); `error_pattern` overrides; the failing line number is reported and config mode is exited |
| `commit_config` failure | automatically `rollback()`/`discard_config()` and `Err(ERR_NETAUTO_COMMIT_FAILED)`; with `revert_in_secs` the device auto-reverts unless `confirm_commit()` is called in time (confirmed-commit / `commit confirmed`) |
| NAPALM `replace` on devices without atomic replace | emulated through a staged file + `configure replace`; if unsupported -> `ERR_NETAUTO_CAPABILITY_MISSING` |
| NETCONF `:candidate` absent | `edit_config(target="running")` only if `:writable-running`; else `ERR_NETAUTO_CAPABILITY_MISSING` |
| NETCONF lock contention | `lock` returns `ERR_NETAUTO_CONFIG_LOCKED` with the holder session id (from `<error-info>`); `locked()` guard unlocks on drop even after errors |
| `NornirRunner` partial failure | failed hosts have `failed = true`; the runner continues unless `raise_on_error`; `failed_hosts()` lists them; connections of failed hosts are closed |
| `SSHAgent` with `SSH_AUTH_SOCK` unset | empty key list (no panic); Windows: Pageant then OpenSSH named pipe `\\.\pipe\openssh-ssh-agent` |
| SFTP `put` over an existing file | writes to the target path directly (like paramiko); `put_atomic` (temp + `posix_rename`) is available when the extension exists |
| SFTP large reads | pipelined `prefetch`; a short read before EOF is retried; checksum verification with `check-file` when offered |
| Keepalive timeout | `keepalive_count_max` unanswered `keepalive@openssh.com` requests -> `ERR_NETAUTO_CHANNEL_CLOSED`, all channels fail with the same error |
| Windows host (OpenSSH for Windows, PowerShell prompt) | `DevicePlatform::linux` driver with `prompt_regex` override; no PTY-resize requests |
| IPv6 zone ids | preserved in `IpAddress.scope_id`; network membership ignores scope |
| `IpNetwork.parse` strict | host bits set (`10.1.1.5/24`) -> `ERR_NETAUTO_ADDRESS_INVALID`; use `ip_network(cidr, strict: false)` |
| TextFSM `Required` value missing | record dropped; `Filldown` values persist until cleared; `EOF` implicitly records (unless an explicit empty `EOF` state) |

## 36.5 Platform notes

- **SSH config & agent**: reads `~/.ssh/config` (`Host` patterns, `ProxyJump`, `ProxyCommand`, `IdentityFile`, `IdentitiesOnly`, `HostName`, `Port`, `User`, `HostKeyAlgorithms`, `KexAlgorithms`, `Ciphers`, `MACs`, `Include`, `Match host`) and `SSH_AUTH_SOCK` on POSIX, Pageant/OpenSSH named pipe on Windows.
- **x86-64 / ARM64**: AES-NI + PCLMULQDQ / ARMv8 AES+PMULL for AES-GCM, SHA-NI / ARMv8 SHA2 for HMAC-SHA2, AVX2/NEON ChaCha20; constant-time scalar fallbacks.
- **Serial**: RS-232 console via `$std::driver::serial` with 8N1 default; `break` sequence through `send_break`.
- **GPU/TPU**: not applicable.

## 36.6 Migration table (upstream -> Vetra)

| Concept | Vetra | C (`libssh2`, `libssh`) | C++ (`libssh`, `Boost.Asio`) | Java (`Apache MINA SSHD`, `JSch`, `NETCONF4J`) | Python | Rust |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| SSH2 client | `SSHClient`, `SSHTransport` | `libssh2_session_*` | `ssh::Session` | `SshClient`, `JSch.Session` | `paramiko.SSHClient`, `asyncssh` | `russh`, `ssh2`, `thrussh` |
| SFTP | `SFTPClient` | `libssh2_sftp_*` | `ssh::Sftp` | `SftpClient`, `ChannelSftp` | `paramiko.SFTPClient` | `russh-sftp`, `ssh2::Sftp` |
| Host keys | `KnownHosts`, `SshHostKeyPolicyKind` | `libssh2_knownhost_*` | `ssh_session_is_known_server` | `KnownHostsServerKeyVerifier` | `HostKeys`, `MissingHostKeyPolicy` | `known_hosts` crate |
| CLI automation | `ConnectHandler`, `ScrapliDriver` | none | none | `ExpectJ` | `netmiko`, `scrapli` | `rexpect` |
| Vendor-neutral config | `NetworkDriver` | none | none | none | `napalm` | none |
| NETCONF | `NcclientManager` | `libnetconf2` | `libyang-cpp` | `netconf4j` | `ncclient` | `netconf-rs` |
| Fleet runner | `NornirRunner` | none | none | `ExecutorService` | `nornir` | `rayon` + `russh` |
| Parsing | `TextFsmTemplate` | none | none | none | `textfsm`, `ttp`, `ntc-templates` | `regex` + custom |
| IP math | `IpNetwork`, `IpAddress` | `inet_pton` | `boost::asio::ip` | `java.net.InetAddress`, `IPAddress` | `ipaddress`, `netaddr` | `ipnet`, `ipnetwork` |
| Not provided | Cisco Genie parsers and pyATS (vendor-proprietary); TTP template engine; RESTCONF/gNMI/gNOI clients (use [`std-net-library.md`](std-net-library.md) and the gRPC support of [`std-backend-api-library.md`](../backend/std-backend-api-library.md)); YANG model compiler (RFC 7950 parser: not in scope); SCP protocol (SFTP only; `NetmikoFileTransfer` verifies via device-side hash); `paramiko.Agent` socket server; Telnet as a default transport | | | | | |

## 36.7 Test & benchmark guidance

```vetra
$test: "netautoerror_codes_are_absolute" {
    assert_eq(NetAutoError::ERR_NETAUTO_AUTH_FAILED as u16, 7330u16);
    assert_eq(NetAutoError::ERR_NETAUTO_TEXTFSM_PARSE as u16, 7338u16);
    assert_eq(NetAutoError::ERR_NETAUTO_LIMIT_EXCEEDED as u16, 7349u16);
}

$test: "ipnetwork_strict_and_membership" {
    $var: IpNetwork net <- IpNetwork::parse("10.20.0.0/16").unwrap();
    assert_true(net.contains("10.20.42.1"));
    assert_false(net.contains("10.21.0.1"));
    assert_eq(ip_network("10.1.1.5/24", true).unwrap_err(), NetAutoError::ERR_NETAUTO_ADDRESS_INVALID);
    assert_eq(ip_network("10.1.1.5/24", false).unwrap().network_address().to_string(), "10.1.1.0");
}

$test: "textfsm_parse_interface_table" {
    $var: TextFsmTemplate tpl <- TextFsmTemplate::from_str("Value IFACE (\\S+)\nValue STATE (up|down)\n\nStart\n  ^${IFACE} is ${STATE} -> Record\n").unwrap();
    $var: $list[$dict[str, str]] rows <- tpl.parse_text("Eth1/1 is up\nEth1/2 is down\n");
    assert_eq(rows.len(), 2usize);
    assert_eq(rows[1]["STATE"], "down");
}

$test: "ssh_policy_rejects_legacy_algorithms_by_default" {
    $var: SshAlgorithmPolicy p <- SshAlgorithmPolicy::default();
    assert_false(p.kex.contains("diffie-hellman-group1-sha1"));
    assert_false(p.ciphers.contains("aes128-cbc"));
    assert_true(p.strict_kex);
}

$test: "ssh_kex_with_loopback_server_fixture_negotiates_curve25519" {
    $var: SshServerFixture srv <- $std::testing::ssh_server_fixture(SshAlgorithmPolicy::default()).await.unwrap();
    $var: SSHClient c <- SSHClient::new();
    c.set_missing_host_key_policy($own RejectPolicy::new());
    c.load_host_keys_from(&srv.known_hosts()).unwrap();
    c.connect(srv.host(), srv.port(), Some("test"), None, Some(srv.client_key()), None, Some(5.0), None).await.unwrap();
    assert_eq(c.get_transport().unwrap().negotiated_kex(), "curve25519-sha256");
}

$bench: "sftp_put_1gib_pipelined"(iterations: 3, warmup: 1) {
    $var: SFTPClient sftp <- bench_sftp_loopback().await.unwrap();
    black_box(sftp.put("testdata/1gib.bin", "/tmp/1gib.bin").await);
}

$bench: "textfsm_parse_1000_cli_lines"(iterations: 2000, warmup: 100) {
    $var: TextFsmTemplate tpl <- TextFsmTemplate::from_str("Value IFACE (\\S+)\nStart\n  ^${IFACE} is up -> Record\n").unwrap();
    black_box(tpl.parse_text(&sample_lines(1000usize)));
}
```

Fuzz targets: SSH packet parser/decryptor (strict-kex state machine), SFTP packet decoder, NETCONF framing decoder (base:1.0 and chunked), TextFSM template parser, `known_hosts` parser, OpenSSH key blob parser (zero panics, bounded allocation). Interop matrix (CI, loopback containers): OpenSSH 8.x/9.x sshd, Dropbear, Cisco IOS-XE/NX-OS emulators, Junos vMX, Arista cEOS, `netconf-console`.

## 36.8 Cross-links

[`std-crypto-library.md`](../crypto/std-crypto-library.md), [`std-crypto-primitives-library.md`](../crypto/std-crypto-primitives-library.md), [`std-crypto-primitives-library.md`](../crypto/std-crypto-primitives-library.md), [`std-crypto-advanced-schemes-library.md`](../crypto/std-crypto-advanced-schemes-library.md) (sntrup/ML-KEM hybrid kex), [`std-net-library.md`](std-net-library.md) (sockets, `SocketAddr`), [`std-file-xml-html-library.md`](../file/std-file-xml-html-library.md) (NETCONF XML), [`std-file-yaml-toml-ini-library.md`](../file/std-file-yaml-toml-ini-library.md) (Nornir inventory), [`network-engine.md`](../../engines/network-engine.md).

# 37. BROWSER AUTOMATION AND HIGH-VOLUME WEB CRAWLING ($std::browser)

- **NOTE**: This specification defines **`$std::browser`**, **`$std::playwright`** (Chromium/Firefox/WebKit async & sync automation), **`$std::selenium`** (`WebDriver`, `WebElement`, `ActionChains`, `WebDriverWait`), **`$std::scrapy`** (asynchronous `Spider`/`CrawlSpider`/middlewares/pipelines/feeds), and **`$std::crawlee`** (`BeautifulSoupCrawler`, `ParselCrawler`, `PlaywrightCrawler`, `HttpCrawler`, `AdaptivePlaywrightCrawler`, `RequestQueue`, `Dataset`, `KeyValueStore`), registered natively in **`$default`** (spec `#111`).
- **NOTE**: Composes directly with HTTP transport in [`std-net-library.md`](std-net-library.md), HTML/XPath/CSS/article extractors in [`std-file-xml-html-library.md`](../file/std-file-xml-html-library.md), and the `CuckooUrlFilter` + `FlatDomNodeArena` primitives in [`network-engine.md`](../../engines/network-engine.md) without duplication.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$async`). Traditional dunder syntax is strictly forbidden.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

---

## 37.0 Sub-table of contents

38. Sub-Module Architecture
39. Playwright Parity (`$std::playwright`)
40. Selenium WebDriver Parity (`$std::selenium`)
41. High-Volume Crawling: Scrapy & Crawlee (`$std::scrapy`, `$std::crawlee`)
42. Crawler & Browser Scheduler State Machine (`$stmac`) & Complete `$export`
43. End-to-End Worked Example
44. Supplemental Reference: Error Taxonomy (7.1), Ownership (7.2), Edge Cases (7.3), Cross-Language Map (7.4), Platform Notes & Tests (7.5)

---

# 38. SUB-MODULE ARCHITECTURE

| Sub-Namespace | Python Equivalent | Primary Responsibilities | Memory Tier Binding |
| :--- | :--- | :--- | :--- |
| **`$std::playwright`** | `playwright.sync_api` / `async_api` | `BrowserType` (`chromium`/`firefox`/`webkit`), `Browser`, `BrowserContext`, `Page`, `Frame`, `Locator`, `FrameLocator`, `Route`, `Tracing`, `CDPSession`, `APIRequestContext`, `Expect` | `$vmem.$tier2_dram` / IPC |
| **`$std::selenium`** | `selenium.webdriver` | `WebDriver` (`Chrome`/`Firefox`/`Edge`/`Safari`/`Remote`), `Options`, `WebElement`, `By`, `Keys`, `ActionChains`, `SelectElement`, `WebDriverWait`, `ExpectedConditions`, `Alert` | `$vmem.$tier2_dram` / WebDriver |
| **`$std::scrapy`** | `scrapy` | `Spider`, `CrawlSpider`, `Rule`, `LinkExtractor`, `ScrapyRequest`, `FormRequest`, `HtmlResponse`, `JsonResponse`, `Selector`, `Item`, `ItemLoader`, `ItemPipeline`, middlewares, `CrawlerProcess` | `$vmem.$tier2_dram` / `$routine` |
| **`$std::crawlee`** | `crawlee` for Python | `HttpCrawler`, `BeautifulSoupCrawler`, `ParselCrawler`, `PlaywrightCrawler`, `AdaptivePlaywrightCrawler`, `RequestQueue`, `CrawleeDataset`, `KeyValueStore`, `SessionPool`, `AutoscaledPool` | `$vmem.$tier2_dram` / `$tier5_storage` |

---

# 39. PLAYWRIGHT PARITY (`$std::playwright`)

```vetra
$enum: LoadState { load, domcontentloaded, networkidle }
$enum: WaitUntilState { commit, domcontentloaded, load, networkidle }

$cls: "Keyboard" {
    $async $mtd:"down"(str key) -> Result[void, BrowserCrawlError];
    $async $mtd:"up"(str key) -> Result[void, BrowserCrawlError];
    $async $mtd:"press"(str key, f64 delay_ms <- 0.0) -> Result[void, BrowserCrawlError];
    $async $mtd:"type"(str text, f64 delay_ms <- 0.0) -> Result[void, BrowserCrawlError];
    $async $mtd:"insert_text"(str text) -> Result[void, BrowserCrawlError];
}

$cls: "Mouse" {
    $async $mtd:"move"(f64 x, f64 y, u32 steps <- 1u32) -> Result[void, BrowserCrawlError];
    $async $mtd:"click"(f64 x, f64 y, str button <- "left", u32 click_count <- 1u32, f64 delay_ms <- 0.0) -> Result[void, BrowserCrawlError];
    $async $mtd:"dblclick"(f64 x, f64 y, str button <- "left") -> Result[void, BrowserCrawlError];
    $async $mtd:"down"(str button <- "left") -> Result[void, BrowserCrawlError];
    $async $mtd:"up"(str button <- "left") -> Result[void, BrowserCrawlError];
    $async $mtd:"wheel"(f64 delta_x, f64 delta_y) -> Result[void, BrowserCrawlError];
}

$cls: "Touchscreen" {
    $async $mtd:"tap"(f64 x, f64 y) -> Result[void, BrowserCrawlError];
}

$cls: "PlaywrightRequest" {
    $field: str url;
    $field: str method;
    $field: str resource_type;
    $field: $dict[str, str] headers;
    $mtd:"post_data_json"() -> Option[Any];
    $async $mtd:"response"() -> Option[PlaywrightResponse];
}

$cls: "PlaywrightResponse" {
    $field: u16 status;
    $field: str status_text;
    $field: str url;
    $field: $dict[str, str] headers;
    $field: bool ok;
    $async $mtd:"body"() -> $buf[u8];
    $async $mtd:"text"() -> str;
    $async $mtd:"json"() -> Any;
}

$cls: "PlaywrightRoute" {
    $field: PlaywrightRequest request;
    $async $mtd:"continue_req"(Option[str] url <- None, Option[str] method <- None, Option[$dict[str, str]] headers <- None) -> Result[void, BrowserCrawlError];
    $async $mtd:"fulfill"(u16 status <- 200u16, Option[$dict[str, str]] headers <- None, Option[$buf[u8]] body <- None, Option[str] content_type <- None) -> Result[void, BrowserCrawlError];
    $async $mtd:"abort"(str error_code <- "failed") -> Result[void, BrowserCrawlError];
    $async $mtd:"fetch"() -> Result[APIResponse, BrowserCrawlError];
}

$cls: "Download"        { $field: str url; $field: str suggested_filename; $async $mtd:"save_as"(str path) -> Result[void, BrowserCrawlError]; $async $mtd:"path"() -> Result[str, BrowserCrawlError]; }
$cls: "Dialog"          { $field: str message; $field: str default_value; $async $mtd:"accept"(str prompt_text <- "") -> void; $async $mtd:"dismiss"() -> void; }
$cls: "ConsoleMessage"  { $field: str kind; $field: str text; }
$cls: "FileChooser"     { $async $mtd:"set_files"(&$list[str] files) -> Result[void, BrowserCrawlError]; }
$cls: "PlaywrightWebSocket" { $field: str url; $mtd:"is_closed"() -> bool; }
$cls: "Video"           { $async $mtd:"path"() -> Result[str, BrowserCrawlError]; $async $mtd:"save_as"(str path) -> Result[void, BrowserCrawlError]; }

$cls: "CDPSession" {
    $async $mtd:"send"(str method, Option[$dict[str, Any]] params <- None) -> Result[Any, BrowserCrawlError];
    $async $mtd:"detach"() -> void;
}

$cls: "Tracing" {
    $async $mtd:"start"(bool screenshots <- false, bool snapshots <- false, bool sources <- false) -> Result[void, BrowserCrawlError];
    $async $mtd:"stop"(Option[str] path <- None) -> Result[void, BrowserCrawlError];
}

$cls: "APIResponse" {
    $field: u16 status;
    $field: str url;
    $field: bool ok;
    $field: $dict[str, str] headers;
    $async $mtd:"body"() -> $buf[u8];
    $async $mtd:"text"() -> str;
    $async $mtd:"json"() -> Any;
}

$cls: "APIRequestContext" {
    $async $mtd:"get"(str url, Option[$dict[str, str]] headers <- None) -> Result[APIResponse, BrowserCrawlError];
    $async $mtd:"post"(str url, Option[Any] data <- None, Option[$dict[str, str]] headers <- None) -> Result[APIResponse, BrowserCrawlError];
    $async $mtd:"storage_state"(Option[str] path <- None) -> Any;
    $async $mtd:"dispose"() -> void;
}

$cls: "Locator" {
    $mtd:"locator"(str selector) -> Locator;
    $mtd:"first"() -> Locator;
    $mtd:"last"() -> Locator;
    $mtd:"nth"(usize index) -> Locator;
    $mtd:"filter"(Option[str] has_text <- None, Option[&Locator] has <- None) -> Locator;
    $async $mtd:"click"(str button <- "left", u32 click_count <- 1u32, bool force <- false, f64 timeout_ms <- 30000.0) -> Result[void, BrowserCrawlError];
    $async $mtd:"fill"(str value, bool force <- false) -> Result[void, BrowserCrawlError];
    $async $mtd:"type"(str text, f64 delay_ms <- 0.0) -> Result[void, BrowserCrawlError];
    $async $mtd:"press"(str key) -> Result[void, BrowserCrawlError];
    $async $mtd:"check"() -> Result[void, BrowserCrawlError];
    $async $mtd:"uncheck"() -> Result[void, BrowserCrawlError];
    $async $mtd:"select_option"(&$list[str] values) -> Result[$list[str], BrowserCrawlError];
    $async $mtd:"hover"() -> Result[void, BrowserCrawlError];
    $async $mtd:"wait_for"(str state <- "visible", f64 timeout_ms <- 30000.0) -> Result[void, BrowserCrawlError];
    $async $mtd:"inner_text"() -> Result[str, BrowserCrawlError];
    $async $mtd:"text_content"() -> Result[Option[str], BrowserCrawlError];
    $async $mtd:"inner_html"() -> Result[str, BrowserCrawlError];
    $async $mtd:"get_attribute"(str name) -> Result[Option[str], BrowserCrawlError];
    $async $mtd:"is_visible"() -> bool;
    $async $mtd:"is_enabled"() -> bool;
    $async $mtd:"count"() -> usize;
    $async $mtd:"all"() -> $list[Locator];
    $async $mtd:"screenshot"(Option[str] path <- None) -> Result[$buf[u8], BrowserCrawlError];
}

$cls: "FrameLocator" {
    $mtd:"locator"(str selector) -> Locator;
    $mtd:"frame_locator"(str selector) -> FrameLocator;
}

$cls: "Frame" {
    $field: str url;
    $field: str name;
    $async $mtd:"goto"(str url, WaitUntilState wait_until <- WaitUntilState::load) -> Result[Option[PlaywrightResponse], BrowserCrawlError];
    $mtd:"locator"(str selector) -> Locator;
    $async $mtd:"content"() -> Result[str, BrowserCrawlError];
    $async $mtd:"evaluate"(str expression, Option[Any] arg <- None) -> Result[Any, BrowserCrawlError];
}

$cls: "Page" {
    $field: str url;
    $field: Keyboard keyboard;
    $field: Mouse mouse;
    $field: Touchscreen touchscreen;

    $async $mtd:"goto"(str url, WaitUntilState wait_until <- WaitUntilState::load, f64 timeout_ms <- 30000.0) -> Result[Option[PlaywrightResponse], BrowserCrawlError];
    $async $mtd:"reload"() -> Result[Option[PlaywrightResponse], BrowserCrawlError];
    $async $mtd:"go_back"() -> Result[Option[PlaywrightResponse], BrowserCrawlError];
    $async $mtd:"wait_for_selector"(str selector, str state <- "visible", f64 timeout_ms <- 30000.0) -> Result[Option[Locator], BrowserCrawlError];
    $async $mtd:"wait_for_load_state"(LoadState state <- LoadState::load) -> Result[void, BrowserCrawlError];
    $async $mtd:"wait_for_url"(str url_pattern, f64 timeout_ms <- 30000.0) -> Result[void, BrowserCrawlError];
    $mtd:"locator"(str selector) -> Locator;
    $mtd:"frame_locator"(str selector) -> FrameLocator;
    $mtd:"get_by_role"(str role, Option[str] name <- None) -> Locator;
    $mtd:"get_by_text"(str text, bool exact <- false) -> Locator;
    $mtd:"get_by_label"(str text, bool exact <- false) -> Locator;
    $mtd:"get_by_test_id"(str test_id) -> Locator;
    $mtd:"main_frame"() -> Frame;
    $mtd:"frames"() -> $list[Frame];
    $async $mtd:"evaluate"(str expression, Option[Any] arg <- None) -> Result[Any, BrowserCrawlError];
    $async $mtd:"add_init_script"(str script) -> Result[void, BrowserCrawlError];
    $async $mtd:"route"(str url_pattern, fn(&mut PlaywrightRoute) -> void handler) -> Result[void, BrowserCrawlError];
    $async $mtd:"content"() -> Result[str, BrowserCrawlError];
    $async $mtd:"title"() -> Result[str, BrowserCrawlError];
    $async $mtd:"screenshot"(Option[str] path <- None, bool full_page <- false) -> Result[$buf[u8], BrowserCrawlError];
    $async $mtd:"pdf"(Option[str] path <- None, str format <- "Letter") -> Result[$buf[u8], BrowserCrawlError];
    $mtd:"context"() -> &BrowserContext;
    $async $mtd:"close"() -> void;
}

$cls: "BrowserContext" {
    $field: Tracing tracing;
    $field: APIRequestContext request;
    $async $mtd:"new_page"() -> Result[Page, BrowserCrawlError];
    $mtd:"pages"() -> $list[Page];
    $async $mtd:"add_cookies"(&$list[$dict[str, Any]] cookies) -> Result[void, BrowserCrawlError];
    $async $mtd:"cookies"(Option[$list[str]] urls <- None) -> $list[$dict[str, Any]];
    $async $mtd:"storage_state"(Option[str] path <- None) -> Result[Any, BrowserCrawlError];
    $async $mtd:"route"(str url_pattern, fn(&mut PlaywrightRoute) -> void handler) -> Result[void, BrowserCrawlError];
    $async $mtd:"new_cdp_session"(&Page page) -> Result[CDPSession, BrowserCrawlError];
    $async $mtd:"set_extra_http_headers"(&$dict[str, str] headers) -> void;
    $async $mtd:"close"() -> void;
}

$cls: "Browser" {
    $mtd:"version"() -> str;
    $mtd:"is_connected"() -> bool;
    $async $mtd:"new_context"(Option[str] user_agent <- None, Option[(u32, u32)] viewport <- None, Option[str] storage_state <- None, Option[$dict[str, str]] proxy <- None) -> Result[BrowserContext, BrowserCrawlError];
    $async $mtd:"new_page"() -> Result[Page, BrowserCrawlError];
    $async $mtd:"close"() -> void;
}

$cls: "BrowserType" {
    $field: str name;
    $async $mtd:"launch"(bool headless <- true, &$list[str] args <- [], Option[str] executable_path <- None, Option[$dict[str, str]] proxy <- None, f64 slow_mo <- 0.0) -> Result[Browser, BrowserCrawlError];
    $async $mtd:"launch_persistent_context"(str user_data_dir, bool headless <- true) -> Result[BrowserContext, BrowserCrawlError];
    $async $mtd:"connect"(str ws_endpoint) -> Result[Browser, BrowserCrawlError];
    $async $mtd:"connect_over_cdp"(str endpoint_url) -> Result[Browser, BrowserCrawlError];
}

$cls: "PlaywrightExpect" {
    $async $mtd:"to_be_visible"(&Locator loc, f64 timeout_ms <- 5000.0) -> Result[void, BrowserCrawlError];
    $async $mtd:"to_have_text"(&Locator loc, str expected) -> Result[void, BrowserCrawlError];
    $async $mtd:"to_have_url"(&Page page, str url_or_regex) -> Result[void, BrowserCrawlError];
}

$cls: "SyncPlaywright"  { $field: BrowserType chromium; $field: BrowserType firefox; $field: BrowserType webkit; $mtd:"stop"() -> void; }
$cls: "AsyncPlaywright" { $field: BrowserType chromium; $field: BrowserType firefox; $field: BrowserType webkit; $async $mtd:"stop"() -> void; }

$fn:"sync_playwright"() -> Result[SyncPlaywright, BrowserCrawlError];
$async $fn:"async_playwright"() -> Result[AsyncPlaywright, BrowserCrawlError];
$fn:"expect_locator"(&Locator locator) -> PlaywrightExpect;
$fn:"expect_page"(&Page page) -> PlaywrightExpect;
```

---

# 40. SELENIUM WEBDRIVER PARITY (`$std::selenium`)

```vetra
$enum: By { ID, NAME, XPATH, LINK_TEXT, PARTIAL_LINK_TEXT, TAG_NAME, CLASS_NAME, CSS_SELECTOR }

$cls: "Keys" {
    $static $field: str ENTER;
    $static $field: str RETURN;
    $static $field: str TAB;
    $static $field: str ESCAPE;
    $static $field: str BACKSPACE;
    $static $field: str CONTROL;
    $static $field: str SHIFT;
    $static $field: str ALT;
    $static $field: str PAGE_DOWN;
    $static $field: str PAGE_UP;
}

$cls: "ChromeOptions" {
    $static $method: "new"() -> ChromeOptions;
    $mtd:"add_argument"(str argument) -> void;
    $mtd:"add_experimental_option"(str name, Any value) -> void;
    $mtd:"set_capability"(str name, Any value) -> void;
    $field: str binary_location;
}
$cls: "FirefoxOptions" { $static $method: "new"() -> FirefoxOptions; $mtd:"add_argument"(str argument) -> void; $mtd:"set_preference"(str name, Any value) -> void; }
$cls: "EdgeOptions"    { $static $method: "new"() -> EdgeOptions;    $mtd:"add_argument"(str argument) -> void; }
$cls: "WebDriverService" { $static $method: "new"(Option[str] executable_path <- None, u16 port <- 0u16) -> WebDriverService; }
$cls: "SeleniumProxy"    { $static $method: "new"(Option[str] http_proxy <- None, Option[str] ssl_proxy <- None, Option[str] socks_proxy <- None) -> SeleniumProxy; }

$cls: "WebElement" {
    $field: str tag_name;
    $field: str text;
    $mtd:"click"() -> Result[void, WebDriverException];
    $mtd:"send_keys"(&$list[str] value) -> Result[void, WebDriverException];
    $mtd:"clear"() -> Result[void, WebDriverException];
    $mtd:"submit"() -> Result[void, WebDriverException];
    $mtd:"get_attribute"(str name) -> Option[str];
    $mtd:"get_dom_attribute"(str name) -> Option[str];
    $mtd:"value_of_css_property"(str property_name) -> str;
    $mtd:"is_displayed"() -> bool;
    $mtd:"is_enabled"() -> bool;
    $mtd:"is_selected"() -> bool;
    $mtd:"find_element"(By by, str value) -> Result[WebElement, NoSuchElementException];
    $mtd:"find_elements"(By by, str value) -> $list[WebElement];
    $mtd:"screenshot_as_png"() -> Result[$buf[u8], WebDriverException];
}

$cls: "SelectElement" {
    $static $method: "new"(WebElement webelement) -> Result[SelectElement, WebDriverException];
    $mtd:"select_by_index"(usize index) -> Result[void, NoSuchElementException];
    $mtd:"select_by_value"(str value) -> Result[void, NoSuchElementException];
    $mtd:"select_by_visible_text"(str text) -> Result[void, NoSuchElementException];
    $mtd:"deselect_all"() -> void;
    $mtd:"all_selected_options"() -> $list[WebElement];
}

$cls: "ActionChains" {
    $static $method: "new"(&WebDriver driver) -> ActionChains;
    $mtd:"move_to_element"(&WebElement to_element) -> Self;
    $mtd:"click"(Option[&WebElement] on_element <- None) -> Self;
    $mtd:"double_click"(Option[&WebElement] on_element <- None) -> Self;
    $mtd:"context_click"(Option[&WebElement] on_element <- None) -> Self;
    $mtd:"drag_and_drop"(&WebElement source, &WebElement target) -> Self;
    $mtd:"key_down"(str value, Option[&WebElement] element <- None) -> Self;
    $mtd:"key_up"(str value, Option[&WebElement] element <- None) -> Self;
    $mtd:"send_keys"(&$list[str] keys) -> Self;
    $mtd:"pause"(f64 seconds) -> Self;
    $mtd:"perform"() -> Result[void, WebDriverException];
}

$cls: "Alert" {
    $field: str text;
    $mtd:"accept"() -> void;
    $mtd:"dismiss"() -> void;
    $mtd:"send_keys"(str keys_to_send) -> void;
}

$cls: "TargetLocator" {
    $mtd:"frame"(Any frame_reference) -> Result[void, WebDriverException];
    $mtd:"default_content"() -> void;
    $mtd:"parent_frame"() -> void;
    $mtd:"window"(str window_name) -> Result[void, WebDriverException];
    $mtd:"alert"() -> Alert;
}

$cls: "WebDriver" {
    $field: str current_url;
    $field: str title;
    $field: str page_source;
    $field: str current_window_handle;
    $field: $list[str] window_handles;

    $static $method: "chrome"(Option[ChromeOptions] options <- None, Option[WebDriverService] service <- None) -> Result[WebDriver, WebDriverException];
    $static $method: "firefox"(Option[FirefoxOptions] options <- None, Option[WebDriverService] service <- None) -> Result[WebDriver, WebDriverException];
    $static $method: "edge"(Option[EdgeOptions] options <- None, Option[WebDriverService] service <- None) -> Result[WebDriver, WebDriverException];
    $static $method: "remote"(str command_executor, Any options) -> Result[WebDriver, WebDriverException];
    $mtd:"get"(str url) -> Result[void, WebDriverException];
    $mtd:"find_element"(By by, str value) -> Result[WebElement, NoSuchElementException];
    $mtd:"find_elements"(By by, str value) -> $list[WebElement];
    $mtd:"execute_script"(str script, &$list[Any] args <- []) -> Result[Any, WebDriverException];
    $mtd:"execute_async_script"(str script, &$list[Any] args <- []) -> Result[Any, WebDriverException];
    $mtd:"implicitly_wait"(f64 time_to_wait) -> void;
    $mtd:"set_page_load_timeout"(f64 time_to_wait) -> void;
    $mtd:"add_cookie"(&$dict[str, Any] cookie_dict) -> void;
    $mtd:"get_cookies"() -> $list[$dict[str, Any]];
    $mtd:"switch_to"() -> TargetLocator;
    $mtd:"get_screenshot_as_png"() -> $buf[u8];
    $mtd:"close"() -> void;
    $mtd:"quit"() -> void;
}

$cls: "ExpectedConditions" {
    $static $method: "presence_of_element_located"(By by, str value) -> fn(&WebDriver) -> Option[WebElement];
    $static $method: "visibility_of_element_located"(By by, str value) -> fn(&WebDriver) -> Option[WebElement];
    $static $method: "element_to_be_clickable"(By by, str value) -> fn(&WebDriver) -> Option[WebElement];
    $static $method: "text_to_be_present_in_element"(By by, str value, str text) -> fn(&WebDriver) -> bool;
}

$cls: "WebDriverWait" {
    $static $method: "new"(&WebDriver driver, f64 timeout_secs, f64 poll_frequency <- 0.5) -> WebDriverWait;
    $mtd:"until"[T](fn(&WebDriver) -> Option[T] method, str message <- "") -> Result[T, TimeoutException];
    $mtd:"until_not"[T](fn(&WebDriver) -> Option[T] method, str message <- "") -> Result[void, TimeoutException];
}
```

---

# 41. HIGH-VOLUME CRAWLING: SCRAPY & CRAWLEE (`$std::scrapy`, `$std::crawlee`)

```vetra
# ==========================================
# A. Scrapy Asynchronous Crawling Framework
# ==========================================
$cls: "ScrapySelector" {
    $static $method: "new"(Option[str] text <- None, Option[&HtmlResponse] response <- None) -> ScrapySelector;
    $mtd:"css"(str query) -> $list[ScrapySelector];
    $mtd:"xpath"(str query) -> $list[ScrapySelector];
    $mtd:"get"(Option[str] default_val <- None) -> Option[str];
    $mtd:"getall"() -> $list[str];
    $mtd:"re"(str pattern) -> $list[str];
}

$cls: "ScrapyRequest" {
    $field: str url;
    $field: str method;
    $field: $dict[str, str] headers;
    $field: $dict[str, Any] meta;
    $field: i32 priority;
    $field: bool dont_filter;
    $static $method: "new"(str url, Option[str] callback_name <- None, bool dont_filter <- false, i32 priority <- 0) -> ScrapyRequest;
}

$cls: "FormRequest" {
    $static $method: "from_response"(&HtmlResponse response, Option[$dict[str, str]] formdata <- None, Option[str] formcss <- None) -> ScrapyRequest;
}

$cls: "HtmlResponse" {
    $field: str url;
    $field: u16 status;
    $field: $dict[str, str] headers;
    $field: $buf[u8] body;
    $field: str text;
    $field: $dict[str, Any] meta;
    $mtd:"css"(str query) -> $list[ScrapySelector];
    $mtd:"xpath"(str query) -> $list[ScrapySelector];
    $mtd:"urljoin"(str url) -> str;
    $mtd:"follow"(str url, Option[str] callback_name <- None) -> ScrapyRequest;
}

$cls: "JsonResponse" { $field: str url; $field: u16 status; $mtd:"data"() -> Any; }

$cls: "ItemLoader" {
    $static $method: "new"(str item_name, &HtmlResponse response) -> ItemLoader;
    $mtd:"add_css"(str field_name, str css) -> void;
    $mtd:"add_xpath"(str field_name, str xpath) -> void;
    $mtd:"add_value"(str field_name, str value) -> void;
    $mtd:"load_item"() -> $dict[str, Any];
}

$cls: "LinkExtractor" {
    $static $method: "new"(&$list[str] allow <- [], &$list[str] deny <- [], &$list[str] allow_domains <- []) -> LinkExtractor;
    $mtd:"extract_links"(&HtmlResponse response) -> $list[str];
}

$struct: CrawlRule {
    LinkExtractor link_extractor;
    Option[str] callback;
    bool follow;
}

$trait: Spider {
    $fn:"name"() -> str;
    $fn:"start_requests"() -> $list[ScrapyRequest];
    $fn:"parse"(&HtmlResponse response) -> Result[$list[Any], BrowserCrawlError];
}

$trait: ItemPipeline {
    $fn:"open_spider"(&dyn Spider spider) -> void;
    $fn:"process_item"($dict[str, Any] item, &dyn Spider spider) -> Result[$dict[str, Any], DropItem];
    $fn:"close_spider"(&dyn Spider spider) -> void;
}

$trait: DownloaderMiddleware {
    $fn:"process_request"(&mut ScrapyRequest request, &dyn Spider spider) -> Result[Option[HtmlResponse], IgnoreRequest];
    $fn:"process_response"(&ScrapyRequest request, HtmlResponse response, &dyn Spider spider) -> Result[HtmlResponse, IgnoreRequest];
}

$cls: "RFPDupeFilter"  { $static $method: "new"() -> RFPDupeFilter; $mtd:"request_seen"(&ScrapyRequest request) -> bool; }
$cls: "FeedExporter"   { $static $method: "to_uri"(str uri, str fmt <- "jsonlines") -> FeedExporter; }
$cls: "CrawlerProcess" {
    $static $method: "new"(Option[$dict[str, Any]] settings <- None) -> CrawlerProcess;
    $mtd:"crawl"(Box[dyn Spider] spider) -> void;
    $mtd:"start"() -> Result[void, BrowserCrawlError];
}

# ==========================================
# B. Crawlee for Python Parity ($std::crawlee)
# ==========================================
$struct: ConcurrencySettings { u32 min_concurrency; u32 max_concurrency; u32 desired_concurrency; }
$struct: CrawleeConfiguration { str storage_dir; bool purge_on_start; f64 default_request_timeout_secs; }
$enum: RequestState { UNHANDLED, IN_PROGRESS, HANDLED, ERROR }

$cls: "CrawleeRequest" {
    $field: str url;
    $field: str unique_key;
    $field: str method;
    $field: Option[str] label;
    $field: u32 retry_count;
    $field: RequestState state;
    $field: $dict[str, Any] user_data;
    $static $method: "from_url"(str url, Option[str] label <- None, Option[$dict[str, Any]] user_data <- None) -> CrawleeRequest;
}

$cls: "RequestQueue" {
    $async $static $method: "open"(Option[str] name <- None) -> RequestQueue;
    $async $mtd:"add_request"(CrawleeRequest request, bool forefront <- false) -> bool;
    $async $mtd:"fetch_next_request"() -> Option[CrawleeRequest];
    $async $mtd:"mark_request_as_handled"(&CrawleeRequest request) -> void;
    $async $mtd:"is_empty"() -> bool;
}

$cls: "CrawleeDataset" {
    $async $static $method: "open"(Option[str] name <- None) -> CrawleeDataset;
    $async $mtd:"push_data"(&$dict[str, Any] item) -> void;
    $async $mtd:"get_data"(Option[usize] limit <- None, usize offset <- 0usize) -> $list[$dict[str, Any]];
    $async $mtd:"export_to_json"(str path) -> Result[void, BrowserCrawlError];
}

$cls: "KeyValueStore" {
    $async $static $method: "open"(Option[str] name <- None) -> KeyValueStore;
    $async $mtd:"set_value"(str key, Any value, Option[str] content_type <- None) -> void;
    $async $mtd:"get_value"(str key) -> Option[Any];
}

$cls: "ProxyConfiguration" {
    $static $method: "new"(&$list[str] proxy_urls) -> ProxyConfiguration;
    $async $mtd:"new_proxy_info"() -> Option[str];
}

$cls: "SessionPool" {
    $static $method: "new"(u32 max_pool_size <- 1000u32) -> SessionPool;
    $async $mtd:"get_session"() -> str;
    $async $mtd:"retire_session"(str session_id) -> void;
}

$cls: "AutoscaledPool" {
    $static $method: "new"(ConcurrencySettings concurrency) -> AutoscaledPool;
    $async $mtd:"run"() -> Result[void, BrowserCrawlError];
}

$cls: "BeautifulSoupCrawlingContext" {
    $field: CrawleeRequest request;
    $field: Any soup;
    $async $mtd:"push_data"(&$dict[str, Any] data) -> void;
    $async $mtd:"enqueue_links"(str selector <- "a[href]", Option[str] label <- None) -> void;
}

$cls: "PlaywrightCrawlingContext" {
    $field: CrawleeRequest request;
    $field: Page page;
    $async $mtd:"push_data"(&$dict[str, Any] data) -> void;
    $async $mtd:"enqueue_links"(str selector <- "a[href]", Option[str] label <- None) -> void;
}

$cls: "HttpCrawler"               { $static $method: "new"(fn(Any) -> void handler) -> HttpCrawler; $async $mtd:"run"(&$list[str] requests) -> Result[void, BrowserCrawlError]; }
$cls: "BeautifulSoupCrawler"      { $static $method: "new"(fn(&mut BeautifulSoupCrawlingContext) -> void handler, Option[ProxyConfiguration] proxy_configuration <- None) -> BeautifulSoupCrawler; $async $mtd:"run"(&$list[str] requests) -> Result[void, BrowserCrawlError]; }
$cls: "ParselCrawler"             { $static $method: "new"(fn(Any) -> void handler) -> ParselCrawler; $async $mtd:"run"(&$list[str] requests) -> Result[void, BrowserCrawlError]; }
$cls: "PlaywrightCrawler"         { $static $method: "new"(fn(&mut PlaywrightCrawlingContext) -> void handler, bool headless <- true, Option[ProxyConfiguration] proxy_configuration <- None) -> PlaywrightCrawler; $async $mtd:"run"(&$list[str] requests) -> Result[void, BrowserCrawlError]; }
$cls: "AdaptivePlaywrightCrawler" { $static $method: "new"(fn(Any) -> void handler) -> AdaptivePlaywrightCrawler; $async $mtd:"run"(&$list[str] requests) -> Result[void, BrowserCrawlError]; }
```

---

# 42. CRAWLER & BROWSER SCHEDULER STATE MACHINE (`$stmac`) & COMPLETE `$export`

```vetra
$struct: $state_crawl_queued     { $id: 0; u64 queue_depth; }
$struct: $state_crawl_fetching   { $id: 1; str active_proxy; str browser_engine; }
$struct: $state_crawl_rendering  { $id: 2; bool js_settled; }
$struct: $state_crawl_extracted  { $id: 3; u64 items_pushed; }
$struct: $state_crawl_retired    { $id: 4; str session_id; }

$stmac: ($name <- "crawler_browser_scheduler_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_crawl_queued;
    $transition: ($from <- &$state_crawl_queued, $to <- &$state_crawl_fetching, $guard <- (autoscaler_slot_granted == true)) { $current_state <- &$state_crawl_fetching; }
    $transition: ($from <- &$state_crawl_fetching, $to <- &$state_crawl_rendering, $guard <- (dynamic_dom_required == true)) { $current_state <- &$state_crawl_rendering; }
    $transition: ($from <- &$state_crawl_rendering, $to <- &$state_crawl_extracted, $guard <- (selector_matched == true)) { $current_state <- &$state_crawl_extracted; }
    $transition: ($from <- &$state_crawl_fetching, $to <- &$state_crawl_retired, $guard <- (bot_block_403_429 == true)) { $current_state <- &$state_crawl_retired; }
    $transition: ($from <- &$state_crawl_extracted, $to <- &$state_crawl_queued, $guard <- (next_links_enqueued == true)) { $current_state <- &$state_crawl_queued; }
}

$export: {
    LoadState, WaitUntilState, Keyboard, Mouse, Touchscreen,
    PlaywrightRequest, PlaywrightResponse, PlaywrightRoute, Download, Dialog, ConsoleMessage, FileChooser,
    PlaywrightWebSocket, Video, CDPSession, Tracing, APIResponse, APIRequestContext,
    Locator, FrameLocator, Frame, Page, BrowserContext, Browser, BrowserType, PlaywrightExpect, expect_locator, expect_page,
    SyncPlaywright, AsyncPlaywright, sync_playwright, async_playwright,
    By, Keys, ChromeOptions, FirefoxOptions, EdgeOptions, WebDriverService, SeleniumProxy,
    WebElement, SelectElement, ActionChains, Alert, TargetLocator, WebDriver, ExpectedConditions, WebDriverWait,
    ScrapySelector, ScrapyRequest, FormRequest, HtmlResponse, JsonResponse, ItemLoader, LinkExtractor,
    CrawlRule, Spider, ItemPipeline, DownloaderMiddleware, RFPDupeFilter, FeedExporter, CrawlerProcess,
    ConcurrencySettings, CrawleeConfiguration, RequestState, CrawleeRequest, RequestQueue,
    CrawleeDataset, KeyValueStore, ProxyConfiguration, SessionPool, AutoscaledPool,
    BeautifulSoupCrawlingContext, PlaywrightCrawlingContext,
    HttpCrawler, BeautifulSoupCrawler, ParselCrawler, PlaywrightCrawler, AdaptivePlaywrightCrawler,
    $state_crawl_queued, $state_crawl_fetching, $state_crawl_rendering, $state_crawl_extracted, $state_crawl_retired,
    crawler_browser_scheduler_fsm
};
```

---

# 43. END-TO-END WORKED EXAMPLE

```vetra
at $env:$path::$default <- "std.crawlee" get { "PlaywrightCrawler", "PlaywrightCrawlingContext" }

$async $fn:"crawl_spa_catalog"(str seed_url) -> Result[void, BrowserCrawlError] {
    $var: PlaywrightCrawler crawler <- PlaywrightCrawler.new(
        fn(&mut PlaywrightCrawlingContext ctx) -> void {
            ctx.page.wait_for_selector("article.product", "visible", 10000.0);
            ctx.push_data({ "url": ctx.request.url });
            ctx.enqueue_links("a.next-page", Some("LIST"));
        }, true, None);
    $ret crawler.run([seed_url]);
}
```

---

# 44. SUPPLEMENTAL REFERENCE: ERROR TAXONOMY, OWNERSHIP, EDGE CASES, CROSS-LANGUAGE MAP & TEST/BENCH GUIDANCE (`$std::playwright`, `selenium`, `scrapy`, `crawlee`)

## 44.1 Error Taxonomy (`BrowserCrawlError`)

All fallible APIs of `$std::playwright`, `$std::selenium`, `$std::scrapy` and `$std::crawlee` in Sections 2-6 return `Result[T, BrowserCrawlError]`; the Playwright-style `PlaywrightError` / `PlaywrightTimeoutError`, Selenium-style `TimeoutException` / `StaleElementReferenceException` / `WebDriverException` and Scrapy `DropItem` / `IgnoreRequest` / Crawlee `CrawleeError` spellings are source-compatible *name aliases* of the variants below (mapping in 7.1.1). The registry row is `BrowserCrawlError | E7260..E7279 | absolute | 9 used (E7260..E7268)` in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.12.

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `BrowserCrawlError` -> `@error_band("E7260..E7279")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E7260..E7279")
$enum: BrowserCrawlError : u16 {
    ERR_BROWSER_TIMEOUT         = 7260,   # wait_for_selector / goto / WebDriverWait exceeded timeout_ms
    ERR_BROWSER_STRICT_MODE_VIOLATION  = 7261,   # Locator matched > 1 elements where single element required
    ERR_BROWSER_ELEMENT_DETACHED      = 7262,   # StaleElementReferenceException: DOM node removed before action
    ERR_BROWSER_NAVIGATION_FAILED     = 7263,   # DNS/TLS/HTTP error or aborted navigation
    ERR_BROWSER_CRASHED       = 7264,   # Renderer or WebDriver process exited unexpectedly
    ERR_BROWSER_ROBOTS_DISALLOWED     = 7265,   # Blocked by robots.txt policy when ROBOTSTXT_OBEY = true
    ERR_BROWSER_DROP_ITEM             = 7266,   # Scrapy ItemPipeline intentionally dropped item
    ERR_BROWSER_IGNORE_REQUEST        = 7267,   # DownloaderMiddleware skipped request
    ERR_BROWSER_STORAGE_IO       = 7268    # RequestQueue / CrawleeDataset disk persistence failure
}
```

### 44.1.1 Name-alias map (foreign exception to Vetra variant)

| Foreign name | Origin | Vetra variant |
| :--- | :--- | :--- |
| `playwright.TimeoutError`, `selenium.TimeoutException` | Playwright / Selenium | `ERR_BROWSER_TIMEOUT` |
| `playwright.Error` ("strict mode violation") | Playwright | `ERR_BROWSER_STRICT_MODE_VIOLATION` |
| `StaleElementReferenceException` | Selenium | `ERR_BROWSER_ELEMENT_DETACHED` |
| `net::ERR_*` navigation failures, `WebDriverException` (navigation) | Chromium / Selenium | `ERR_BROWSER_NAVIGATION_FAILED` |
| "Target closed" / `SessionNotCreatedException` | Playwright / Selenium | `ERR_BROWSER_CRASHED` |
| robots.txt denial (`ROBOTSTXT_OBEY`) | Scrapy | `ERR_BROWSER_ROBOTS_DISALLOWED` |
| `scrapy.exceptions.DropItem` | Scrapy | `ERR_BROWSER_DROP_ITEM` |
| `scrapy.exceptions.IgnoreRequest` | Scrapy | `ERR_BROWSER_IGNORE_REQUEST` |
| `OSError` on queue / dataset persistence | Crawlee | `ERR_BROWSER_STORAGE_IO` |

## 44.2 Ownership, Thread-Safety & Complexity

| Type / Class | Ownership & Process Lifecycle | Thread-Safety | Complexity / Notes |
| :--- | :--- | :--- | :--- |
| `Browser` / `WebDriver` | Owns browser/driver child process; sends graceful close + SIGKILL fallback on `$drop` | Async-safe via single CDP/BiDi multiplexed pipe | Launch ~200–600 ms; reuse one `Browser` with many `BrowserContext`s |
| `BrowserContext` | Isolated incognito profile (cookies, localStorage, proxy) | Context-affine; pages within context share cookies | ~5–15 ms to create |
| `Page` / `Locator` | `Locator` is a lazy selector recipe (zero DOM handle leak) | Not thread-safe; bind 1 `Page` per `$routine` | Auto-waits for visibility, stability, and enabled state |
| `RequestQueue` / `CrawleeDataset` | Disk-backed WAL + in-memory index under `storage_dir` | Concurrent `$routine` safe (internal async lock) | `add_request` O(1) hash dedup by `unique_key` |
| `AutoscaledPool` | Dynamically scales `$routine` concurrency based on CPU/RAM pressure | Internal work-stealing scheduler | Bounded by `[min_concurrency, max_concurrency]` |

## 44.3 Edge Cases & Normative Behaviors

| Case | Required Behavior |
| :--- | :--- |
| `Locator` matching multiple elements | Action methods (`click`, `fill`, `inner_text`) fail with `BrowserCrawlError::ERR_BROWSER_STRICT_MODE_VIOLATION` unless `.first()` / `.nth(i)` is selected |
| DOM re-render during interaction | `Locator` re-evaluates selector automatically; `WebElement` fails with `BrowserCrawlError::ERR_BROWSER_ELEMENT_DETACHED` |
| `RequestQueue::add_request` with duplicate `unique_key` | Returns `false` (`was_already_present`) and does not re-enqueue |
| HTTP `403` / `429` in `Crawlee` | `SessionPool::retire_session` marks session bad and rotates proxy/cookies on retry |
| `PlaywrightCrawler` with `headless = false` without `$DISPLAY` | Fails fast with `BrowserCrawlError::ERR_BROWSER_CRASHED` (Linux requires X11/Wayland or Xvfb) |

## 44.4 Cross-Language Equivalence Map

| Concept | Vetra (`$std::playwright`, `selenium`, `scrapy`, `crawlee`) | C++ | Python | Rust | Java |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Browser automation | `Playwright`, `Page`, `Locator` | Chrome DevTools Protocol over `libwebsockets` / `Boost.Beast` (no first-party C++ Playwright) | `playwright.sync_api` / `async_api` | `chromiumoxide` / `playwright-rs` | `com.microsoft.playwright` |
| WebDriver | `WebDriver`, `WebElement` | `webdriverxx` (W3C WebDriver REST client) | `selenium.webdriver` | `thirtyfour` / `fantoccini` | `org.openqa.selenium` |
| Spider / Crawler | `Spider`, `CrawlerProcess` | `libcurl` multi-handle + `gumbo-parser` (hand-rolled scheduler) | `scrapy.Spider` | `spider` | `webmagic` / `crawler4j` |
| Autoscaled queue | `AutoscaledPool`, `RequestQueue` | custom thread pool + `RocksDB` / `LMDB` queue | `crawlee` | custom `tokio` + `sled` | N/A |

## 44.5 Platform Notes & Test / Benchmark Guidance

- **Linux Containers**: Set `--disable-dev-shm-usage` or mount `/dev/shm >= 1 GiB` for Chromium tabs; `Browser` cleans up zombie processes on `$drop`.

```vetra
$test: "scrapy_selector_and_rfp_dupefilter" {
    $var: HtmlResponse resp <- HtmlResponse::from_html("https://vetra.local", "<html><body><a href='/p/1'>One[/a]</body></html>");
    $var: $list[str] links <- resp.css("a::attr(href)").getall();
    assert_eq(links.len(), 1usize);
    $var: RFPDupeFilter df <- RFPDupeFilter::new();
    $var: ScrapyRequest req <- ScrapyRequest::new("https://vetra.local/p/1");
    assert_false(df.request_seen(&req));
    assert_true(df.request_seen(&req));
}

$bench: "parsel_css_extract_100_nodes" {
    $var: str html <- "<ul>" + "<li>x</li>".repeat(100usize) + "</ul>";   # 100 <li> nodes
    $var: HtmlResponse resp <- HtmlResponse::from_html("https://vetra.local", html);
    $var: $list[str] out <- resp.css("li::text").getall();
    assert_eq(out.len(), 100usize);
}
```


## Additional source libraries: browser automation (add-only mapping rows)

Libraries of the same function that were not yet named in this document. Each maps to the existing public names of this module family; no new module is created.

| Source library | What it does | Vetra equivalent |
| :--- | :--- | :--- |
| `pyautogui` | screen, mouse and keyboard automation | desktop input injection is a platform bridge, not built; page level automation is the browser module |
| `puppeteer` | drives a browser over its debugging protocol | browser automation sessions of the scraping module (page, element, navigation, evaluate) |

## Container adapters

The unified value container (`docs/conventions/unified-value-container-format.md`) is the common format for sending and storing the messages of this module. Part `container` adds adapters; the public API above is unchanged. Each record is one sequential struct: schema name (text), version (uint 1), then the fields. Decoding verifies the whole value with the limits of the receiver first; wrong schema, wrong field kind, truncation and trailing children are refused. Sealing and encryption use the envelope of the container (`seal_value`, `open_value`, `encrypt_value`, `decrypt_value` in `std/crypto/secure_transport`).

| Functions | Schema | Fields in order |
| :--- | :--- | :--- |
| `net_container_http_request_encode` / `_decode` | `net_http_request` version 1 | method (text), target (text), minor (uint), head (bytes), body (bytes) |
| `net_container_http_response_encode` / `_decode` | `net_http_response` version 1 | minor (uint), status (uint), reason (text), head (bytes), body (bytes) |
| `net_container_dns_rr_encode` / `_decode` | `net_dns_rr` version 1 | rtype (uint), rclass (uint), ttl (uint), name (text), rdata (bytes) |
| `net_container_socket_encode` / `_decode` | `net_socket` version 1 | family (uint), kind (uint), state (uint), port (uint) |
| `net_container_socket_address_encode` / `_decode` | `net_socket_address` version 1 | family (uint), kind (uint), port (uint), host (text) |
| `net_container_cookie_encode` / `_decode` | `net_cookie` version 1 | name (text), value (text), domain (text), path (text), expires (int), flags (uint) |
| `net_container_automation_result_encode` / `_decode` | `net_automation_result` version 1 | device (text), status (int), output (bytes) |
| `net_container_scrape_page_encode` / `_decode` | `net_scrape_page` version 1 | url (text), status (uint), body (bytes) |
