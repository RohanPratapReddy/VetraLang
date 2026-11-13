# NETWORK SOCKETS & DPDK PACKET ACCELERATION STANDARD LIBRARY SPECIFICATION ($std::net)

- **NOTE**: This specification defines the architecture, socket interfaces, QUIC v1 endpoint/connection API and state machine, and kernel-bypass DPDK (Data Plane Development Kit) / AF_XDP packet ring bindings for `$std::net`, powered at runtime by [`network-engine.md`](../../engines/network-engine.md) (`IoUringWaitFreeReactor`, `HierarchicalTimingWheel`, `ZeroCopyPacketRing`). For high-level HTTP/1.1–3, FastAPI/GraphQL/gRPC routers, and full-stack Next.js/Django application servers built atop these sockets, see [`$std::backend`](../backend/std-backend-library.md); HTTP clients are in [`std-http-client-library.md`](std-http-client-library.md); TLS is in [`../crypto/std-ssl-tls-library.md`](../crypto/std-ssl-tls-library.md); network automation (SSH/NETCONF) in [`std-net-automation-library.md`](std-net-automation-library.md).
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
| **`$std::net::tls`** | TLS 1.2/1.3 & mTLS encrypted socket wrappers backed by [`$std::ssl`](../crypto/std-ssl-tls-library.md) (normative API: `TlsConnector`/`TlsAcceptor`/`TlsStream` in the TLS doc §4) | `$vmem.$tier2_dram` | ASYNC |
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
    $fn:"is_loopback"(&self) -> bool;  $fn:"is_private"(&self) -> bool;             # 127/8; 10/8, 172.16/12, 192.168/16
    $fn:"is_link_local"(&self) -> bool;  $fn:"is_multicast"(&self) -> bool;         # 169.254/16; 224/4
    $fn:"is_broadcast"(&self) -> bool;  $fn:"is_unspecified"(&self) -> bool;  $fn:"is_documentation"(&self) -> bool;   # 255.255.255.255; 0.0.0.0; 192.0.2/24, 198.51.100/24, 203.0.113/24
    $fn:"is_global"(&self) -> bool;                                                 # not private/loopback/link-local/CGNAT 100.64/10/benchmarking 198.18/15/reserved 240/4
    $fn:"to_ipv6_mapped"(&self) -> Ipv6Addr;                                        # ::ffff:a.b.c.d
    $fn:"to_u32_be"(&self) -> u32;
    $fn:"to_string"(&self) -> string;
}
$struct: Ipv6Addr { $buf[u8, 16] octets;
    $static $fn:"parse"(&str s) -> Result[Ipv6Addr, NetError];                       # RFC 5952 canonical output; accepts "::", embedded IPv4 tail, rejects zone ids (carried by SocketAddr.scope_id)
    $fn:"is_loopback"(&self) -> bool;  $fn:"is_unspecified"(&self) -> bool;  $fn:"is_multicast"(&self) -> bool;
    $fn:"is_unique_local"(&self) -> bool;  $fn:"is_unicast_link_local"(&self) -> bool;          # fc00::/7 ; fe80::/10
    $fn:"to_ipv4_mapped"(&self) -> Option[Ipv4Addr];
    $fn:"segments"(&self) -> $arr[u16, 8];
    $fn:"to_string"(&self) -> string;
}
$enum: IpAddr { V4(Ipv4Addr), V6(Ipv6Addr) }
$struct: IpNet { IpAddr addr; u8 prefix_len;
    $static $fn:"parse"(&str cidr) -> Result[IpNet, NetError];                       # "10.0.0.0/8", "2001:db8::/32"
    $fn:"contains"(&self, &IpAddr a) -> bool;
    $fn:"network"(&self) -> IpAddr;  $fn:"broadcast"(&self) -> Option[IpAddr];  $fn:"netmask"(&self) -> IpAddr;
    $fn:"hosts"(&self) -> $iter[IpAddr];                                            # generator; skips network/broadcast for IPv4 prefixes <= /30
    $fn:"subnets"(&self, u8 new_prefix) -> Result[$iter[IpNet], NetError];
    $fn:"supernet"(&self) -> Option[IpNet];
    $fn:"overlaps"(&self, &IpNet o) -> bool;
}
$fn:"aggregate_cidrs"(&$list[IpNet] nets) -> $list[IpNet];                          # collapse/merge adjacent and covered prefixes (Python ipaddress.collapse_addresses)

