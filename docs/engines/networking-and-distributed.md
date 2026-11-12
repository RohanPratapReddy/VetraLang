# END-TO-END NETWORKING, SOCKETS & DISTRIBUTED SYSTEMS SPECIFICATION

- **NOTE**: This specification defines the complete socket I/O architecture, kernel-bypass networking protocols (DPDK, XDP/eBPF, RDMA RoCEv2), transport layer integration, and distributed consensus state machines of **Vetra**, backed by the dedicated lock-free / `$vmem`-aware runtime primitives in [`network-engine.md`](network-engine.md). For Python `socket`/`socketserver`, `Twisted` reactors, and `Scapy` packet manipulation see [`$std::net`](../std/net/std-net-library.md); for `ssl`/`pyOpenSSL` see [`$std::ssl`](../std/crypto/std-ssl-tls-library.md); for HTTP clients (`Requests`/`HTTPX`/`urllib3`/`curl_cffi`) see [`$std::http`](../std/net/std-http-client-library.md); for headless browsers/crawlers (`Playwright`/`Selenium`/`Scrapy`/`Crawlee`) see [`$std::browser`](../std/net/std-browser-scraping-library.md); for SSH2/SFTP/Netmiko/NAPALM/Nornir/NETCONF see [`$std::net::automation`](../std/net/std-net-automation-library.md); and for application-layer HTTP/1.1–3, REST/GraphQL/gRPC routers, and full-stack web/worker backends, see [`$std::backend`](../std/backend/std-backend-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. NATIVE NETWORK PRIMITIVES ($socket, $stream, $channel, $packet)

Vetra provides high-performance, non-blocking networking primitives natively bound to Unified Virtual Memory (`$vmem`) and the Traffic Controller (`$tc`).

## 1. Socket Declarations ($socket)
- `$socket` manages transport endpoints with direct core pinning and kernel-bypass hardware bindings:

```vetra
$socket: ($name <- "telemetry_ingress_socket"){
    $type: tcp;                      # Options: tcp, udp, quic, raw_l2
    $bind: "0.0.0.0:9000";
    $mode: non_blocking;
    $vmem_rx_pool: $vmem.$tier2_dram;
    $priority: $p0;                  # low-latency queue binding
}
```

## 2. Stream & Packet Ingestion ($packet, $stream)
- Ingested network packets are mapped directly into `$vmem` buffer slices without copying through intermediate OS kernel buffers:

```vetra
$own $packet pkt = telemetry_ingress_socket.recv_packet();
$ref(&Arr[uint8:1500]) payload = pkt.payload();
```

---

# 2. KERNEL-BYPASS NETWORKING (DPDK, XDP, eBPF & RDMA RoCEv2)

To eliminate operating system network stack overhead, context-switching latency, and interrupt storms, Vetra natively integrates kernel-bypass network drivers.

## 1. Direct Data Plane Development Kit (DPDK) Integration
- Binds directly to network interface card (NIC) poll-mode drivers (PMD), polling network packet descriptor rings directly in user space:

```vetra
$network_driver: ($name <- "dpdk_pmd_port0"){
    $driver: dpdk;
    $nic_pci: "0000:03:00.0";
    $rx_queues: 4;
    $tx_queues: 4;
    $burst_size: 64;
    $hugepages: "2MB";
}
```

## 2. Linux eXpress Data Path (XDP) & eBPF
- Ingests packets directly at the NIC driver level before OS network stack processing:

```vetra
$xdp_program: ($name <- "ddos_filter"){
    $action: (pkt) {
        if (pkt.src_ip == blocked_subnet){
            ret XDP_DROP;            # drops packet directly in NIC hardware ring
        }
        ret XDP_PASS;
    }
}
```

## 3. Remote Direct Memory Access (RDMA RoCEv2) into $vmem
- **Zero-Copy Remote Mapping**: Maps memory buffers on remote cluster nodes directly into local Unified Virtual Memory (`$vmem`):
  - Remote read/write operations execute via InfiniBand / RoCEv2 hardware adapters without involving remote CPU cores.

```vetra
# Reading remote node memory directly into local $vmem
rdma_read(remote_node: "10.0.0.5",
          remote_vmem_addr: 0x7FFF00800000,
          local_vmem_dst: &local_staging_buffer,
          size_bytes: 1048576);
```

---

# 3. TRANSPORT LAYER PROTOCOLS (TCP, UDP, QUIC)

Vetra provides native zero-overhead drivers for standard transport protocols:
1. **TCP (Transmission Control Protocol)**: Byte-stream reliability with congestion control.
2. **UDP (User Datagram Protocol)**: Low-latency datagram transmission with zero handshake delay.
3. **QUIC (HTTP/3) & TLS 1.2/1.3 (`$std::ssl`, `$std::openssl`)**: Multiplexed, TLS-1.3 encrypted streams over UDP with zero head-of-line blocking, plus complete Python `ssl` (`SSLContext`/`SSLSocket`/`MemoryBIO`) and `pyOpenSSL` (`OpenSslContext`/`OpenSslConnection`/`DTLS`) socket transport in [`std-ssl-tls-library.md`](../std/crypto/std-ssl-tls-library.md) and [`$std::net::tls`](../std/net/std-net-library.md).

```vetra
$quic_stream: ($name <- "mesh_quic_channel"){
    $endpoint: "cluster-node-02.local:443";
    $alpn: ["registrar-mesh/v1"];
    $max_streams: 128;
}
```

---

# 4. TRAFFIC CONTROLLER INTEGRATION ($tc)

Network packet streams feed directly into the **Traffic Controller** (`$tc`) runtime:
- `$p0`: Critical heartbeat telemetry and consensus ballots (preemptive).
- `$p1`: Standard transactional payload streams.
- `$p2`: Bulk file transfers and background synchronization.
- **Backpressure Enforcement**: Dynamically throttles network ingress rates when queue capacity exceeds `$high_watermark`.

```vetra
# Routing network packet through Traffic Controller
tc_core.route(incoming_packet, priority <- $p0);
```

---

# 5. DISTRIBUTED CONSENSUS STATE MACHINES (Raft / Paxos)

Vetra embeds distributed consensus protocols directly into state machine models driving `MISE` (Multiple Instruction Single Execution) multi-node voting engines:
- **Strict Invariant**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

```vetra
# Definition of individual Raft consensus state structs
$struct: $state_follower {
    $id: 0;
    $name: "FOLLOWER";
    $current_term: uint64;
    $voted_for: Option[uint32];
}

$struct: $state_candidate {
    $id: 1;
    $name: "CANDIDATE";
    $current_term: uint64;
    $votes_received: uint32;
}

$struct: $state_leader {
    $id: 2;
    $name: "LEADER";
    $current_term: uint64;
    $heartbeat_tick: uint64;
}

$struct: $state_log_replicating {
    $id: 3;
    $name: "LOG_REPLICATING";
    $commit_index: uint64;
}

$struct: $state_snapshot_installing {
    $id: 4;
    $name: "SNAPSHOT_INSTALLING";
    $last_included_index: uint64;
}

$struct: $state_partition_stepdown {
    $id: 5;
    $name: "PARTITION_STEPDOWN";
    $higher_term_observed: uint64;
}

# Distributed Raft state machine
$stmac: ($name <- "raft_consensus_fsm"; $model <- "finite-state-machines"){
    $current_state: &$state_follower;

    # Election timeout triggers candidate state
    $transition: ($from <- &$state_follower, $to <- &$state_candidate, $guard <- (election_timeout == true)){
        $current_state <- &$state_candidate;
        broadcast_vote_request();
    }

    # Majority consensus promotes candidate to leader
    $transition: ($from <- &$state_candidate, $to <- &$state_leader, $guard <- (votes_count > (cluster_size / 2))){
        $current_state <- &$state_leader;
        start_heartbeat_timer();
    }

    $transition: ($from <- &$state_leader, $to <- &$state_log_replicating, $guard <- (entries_queued == true)){
        $current_state <- &$state_log_replicating;
    }

    $transition: ($from <- &$state_log_replicating, $to <- &$state_snapshot_installing, $guard <- (follower_lag_critical == true)){
        $current_state <- &$state_snapshot_installing;
    }

    $transition: ($from <- &$state_leader, $to <- &$state_partition_stepdown, $guard <- (quorum_lost == true)){
        $current_state <- &$state_partition_stepdown;
    }
}
```

---

# GO-STYLE ASYNC NETPOLLER & ROUTINE-PER-CONNECTION ENGINE

Combines Go's non-blocking **routine-per-connection** developer ergonomics with hardware NIC queue affinity, zero-stack `$nano_routine` L2/L3 parsing, and `$tc` congestion throttling:

## 1. Integrated Netpoller (`epoll` / `io_uring` / `kqueue` / DPDK PMD)
- Every `$socket` integrates directly with the runtime netpoller (`$netpoller`), converting blocking `read()`/`write()` calls in `$routine` or `$micro_routine` handlers into `$chan`-like continuation parks (`~10 ns` wake latency) while keeping underlying OS threads and SMT hyperthreads 100% non-blocking.
- **Line-Rate `$nano_routine` Packet Stage**: NIC RSS receive queues feed batched packet descriptors through `$pipelining: parallel` stages:
  - `IF` (`$nano_routine`): RSS poll & L2/L3 header checksum verify (`$p0`).
  - `ID` (`$nano_routine`): 5-tuple flow hash & session lookup.
  - `EX` (`$micro_routine`): Stateful TLS / HTTP3 / RPC frame decode (`$p1`, `$worker_pool` across SMT siblings).
  - `WB` (`$rob`): In-order sequence commit & NIC TX ring doorbell.

```vetra
$fn:"accept_loop"($socket listener, string worker_pool_name) {
    loop {
        $var: $socket client <- $await listener.accept_async();
        # Spawns lightweight 256 B stackless $micro_routine onto $tc worker pool
        ~> $micro_routine:"handle_client_stream"(client) @pool(worker_pool_name);
    }
}
```

