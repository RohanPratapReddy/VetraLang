# NETWORK SOCKETS & DPDK PACKET ACCELERATION STANDARD LIBRARY SPECIFICATION ($std::net)

- **NOTE**: This specification defines the architecture, socket interfaces, QUIC v1 state machine, and kernel-bypass DPDK (Data Plane Development Kit) packet ring bindings for `$std::net`. For high-level HTTP/1.1–3, FastAPI/GraphQL/gRPC routers, and full-stack Next.js/Django application servers built atop these sockets, see [`$std::backend`](std-backend-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$std::net` spans both standard OS socket networking and high-performance kernel-bypass line-rate packet processing:

| Sub-Namespace | Description | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$std::net::tcp`** | Stream-oriented connection sockets, keepalive, nodelay options | `$vmem.$tier2_dram` |
| **`$std::net::udp`** | Connectionless datagrams, broadcast, IP multicast groups | `$vmem.$tier2_dram` |
| **`$std::net::quic`** | QUIC v1 encrypted multiplexed streams, 0-RTT resumption | `$vmem.$tier2_dram` |
| **`$std::net::dpdk`** | Kernel-bypass direct NIC packet rings (100GbE+ line rate) | DMA Packet Memory Pools |

---

# 2. LOW-LEVEL TCP & UDP SOCKETS ($std::net::tcp & $std::net::udp)

```vetra
$struct: SocketAddr {
    string ip_address;
    u16 port;
}

$class: "TcpStream" {
    $fn:"connect"(SocketAddr addr) -> Result<TcpStream, string>;
    $fn:"set_nodelay"(bool enable) -> Result<void, string>;
    $fn:"read"(&mut $buf[u8] buffer) -> Result<u64, string>;
    $fn:"write"(&$buf[u8] buffer) -> Result<u64, string>;
    $fn:"close"() -> void;
}

$class: "TcpListener" {
    $fn:"bind"(SocketAddr addr) -> Result<TcpListener, string>;
    $fn:"accept"() -> Result<(TcpStream, SocketAddr), string>;
}

$class: "UdpSocket" {
    $fn:"bind"(SocketAddr addr) -> Result<UdpSocket, string>;
    $fn:"send_to"(&$buf[u8] data, SocketAddr target) -> Result<u64, string>;
    $fn:"recv_from"(&mut $buf[u8] buffer) -> Result<(u64, SocketAddr), string>;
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

    $fn:"init"(u16 port, u16 rx_queues, u16 tx_queues) -> Result<DpdkPort, string>;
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
    $method: "poll_once"(uint32 timeout_us) -> uint32 { ret 0; }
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
    $obj: {TcpStream, TcpListener, UdpSocket, DpdkPort, AsyncNetPoller, RoutinePerConnectionServer, DpdkNanoPacketPipeline},
    $struct: { SocketAddr, DpdkPacketHeader, $state_quic_initial, $state_quic_handshaking, $state_quic_connected_1rtt, $state_quic_draining, $state_quic_closed, $state_quic_0rtt_resumed },
    $stmac: { quic_connection_lifecycle_fsm }
}
```

---

# 7. PRACTICAL QUIC & DPDK ZERO-COPY USAGE EXAMPLE

```vetra
at $env:$path::$default <- "std.net" get { "TcpListener", "SocketAddr", "RoutinePerConnectionServer" }

$fn:"start_edge_ingress"() -> Result<void, string> {
    $var: SocketAddr addr <- SocketAddr { ipv4_or_v6: [127, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], port: 8443, is_ipv6: false };
    $var: TcpListener listener <- TcpListener.bind(addr)?;
    $var: RoutinePerConnectionServer srv <- RoutinePerConnectionServer { worker_pool_name: "net_p1", max_concurrent_routines: 65536 };
    srv.serve(listener);
    ret Ok(());
}
```