$struct: SocketAddr {
    string ip_address;
    u16 port;
    $field: Option[u32] scope_id;        # IPv6 zone / interface index (fe80::1%eth0)
    $field: Option[u32] flowinfo;
    $static $fn:"parse"(&str s) -> Result[SocketAddr, NetError];                    # "1.2.3.4:80", "[::1]:443", "[fe80::1%2]:22"
    $fn:"ip"(&self) -> IpAddr;
    $fn:"is_ipv6"(&self) -> bool;
}
```

All `COMPUTE`, `Copy`, `Send + Sync`. `SocketAddr` retains the string `ip_address` field of earlier drafts for source compatibility; `ip()` returns the typed form.

## 2.2 TCP (`TcpStream`, `TcpListener`)

```vetra
$class: "TcpStream" {
    $static $fn:"connect"(SocketAddr addr) -> $handle[Result[TcpStream, NetError]];                                   # ASYNC
    $static $fn:"connect_timeout"(SocketAddr addr, u64 timeout_ms) -> $handle[Result[TcpStream, NetError]];           # ASYNC; ERR_NET_TIMED_OUT
    $static $fn:"connect_host"(&str host, u16 port, ConnectOptions opts <- ConnectOptions::default()) -> $handle[Result[TcpStream, NetError]];   # ASYNC: resolve + Happy Eyeballs v2 (RFC 8305: IPv6 first, 250 ms stagger, resolution delay 50 ms)
    $fn:"read"(&mut self, &mut $buf[u8] buffer) -> $handle[Result[u64, NetError]];                                    # ASYNC; Ok(0) = peer FIN
    $fn:"read_exact"(&mut self, &mut $buf[u8] buffer) -> $handle[Result[$void, NetError]];                            # ASYNC; ERR_NET_UNEXPECTED_EOF if FIN first
    $fn:"read_vectored"(&mut self, &mut $list[$buf[u8]] bufs) -> $handle[Result[u64, NetError]];                      # readv / io_uring READV
    $fn:"peek"(&self, &mut $buf[u8] buffer) -> $handle[Result[u64, NetError]];                                        # MSG_PEEK
    $fn:"write"(&mut self, &$buf[u8] buffer) -> $handle[Result[u64, NetError]];                                       # ASYNC; may write fewer bytes than buffer.len()
    $fn:"write_all"(&mut self, &$buf[u8] buffer) -> $handle[Result[$void, NetError]];                                 # ASYNC; loops until done
    $fn:"write_vectored"(&mut self, &$list[$buf[u8]] bufs) -> $handle[Result[u64, NetError]];                         # writev
    $fn:"send_zerocopy"(&mut self, &$buf[u8] buffer) -> $handle[Result[$void, NetError]];                             # ASYNC: MSG_ZEROCOPY / io_uring SEND_ZC; completes when the NIC no longer references the pages (buffer must stay alive: the handle owns a borrow token)
    $fn:"sendfile"(&mut self, &FileHandle file, u64 offset, u64 count) -> $handle[Result[u64, NetError]];             # ASYNC: sendfile(2)/splice; kernel-side copy
    $fn:"flush"(&mut self) -> $handle[Result[$void, NetError]];                                                       # drains user-space write queue (not an fsync of the peer)
    $fn:"shutdown"(&mut self, ShutdownHow how) -> $handle[Result[$void, NetError]];                                   # ASYNC
    $fn:"split"(self) -> (TcpReadHalf, TcpWriteHalf);                                                                 # COMPUTE; independent full-duplex halves
    $fn:"close"(self) -> void;                                                                                        # COMPUTE: immediate release
    $fn:"local_addr"(&self) -> Result[SocketAddr, NetError];                                                          # COMPUTE
    $fn:"peer_addr"(&self) -> Result[SocketAddr, NetError];
    $fn:"set_nodelay"(&mut self, bool enable) -> Result[$void, NetError];                                             # TCP_NODELAY (COMPUTE: one setsockopt)
    $fn:"set_keepalive"(&mut self, Option[KeepAlive] ka) -> Result[$void, NetError];
    $fn:"set_linger"(&mut self, Option[u32] seconds) -> Result[$void, NetError];
    $fn:"set_recv_buffer_size"(&mut self, u32 bytes) -> Result[$void, NetError];
    $fn:"set_send_buffer_size"(&mut self, u32 bytes) -> Result[$void, NetError];
    $fn:"set_user_timeout"(&mut self, u32 ms) -> Result[$void, NetError];                                             # TCP_USER_TIMEOUT (Linux)
    $fn:"set_congestion_control"(&mut self, &str algo) -> Result[$void, NetError];                                    # "cubic", "bbr", "reno"
    $fn:"set_tos"(&mut self, u8 tos) -> Result[$void, NetError];                                                      # DSCP/ECN
    $fn:"set_ttl"(&mut self, u32 ttl) -> Result[$void, NetError];
    $fn:"set_quickack"(&mut self, bool on) -> Result[$void, NetError];
    $fn:"set_cork"(&mut self, bool on) -> Result[$void, NetError];                                                    # TCP_CORK / TCP_NOPUSH
    $fn:"set_fastopen_connect"(&mut self, bool on) -> Result[$void, NetError];
    $fn:"tcp_info"(&self) -> Result[TcpInfo, NetError];                                                               # TCP_INFO (rtt, cwnd, retrans...)
    $fn:"take_error"(&mut self) -> Option[NetError];                                                                  # SO_ERROR
}
$struct: ConnectOptions { u64 connect_timeout_ms <- 10000u64; Option[SocketAddr] bind_local; Option[string] bind_device; bool happy_eyeballs <- true; bool fastopen <- false; bool mptcp <- false; }
$struct: KeepAlive { u32 idle_secs <- 7200u32; u32 interval_secs <- 75u32; u32 probes <- 9u32; }
$enum: ShutdownHow : u8 { Read = 0, Write = 1, Both = 2 }
$struct: TcpInfo { u32 rtt_us; u32 rttvar_us; u32 snd_cwnd; u32 snd_mss; u32 retransmits; u32 total_retrans; u64 bytes_acked; u64 bytes_received; u32 delivery_rate_bps_lo; }

