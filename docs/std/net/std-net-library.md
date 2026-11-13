# NETWORK SOCKETS & DPDK PACKET ACCELERATION STANDARD LIBRARY SPECIFICATION ($std::net)

- **NOTE**: This specification defines the architecture, socket interfaces, QUIC v1 state machine, and kernel-bypass DPDK (Data Plane Development Kit) packet ring bindings for `$std::net`, powered at runtime by [`network-engine.md`](../../engines/network-engine.md) (`IoUringWaitFreeReactor`, `HierarchicalTimingWheel`, `ZeroCopyPacketRing`). For high-level HTTP/1.1–3, FastAPI/GraphQL/gRPC routers, and full-stack Next.js/Django application servers built atop these sockets, see [`$std::backend`](../backend/std-backend-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$std::net` spans both standard OS socket networking and high-performance kernel-bypass line-rate packet processing:

| Sub-Namespace | Description | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$std::net::tcp`** | Stream-oriented connection sockets, keepalive, nodelay options | `$vmem.$tier2_dram` |
| **`$std::net::udp`** | Connectionless datagrams, broadcast, IP multicast groups | `$vmem.$tier2_dram` |
| **`$std::net::socket`** | Python `socket` & `socketserver` stdlib (`Socket`, `AddressFamily`, `SocketKind`, `getaddrinfo`, `TCPServer`) | `$vmem.$tier2_dram` |
| **`$std::net::tls`** | TLS 1.2/1.3 & mTLS encrypted socket wrappers backed by [`$std::ssl`](../crypto/std-ssl-tls-library.md) | `$vmem.$tier2_dram` |
| **`$std::net::twisted`** | Event-driven reactors, `Deferred`, `Protocol`/`Factory`, endpoints (`Twisted` parity) | `$vmem.$tier2_dram` / `$routine` |
| **`$std::net::scapy`** | Interactive packet crafting (`Ether`/`IP`/`TCP`/`UDP`/`DNS`), L2/L3 send/sniff/`pcap` (`Scapy` parity) | Raw Socket / L2 Ring |
| **`$std::net::quic`** | QUIC v1 encrypted multiplexed streams, 0-RTT resumption | `$vmem.$tier2_dram` |
| **`$std::net::dpdk`** | Kernel-bypass direct NIC packet rings (100GbE+ line rate) | DMA Packet Memory Pools |

- **NIC MSI-X & NAPI Interrupt Coalescing Bridge**: Per-queue NIC RX/TX MSI-X IRQ affinity (`MsiXTable`) and NAPI poll budget throttling (`SoftIrqDispatcher::poll_budget`, `CustomInterruptConfig::coalesce_budget`) coordinate cleanly with [`$std::interrupts`](../systems/std-interrupts-library.md).

---

# 2. LOW-LEVEL TCP & UDP SOCKETS ($std::net::tcp & $std::net::udp)

```vetra
$struct: SocketAddr {
    string ip_address;
    u16 port;
}

$class: "TcpStream" {
    $fn:"connect"(SocketAddr addr) -> Result[TcpStream, string];
    $fn:"set_nodelay"(bool enable) -> Result[void, string];
    $fn:"read"(&mut $buf[u8] buffer) -> Result[u64, string];
    $fn:"write"(&$buf[u8] buffer) -> Result[u64, string];
    $fn:"close"() -> void;
}

$class: "TcpListener" {
    $fn:"bind"(SocketAddr addr) -> Result[TcpListener, string];
    $fn:"accept"() -> Result[(TcpStream, SocketAddr), string];
}

$class: "UdpSocket" {
    $fn:"bind"(SocketAddr addr) -> Result[UdpSocket, string];
    $fn:"send_to"(&$buf[u8] data, SocketAddr target) -> Result[u64, string];
    $fn:"recv_from"(&mut $buf[u8] buffer) -> Result[(u64, SocketAddr), string];
}
```

---

## 2B. TLS SOCKET WRAPPERS (`$std::net::tls`, backed by `$std::ssl` & `$std::openssl`)

```vetra
$class: "TlsStream" {
    $field: SSLSocket inner_ssl;
    $fn:"read"(&mut $buf[u8] buffer) -> Result[u64, SSLError];
    $fn:"write"(&$buf[u8] buffer) -> Result[u64, SSLError];
    $fn:"peer_certificate"($self_ref) -> Option<Certificate>;
    $fn:"alpn_protocol"($self_ref) -> Option<string>;
    $fn:"export_keying_material"(&$buf[u8] label, usize len, Option<&$buf[u8]> context) -> Result[$buf[u8], SSLError];
    $fn:"shutdown"(&mut $self) -> Result[void, SSLError];
}

$class: "TlsConnector" {
    $static $method: "from_ssl_context"(SSLContext ctx) -> TlsConnector;
    $mtd:"connect"($self_ref, TcpStream stream, string server_hostname) -> Result[TlsStream, SSLError];
}

$class: "TlsAcceptor" {
    $static $method: "from_ssl_context"(SSLContext ctx) -> TlsAcceptor;
    $mtd:"accept"($self_ref, TcpStream stream) -> Result[TlsStream, SSLError];
}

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
    $mtd:"bind"(&mut self, SocketAddr addr) -> Result[void, SocketTimeoutError];
    $mtd:"listen"(&mut self, i32 backlog <- 128) -> Result[void, SocketTimeoutError];
    $mtd:"accept"(&mut self) -> Result[(Socket, SocketAddr), SocketTimeoutError];
    $mtd:"connect"(&mut self, SocketAddr addr) -> Result[void, SocketTimeoutError];
    $mtd:"connect_ex"(&mut self, SocketAddr addr) -> i32;
    $mtd:"send"(&mut self, &$buf[u8] data, u32 flags <- 0u32) -> Result[usize, SocketTimeoutError];
    $mtd:"sendall"(&mut self, &$buf[u8] data, u32 flags <- 0u32) -> Result[void, SocketTimeoutError];
    $mtd:"recv"(&mut self, usize bufsize, u32 flags <- 0u32) -> Result[$buf[u8], SocketTimeoutError];
    $mtd:"recvfrom"(&mut self, usize bufsize, u32 flags <- 0u32) -> Result[($buf[u8], SocketAddr), SocketTimeoutError];
    $mtd:"sendto"(&mut self, &$buf[u8] data, SocketAddr addr) -> Result[usize, SocketTimeoutError];
    $mtd:"setsockopt"(&mut self, SocketOptionLevel level, u32 optname, i32 value) -> Result[void, string];
    $mtd:"getsockopt"($self_ref, SocketOptionLevel level, u32 optname) -> Result[i32, string];
    $mtd:"settimeout"(&mut self, Option[f64] timeout_secs) -> void;
    $mtd:"setblocking"(&mut self, bool flag) -> void;
    $mtd:"shutdown"(&mut self, i32 how) -> void;
    $mtd:"close"(&mut self) -> void;
}

$cls: "TCPServer"          { $static $method: "new"(SocketAddr addr, Any handler_cls) -> Result[TCPServer, string]; $mtd:"serve_forever"(&mut self) -> void; $mtd:"shutdown"(&mut self) -> void; }
$cls: "UDPServer"          { $static $method: "new"(SocketAddr addr, Any handler_cls) -> Result[UDPServer, string]; $mtd:"serve_forever"(&mut self) -> void; }
$cls: "ThreadingTCPServer" { $static $method: "new"(SocketAddr addr, Any handler_cls) -> Result[ThreadingTCPServer, string]; $mtd:"serve_forever"(&mut self) -> void; }
$trait: StreamRequestHandler   { $fn:"handle"(&mut self) -> void; }
$trait: DatagramRequestHandler { $fn:"handle"(&mut self) -> void; }

$fn:"create_connection"(SocketAddr addr, Option[f64] timeout <- None, Option[SocketAddr] source_address <- None) -> Result[Socket, SocketTimeoutError];
$fn:"create_server"(SocketAddr addr, AddressFamily family <- AddressFamily::AF_INET, i32 backlog <- 128, bool reuse_port <- false) -> Result[Socket, string];
$fn:"socketpair"(AddressFamily family <- AddressFamily::AF_UNIX, SocketKind kind <- SocketKind::SOCK_STREAM) -> Result[(Socket, Socket), string];
$fn:"getaddrinfo"(str host, u16 port, AddressFamily family <- AddressFamily::AF_UNSPEC) -> Result[$list[AddrInfo], string];
$fn:"getnameinfo"(SocketAddr sockaddr, i32 flags <- 0) -> Result[(str, str), string];
$fn:"getfqdn"(Option[str] name <- None) -> str;
$fn:"gethostname"() -> str;
$fn:"gethostbyname"(str hostname) -> Result[str, string];
$fn:"inet_pton"(AddressFamily family, str ip_string) -> Result[$buf[u8], string];
$fn:"inet_ntop"(AddressFamily family, &$buf[u8] packed_ip) -> Result[str, string];
$fn:"htonl"(u32 x) -> u32;
$fn:"htons"(u16 x) -> u16;
$fn:"ntohl"(u32 x) -> u32;
$fn:"ntohs"(u16 x) -> u16;

# ==========================================
# 2D. Twisted Event-Driven Networking ($std::net::twisted)
# ==========================================
$cls: "TwistedFailure" { $field: str error_type; $field: str message; $mtd:"getErrorMessage"($self_ref) -> str; }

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

$cls: "TwistedFactory"            { $mtd:"buildProtocol"(&mut self, SocketAddr addr) -> Box<dyn TwistedProtocol>; }
$cls: "ServerFactory"             { $mtd:"buildProtocol"(&mut self, SocketAddr addr) -> Box<dyn TwistedProtocol>; }
$cls: "ClientFactory"             { $mtd:"buildProtocol"(&mut self, SocketAddr addr) -> Box<dyn TwistedProtocol>; $mtd:"clientConnectionFailed"(&mut self, TwistedFailure reason) -> void; }
$cls: "ReconnectingClientFactory" { $field: f64 delay; $field: f64 maxDelay; $mtd:"resetDelay"(&mut self) -> void; }

$cls: "TCP4ServerEndpoint" { $static $method: "new"(&Reactor reactor, u16 port, str interface <- "") -> TCP4ServerEndpoint; $mtd:"listen"(&mut self, &ServerFactory protocolFactory) -> Deferred[Any]; }
$cls: "TCP4ClientEndpoint" { $static $method: "new"(&Reactor reactor, str host, u16 port, f64 timeout <- 30.0) -> TCP4ClientEndpoint; $mtd:"connect"(&mut self, &ClientFactory protocolFactory) -> Deferred[Box<dyn TwistedProtocol>]; }
$cls: "SSL4ServerEndpoint" { $static $method: "new"(&Reactor reactor, u16 port, &SSLContext ctx) -> SSL4ServerEndpoint; $mtd:"listen"(&mut self, &ServerFactory protocolFactory) -> Deferred[Any]; }
$cls: "SSL4ClientEndpoint" { $static $method: "new"(&Reactor reactor, str host, u16 port, &SSLContext ctx) -> SSL4ClientEndpoint; $mtd:"connect"(&mut self, &ClientFactory protocolFactory) -> Deferred[Box<dyn TwistedProtocol>]; }

$cls: "LoopingCall" { $static $method: "new"(fn() -> void f) -> LoopingCall; $mtd:"start"(&mut self, f64 interval, bool now <- true) -> Deferred[void]; $mtd:"stop"(&mut self) -> void; }

$cls: "Reactor" {
    $static $method: "default"() -> Reactor;
    $mtd:"listenTCP"(&mut self, u16 port, &ServerFactory factory, str interface <- "") -> void;
    $mtd:"connectTCP"(&mut self, str host, u16 port, &ClientFactory factory) -> void;
    $mtd:"listenUDP"(&mut self, u16 port, Box<dyn TwistedProtocol> protocol) -> void;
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
    $fn:"stack"(&self, Box<dyn Packet> upper) -> PacketStack;
}

$cls: "PacketStack" $impl Packet { $mtd:"build"(&self) -> $buf[u8]; $mtd:"show"(&self) -> str; $mtd:"summary"(&self) -> str; $mtd:"stack"(&self, Box<dyn Packet> upper) -> PacketStack; }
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

$cls: "PacketList"  { $field: $list[Box<dyn Packet>] res; $mtd:"summary"($self_ref) -> str; $mtd:"filter"($self_ref, fn(&dyn Packet) -> bool pred) -> PacketList; }
$cls: "SndRcvList"  { $field: $list[(Box<dyn Packet>, Box<dyn Packet>)] pairs; $mtd:"summary"($self_ref) -> str; }
$cls: "AsyncSniffer" {
    $static $method: "new"(str filter <- "", Option[str] iface <- None, Option[fn(&dyn Packet) -> void] prn <- None, bool store <- true) -> AsyncSniffer;
    $mtd:"start"(&mut self) -> Result[void, ScapyInterfaceError];
    $mtd:"stop"(&mut self, bool join <- true) -> PacketList;
}

$fn:"scapy_send"(&dyn Packet pkt, Option[str] iface <- None, u32 count <- 1u32, f64 inter <- 0.0) -> Result[void, ScapyInterfaceError];
$fn:"scapy_sendp"(&dyn Packet pkt, Option[str] iface <- None, u32 count <- 1u32) -> Result[void, ScapyInterfaceError];
$fn:"scapy_sr"(&dyn Packet pkt, f64 timeout <- 2.0, u32 retry <- 0u32, Option[str] iface <- None) -> Result[(SndRcvList, PacketList), ScapyInterfaceError];
$fn:"scapy_sr1"(&dyn Packet pkt, f64 timeout <- 2.0, u32 retry <- 0u32, Option[str] iface <- None) -> Result[Option[Box<dyn Packet>], ScapyInterfaceError];
$fn:"scapy_srp"(&dyn Packet pkt, f64 timeout <- 2.0, Option[str] iface <- None) -> Result[(SndRcvList, PacketList), ScapyInterfaceError];
$fn:"scapy_srp1"(&dyn Packet pkt, f64 timeout <- 2.0, Option[str] iface <- None) -> Result[Option[Box<dyn Packet>], ScapyInterfaceError];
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

---

# 3. KERNEL-BYPASS DPDK PACKET PROCESSING ($std::net::dpdk)

Enables poll-mode direct NIC packet ingestion for microsecond-latency network pipelines:

```vetra
$struct: DpdkPacketHeader {
    u64 timestamp_cycles;
    u16 packet_length;
    u16 port_id;
    u32 rss_hash;
}

$class: "DpdkPort" {
    $field: u16 port_id;
    $field: $buf[u8] rx_ring;
    $field: $buf[u8] tx_ring;

    $fn:"init"(u16 port, u16 rx_queues, u16 tx_queues) -> Result[DpdkPort, string];
    $fn:"burst_rx"(&mut $arr[DpdkPacketHeader, [32]] packets) -> u16;
    $fn:"burst_tx"(&$arr[DpdkPacketHeader, [32]] packets) -> u16;
}
```

---

# 4. STATE MACHINE LIFECYCLE MODEL ($stmac)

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

    $transition: ($from <- &$state_quic_connected_1rtt, $to <- &$state_quic_draining, $guard <- (connection_close_received == true)) {
        $current_state <- &$state_quic_draining;
    }

    $transition: ($from <- &$state_quic_draining, $to <- &$state_quic_closed, $guard <- (drain_timer_expired == true)) {
        $current_state <- &$state_quic_closed;
    }
}
```

---

# 5. ASYNC NETPOLLER & PARALLEL NANO-ROUTINE PACKET PIPELINE

Adds native Go-style `$netpoller` multiplexing and hardware DPDK parallel `$nano_routine` packet pipelines to `$std::net`:

- **`AsyncNetPoller`**: Wraps `io_uring` / `epoll` / `IOCP` readiness events into wakeups delivered directly to `$tc` `$p1` queues for parked `$routine` and `$micro_routine` sockets.
- **`RoutinePerConnectionServer`**: Spawns one isolated `$micro_routine` per active TCP/QUIC session, automatically shedding excess accepts via `$tc` backpressure above `$high_watermark`.
- **`DpdkNanoPacketPipeline`**: Executes `W`-wide parallel superscalar `$nano_routine` burst processing over `DpdkPort` RX rings pinned per SMT hyperthread.

```vetra
$class: "AsyncNetPoller" {
    $attr: backend: string;   # "io_uring" | "epoll" | "dpdk_pmd"
    $method: "poll_once"(uint32 timeout_us) -> uint32 { $ret 0; }
}

$class: "RoutinePerConnectionServer" {
    $attr: worker_pool_name: string;
    $attr: max_concurrent_routines: uint64;
    $method: "serve"(TcpListener listener) -> void {}
}

$class: "DpdkNanoPacketPipeline" {
    $attr: port: DpdkPort;
    $attr: pipeline_width: uint8;
    $method: "run_burst_workers"(uint16 rss_queue) -> void {}
}
```


---

# 6. EXPORT DECLARATIONS ($export)

```vetra
$export: {
    $enum: { AddressFamily, SocketKind, MsgFlags, SocketOptionLevel },
    $trait: { StreamRequestHandler, DatagramRequestHandler, TwistedProtocol, Packet },
    $obj: {
        TcpStream, TcpListener, UdpSocket, TlsStream, TlsConnector, TlsAcceptor,
        Socket, TCPServer, UDPServer, ThreadingTCPServer,
        TwistedFailure, Deferred, DeferredList, LineReceiver, NetstringReceiver, Int32StringReceiver,
        TwistedFactory, ServerFactory, ClientFactory, ReconnectingClientFactory,
        TCP4ServerEndpoint, TCP4ClientEndpoint, SSL4ServerEndpoint, SSL4ClientEndpoint,
        LoopingCall, Reactor, SelectReactor, EpollReactor, IOCPReactor,
        PacketStack, Ether, Dot1Q, ARP, IP, IPv6, ICMP, ICMPv6EchoRequest, TCP, UDP, DNSQR, DNSRR, DNS, BOOTP, DHCP, Raw,
        PacketList, SndRcvList, AsyncSniffer,
        DpdkPort, AsyncNetPoller, RoutinePerConnectionServer, DpdkNanoPacketPipeline
    },
    $struct: {
        SocketAddr, AddrInfo, DpdkPacketHeader,
        $state_quic_initial, $state_quic_handshaking, $state_quic_connected_1rtt,
        $state_quic_draining, $state_quic_closed, $state_quic_0rtt_resumed,
        $state_scapy_crafted, $state_scapy_transmitted, $state_scapy_answered
    },
    $fn: {
        create_connection, create_server, socketpair, getaddrinfo, getnameinfo, getfqdn, gethostname, gethostbyname,
        inet_pton, inet_ntop, htonl, htons, ntohl, ntohs,
        scapy_send, scapy_sendp, scapy_sr, scapy_sr1, scapy_srp, scapy_srp1,
        scapy_sniff, scapy_wrpcap, scapy_rdpcap, scapy_arping, scapy_traceroute, scapy_ls
    },
    $stmac: { quic_connection_lifecycle_fsm, scapy_packet_txrx_fsm }
}
```

---

# 7. PRACTICAL QUIC & DPDK ZERO-COPY USAGE EXAMPLE

```vetra
at $env:$path::$default <- "std.net" get { "TcpListener", "SocketAddr", "RoutinePerConnectionServer" }

$fn:"start_edge_ingress"() -> Result[void, string] {
    $var: SocketAddr addr <- SocketAddr { ipv4_or_v6: [127, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], port: 8443, is_ipv6: false };
    $var: TcpListener listener <- TcpListener.bind(addr)?;
    $var: RoutinePerConnectionServer srv <- RoutinePerConnectionServer { worker_pool_name: "net_p1", max_concurrent_routines: 65536 };
    srv.serve(listener);
    $ret Ok(());
}
```

---

# 8. SUPPLEMENTAL REFERENCE: ERROR TAXONOMY, OWNERSHIP, EDGE CASES, CROSS-LANGUAGE MAP & TEST/BENCH GUIDANCE (`$std::net`)

## 1. Error Taxonomy (`NetError`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `NetError` -> `@error_band("E7300..E7329")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E7300..E7329")
$enum: NetError : u16 {
    ConnectionRefused   = 7300,   # ECONNREFUSED
    ConnectionReset     = 7301,   # ECONNRESET / EPIPE
    ConnectionAborted   = 7302,   # ECONNABORTED
    TimedOut            = 7303,   # ETIMEDOUT / SocketTimeoutError
    AddrInUse           = 7304,   # EADDRINUSE
    AddrNotAvailable    = 7305,   # EADDRNOTAVAIL
    WouldBlock          = 7306,   # EAGAIN / EWOULDBLOCK on non-blocking socket
    HostUnreachable     = 7307,   # EHOSTUNREACH / ENETUNREACH
    DnsResolveFailed    = 7308,   # gaierror / EAI_NONAME / EAI_AGAIN
    PermissionDenied    = 7309,   # EACCES / EPERM (privileged port <1024, raw socket, DPDK VFIO)
    UnexpectedEof       = 7310   # 0-byte read before expected framing end
}
```

## 2. Ownership, Thread-Safety & Complexity

| Type / Class | Ownership & Resources | Thread-Safety | Complexity / Cost | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `TcpStream` / `Socket` | Owns OS file descriptor / handle; closes on `$drop` | Concurrent `read` + `write` from 2 threads is safe; concurrent same-direction requires `&mut` or lock | O(len) syscall or `io_uring` SQE | `SIGPIPE` disabled (`MSG_NOSIGNAL` / `SO_NOSIGPIPE`) |
| `TcpListener` | Owns listening FD; closes on `$drop` | `accept` safe across workers (`SO_REUSEPORT` supported) | O(1) per accept | Default backlog 128 |
| `UdpSocket` | Owns datagram FD | `Send + Sync`; `send_to`/`recv_from` atomic per datagram | O(len) | Max UDP payload 65507 B (IPv4) |
| `TlsStream` | Owns `TcpStream` + TLS session state; `close_notify` on `$drop` | `&mut self` for `read`/`write` | O(len) | Backed by `$std::ssl` |
| `Deferred<T>` | Single-assignment async callback chain | Reactor-thread affine (`$routine` safe) | O(callbacks) | Cancelling fires `CancelledError` errback |
| `DpdkPort` | Owns NIC RX/TX descriptor rings & DMA mempool | One lcore / `$nano_routine` per `(port, queue_id)` (lock-free) | O(burst_size), zero syscalls | Requires hugepages + VFIO/UIO |

## 3. Edge Cases & Normative Behaviors

| Case | Required Behavior |
| :--- | :--- |
| `EINTR` during `read`/`write`/`accept`/`connect` | Automatically retried internally by `$std::net`; never surfaced as transient failure |
| Partial `write()` vs `sendall()` | `TcpStream::write` may write `< buf.len()` bytes and returns count written; `Socket::sendall` loops until all bytes written or error |
| `read()` returning `0` | Clean EOF (peer closed write half); does **not** return `WouldBlock` |
| `connect()` with `setblocking(false)` | Returns `Err(WouldBlock)` / `EINPROGRESS`; poll writability + `getsockopt(SOL_SOCKET, SO_ERROR)` |
| `getaddrinfo` IPv4/IPv6 dual-stack | Returns IPv6 + IPv4 `AddrInfo` in RFC 6724 order; `create_connection` attempts Happy Eyeballs |
| `SocketAddr` port `0` on `bind` | OS assigns an ephemeral port; readable via `getsockname()` |
| `scapy_sniff` / `DpdkPort` without `CAP_NET_RAW` | Fails immediately with `Err(PermissionDenied)` |

## 4. Cross-Language Equivalence Map

| Concept | Vetra (`$std::net`) | C (`POSIX` / `liburing`) | C++ (`Boost.Asio`) | Python (`socket` / `Twisted`) | Rust (`std::net` / `tokio`) | Java (`java.net` / `nio`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| TCP client/server | `TcpStream`, `TcpListener` | `socket`/`connect`/`accept` | `ip::tcp::socket`/`acceptor` | `socket.socket` | `TcpStream`, `TcpListener` | `Socket`, `ServerSocket` |
| UDP socket | `UdpSocket` | `SOCK_DGRAM`, `sendto`/`recvfrom` | `ip::udp::socket` | `socket(AF_INET, SOCK_DGRAM)` | `UdpSocket` | `DatagramSocket` |
| DNS resolution | `getaddrinfo`, `getnameinfo` | `getaddrinfo(3)` | `ip::tcp::resolver` | `socket.getaddrinfo` | `ToSocketAddrs` / `dns-lookup` | `InetAddress.getAllByName` |
| Async poller | `AsyncNetPoller`, `Reactor` | `epoll` / `io_uring` | `io_context` | `selectors` / `twisted.internet.reactor` | `mio` / `tokio::runtime` | `Selector` |
| Packet crafting | `$std::net::scapy` | `libpcap` / `AF_PACKET` | `libtins` | `scapy` | `pnet` | `pcap4j` |

## 5. Platform Notes & Test / Benchmark Guidance

- **Linux**: `AsyncNetPoller` defaults to `io_uring` (kernel >= 5.10) with `epoll` fallback; `SO_REUSEPORT` distributes accepts across `$routine` workers.
- **macOS / BSD**: uses `kqueue` and `SO_NOSIGPIPE`.
- **Windows**: uses Winsock2 (`WSAStartup` managed automatically by runtime) and `IOCPReactor`.

```vetra
$test: "tcp_loopback_echo_smoke" {
    $var: SocketAddr addr <- SocketAddr { ip_address: "127.0.0.1", port: 0u16 };
    $var: TcpListener srv <- TcpListener::bind(addr)?;
    assert_true(srv.local_port() > 0u16);
}

$bench: "udp_loopback_64b_datagram" {
    $var: UdpSocket sock <- UdpSocket::bind(SocketAddr { ip_address: "127.0.0.1", port: 0u16 })?;
    $var: $buf[u8, 64] pkt <- [0x42u8; 64];
    $var: u64 sent <- sock.send_to(&pkt, sock.local_addr())?;
    assert_eq(sent, 64u64);
}
```