$class: "TcpListener" {
    $static $fn:"bind"(SocketAddr addr) -> Result[TcpListener, NetError];                                             # COMPUTE: bind + listen (backlog 128)
    $static $fn:"bind_with"(SocketAddr addr, ListenOptions opts) -> Result[TcpListener, NetError];
    $fn:"accept"(&self) -> $handle[Result[(TcpStream, SocketAddr), NetError]];                                        # ASYNC; accept4(SOCK_NONBLOCK|SOCK_CLOEXEC)
    $fn:"accept_multishot"(&self) -> $handle[$stream[Result[(TcpStream, SocketAddr), NetError]]];                     # ASYNC: one io_uring multishot-accept SQE feeds a stream
    $fn:"incoming"(&self) -> $stream[Result[TcpStream, NetError]];
    $fn:"local_addr"(&self) -> Result[SocketAddr, NetError];
    $fn:"local_port"(&self) -> u16;
}
$struct: ListenOptions { i32 backlog <- 128; bool reuse_addr <- true; bool reuse_port <- false; bool only_v6 <- false; bool defer_accept <- false; bool fastopen <- false; Option[string] bind_device; }
```

Execution classes: `connect*`, `read*`, `write*`, `send_zerocopy`, `sendfile`, `shutdown`, `accept*`, `flush` = `ASYNC`; getters/setters, `split`, `close`, `local_addr`/`peer_addr`, `bind` = `COMPUTE`. Thread-safety: `read` and `write` from different tasks on one `TcpStream` is safe through `split()`; concurrent same-direction use requires `&mut` (single owner). Complexity per call: one SQE (io_uring) or one syscall (epoll). `SIGPIPE` is never raised (`MSG_NOSIGNAL`/`SO_NOSIGPIPE`).

## 2.3 UDP (`UdpSocket`)

```vetra
$class: "UdpSocket" {
    $static $fn:"bind"(SocketAddr addr) -> Result[UdpSocket, NetError];                                               # COMPUTE
    $static $fn:"bind_with"(SocketAddr addr, UdpOptions opts) -> Result[UdpSocket, NetError];
    $fn:"connect"(&mut self, SocketAddr peer) -> Result[$void, NetError];                                             # COMPUTE: sets default peer + kernel filters other sources
    $fn:"send_to"(&self, &$buf[u8] data, SocketAddr target) -> $handle[Result[u64, NetError]];                        # ASYNC; datagram is atomic: all or nothing
    $fn:"recv_from"(&self, &mut $buf[u8] buffer) -> $handle[Result[(u64, SocketAddr), NetError]];                     # ASYNC; datagram larger than buffer is truncated (MSG_TRUNC reported by recv_msg)
    $fn:"send"(&self, &$buf[u8] data) -> $handle[Result[u64, NetError]];                                              # connected socket
    $fn:"recv"(&self, &mut $buf[u8] buffer) -> $handle[Result[u64, NetError]];
    $fn:"recv_msg"(&self, &mut $buf[u8] buffer, &mut RecvMeta meta) -> $handle[Result[u64, NetError]];                # recvmsg with ancillary data (pktinfo, ECN, TTL, timestamp, truncation flag)
    $fn:"send_batch"(&self, &$list[UdpPacket] pkts) -> $handle[Result[u32, NetError]];                                # sendmmsg / io_uring batch; returns number sent
    $fn:"recv_batch"(&self, &mut $list[UdpPacket] pkts) -> $handle[Result[u32, NetError]];                            # recvmmsg
    $fn:"send_gso"(&self, &$buf[u8] data, u16 segment_size, SocketAddr target) -> $handle[Result[u64, NetError]];     # UDP_SEGMENT: one syscall, N wire datagrams
    $fn:"set_gro"(&mut self, bool on) -> Result[$void, NetError];                                                     # UDP_GRO receive coalescing
    $fn:"set_broadcast"(&mut self, bool on) -> Result[$void, NetError];
    $fn:"join_multicast_v4"(&mut self, Ipv4Addr group, Ipv4Addr iface) -> Result[$void, NetError];
    $fn:"leave_multicast_v4"(&mut self, Ipv4Addr group, Ipv4Addr iface) -> Result[$void, NetError];
    $fn:"join_multicast_v6"(&mut self, Ipv6Addr group, u32 iface_index) -> Result[$void, NetError];
    $fn:"leave_multicast_v6"(&mut self, Ipv6Addr group, u32 iface_index) -> Result[$void, NetError];
    $fn:"set_multicast_loop"(&mut self, bool on) -> Result[$void, NetError];
    $fn:"set_multicast_ttl"(&mut self, u32 ttl) -> Result[$void, NetError];
    $fn:"set_recv_ecn"(&mut self, bool on) -> Result[$void, NetError];
    $fn:"set_dont_fragment"(&mut self, bool on) -> Result[$void, NetError];                                           # IP_MTU_DISCOVER=DO / IPV6_DONTFRAG (QUIC PMTU)
    $fn:"local_addr"(&self) -> Result[SocketAddr, NetError];
    $fn:"local_port"(&self) -> u16;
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
    $fn:"read"(&mut self, &mut $buf[u8] b) -> $handle[Result[u64, NetError]];
    $fn:"write"(&mut self, &$buf[u8] b) -> $handle[Result[u64, NetError]];
    $fn:"send_fds"(&mut self, &$buf[u8] data, &$list[FileHandle] fds) -> $handle[Result[u64, NetError]];        # SCM_RIGHTS
    $fn:"recv_fds"(&mut self, &mut $buf[u8] data, usize max_fds) -> $handle[Result[(u64, $list[FileHandle]), NetError]];
    $fn:"peer_cred"(&self) -> Result[PeerCred, NetError];                                                      # SO_PEERCRED / LOCAL_PEERCRED: pid, uid, gid
}
$struct: PeerCred { u32 pid; u32 uid; u32 gid; }
$class: "UnixListener" { $static $fn:"bind"(&UnixAddr addr) -> Result[UnixListener, NetError]; $fn:"accept"(&self) -> $handle[Result[(UnixStream, UnixAddr), NetError]]; }
$class: "UnixDatagram" { $static $fn:"bind"(&UnixAddr addr) -> Result[UnixDatagram, NetError]; $fn:"send_to"(&self, &$buf[u8] d, &UnixAddr t) -> $handle[Result[u64, NetError]]; $fn:"recv_from"(&self, &mut $buf[u8] b) -> $handle[Result[(u64, UnixAddr), NetError]]; }
$class: "UnixSeqPacket" { $static $fn:"connect"(&UnixAddr a) -> $handle[Result[UnixSeqPacket, NetError]]; $fn:"send"(&self, &$buf[u8] m) -> $handle[Result[u64, NetError]]; $fn:"recv"(&self, &mut $buf[u8] b) -> $handle[Result[u64, NetError]]; }   # message boundaries preserved
```
Windows maps `UnixStream`/`UnixListener` to `AF_UNIX` (Windows 10 1803+); fd passing is Unix-only (`ERR_NET_UNSUPPORTED_PLATFORM`).

## 2.5 DNS (`$std::net::dns`)

```vetra
$fn:"lookup_host"(&str host, u16 port) -> $handle[Result[$list[SocketAddr], NetError]];                  # ASYNC: getaddrinfo-compatible (RFC 6724 ordering); uses the system resolver or the built-in stub
$class: "Resolver" {
    $static $fn:"system"() -> Result[Resolver, NetError];                                                # /etc/resolv.conf, nsswitch, search domains, ndots
    $static $fn:"new"(ResolverConfig cfg) -> Resolver;
    $fn:"resolve_ip"(&self, &str name) -> $handle[Result[$list[IpAddr], NetError]];                      # A + AAAA in parallel
    $fn:"query"(&self, &str name, DnsRecordType t) -> $handle[Result[$list[DnsRecord], NetError]];       # A, AAAA, CNAME, MX, TXT, SRV, NS, PTR, CAA, HTTPS/SVCB, SOA
    $fn:"reverse"(&self, IpAddr ip) -> $handle[Result[$list[string], NetError]];
    $fn:"flush_cache"(&self) -> void;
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

`TlsConnector`, `TlsAcceptor` and `TlsStream` are **defined normatively in [`std-ssl-tls-library.md`](../crypto/std-ssl-tls-library.md) §4.2** (async `connect`/`accept`/`read`/`write`/`shutdown`, configs, resumption, 0-RTT, ECH). This document re-exports them under `$std::net::tls` and does not define a second copy (one owner per symbol). The previous draft's `TlsConnector::from_ssl_context(SSLContext)` / `TlsAcceptor::from_ssl_context(SSLContext)` constructors are retained for source compatibility as thin adapters declared in the TLS document; their `connect`/`accept` are `ASYNC`. Typical use over the sockets above:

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
    $mtd:"bind"(&mut self, SocketAddr addr) -> Result[$void, SocketTimeoutError];
    $mtd:"listen"(&mut self, i32 backlog <- 128) -> Result[$void, SocketTimeoutError];
    $mtd:"accept"(&mut self) -> Result[(Socket, SocketAddr), SocketTimeoutError];
    $mtd:"connect"(&mut self, SocketAddr addr) -> Result[$void, SocketTimeoutError];
    $mtd:"connect_ex"(&mut self, SocketAddr addr) -> i32;
    $mtd:"send"(&mut self, &$buf[u8] data, u32 flags <- 0u32) -> Result[usize, SocketTimeoutError];
    $mtd:"sendall"(&mut self, &$buf[u8] data, u32 flags <- 0u32) -> Result[$void, SocketTimeoutError];
    $mtd:"recv"(&mut self, usize bufsize, u32 flags <- 0u32) -> Result[$buf[u8], SocketTimeoutError];
    $mtd:"recvfrom"(&mut self, usize bufsize, u32 flags <- 0u32) -> Result[($buf[u8], SocketAddr), SocketTimeoutError];
    $mtd:"sendto"(&mut self, &$buf[u8] data, SocketAddr addr) -> Result[usize, SocketTimeoutError];
    $mtd:"setsockopt"(&mut self, SocketOptionLevel level, u32 optname, i32 value) -> Result[$void, NetError];
    $mtd:"getsockopt"(&self, SocketOptionLevel level, u32 optname) -> Result[i32, NetError];
    $mtd:"settimeout"(&mut self, Option[f64] timeout_secs) -> void;
    $mtd:"setblocking"(&mut self, bool flag) -> void;
    $mtd:"shutdown"(&mut self, i32 how) -> void;
    $mtd:"close"(&mut self) -> void;
}

$cls: "TCPServer"          { $static $method: "new"(SocketAddr addr, Any handler_cls) -> Result[TCPServer, NetError]; $mtd:"serve_forever"(&mut self) -> void; $mtd:"shutdown"(&mut self) -> void; }
$cls: "UDPServer"          { $static $method: "new"(SocketAddr addr, Any handler_cls) -> Result[UDPServer, NetError]; $mtd:"serve_forever"(&mut self) -> void; }
$cls: "ThreadingTCPServer" { $static $method: "new"(SocketAddr addr, Any handler_cls) -> Result[ThreadingTCPServer, NetError]; $mtd:"serve_forever"(&mut self) -> void; }
$trait: StreamRequestHandler   { $fn:"handle"(&mut self) -> void; }
$trait: DatagramRequestHandler { $fn:"handle"(&mut self) -> void; }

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
$cls: "TwistedFailure" { $field: str error_type; $field: str message; $mtd:"getErrorMessage"(&self) -> str; }

$cls: "Deferred"[T] {
    $static $method: "new"() -> Deferred[T];
    $mtd:"addCallback"(&mut self, fn(T) -> Any cb) -> Self;
    $mtd:"addErrback"(&mut self, fn(&TwistedFailure) -> Any eb) -> Self;
    $mtd:"addBoth"(&mut self, fn(Any) -> Any cb) -> Self;
    $mtd:"callback"(&mut self, T result) -> void;
    $mtd:"errback"(&mut self, TwistedFailure fail) -> void;
}

$cls: "DeferredList" {
    $static $method: "new"(&$list[Deferred[Any]] deferreds, bool fireOnOneCallback <- false, bool fireOnOneErrback <- false) -> Deferred[$list[(bool, Any)]];
}

$trait: TwistedProtocol {
    $fn:"connectionMade"(&mut self) -> void;
    $fn:"dataReceived"(&mut self, &$buf[u8] data) -> void;
    $fn:"connectionLost"(&mut self, Option[TwistedFailure] reason <- None) -> void;
}

$cls: "LineReceiver"        $impl TwistedProtocol { $mtd:"sendLine"(&mut self, &$buf[u8] line) -> void; $mtd:"lineReceived"(&mut self, &$buf[u8] line) -> void; $mtd:"connectionMade"(&mut self) -> void; $mtd:"dataReceived"(&mut self, &$buf[u8] d) -> void; $mtd:"connectionLost"(&mut self, Option[TwistedFailure] r <- None) -> void; }
$cls: "NetstringReceiver"   $impl TwistedProtocol { $mtd:"sendString"(&mut self, &$buf[u8] s) -> void; $mtd:"stringReceived"(&mut self, &$buf[u8] s) -> void; $mtd:"connectionMade"(&mut self) -> void; $mtd:"dataReceived"(&mut self, &$buf[u8] d) -> void; $mtd:"connectionLost"(&mut self, Option[TwistedFailure] r <- None) -> void; }
$cls: "Int32StringReceiver" $impl TwistedProtocol { $mtd:"sendString"(&mut self, &$buf[u8] s) -> void; $mtd:"stringReceived"(&mut self, &$buf[u8] s) -> void; $mtd:"connectionMade"(&mut self) -> void; $mtd:"dataReceived"(&mut self, &$buf[u8] d) -> void; $mtd:"connectionLost"(&mut self, Option[TwistedFailure] r <- None) -> void; }

$cls: "TwistedFactory"            { $mtd:"buildProtocol"(&mut self, SocketAddr addr) -> Box[$dyn TwistedProtocol]; }
$cls: "ServerFactory"             { $mtd:"buildProtocol"(&mut self, SocketAddr addr) -> Box[$dyn TwistedProtocol]; }
$cls: "ClientFactory"             { $mtd:"buildProtocol"(&mut self, SocketAddr addr) -> Box[$dyn TwistedProtocol]; $mtd:"clientConnectionFailed"(&mut self, TwistedFailure reason) -> void; }
$cls: "ReconnectingClientFactory" { $field: f64 delay; $field: f64 maxDelay; $mtd:"resetDelay"(&mut self) -> void; }

$cls: "TCP4ServerEndpoint" { $static $method: "new"(&Reactor reactor, u16 port, str interface <- "") -> TCP4ServerEndpoint; $mtd:"listen"(&mut self, &ServerFactory protocolFactory) -> Deferred[Any]; }
$cls: "TCP4ClientEndpoint" { $static $method: "new"(&Reactor reactor, str host, u16 port, f64 timeout <- 30.0) -> TCP4ClientEndpoint; $mtd:"connect"(&mut self, &ClientFactory protocolFactory) -> Deferred[Box[$dyn TwistedProtocol]]; }
$cls: "SSL4ServerEndpoint" { $static $method: "new"(&Reactor reactor, u16 port, &SSLContext ctx) -> SSL4ServerEndpoint; $mtd:"listen"(&mut self, &ServerFactory protocolFactory) -> Deferred[Any]; }
$cls: "SSL4ClientEndpoint" { $static $method: "new"(&Reactor reactor, str host, u16 port, &SSLContext ctx) -> SSL4ClientEndpoint; $mtd:"connect"(&mut self, &ClientFactory protocolFactory) -> Deferred[Box[$dyn TwistedProtocol]]; }

$cls: "LoopingCall" { $static $method: "new"(fn() -> void f) -> LoopingCall; $mtd:"start"(&mut self, f64 interval, bool now <- true) -> Deferred[void]; $mtd:"stop"(&mut self) -> void; }

$cls: "Reactor" {
    $static $method: "default"() -> Reactor;
    $mtd:"listenTCP"(&mut self, u16 port, &ServerFactory factory, str interface <- "") -> void;
    $mtd:"connectTCP"(&mut self, str host, u16 port, &ClientFactory factory) -> void;
    $mtd:"listenUDP"(&mut self, u16 port, Box[$dyn TwistedProtocol] protocol) -> void;
    $mtd:"callLater"(&mut self, f64 delay, fn() -> void callable) -> void;
    $mtd:"run"(&mut self) -> void;
    $mtd:"stop"(&mut self) -> void;
}
$cls: "SelectReactor" { $static $method: "new"() -> Reactor; }
$cls: "EpollReactor"  { $static $method: "new"() -> Reactor; }
$cls: "IOCPReactor"   { $static $method: "new"() -> Reactor; }

# ==========================================
# 2E. Scapy Packet Manipulation, Crafting & Sniffing ($std::net::scapy)
# ==========================================
$trait: Packet {
    $fn:"build"(&self) -> $buf[u8];
    $fn:"show"(&self) -> str;
    $fn:"summary"(&self) -> str;
    $fn:"stack"(&self, Box[$dyn Packet] upper) -> PacketStack;
}

$cls: "PacketStack" $impl Packet { $mtd:"build"(&self) -> $buf[u8]; $mtd:"show"(&self) -> str; $mtd:"summary"(&self) -> str; $mtd:"stack"(&self, Box[$dyn Packet] upper) -> PacketStack; }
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

$cls: "PacketList"  { $field: $list[Box[$dyn Packet]] res; $mtd:"summary"(&self) -> str; $mtd:"filter"(&self, fn(&$dyn Packet) -> bool pred) -> PacketList; }
$cls: "SndRcvList"  { $field: $list[(Box[$dyn Packet], Box[$dyn Packet])] pairs; $mtd:"summary"(&self) -> str; }
$cls: "AsyncSniffer" {
    $static $method: "new"(str filter <- "", Option[str] iface <- None, Option[fn(&$dyn Packet) -> void] prn <- None, bool store <- true) -> AsyncSniffer;
    $mtd:"start"(&mut self) -> Result[void, ScapyInterfaceError];
    $mtd:"stop"(&mut self, bool join <- true) -> PacketList;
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
    $fn:"burst_rx"(&mut self, &mut $arr[DpdkPacketHeader, [32]] packets) -> u16;                                    # COMPUTE: non-blocking poll, returns 0..32
    $fn:"burst_rx_queue"(&mut self, u16 queue, &mut $arr[DpdkPacketHeader, [32]] packets) -> u16;
    $fn:"burst_tx"(&mut self, &$arr[DpdkPacketHeader, [32]] packets) -> u16;                                        # COMPUTE: returns number accepted by the TX ring; caller retries the rest
    $fn:"packet_data"(&self, &DpdkPacketHeader h) -> &$buf[u8];                                                     # zero-copy view into the mbuf
    $fn:"alloc_mbufs"(&mut self, u16 n, &mut $list[MbufRef] out) -> u16;
    $fn:"free_mbufs"(&mut self, &$list[MbufRef] mb) -> void;
    $fn:"stats"(&self) -> DpdkStats;                                                                                # COMPUTE; counters (ipackets, opackets, ibytes, obytes, imissed, ierrors, oerrors, rx_nombuf)
    $fn:"link_status"(&self) -> $handle[DpdkLinkStatus];                                                            # ASYNC
    $fn:"install_flow_rule"(&mut self, FlowRule rule) -> $handle[Result[FlowHandle, DpdkError]];                    # ASYNC: rte_flow (match eth/ip/udp/tcp fields -> queue/drop/mark/RSS)
    $fn:"remove_flow_rule"(&mut self, FlowHandle h) -> $handle[Result[$void, DpdkError]];
    $fn:"set_promiscuous"(&mut self, bool on) -> $handle[Result[$void, DpdkError]];
    $fn:"stop"(&mut self) -> $handle[Result[$void, DpdkError]];                                                     # ASYNC: drains queues, releases DMA mappings (strict ordering)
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
    $fn:"rx_burst"(&mut self, &mut $list[XdpFrame] out, u16 max) -> u16;                                           # COMPUTE: consumes RX ring, refills fill ring
    $fn:"tx_burst"(&mut self, &$list[XdpFrame] frames) -> u16;                                                      # COMPUTE: produces TX ring
    $fn:"kick"(&self) -> $handle[Result[$void, DpdkError]];                                                         # ASYNC: sendto() wakeup when need_wakeup flag set (the only syscall on the data path)
    $fn:"reclaim"(&mut self) -> u32;                                                                                # COMPUTE: completion ring -> free frames
    $fn:"stats"(&self) -> XdpStats;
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
    $fn:"connect"(&self, SocketAddr remote, &str server_name) -> $handle[Result[QuicConnection, QuicError]];       # ASYNC: completes at handshake confirmation (or at 0-RTT availability with connect_0rtt)
    $fn:"connect_0rtt"(&self, SocketAddr remote, &str server_name) -> $handle[Result[(QuicConnection, bool), QuicError]];   # ASYNC: bool = early data accepted-able (ticket present)
    $fn:"accept"(&self) -> $handle[Result[Option[QuicConnection], QuicError]];                                      # ASYNC; None after close()
    $fn:"local_addr"(&self) -> Result[SocketAddr, QuicError];
    $fn:"set_server_config"(&self, Shared[QuicConfig] cfg) -> void;                                                 # hot reload for new connections
    $fn:"close"(&self, u64 error_code, &str reason) -> $handle[Result[$void, QuicError]];                           # ASYNC: stop accepting, CONNECTION_CLOSE to all, wait for drain
    $fn:"stats"(&self) -> QuicEndpointStats;
}

$class: "QuicConnection" {
    $fn:"open_bi"(&self) -> $handle[Result[(QuicSendStream, QuicRecvStream), QuicError]];                           # ASYNC: waits for MAX_STREAMS credit
    $fn:"open_uni"(&self) -> $handle[Result[QuicSendStream, QuicError]];
    $fn:"accept_bi"(&self) -> $handle[Result[(QuicSendStream, QuicRecvStream), QuicError]];                         # ASYNC: next peer-initiated bidirectional stream
    $fn:"accept_uni"(&self) -> $handle[Result[QuicRecvStream, QuicError]];
    $fn:"send_datagram"(&self, &$buf[u8] data) -> Result[$void, QuicError];                                         # COMPUTE: enqueue; ERR_QUIC_DATAGRAM_TOO_LARGE if > max_datagram_size(); may be dropped under congestion
    $fn:"recv_datagram"(&self) -> $handle[Result[$buf[u8], QuicError]];                                             # ASYNC
    $fn:"max_datagram_size"(&self) -> Option[u16];
    $fn:"remote_addr"(&self) -> SocketAddr;
    $fn:"rtt"(&self) -> u64;                                                                                        # smoothed RTT in microseconds
    $fn:"stats"(&self) -> QuicConnStats;
    $fn:"alpn"(&self) -> Option[string];
    $fn:"peer_transport_params"(&self) -> &QuicTransportParams;
    $fn:"export_keying_material"(&self, &$buf[u8] label, &$buf[u8] context, usize len) -> Result[Zeroizing[$buf[u8]], QuicError];
    $fn:"migrate"(&self, SocketAddr new_local) -> $handle[Result[$void, QuicError]];                                # ASYNC: path validation (PATH_CHALLENGE/RESPONSE) before switching
    $fn:"rebind"(&self) -> $handle[Result[$void, QuicError]];                                                       # NAT rebinding probe
    $fn:"update_keys"(&self) -> $handle[Result[$void, QuicError]];                                                  # 1-RTT key update (RFC 9001 6)
    $fn:"close"(&self, u64 error_code, &str reason) -> void;                                                        # COMPUTE: queues CONNECTION_CLOSE; enters closing/draining
    $fn:"closed"(&self) -> $handle[QuicCloseReason];                                                                # ASYNC: resolves at the end of the drain period (3 x PTO)
}

$class: "QuicSendStream" {
    $fn:"write"(&mut self, &$buf[u8] data) -> $handle[Result[u64, QuicError]];                                      # ASYNC: completes when accepted into the send buffer (stream + connection flow control)
    $fn:"write_all"(&mut self, &$buf[u8] data) -> $handle[Result[$void, QuicError]];
    $fn:"finish"(&mut self) -> Result[$void, QuicError];                                                            # COMPUTE: queues FIN
    $fn:"reset"(&mut self, u64 error_code) -> void;                                                                 # RESET_STREAM
    $fn:"stopped"(&self) -> $handle[Option[u64]];                                                                   # ASYNC: peer STOP_SENDING error code
    $fn:"set_priority"(&mut self, i32 priority) -> void;                                                            # RFC 9218 urgency 0..7 + incremental
    $fn:"id"(&self) -> u64;
}
$class: "QuicRecvStream" {
    $fn:"read"(&mut self, &mut $buf[u8] buf) -> $handle[Result[Option[u64], QuicError]];                            # ASYNC; None = FIN received
    $fn:"read_chunk"(&mut self, usize max) -> $handle[Result[Option[QuicChunk], QuicError]];                        # zero-copy: chunk holds a refcounted slab of packet payload
    $fn:"read_to_end"(&mut self, usize limit) -> $handle[Result[$buf[u8], QuicError]];                              # ERR_QUIC_STREAM_LIMIT if > limit
    $fn:"stop"(&mut self, u64 error_code) -> void;                                                                  # STOP_SENDING
    $fn:"id"(&self) -> u64;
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
    $fn:"poll_once"(&mut self, u32 timeout_us) -> u32;               # number of completions harvested; 0 timeout = pure poll
    $fn:"register"(&mut self, &RawHandle h, Interest interest) -> Result[PollToken, NetError];
    $fn:"deregister"(&mut self, PollToken t) -> Result[$void, NetError];
}
$struct: Interest { bool readable; bool writable; bool priority; bool error; }
$struct: PollToken { u64 id; }

$class: "RoutinePerConnectionServer" {
    $attr: worker_pool_name: string;
    $attr: max_concurrent_routines: u64;
    $attr: high_watermark: u64;           # accepts are shed above this (default 90 % of max)
    $fn:"serve"(&self, TcpListener listener) -> $handle[Result[$void, NetError]];
    $fn:"stats"(&self) -> ServerStats;
}
$struct: ServerStats { u64 active; u64 accepted; u64 shed; u64 completed; }

$class: "DpdkNanoPacketPipeline" {
    $attr: port: DpdkPort;
    $attr: pipeline_width: u8;
    $fn:"run_burst_workers"(&mut self, u16 rss_queue) -> $handle[Result[$void, DpdkError]];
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

`TlsStream`, `TlsConnector`, `TlsAcceptor` are re-exported from `$std::net::tls` (owner: [`std-ssl-tls-library.md`](../crypto/std-ssl-tls-library.md)); they are intentionally not listed in this block to avoid duplicate symbol ownership.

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
| `TlsStream` | see TLS doc | `&mut self` for `read`/`write` | O(len) | ASYNC | Backed by `$std::ssl` |
| `Deferred[T]` | Single-assignment async callback chain | Reactor-thread affine (`$routine` safe) | O(callbacks) | ASYNC | Cancelling fires `CancelledError` errback |
| `QuicEndpoint` | Owns UDP socket(s), connection table (hash by CID), retry/reset keys | `Send + Sync` (internal sharding by CID) | O(1) per packet demux | ASYNC | one `$routine` per connection |
| `QuicConnection` / streams | Owns packet-number spaces, send/recv buffers (bounded by flow-control windows), TLS session | `&self` methods thread-safe; stream halves `&mut` single owner | AEAD per packet; loss detection O(sent packets in flight) | ASYNC | memory bounded by `initial_max_data` |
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
