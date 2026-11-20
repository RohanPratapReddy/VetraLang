# END-TO-END NETWORKING, SOCKETS & DISTRIBUTED SYSTEMS SPECIFICATION

- **NOTE**: This specification defines the complete socket I/O architecture, kernel-bypass networking protocols (DPDK, AF_XDP/XDP/eBPF, RDMA RoCEv2), transport layer integration, and distributed consensus state machines of **Vetra**, backed by the dedicated lock-free / `$vmem`-aware runtime primitives in [`network-engine.md`](network-engine.md). For Python `socket`/`socketserver`, `Twisted` reactors, and `Scapy` packet manipulation see [`$std::net`](../std/net/std-net-library.md); for `ssl`/`pyOpenSSL` see [`$std::ssl`](../std/crypto/std-crypto-secure-transport-library.md); for HTTP clients (`Requests`/`HTTPX`/`urllib3`/`curl_cffi`) see [`$std::http`](../std/net/std-net-library.md); for headless browsers/crawlers (`Playwright`/`Selenium`/`Scrapy`/`Crawlee`) see [`$std::browser`](../std/net/std-net-library.md); for SSH2/SFTP/Netmiko/NAPALM/Nornir/NETCONF see [`$std::net::automation`](../std/net/std-net-library.md); and for application-layer HTTP/1.1–3, REST/GraphQL/gRPC routers, and full-stack web/worker backends, see [`$std::backend`](../std/backend/std-backend-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Engine dunders (`__xxx__`) are closed-registry, engine-only names; **no user-facing example in this document uses a dunder as a variable or call target** (the only dunders named here are the registered runtime tables `__pipeline__`, `__addr_ref_table__`, `__addr_trans_table__`, and `__stackpointer__`, always in prose).
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct: $state_*` (`E4001`). The `$stmac` blocks of this document use the guarded-block transition form (Form G) of [`state-machines.md`](../conventions/state-machines.md) §1.6.1 and never mix it with the edge-list form (`E4003`).
- **NOTE (execution model)**: every API of this document is `ASYNC` (returns `$handle[T]` and completes through `$intr` / `$intr_cycle`) unless its *Exec* column says `SYNC-GATE`. The only synchronous gates of the networking/distributed plane are: (1) the top-half ISR acknowledge of a NIC/RDMA completion vector, (2) the atomic `__pipeline__` slot commit, (3) the TLB/page-table commit performed when a `$vmem` range is pinned for DMA or an RDMA memory region is registered, (4) the capability trap that rejects a forged `rkey`/endpoint token, and (5) the *strict durability fence* that persists Raft/Paxos `(term, vote, log)` before an RPC is answered. Everything else (connect, accept, send, recv, DNS, handshakes, heartbeats, replication, snapshots, rebalancing) is asynchronous. `COMPUTE` marks pure CPU work that never parks the routine.

## Table of Contents
1. [Native Network Primitives (`$socket`, `$stream`, `$channel`, `$packet`)](#1-native-network-primitives-socket-stream-channel-packet)
2. [Kernel-Bypass Networking (DPDK, AF_XDP, XDP/eBPF, RDMA RoCEv2)](#2-kernel-bypass-networking-dpdk-af_xdp-xdpebpf--rdma-rocev2)
3. [Transport Layer Protocols (TCP, UDP, QUIC, SCTP, UNIX, vsock, raw L2)](#3-transport-layer-protocols-tcp-udp-quic-sctp-unix-vsock-raw-l2)
4. [Traffic Controller Integration (`$tc`)](#4-traffic-controller-integration-tc)
5. [Distributed Consensus State Machines (Raft / Paxos family)](#5-distributed-consensus-state-machines-raft--paxos-family)
6. [Go-Style Async Netpoller & Routine-per-Connection Engine](#6-go-style-async-netpoller--routine-per-connection-engine)
7. [Distributed Primitives: Time, Membership, Partitioning, Replication, CRDTs](#7-distributed-primitives-time-membership-partitioning-replication-crdts)
8. [Hyper-Async Distributed Consensus, Minimal Sync Gates, Ring-0 `__pipeline__` & Partition Fallback](#8-hyper-async-distributed-consensus-minimal-sync-gates-ring-0-__pipeline__--partition-fallback)
9. [Error Taxonomy (`DistError`)](#9-error-taxonomy-disterror)
10. [Reference Supplement: API Contracts, Invariants, Failure Modes, Parity & Migration](#10-reference-supplement-api-contracts-invariants-failure-modes-parity--migration)

---

# 1. NATIVE NETWORK PRIMITIVES ($socket, $stream, $channel, $packet)

Vetra provides high-performance, non-blocking networking primitives natively bound to Unified Virtual Memory (`$vmem`) and the Traffic Controller (`$tc`). There is **no blocking socket mode**: `$mode: non_blocking` is the only mode; a call that would block in BSD sockets instead returns a `$handle[T]` (Exec `ASYNC`).

## 1.1 Socket Declarations ($socket)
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

The five declarative fields above are the original contract. The runtime library surface behind a `$socket` is the `Socket` handle type below; every row names its Exec class, error band (`NetError` = `E7300..E7329`, see [`std-net-library.md`](../std/net/std-net-library.md); `DistError` = Section 9) and complexity.

| Operation | Signature | Exec | Complexity | Errors | C / POSIX equivalent |
| :--- | :--- | :-: | :-: | :--- | :--- |
| `socket_open` | `$fn:"socket_open"(NetProto proto, SocketAddr bind_addr) -> Result[$own Socket, DistError]` | ASYNC (`$handle` completes after kernel/NIC queue bind) | `O(1)` | `ERR_DIST_ADDR_IN_USE`, `ERR_DIST_ADDR_NOT_AVAILABLE`, `ERR_DIST_FD_EXHAUSTED`, `ERR_DIST_PERMISSION` | `socket()` + `bind()` |
| `Socket.listen` | `(u32 backlog <- 4096) -> Result[Listener, DistError]` | COMPUTE | `O(1)` | `ERR_DIST_INVALID_STATE` | `listen()` |
| `Listener.accept_async` | `() -> $handle[Result[$own Socket, DistError]]` | ASYNC (multishot when `io_uring` backend) | `O(1)` | `ERR_DIST_CLOSED`, `ERR_DIST_FD_EXHAUSTED`, `ERR_DIST_ABORTED` | `accept4()` |
| `Socket.connect_async` | `(SocketAddr peer, Deadline d) -> $handle[Result[$void, DistError]]` | ASYNC | `O(RTT)` | `ERR_DIST_TIMEOUT`, `ERR_DIST_CONN_REFUSED`, `ERR_DIST_UNREACHABLE` | `connect()` + `poll()` |
| `Socket.recv_async` | `($mut_ref Buffer[uint8] dst) -> $handle[Result[usize, DistError]]` | ASYNC; zero-copy variant `recv_packet_async` returns `$own $packet` | `O(1)` post | `ERR_DIST_RESET`, `ERR_DIST_CLOSED`, `ERR_DIST_TIMEOUT` | `recv()` / `recvmsg()` |
| `Socket.send_async` | `($ref Buffer[uint8] src, SendFlags f <- SendFlags::NONE) -> $handle[Result[usize, DistError]]` | ASYNC; partial writes are reported, never silently retried | `O(1)` post | `ERR_DIST_RESET`, `ERR_DIST_BACKPRESSURE`, `ERR_DIST_MSG_TOO_LARGE` | `send()` / `sendmsg()` / `MSG_ZEROCOPY` |
| `Socket.sendmsg_async` / `recvmsg_async` | scatter/gather `$list[IoVec]` + ancillary data (`pktinfo`, `timestamp`, `scm_rights`) | ASYNC | `O(iov)` | as above | `sendmsg()` / `recvmsg()` |
| `Socket.shutdown_async` | `(Shutdown how) -> $handle[Result[$void, DistError]]` (`READ`, `WRITE`, `BOTH`) | ASYNC | `O(1)` | `ERR_DIST_NOT_CONNECTED` | `shutdown()` |
| `Socket.close` | `() -> $handle[$void]` (consumes the instance); also runs on `$drop` | ASYNC (linger honoured by `$tc`, not by blocking) | `O(1)` | none | `close()` |
| `Socket.local_addr` / `peer_addr` | `() -> Result[SocketAddr, DistError]` | COMPUTE | `O(1)` | `ERR_DIST_NOT_CONNECTED` | `getsockname()` / `getpeername()` |
| `Socket.set_opt` / `get_opt` | `(SockOpt opt) -> Result[$void, DistError]` / `(SockOptKind k) -> Result[SockOpt, DistError]` | COMPUTE (control-plane syscall batched by the netpoller) | `O(1)` | `ERR_DIST_UNSUPPORTED`, `ERR_DIST_INVALID_STATE` | `setsockopt()` / `getsockopt()` |
| `Socket.cancel_all` | `() -> usize` (completes every pending handle with `ERR_DIST_ABORTED`) | COMPUTE | `O(pending)` | none | `IORING_OP_ASYNC_CANCEL` |

Execution classes that deserve emphasis: `socket_open` pins the NIC RSS queue / `$tc` ring to the routine's core; the registration of the descriptor with the netpoller is **not** a gate (it is a lock-free `epoll_ctl`/SQE submission performed by the poller thread), while the `$vmem` RX pool pin it triggers is the TLB/page-table commit gate (`SYNC-GATE`, bounded `O(pages)`, performed once at open, never on the data path).

### 1.1.1 Address & Protocol Types
| Type | Definition | Notes |
| :--- | :--- | :--- |
| `SocketAddr` | tagged union: `V4{ip: u32, port: u16}`, `V6{ip: u128, port: u16, flow: u32, scope: u32}`, `Unix{path: str}`, `Vsock{cid: u32, port: u32}`, `Packet{ifindex: u32, proto: u16}` | textual forms `"1.2.3.4:80"`, `"[::1]:80"`, `"unix:/run/x.sock"`, `"vsock:3:1024"`; parse errors are `ERR_DIST_BAD_ADDR` |
| `NetProto` | `Tcp`, `Udp`, `Quic`, `Sctp`, `Unix`, `UnixDgram`, `Vsock`, `RawL2`, `Rdma` | `Quic` implies UDP socket + user-space stack |
| `Deadline` | monotonic absolute time (`u64` ns since boot) or `Deadline::NONE` | all `*_async` calls with a deadline complete with `ERR_DIST_TIMEOUT`; deadlines never use wall-clock time |
| `SendFlags` | bit set: `NONE`, `MORE` (`MSG_MORE`), `ZEROCOPY` (`MSG_ZEROCOPY`), `DONTROUTE`, `OOB` | `OOB` is accepted only on TCP and is documented as discouraged |
| `Shutdown` | `READ`, `WRITE`, `BOTH` | |
| `IoVec` | `{ptr: $ref Buffer[uint8], len: usize}` | up to `IOV_MAX = 1024` segments |

### 1.1.2 Socket Options (`SockOpt`)
`set_opt` accepts the typed `SockOpt` variants below; unsupported options on a given backend return `ERR_DIST_UNSUPPORTED`, never silently succeed. The table is the parity set of BSD `SOL_SOCKET`, `IPPROTO_IP`, `IPPROTO_IPV6`, `IPPROTO_TCP`, `IPPROTO_UDP` options.

| `SockOpt` variant | Level / BSD name | Default | Semantics in Vetra |
| :--- | :--- | :-: | :--- |
| `ReuseAddr(bool)` | `SO_REUSEADDR` | `true` for listeners | permits binding a port in `TIME_WAIT` |
| `ReusePort(bool)` | `SO_REUSEPORT` | `false` | N sockets per port, kernel load-balances by 4-tuple hash; pairs with one-listener-per-core |
| `KeepAlive{idle_s, intvl_s, cnt}` | `SO_KEEPALIVE`, `TCP_KEEPIDLE/INTVL/CNT` | off; if on: `7200/75/9` | liveness probe; for datacenter use `10/3/3` |
| `NoDelay(bool)` | `TCP_NODELAY` | `true` | Nagle disabled by default (latency-first); `Cork(true)` re-enables batching |
| `Cork(bool)` | `TCP_CORK` / `MSG_MORE` | `false` | coalesce writes until uncorked |
| `QuickAck(bool)` | `TCP_QUICKACK` | `false` | disable delayed ACK |
| `Linger{on: bool, secs: u32}` | `SO_LINGER` | off | `{on:true, secs:0}` sends RST on close |
| `RecvBuf(usize)` / `SendBuf(usize)` | `SO_RCVBUF` / `SO_SNDBUF` | autotuned | kernel doubles the value; Vetra reports the effective size |
| `RecvLowWater(usize)` | `SO_RCVLOWAT` | `1` | minimum bytes before a `recv` handle completes |
| `UserTimeout(ms)` | `TCP_USER_TIMEOUT` | `0` | cap on unacknowledged data lifetime |
| `Congestion(CcAlgo)` | `TCP_CONGESTION` | `Cubic` | `Reno`, `Cubic`, `Bbr`, `Bbr2`, `Dctcp`, `Vegas` (when the kernel module is present) |
| `MaxPacingRate(u64 bytes_per_s)` | `SO_MAX_PACING_RATE` | unlimited | works with the `fq` qdisc or EDT timestamps |
| `FastOpen(u32 qlen)` | `TCP_FASTOPEN` | `0` | TFO cookie data in SYN; client form `connect_fast_open_async(buf)` |
| `Mss(u32)` | `TCP_MAXSEG` | path MTU - 40 | |
| `Ttl(u8)` / `HopLimit(u8)` | `IP_TTL` / `IPV6_UNICAST_HOPS` | 64 | |
| `Tos(u8)` / `TClass(u8)` | `IP_TOS` / `IPV6_TCLASS` | 0 | DSCP set by `$tc` priority (Section 4.3) unless overridden |
| `V6Only(bool)` | `IPV6_V6ONLY` | `false` | dual-stack socket by default |
| `Broadcast(bool)` | `SO_BROADCAST` | `false` | UDP only |
| `MulticastJoin{group, iface}` / `MulticastLeave` | `IP_ADD_MEMBERSHIP` / `IPV6_JOIN_GROUP` | none | |
| `MulticastTtl(u8)` / `MulticastLoop(bool)` | `IP_MULTICAST_TTL` / `IP_MULTICAST_LOOP` | `1` / `true` | |
| `BindDevice(str)` | `SO_BINDTODEVICE` | none | requires capability `CAP_NET_RAW` token |
| `Mark(u32)` | `SO_MARK` | 0 | policy routing / fwmark; capability gated |
| `BusyPoll{us, budget}` | `SO_BUSY_POLL`, `SO_PREFER_BUSY_POLL` | 0 | NAPI busy polling for sub-10 us receive |
| `IncomingCpu(u32)` | `SO_INCOMING_CPU` | none | read-only hint used to pin the consumer routine |
| `Timestamping(TsFlags)` | `SO_TIMESTAMPING` | none | `SOFTWARE`, `HARDWARE`, `TX_SCHED`, `TX_ACK`; stamps arrive as ancillary data |
| `Zerocopy(bool)` | `SO_ZEROCOPY` | `false` | enables `SendFlags::ZEROCOPY` completions on the error queue (`$intr_cycle` drains them) |
| `FreeBind(bool)` / `Transparent(bool)` | `IP_FREEBIND` / `IP_TRANSPARENT` | `false` | non-local bind / TPROXY; capability gated |
| `PathMtuDiscover(Pmtu)` | `IP_MTU_DISCOVER` | `Do` | `Dont`, `Want`, `Do`, `Probe` |
| `AttachFilter(BpfProg)` | `SO_ATTACH_FILTER` / `SO_ATTACH_REUSEPORT_EBPF` | none | classic/extended BPF socket filter (Section 2.2) |
| `UdpSegment(u16)` | `UDP_SEGMENT` | 0 | UDP GSO segment size; `UdpGro(bool)` enables receive coalescing |

> **PENDING CONVENTION (R2-B3-01)**: the declarative `$socket: (...) {...}` block of Section 1.1 defines `$type`, `$bind`, `$mode`, `$vmem_rx_pool`, `$priority` only. Per-socket tuning is specified here through the typed library call `Socket.set_opt(SockOpt::...)`. A declarative `$opts: [...]` field (same variants) is proposed so that options are bound at declaration time; see gap file `gaps/B3.md`.

```vetra
$fn:"tune_server_socket"($mut_ref Socket s) -> Result[$void, DistError] {
    s.set_opt(SockOpt::ReuseAddr(true))?;
    s.set_opt(SockOpt::ReusePort(true))?;                       # one listener per core
    s.set_opt(SockOpt::NoDelay(true))?;
    s.set_opt(SockOpt::KeepAlive{idle_s: 10, intvl_s: 3, cnt: 3})?;
    s.set_opt(SockOpt::UserTimeout(30_000))?;
    s.set_opt(SockOpt::Congestion(CcAlgo::Bbr))?;
    s.set_opt(SockOpt::Zerocopy(true))?;
    $ret Ok($void);
}
```

## 1.2 Stream & Packet Ingestion ($packet, $stream)
- Ingested network packets are mapped directly into `$vmem` buffer slices without copying through intermediate OS kernel buffers:

```vetra
$own $packet pkt = telemetry_ingress_socket.recv_packet();
$ref(&Arr[uint8:1500]) payload = pkt.payload();
```

(`recv_packet()` above is the awaited form of `recv_packet_async()`; the returned `$packet` is owned and is returned to its pool on `$drop`.)

### 1.2.1 `$packet` Layout and Ownership
| Field / accessor | Type | Meaning |
| :--- | :--- | :--- |
| `headroom` | `usize` (default `128`) | bytes reserved before the first header for prepends (VLAN/tunnel/encap) |
| `payload()` | `$ref Buffer[uint8]` | slice of the data region, borrows the packet |
| `len()`, `capacity()` | `usize` | data length / buffer length (default buffer `2048` B, jumbo `9216` B) |
| `rx_ts_ns` | `u64` | NIC or software receive timestamp (monotonic) |
| `rss_hash`, `flow_id` | `u32`, `u32` | Toeplitz hash from the NIC; stable per 5-tuple |
| `csum_state` | `CsumState` (`NONE`, `UNNECESSARY`, `COMPLETE`, `BAD`) | offload result; `BAD` packets are dropped by the engine unless the port's `accept_bad_csum` option is set |
| `vlan`, `tunnel` | `Option[u16]`, `Option[TunnelInfo]` | stripped VLAN id / decapsulated VXLAN-GENEVE-GRE metadata |
| `numa_node` | `u8` | NUMA node of the backing page; consumers should run on that node |
| `tier` | `$vmem` tier | normally `$tier2_dram` (hugepage), `$tier1_vram` for GPUDirect RDMA pools, `$tier0_cache` only for header-only `$nano_routine` stages |
| `prepend(n)`, `trim_front(n)`, `trim_back(n)`, `split_at(n)` | `Result[$void, DistError]` | zero-copy header manipulation (`ERR_DIST_MSG_TOO_LARGE` if headroom is exhausted) |
| `clone_ref()` | `$packet` | refcounted read-only clone (for multicast fan-out); a clone is immutable |

Pools are NUMA-local slabs sized at `socket_open` (`rx_pool_bytes` default `64 MiB`, hugepage `2 MiB`); exhaustion applies backpressure through `$tc` (Section 4.2), it does not allocate. All `$packet` operations are `COMPUTE`.

### 1.2.2 `$stream` Framing Codecs
`$stream` turns a byte stream into messages. Codecs are composable and run on the receive routine (`COMPUTE`):

| Codec | Frame format | Max frame default | Error |
| :--- | :--- | :-: | :--- |
| `LengthDelimited{width: 1/2/4/8, big_endian}` | length prefix + body | 16 MiB | `ERR_DIST_MSG_TOO_LARGE` |
| `Lines{max_len, strip_cr}` | `\n`-terminated | 64 KiB | `ERR_DIST_MSG_TOO_LARGE` |
| `Delimited{bytes}` | arbitrary delimiter (SIMD `memmem`) | 1 MiB | same |
| `FixedSize{n}` | `n`-byte records | n | `ERR_DIST_PROTOCOL` on short close |
| `VarInt` | LEB128 length prefix (protobuf style) | 16 MiB | `ERR_DIST_PROTOCOL` on overlong encoding |
| `Http1Head` / `Http2Frame` / `Http3Frame` | protocol-defined | per RFC | see `$std::backend` |

`$stream.read_frame_async() -> $handle[Result[Option[$own Buffer[uint8]], DistError]]` yields `None` at clean EOF; EOF in the middle of a frame is `ERR_DIST_PROTOCOL`. `write_frame_async` honours write backpressure: when the `$tc` queue of the stream exceeds `$high_watermark`, the returned handle stays pending until it drains below the low watermark (`0.5 x`), so producers cannot grow memory without bound.

### 1.2.3 `$channel` over the Network
`$channel` is the message-oriented abstraction layered on a `$stream` or `QUIC` connection: typed (`$channel[T]`), bounded (`cap` default `1024`), ordered per channel, cancel-safe (`send_async` returns `$handle`, dropping it before completion returns the unsent `T` through `$handle::cancel() -> Option[T]`). Cross-node channels serialise `T` with the `$std::serde` default (`vbin`), carry a `credit` window (default `64` messages) for flow control, and reconnect transparently (at-least-once resend of unacknowledged messages unless `exactly_once` dedup is enabled with a `u64` sequence).

## 1.3 Name Resolution
| Operation | Signature | Exec | Notes |
| :--- | :--- | :-: | :--- |
| `resolve_async` | `(str host, u16 port, ResolveOpts o) -> $handle[Result[$list[SocketAddr], DistError]]` | ASYNC | replaces `getaddrinfo`; never uses a thread pool |
| `ResolveOpts` | `{ family: Any/V4/V6, happy_eyeballs: bool <- true, timeout_ms: 5000, search: bool, use_hosts_file: bool <- true }` | | RFC 6724 address ordering; RFC 8305 Happy Eyeballs v2 (`250 ms` stagger) in `connect_host_async` |
| `Resolver` backends | stub UDP/TCP, DoT (RFC 7858), DoH (RFC 8484), mDNS (RFC 6762), static `hosts` | ASYNC | cache honours TTL with negative caching (RFC 2308); max cache `65536` entries |
| `lookup_srv_async`, `lookup_txt_async`, `lookup_mx_async`, `reverse_async` | SRV/TXT/MX/PTR | ASYNC | DNSSEC validation flag reports `AD` bit only; full validation is out of scope |

Errors: `ERR_DIST_RESOLVE_NXDOMAIN`, `ERR_DIST_RESOLVE_TIMEOUT`, `ERR_DIST_RESOLVE_REFUSED`.

---

# 2. KERNEL-BYPASS NETWORKING (DPDK, AF_XDP, XDP/eBPF & RDMA RoCEv2)

To eliminate operating system network stack overhead, context-switching latency, and interrupt storms, Vetra natively integrates kernel-bypass network drivers. Selection order for a given `$socket`/port is `rdma` > `dpdk` > `af_xdp` > `io_uring` > `epoll`, resolved at open from `$network_driver` declarations and device capability; each fallback is recorded in `Socket.backend()` so tests can assert which path ran.

## 2.1 Direct Data Plane Development Kit (DPDK) Integration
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

DPDK concept mapping (EAL/ethdev/mbuf to Vetra):

| DPDK object / call | Vetra equivalent | Exec | Notes |
| :--- | :--- | :-: | :--- |
| EAL init (`rte_eal_init`, `-l` lcore list, `--socket-mem`) | `$network_driver` open; core list taken from the `$tc` worker pool | ASYNC (one-time hugepage map = page-table-commit gate) | one `$routine` pinned per RX/TX queue pair (run-to-completion, no scheduler preemption) |
| `rte_mempool` / `rte_pktmbuf_pool_create` | `$packet` slab in `$tier2_dram`, `mbuf_count` default `2^16 - 1`, cache `256` per core | COMPUTE | headroom 128 B, data room 2048 B |
| `rte_eth_dev_configure`, `rx_queue_setup`, `tx_queue_setup` | `$rx_queues`/`$tx_queues`, descriptor ring depth default `1024`/`1024` | ASYNC | ring size must be a power of two (`ERR_DIST_INVALID_STATE` otherwise) |
| `rte_eth_rx_burst` / `tx_burst` | `Port.rx_burst(queue, $mut_ref $list[$packet]) -> usize` / `tx_burst` | COMPUTE (poll; never parks) | burst `32..64`; returns number of packets moved |
| RSS (`rte_eth_rss_conf`) | `PortCfg.rss{hash: Toeplitz/Symmetric, fields: [IPV4, TCP, UDP], key: [u8:40]}` | ASYNC | symmetric Toeplitz keeps both directions of a flow on one core |
| Checksum / TSO / LRO / VLAN strip / timestamp offloads | `PortCfg.offloads` bitset: `RX_CSUM`, `TX_CSUM`, `TSO`, `LRO`, `VLAN_STRIP`, `RX_TIMESTAMP` | ASYNC | unsupported offload falls back to software with a recorded counter |
| `rte_flow` (flow director / hairpin) | `Port.flow_rule(Match, Action) -> $handle[Result[FlowRuleId, DistError]]` | ASYNC | match on ETH/IP/L4/VXLAN; actions `QUEUE`, `RSS`, `DROP`, `MARK`, `COUNT`, `RAW_ENCAP` |
| link state (`rte_eth_link_get`), stats (`rte_eth_stats_get`, xstats) | `Port.link()`, `Port.stats()` | COMPUTE | link-change arrives as `$intr` (top-half ack is the only gate) |
| virtio-user / vhost, vdev (`net_tap`, `af_packet`) | `$driver: virtio_user` / `tap` | ASYNC | for CI machines without hardware NICs |

PMD families recognised in `$driver` / auto-probe: `mlx5`, `ice`, `i40e`, `ixgbe`, `e1000/igb`, `bnxt`, `ena`, `gve`, `virtio`, `vmxnet3`, `hns3`, `octeontx`. Unknown PCI ids return `ERR_DIST_UNSUPPORTED`.

Rules: a DPDK queue is owned by exactly one routine (single-producer/single-consumer rings; sharing is a compile-time `E3xxx` aliasing error); `rx_burst`/`tx_burst` never allocate; TX failures (`ring full`) are surfaced as a return count, and callers either retry on the next poll or hand the packet to `$tc` for pacing. Hot loops contain no `$await` (`$nano_routine` poll loop), so yields happen only at burst boundaries (`$yield` after `max_burst_iters`, default 4096, to stay cooperative with the `$tc`).

## 2.2 Linux eXpress Data Path (XDP), AF_XDP & eBPF
- Ingests packets directly at the NIC driver level before OS network stack processing:

```vetra
$xdp_program: ($name <- "ddos_filter"){
    $action: (pkt) {
        $if (pkt.src_ip == blocked_subnet){
            $ret XDP_DROP;            # drops packet directly in NIC hardware ring
        }
        $ret XDP_PASS;
    }
}
```

**Return actions**

| Action | Value | Effect |
| :--- | :-: | :--- |
| `XDP_ABORTED` | 0 | drop + `xdp_exception` tracepoint (program bug) |
| `XDP_DROP` | 1 | drop at driver, before `skb` allocation |
| `XDP_PASS` | 2 | continue into the kernel stack |
| `XDP_TX` | 3 | bounce out of the same NIC |
| `XDP_REDIRECT` | 4 | to another NIC (`devmap`), CPU (`cpumap`), or AF_XDP socket (`xskmap`) |

**Attach modes**: `native` (driver hook, default), `generic` (skb mode, slow, for testing), `offload` (NIC executes the program; subset of helpers). `Vetra` picks `native`, falls back to `generic` only when `PortCfg.allow_generic` is true on the program's attach request, else open fails with `ERR_DIST_UNSUPPORTED`.

**Compilation and verification.** `$xdp_program` compiles to eBPF bytecode (`vetrac --emit=ebpf`). The in-language checks mirror the kernel verifier so rejection happens at compile time: no unbounded loops (each `$loop` needs a compile-time-constant trip bound `<= 8192`, written as a counted `$for` range), stack frame `<= 512 B`, instruction budget `<= 1_000_000` verified instructions, all packet reads preceded by a bounds check against `pkt.data_end` (the compiler inserts it when the offset is a compile-time constant and rejects otherwise with a diagnostic naming the access), no pointer arithmetic outside `pkt`/map-value ranges, tail-call depth `<= 33`. The load itself (`bpf(BPF_PROG_LOAD)`) returns `ERR_DIST_VERIFIER_REJECTED` with the kernel log attached when the kernel disagrees.

> **PENDING CONVENTION (R2-B3-06)**: `$bpf_map` / `$bpf_program` declarations, the `$action:` handler form of `$xdp_program` beyond the original example, and `$quic_stream` fields beyond `$endpoint`/`$alpn`/`$max_streams` are proposed here (declaration-block spellings for BPF maps/program kinds); the conventions define none of them. Library-level equivalents (`XdpProgram`, `BpfMap[K,V]`) are the normative form until the owner decides (see `gaps/B3.md`).

**Maps** (`$bpf_map`, all share semantics of the matching `BPF_MAP_TYPE_*`):

| Vetra map type | Kernel type | Typical use | Concurrency |
| :--- | :--- | :--- | :--- |
| `Array[V]`, `PerCpuArray[V]` | `ARRAY`, `PERCPU_ARRAY` | counters, config | per-CPU variant is lock-free; reads aggregate |
| `Hash[K,V]`, `LruHash[K,V]`, `PerCpuHash` | `HASH`, `LRU_HASH` | flow tables, blocklists | bucket spin-lock; use LRU to bound memory |
| `LpmTrie[K,V]` | `LPM_TRIE` | CIDR blocklists (`blocked_subnet` above) | read-mostly, longest-prefix match `O(prefix_len)` |
| `DevMap`, `CpuMap`, `XskMap` | `DEVMAP`, `CPUMAP`, `XSKMAP` | `XDP_REDIRECT` targets | |
| `RingBuf`, `PerfEventArray` | `RINGBUF`, `PERF_EVENT_ARRAY` | events to user space (consumed as `$chan_ring`) | MPSC |
| `ProgArray` | `PROG_ARRAY` | tail calls | |

Map operations from user space are ASYNC `$handle` calls for batch updates (`update_batch`, `lookup_and_delete_batch`) and `COMPUTE` for single-key lookups of already-mapped memory.

**Other BPF program types** supported as `$bpf_program` kinds (documentation only; same compile-time verifier): `tc` (`SCHED_CLS`, ingress/egress, can rewrite packets), `sock_ops`, `sk_msg`, `sk_reuseport` (custom `SO_REUSEPORT` selection), `cgroup_skb`/`cgroup_sock_addr`, `socket_filter`. Tracing program types (`kprobe`, `tracepoint`, `perf_event`) belong to observability tooling, see [`../non-std/`](../non-std/) observability docs. CO-RE relocations (`BTF`) are resolved at load, not compile time.

**AF_XDP (zero-copy user-space sockets).** An `XdpSocket` owns a `UMEM` (a `$vmem` hugepage region split into fixed `2048`/`4096`-byte frames, count a power of two) and four rings: `fill` and `completion` (UMEM side), `rx` and `tx` (socket side). Bind flags: `XDP_COPY`, `XDP_ZEROCOPY`, `XDP_USE_NEED_WAKEUP`, `XDP_SHARED_UMEM`. With `need_wakeup` the TX/fill paths only enter the kernel when the flag is set (`sendto`/`poll` wake), giving the zero-syscall steady state. API: `XdpSocket.rx_burst`, `tx_burst`, `fill_refill`, `completion_reap` (all `COMPUTE`), `bind_async` (`ASYNC`).

## 2.3 Remote Direct Memory Access (RDMA RoCEv2) into $vmem
- **Zero-Copy Remote Mapping**: Maps memory buffers on remote cluster nodes directly into local Unified Virtual Memory (`$vmem`):
  - Remote read/write operations execute via InfiniBand / RoCEv2 hardware adapters without involving remote CPU cores.

```vetra
# Reading remote node memory directly into local $vmem
rdma_read(remote_node: "10.0.0.5",
          remote_vmem_addr: 0x7FFF00800000,
          local_vmem_dst: &local_staging_buffer,
          size_bytes: 1048576);
```

`rdma_read` as written is the ergonomic one-shot form: it connects (or reuses) a reliable-connection queue pair to the node, issues one `RDMA_READ`, and returns a `$handle[Result[usize, DistError]]` (Exec `ASYNC`). The explicit verbs-level API follows.

### 2.3.1 Verbs Object Model
| Verbs object | Vetra type | Lifetime / ownership | Notes |
| :--- | :--- | :--- | :--- |
| Device context (`ibv_open_device`) | `RdmaDevice` | process singleton per HCA | enumerates GIDs; RoCEv2 uses GID type `RoCEv2` and UDP dst port `4791` |
| Protection domain (`ibv_alloc_pd`) | `RdmaPd` | owns MRs/QPs created under it | one PD per tenant/capability scope |
| Memory region (`ibv_reg_mr`) | `RdmaMr` | **pins** `$vmem` pages (epoch-pinned in `__addr_ref_table__`) until dropped | yields `lkey`, `rkey`; access flags `LOCAL_WRITE`, `REMOTE_READ`, `REMOTE_WRITE`, `REMOTE_ATOMIC`, `RELAXED_ORDERING`, `ON_DEMAND` |
| Memory window (type 2B) | `RdmaMw` | rkey scoped to a sub-range, revocable by `bind`/`invalidate` | preferred over exposing a whole MR |
| Completion queue (`ibv_create_cq`) | `RdmaCq` | one per core, depth default `4096` | completions raise `$intr`; `poll_cq` drains in `$intr_cycle` |
| Queue pair (`ibv_create_qp`) | `RdmaQp` | transport `RC` (default), `UC`, `UD`, `XRC`, `DC` (mlx) | RC = reliable connected: in-order, retransmitted by hardware (`retry_cnt` 7, `timeout` 14 = `4.096 us * 2^14`) |
| Shared receive queue (`ibv_create_srq`) | `RdmaSrq` | shared among QPs to bound recv buffer memory | |
| Connection manager (`rdma_cm`) | `RdmaCm` | ASYNC connect/accept events | address resolution, route resolution, REQ/REP/RTU |

### 2.3.2 Work Requests and Completions
| Operation | API | Exec | Semantics |
| :--- | :--- | :-: | :--- |
| `SEND` / `SEND_WITH_IMM` | `Qp.post_send(Wr)` | ASYNC (post is a wait-free ring write + doorbell) | consumes a posted receive at the peer; `imm` (32-bit) is delivered in the receiver CQE |
| `RECV` | `Qp.post_recv(Wr)` | ASYNC | must be pre-posted; shortage causes RNR NAK (`rnr_retry` 7) |
| `RDMA_WRITE` / `WRITE_WITH_IMM` | `Qp.post_write(local, remote_addr, rkey)` | ASYNC | one-sided; remote CPU not involved (except `WITH_IMM`, which consumes a recv) |
| `RDMA_READ` | `Qp.post_read(local, remote_addr, rkey)` | ASYNC | `max_rd_atomic` outstanding reads, default `16` |
| `ATOMIC_CMP_AND_SWP`, `ATOMIC_FETCH_AND_ADD` | `Qp.post_cas`, `post_faa` | ASYNC | 64-bit, 8-byte aligned; returns old value |
| Inline data | `Wr.inline_data` (`<= 220 B` typical) | | skips the local DMA read; no MR needed |
| Signaled completions | `Wr.signaled` | | unsignaled WRs batch; every `N`th is signaled so the send queue can be reclaimed |
| `poll_cq` | `Cq.poll(max) -> $list[Wc]` | COMPUTE | `Wc{wr_id, status, opcode, byte_len, imm, qp_num}` |
| Completion statuses | `SUCCESS`, `LOC_LEN_ERR`, `LOC_PROT_ERR`, `WR_FLUSH_ERR`, `REM_ACCESS_ERR`, `REM_OP_ERR`, `RETRY_EXC_ERR`, `RNR_RETRY_EXC_ERR` | | mapped 1:1 to `ERR_DIST_RDMA_*` (Section 9) |

Registration gate: `rdma_register_vmem` is `ASYNC` for the application (a `$handle` that resolves when pinned), and its page pinning plus IOMMU/HCA translation-table installation is the **only** gate: a *TLB/page-table commit*, `O(pages)`. Pages stay pinned (never migrated by tier moves, `compact`, or `__stackpointer__` sliding compaction) until `RdmaMr` drops; the `$vmem` tier of a registered range is fixed to `$tier1_vram` (GPUDirect, only with a peer-memory driver) or `$tier2_dram`/`$tier3_cxl` (hugepage-backed). `rkey` values are not capabilities by themselves: remote access additionally requires the endpoint token verified by the capability trap (a forged or revoked token raises the capability trap gate and closes the QP with `ERR_DIST_CAPABILITY`).

RoCEv2 specifics: lossless fabric needs PFC for the RDMA priority and ECN marking with DCQCN congestion control (`min_rate`, `rp_time_reset` configured by `$tc`); path MTU is negotiated among `256/512/1024/2048/4096` (use `4096` on jumbo-enabled fabrics); iWARP and native InfiniBand use the same verbs API and differ only in `RdmaDevice.transport()`.

```vetra
$async $fn:"rdma_pull_block"($ref RdmaQp qp, $ref RdmaMr dst_mr, uint256 remote_vaddr, u32 rkey, usize len) -> Result[usize, DistError] {
    $if (len == 0) {
        $ret Err(DistError::ERR_DIST_EMPTY_PAYLOAD);
    }
    u64 wr_id <- qp.next_wr_id();
    qp.post_read(WrRead{local: dst_mr.slice(0, len), remote_addr: remote_vaddr, rkey: rkey, wr_id: wr_id, signaled: true})?;
    Wc wc = $await qp.cq().wait_for(wr_id);                   # completes via $intr, no polling thread
    $if (wc.status != WcStatus::SUCCESS) {
        $ret Err(DistError::from_wc(wc.status));
    }
    $ret Ok(wc.byte_len);
}
```

---

# 3. TRANSPORT LAYER PROTOCOLS (TCP, UDP, QUIC, SCTP, UNIX, vsock, raw L2)

Vetra provides native zero-overhead drivers for standard transport protocols:
1. **TCP (Transmission Control Protocol)**: Byte-stream reliability with congestion control.
2. **UDP (User Datagram Protocol)**: Low-latency datagram transmission with zero handshake delay.
3. **QUIC (HTTP/3) & TLS 1.2/1.3 (`$std::ssl`, `$std::openssl`)**: Multiplexed, TLS-1.3 encrypted streams over UDP with zero head-of-line blocking, plus complete Python `ssl` (`SSLContext`/`SSLSocket`/`MemoryBIO`) and `pyOpenSSL` (`OpenSslContext`/`OpenSslConnection`/`DTLS`) socket transport in [`std-crypto-secure-transport-library.md`](../std/crypto/std-crypto-secure-transport-library.md) and [`$std::net::tls`](../std/net/std-net-library.md).
4. **SCTP**, **UNIX domain sockets**, **vsock**, **raw L2** (Section 3.4-3.6).

```vetra
$quic_stream: ($name <- "mesh_quic_channel"){
    $endpoint: "cluster-node-02.local:443";
    $alpn: ["registrar-mesh/v1"];
    $max_streams: 128;
}
```

## 3.1 TCP
| Aspect | Vetra behaviour | Parity |
| :--- | :--- | :--- |
| State machine | `CLOSED, LISTEN, SYN_SENT, SYN_RCVD, ESTABLISHED, FIN_WAIT_1, FIN_WAIT_2, CLOSE_WAIT, CLOSING, LAST_ACK, TIME_WAIT` observable through `Socket.tcp_info().state` | RFC 9293 |
| Congestion control | `Cubic` (default), `Reno`, `Bbr`/`Bbr2` (model-based, needs pacing), `Dctcp` (datacenter with ECN) | `TCP_CONGESTION` |
| Loss recovery | SACK, RACK-TLP, F-RTO, fast retransmit; initial window `10 MSS` (RFC 6928) | Linux defaults |
| Options | window scaling (RFC 7323, up to `1 GiB`), timestamps, SACK, ECN (RFC 3168 / AccECN), TFO (RFC 7413), MPTCP (RFC 8684, `NetProto::Tcp` + `mptcp: true`) | |
| `tcp_info` | `rtt_us`, `rttvar_us`, `snd_cwnd`, `snd_ssthresh`, `retrans`, `lost`, `delivery_rate`, `pacing_rate`, `bytes_acked`, `bytes_received`, `notsent_bytes`, `busy_time_us`, `rwnd_limited_us`, `sndbuf_limited_us` | `getsockopt(TCP_INFO)`; `COMPUTE` |
| Half-close | `shutdown_async(WRITE)` sends FIN; read side continues until peer FIN | |
| Keepalive / user timeout | see 1.1.2 | |
| Zero-copy send | `SendFlags::ZEROCOPY` pins the pages until the ACK-driven completion arrives on the error queue; the caller must not modify the buffer until its handle resolves | `MSG_ZEROCOPY`; only worth it above `~10 KiB` |
| Listen backlog | `backlog` bounds the accept queue; SYN queue protected by SYN cookies automatically when full | `somaxconn` |

## 3.2 UDP
`recv_from_async`/`send_to_async` carry the peer `SocketAddr`; batch forms `recv_batch_async($mut_ref $list[$packet]) -> $handle[usize]` and `send_batch_async` map to `recvmmsg`/`sendmmsg` (up to `64` datagrams per submission). GSO (`UdpSegment`) lets one `send` of up to `64 KiB` be segmented in the kernel/NIC; GRO coalesces on receive. Datagram size limit is path MTU - 28 (IPv4) / - 48 (IPv6) unless fragmentation is permitted (`ERR_DIST_MSG_TOO_LARGE`). Multicast and broadcast per Section 1.1.2. UDP has no flow control: the receiver socket buffer (`RecvBuf`) overflow drops are visible as `rx_dropped` in `Socket.stats()`.

## 3.3 QUIC (RFC 9000 / 9001 / 9002, datagrams RFC 9221, HTTP/3 RFC 9114)
| Feature | Vetra API / behaviour |
| :--- | :--- |
| Endpoint | one UDP socket multiplexes all connections; connection ids (`0..20` bytes, default `8`) route packets so migration works across 4-tuples |
| Handshake | combined TLS 1.3 + transport handshake in 1 RTT; `0-RTT` early data only for idempotent requests, explicit opt-in `allow_0rtt` and replay window cache (`10 s`); Retry token for address validation under load |
| Streams | bidirectional and unidirectional; `QuicConn.open_bi_async()`, `open_uni_async()`, `accept_bi_async()`; stream ids per RFC 9000 §2.1; `$max_streams` caps concurrent streams (default `100`, example above `128`) |
| Flow control | per-stream and per-connection windows (`MAX_STREAM_DATA`, `MAX_DATA`); defaults `1 MiB` / `16 MiB`; auto-tuned up to `64 MiB` |
| Loss recovery & congestion | RFC 9002 (PTO, `Cubic` or `Bbr`), pacing always on; ECN-CE counted as congestion |
| Unreliable datagrams | `send_datagram(buf)` (`DATAGRAM` frame), size bounded by `max_datagram_frame_size` |
| Migration & multipath | path validation (`PATH_CHALLENGE/RESPONSE`); active migration on interface change; multipath QUIC is `N-A` until standardised |
| Key update | `KEY_UPDATE` after `2^23` packets or `1 h`, whichever first |
| ALPN | `$alpn` list; mismatch yields `ERR_DIST_TLS_ALPN` |
| Observability | `qlog` JSON-SEQ output (draft-ietf-quic-qlog) via `$std::tracing`; spin bit optional |
| Errors | transport error codes `0x0..0x10` and application codes are carried in `ERR_DIST_QUIC_TRANSPORT(code)` / `ERR_DIST_QUIC_APP(code)` |

All QUIC calls are `ASYNC`; packet protection (AEAD seal/open) is constant-time `COMPUTE` using `$std::crypto` with AES-GCM or ChaCha20-Poly1305 (cipher chosen by AES-NI/`pmull` availability).

## 3.4 SCTP
Optional (`NetProto::Sctp`, Linux with the `sctp` module): message-oriented reliable transport with multi-streaming (`streams` default `10`, no head-of-line blocking across streams), multi-homing (`bind_addrs: $list[SocketAddr]`, heartbeat-driven failover), and one-to-one or one-to-many style sockets. Provided for telco/SS7-over-IP interop; new Vetra protocols should prefer QUIC.

## 3.5 UNIX Domain Sockets and vsock
- `NetProto::Unix` / `UnixDgram`: path or abstract (`"unix:@name"`) addresses, `SO_PEERCRED` via `Socket.peer_cred() -> Result[PeerCred, DistError]`, file-descriptor passing (`SCM_RIGHTS`) through `sendmsg_async` ancillary data, filesystem permission is the access control.
- `NetProto::Vsock`: host/guest channel (`cid`, `port`), used by the hypervisor documents in [`../non-std/`](../non-std/); semantics equal `Stream`.

## 3.6 Raw L2 (`raw_l2`)
`AF_PACKET` with `PACKET_MMAP`/`TPACKET_V3` ring buffers (block size `1 MiB`, frame `2 KiB`, retire timeout `10 ms`). Requires the `CAP_NET_RAW` capability token. `raw_l2` sockets can attach a BPF filter (`SockOpt::AttachFilter`) and join a fanout group (`PACKET_FANOUT_HASH`/`CPU`/`LB`) for per-core distribution. Protocol numbers: `ETH_P_ALL`, `ETH_P_IP`, `ETH_P_ARP`, `ETH_P_8021Q`.

## 3.7 I/O Backend Matrix and Fallback
| Backend | Platform | Model | Used when |
| :--- | :--- | :--- | :--- |
| `io_uring` | Linux >= 5.19 recommended | completion queue; multishot `accept`/`recv`, provided buffer rings, registered files/buffers, `SEND_ZC`, `SQPOLL` | default on modern Linux |
| `epoll` | Linux | readiness (edge-triggered by default; `EPOLLEXCLUSIVE` for shared listeners) | fallback when `io_uring` is disabled by seccomp or old kernel |
| `kqueue` | macOS, BSD | readiness | default on those OSes |
| `IOCP` / WinSock RIO | Windows | completion | default on Windows |
| DPDK PMD / AF_XDP | Linux | polling | opt-in via `$network_driver` |
| `select` / `poll` | all | readiness | **Not provided** (O(n) scans); legacy code maps to the netpoller |

The netpoller (Section 6) hides the difference: user code only sees `$handle`. A backend change never changes observable ordering guarantees (per-socket FIFO completion).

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

## 4.1 Queue Disciplines and Shaping
| Linux `tc` concept | `$tc` equivalent | Default |
| :--- | :--- | :--- |
| `pfifo_fast` / `fq` | per-priority bounded ring + per-flow pacing | `$p0` strict priority, `$p1`/`$p2` weighted `4:1` |
| `fq_codel` / `CAKE` (AQM) | CoDel target `5 ms`, interval `100 ms` on `$p1`/`$p2` queues | on |
| `HTB` / `TBF` (token buckets) | `$rate_limiter` per class: `rate_bps`, `burst_bytes` | `$p2` capped at `70%` of link when `$p0`/`$p1` are active |
| `netem` (delay/loss/reorder) | `$tc.inject_fault(FaultSpec)` available in `$test` builds only | off |
| `ingress policing` | `$tc.admit(rate, burst)` drops over-limit at the poller | off |

## 4.2 Backpressure Contract
1. Each socket/`$channel` owns a bounded `$chan_ring` of packet descriptors; capacity default `4096`.
2. When occupancy `> $high_watermark` (default `0.85`) the poller stops posting new receives for that socket (TCP window shrinks naturally; UDP/QUIC drops are counted); resumes below `0.5`.
3. Producers see backpressure as a pending `send_async` handle (never a busy loop and never an unbounded buffer); `try_send` variants return `ERR_DIST_BACKPRESSURE` immediately.
4. `$p0` traffic bypasses backpressure up to a reserved `64` descriptors so heartbeats are never starved.

## 4.3 Priority to DSCP / Link Class
| `$tc` priority | DSCP (RFC 4594) | 802.1p PCP | RoCE / RDMA traffic class | Typical content |
| :--- | :-: | :-: | :--- | :--- |
| `$p0` | `CS6`/`EF` (48/46) | 6/5 | lossless TC with PFC | Raft/Paxos messages, heartbeats, membership gossip |
| `$p1` | `AF31`/`AF21` (26/18) | 3/2 | lossless TC | RPC payloads, replication |
| `$p2` | `CS1` (8) | 1 | lossy best-effort TC | snapshots, anti-entropy, backups |

---

# 5. DISTRIBUTED CONSENSUS STATE MACHINES (Raft / Paxos family)

Vetra embeds distributed consensus protocols directly into state machine models driving `MISE` (Multiple Instruction Single Execution) multi-node voting engines:
- **Strict Invariant**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

## 5.1 Raft Protocol Specification
**Roles and persistent state.** Every node is a `Follower`, `Candidate`, or `Leader`. Persistent state that MUST be durable before replying to any RPC (strict durability fence, `SYNC-GATE`): `current_term: u64`, `voted_for: Option[u32]`, `log: [LogEntry]`. Volatile on all nodes: `commit_index`, `last_applied`. Volatile on leaders: `next_index[peer]`, `match_index[peer]`. Defaults: election timeout uniformly random in `[150 ms, 300 ms]`, heartbeat interval `50 ms`, batch of up to `1 MiB`/`512` entries per `AppendEntries`, max inflight RPCs per follower `8` (pipelining).

**RPCs.**
| RPC | Request fields | Response | Notes |
| :--- | :--- | :--- | :--- |
| `RequestVote` | `term, candidate_id, last_log_index, last_log_term, pre_vote: bool` | `term, vote_granted` | vote granted iff `term >= current_term`, not already voted for another, and candidate log is at least as up-to-date; `pre_vote` does not change persistent state |
| `AppendEntries` | `term, leader_id, prev_log_index, prev_log_term, entries[], leader_commit` | `term, success, conflict_index, conflict_term` | heartbeat when `entries` is empty; conflict hints let the leader skip back a whole term instead of one entry |
| `InstallSnapshot` | `term, leader_id, last_included_index, last_included_term, offset, data, done` | `term` | chunked (default `1 MiB` chunks over `$p2`); follower discards log up to `last_included_index` |
| `TimeoutNow` | `term` | `term` | leadership transfer: target starts an election immediately |

**Safety properties (must hold; the property tests of Section 10.4 check each).**
1. *Election Safety*: at most one leader per term.
2. *Leader Append-Only*: a leader never overwrites or deletes its log entries.
3. *Log Matching*: if two logs contain an entry with the same index and term, the logs are identical up to that index.
4. *Leader Completeness*: a committed entry is present in the logs of all later leaders.
5. *State Machine Safety*: no two nodes apply different commands at the same index.
A leader only commits entries from its **own term** by counting replicas; earlier-term entries commit indirectly (Raft paper Figure 8 rule).

**Commit index** = the largest `N` such that a majority of `match_index[i] >= N` and `log[N].term == current_term`; majority is `cluster_size // 2 + 1`.

**Reads.** `ReadIndex` (leader records `commit_index`, confirms leadership with a heartbeat round, waits `last_applied >= read_index`, serves locally) is the default linearizable read; `LeaseRead` (valid while `lease_expiry > monotonic_now()`, lease = election timeout minus clock-drift bound, default drift `10 ms`) is available when the platform clock drift bound is configured; follower stale reads are explicit (`ReadMode::Stale`).

**Membership change.** Single-server changes (default) or joint consensus (`C_old,new` then `C_new`, both quorums required while joint). Learners (non-voting) catch up before promotion. **PreVote** (default on) prevents a partitioned node from inflating terms and disrupting a healthy leader; **leader stickiness** (a follower that heard from a leader within the minimum election timeout rejects votes) is on by default.

**Log compaction.** Snapshots every `snapshot_threshold` applied entries (default `100_000`) or `256 MiB` of log, written through `vmem_checkpoint` chunks; snapshot creation is `ASYNC` and copy-on-write.

```vetra
# Definition of individual Raft consensus state structs
$struct: $state_follower {
    $id: 0;
    $name: "FOLLOWER";
    uint64 current_term <- 0;
    Option[uint32] voted_for <- None;
}

$struct: $state_candidate {
    $id: 1;
    $name: "CANDIDATE";
    uint64 current_term <- 0;
    uint32 votes_received <- 0;
}

$struct: $state_leader {
    $id: 2;
    $name: "LEADER";
    uint64 current_term <- 0;
    uint64 heartbeat_tick <- 0;
}

$struct: $state_log_replicating {
    $id: 3;
    $name: "LOG_REPLICATING";
    uint64 commit_index <- 0;
}

$struct: $state_snapshot_installing {
    $id: 4;
    $name: "SNAPSHOT_INSTALLING";
    uint64 last_included_index <- 0;
}

$struct: $state_partition_stepdown {
    $id: 5;
    $name: "PARTITION_STEPDOWN";
    uint64 higher_term_observed <- 0;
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
    $transition: ($from <- &$state_candidate, $to <- &$state_leader, $guard <- (votes_count >= cluster_size // 2 + 1)){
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

The five transitions above model the *engine-level* happy path; role changes forced by a higher term (`Candidate/Leader -> Follower`) and `Follower` re-arming on heartbeat are handled by the protocol library (`RaftNode.step(msg)`), not by extra FSM edges: any received message with `term > current_term` calls `become_follower(term)` first. This keeps the guarded-block machine acyclic for the checker while the library holds the full transition table below.

| From | Event | To | Persistent effect (fenced) |
| :--- | :--- | :--- | :--- |
| Follower | election timeout (no valid heartbeat / granted vote) | Candidate | `current_term += 1; voted_for = self` |
| Candidate | majority of votes | Leader | none (append no-op entry to commit prior terms) |
| Candidate | `AppendEntries` from leader with `term >= current_term` | Follower | `current_term = term` if greater |
| Candidate | election timeout | Candidate (new term) | `current_term += 1` |
| Leader | message with `term > current_term` | Follower | `current_term = term; voted_for = None` |
| Leader | lost quorum for `2 x election_timeout` (CheckQuorum) | Follower (`PARTITION_STEPDOWN`) | none |
| Leader | `TimeoutNow` sent / config removal | Follower | none |

## 5.2 Worked Example: Quorum Commit Index and AppendEntries Handler
```vetra
$fn:"compute_commit_index"($ref $list[uint64] match_index, uint64 leader_last_index, uint64 current_term, $ref RaftLog log, uint64 old_commit) -> uint64 {
    # match_index includes the leader itself (== leader_last_index)
    $var: $list[uint64] sorted <- match_index.clone();
    sorted.sort_unstable();
    usize majority <- sorted.len() // 2 + 1;
    uint64 candidate <- sorted[sorted.len() - majority];       # largest N replicated on a majority
    $if (candidate > old_commit && log.term_at(candidate) == Some(current_term)) {
        $ret candidate;
    }
    $ret old_commit;
}

$async $fn:"handle_append_entries"($mut_ref RaftNode node, AppendEntriesReq req) -> AppendEntriesResp {
    $if (req.term < node.current_term) {
        $ret AppendEntriesResp{term: node.current_term, success: false, conflict_index: 0, conflict_term: 0};
    }
    $if (req.term > node.current_term) {
        $await node.persist_term_and_vote(req.term, None);     # strict durability fence (SYNC-GATE)
    }
    node.reset_election_timer();
    $match: node.log.term_at(req.prev_log_index) {
        None => { $ret node.reject_with_hint(req.prev_log_index); }
        Some(t) => {
            $if (t != req.prev_log_term) { $ret node.reject_with_hint(req.prev_log_index); }
        }
    }
    $await node.log.append_truncating(req.prev_log_index, req.entries);   # persists before ack
    $if (req.leader_commit > node.commit_index) {
        node.commit_index <- min(req.leader_commit, node.log.last_index());
    }
    $ret AppendEntriesResp{term: node.current_term, success: true, conflict_index: 0, conflict_term: 0};
}
```
Exec: `handle_append_entries` is `ASYNC`; the only gate inside is the durability fence in `persist_term_and_vote` / `append_truncating` (coalesced across concurrent RPCs by group commit; one `fdatasync`/NVMe flush per batch).

## 5.3 Paxos Family
| Protocol | Core idea | Quorums | Messages (steady state) | Vetra module | When to use |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Single-decree Paxos | Prepare/Promise, Accept/Accepted; ballot numbers `(round, node_id)` | any majority | 2 RTT (1 RTT with stable leader) | `$std::dist::paxos::Synod` | one-off decisions (config, leader pointer) |
| Multi-Paxos | stable distinguished proposer skips phase 1 for a run of slots | majority | 1 RTT per slot | `MultiPaxos` | log replication when Raft's strong-leader constraint is unwanted (gaps allowed, `Noop` fill) |
| Flexible Paxos | phase-1 quorum `Q1` and phase-2 quorum `Q2` only need `Q1 ∩ Q2 ≠ ∅` | e.g. `Q2 = 2`, `Q1 = N-1` | smaller write quorum | `FlexQuorum{q1, q2}` | WAN/geo placement, latency-sensitive writes |
| Fast Paxos / EPaxos | leaderless commit when commands commute (dependency graph, fast quorum `⌊3N/4⌋+1` or `F + ⌊(F+1)/2⌋`) | fast + slow path | 1 RTT conflict-free | `EPaxos` | low-conflict geo-replicated KV |
| Viewstamped Replication | view change instead of election | majority | like Raft | `Vr` | reference/compat |
| Zab (ZooKeeper) | epoch-based broadcast with total order | majority | 2 phases | `Zab` | compat with ZooKeeper semantics |
| PBFT / HotStuff | `3f + 1` replicas tolerate `f` Byzantine | `2f + 1` | 3 phases (linear in HotStuff) | `bft::HotStuff` (optional feature `bft`) | adversarial membership; not default |

All protocols implement one trait, `$trait: ReplicatedLog { propose_async, read_index_async, add_member_async, remove_member_async, snapshot_async, status }`, so the application state machine is protocol-independent.

## 5.4 Applying Entries: Replicated State Machine Contract
- The application provides `$trait: ReplicatedStateMachine { apply(entry) -> Result[Bytes, E], snapshot() -> $handle[Bytes], restore(snapshot) }`; `apply` must be deterministic and side-effect-free outside the machine (no wall-clock, no random without the seeded stream); non-determinism is a `DistError::ERR_DIST_NONDETERMINISTIC_APPLY` detected by optional shadow-replay (`$deterministic` flag).
- Apply happens in log order on a dedicated `$routine`; client responses are sent after apply and after the entry is committed, and deduplicated by `(client_id, seq)` so retried requests are exactly-once at the state-machine level.

---

# 6. GO-STYLE ASYNC NETPOLLER & ROUTINE-PER-CONNECTION ENGINE

Combines Go's non-blocking **routine-per-connection** developer ergonomics with hardware NIC queue affinity, zero-stack `$nano_routine` L2/L3 parsing, and `$tc` congestion throttling:

## 6.1 Integrated Netpoller (`epoll` / `io_uring` / `kqueue` / DPDK PMD)
- Every `$socket` integrates directly with the runtime netpoller (`$netpoller`), converting blocking `read()`/`write()` calls in `$routine` or `$micro_routine` handlers into `$chan`-like continuation parks (`~10 ns` wake latency) while keeping underlying OS threads and SMT hyperthreads non-blocking for user I/O (only the minimal gates of the preamble execute synchronously).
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

## 6.2 Poller Internals and Scheduling Rules
| Rule | Value |
| :--- | :--- |
| Pollers | one poller per core (thread-per-core), each owns its `io_uring`/`epoll` instance and RX/TX rings; sockets are never migrated between pollers except by explicit `rebalance` |
| Wake path | CQE/readiness -> `$intr` bottom half -> mark routine runnable on its home core's runqueue (`~10 ns`, local) |
| Fairness | at most `64` completions processed per poller turn before `$yield`; `$p0` completions processed first |
| Accept sharding | `SO_REUSEPORT` listener per poller (kernel hash) or one multishot accept distributing round-robin when reuse-port is unavailable |
| Idle | poller spins `busy_poll_us` (default `50`) then blocks in the kernel wait (`epoll_wait`/`io_uring_enter` with `min_complete=1`); blocking here is poller-thread-only, user routines never block |
| Cancellation | dropping a pending `$handle` submits `ASYNC_CANCEL`; a completed-but-unconsumed handle returns buffers to the pool |
| Timers | hierarchical timing wheel (`1 ms` tick, 5 levels, `O(1)` insert); `$intr_cycle` drives expiry |

---

# 7. DISTRIBUTED PRIMITIVES: TIME, MEMBERSHIP, PARTITIONING, REPLICATION, CRDTS

These are library facilities of `$std::dist` that the consensus engines and applications compose. All are `COMPUTE` unless the signature returns `$handle`.

## 7.1 Logical and Hybrid Time
| Facility | Semantics | Size | API |
| :--- | :--- | :-: | :--- |
| Lamport clock | `t = max(t, remote) + 1` on receive; total order consistent with causality | 8 B | `LamportClock.tick()`, `.observe(u64)` |
| Vector clock | per-node counters; `happens_before`, `concurrent` via component-wise compare | `8 x N` B | `VectorClock.merge`, `.compare -> Ordering/Concurrent` |
| Version vector with dots | tracks sibling versions without unbounded growth | | `DottedVersion` |
| Hybrid Logical Clock (HLC) | `(physical_ms: 48 bit, logical: 16 bit)`; monotone, close to wall clock; bound `|hlc - wall| <= max_drift` (default `500 ms`, exceeding it returns `ERR_DIST_CLOCK_SKEW`) | 8 B | `Hlc.now()`, `.update(remote)` |
| Bounded-uncertainty time (TrueTime-style) | `[earliest, latest]` interval from platform clock-error bound; commit-wait for external consistency | | `Tt.now() -> Interval`, `commit_wait_async` |

## 7.2 Failure Detection and Membership
| Mechanism | Parameters (defaults) | Notes |
| :--- | :--- | :--- |
| Fixed-timeout heartbeat | interval `50 ms`, timeout `3 x interval` | Raft leader to followers |
| Phi-accrual detector | threshold `phi = 8`, window `1000` samples | adaptive, outputs suspicion level, not boolean |
| SWIM gossip | protocol period `1 s`, `k = 3` indirect probes, suspicion timeout `5 x log2(N+1) x period`, piggybacked updates | scalable membership; used by `Membership` service on `$p0` |
| Anti-entropy | Merkle-tree comparison, `2^k`-bucket tree depth 12, runs on `$p2` | repair divergent replicas |

## 7.3 Partitioning and Placement
| Scheme | Complexity | Properties |
| :--- | :-: | :--- |
| Consistent hash ring with virtual nodes (`vnodes` default `256`) | `O(log V)` lookup | `~1/N` keys move on membership change |
| Rendezvous (highest random weight) | `O(N)` | no state, great for small `N` |
| Jump consistent hash | `O(log N)` | stateless, only append/remove-last bucket |
| Range partitioning with split/merge | `O(log R)` | ordered scans; hot-range split by load |
| Replica placement | `rack`/`zone` awareness: replicas placed in distinct failure domains | `ReplicaPlacement{factor, domains}` |

## 7.4 Replication Modes and Consistency Levels
| Level | Guarantee | Cost | How provided |
| :--- | :--- | :--- | :--- |
| `Linearizable` | single-copy semantics | quorum RTT | Raft/Paxos log or `ReadIndex` |
| `Sequential` | per-process order, single total order | cheaper reads | follower reads with `applied_index` fencing |
| `Causal` | respects happens-before | metadata (`vector clock`/HLC) | session guarantees (read-your-writes, monotonic reads/writes, writes-follow-reads) |
| `Eventual` | convergence | cheapest | CRDTs or last-write-wins with HLC |
| Quorum `R + W > N` | read sees latest committed | tunable | Dynamo-style `N=3, R=2, W=2` |
Cross-shard transactions: two-phase commit with a Raft-replicated coordinator (`TxnCoordinator`), Percolator-style snapshot isolation with HLC timestamps, and Sagas (compensation list) for long-running workflows. 3PC is `N-A` (not partition-safe in practice).

## 7.5 CRDTs
| Type | Merge | State | Notes |
| :--- | :--- | :--- | :--- |
| `GCounter` / `PNCounter` | per-node max / two G-counters | `8 x N` B | monotone counts |
| `LwwRegister[T]` | higher `(HLC, node_id)` wins | `T + 16` B | beware clock skew |
| `MvRegister[T]` | keep concurrent versions | dotted versions | application resolves |
| `GSet`, `TwoPSet`, `OrSet[T]` | union; OR-set tags removes with add dots | | add-wins semantics |
| `RGA` / `Logoot` sequence | element ids ordered by `(timestamp, node)` | | collaborative text |
| `OrMap[K, V:CRDT]` | per-key merge | | nested CRDTs |
Delta-state replication ships only the changed dot-store fragment (`ASYNC`, `$p1`). Merge is commutative, associative and idempotent; the property tests of Section 10.4 assert exactly these three laws for every provided type.

---

# 8. HYPER-ASYNC DISTRIBUTED CONSENSUS, MINIMAL SYNC GATES, RING-0 `__pipeline__` & PARTITION FALLBACK

The Vetra Distributed & Consensus Engine coordinates multi-node clusters, distributed shared memory, and consensus protocols using a **Hyper-Async with Minimal Internal/Backend Synchronous Gates** architecture ([`../conventions/containers-vector,matrix,tensor-and-polynomials.md`](../conventions/containers-vector,matrix,tensor-and-polynomials.md)): **only** required, necessary, and important Vetra-internal and backend-necessary tasks execute synchronously (RDMA memory-region pinning as a page-table commit, the Raft/Paxos durability fence and quorum-commit barrier, Ring-0 `__pipeline__` slot commits, and split-brain synchronous quorum recovery), while **everything else**—RPCs, heartbeats, gossip, log replication, `$spec_predict` staging, and `$rate_limiter` pacing—executes **asynchronously via interrupts (`$intr`, `$intr_cycle`) and non-blocking async calls (`$async`, `$handle[T]`)** for super hyperspeed, memory safety, and stability.

## 8.1 Non-Blocking Asynchronous Distributed Architecture
- **Non-Blocking RPC & Gossip**: Remote procedure calls, consensus heartbeats, and vector clock synchronizations execute as non-blocking asynchronous message exchanges without thread blocking.
- **Immediate Async Future Handles**: Cluster nodes initiate multi-node broadcasts and receive async promise handles instantly while state replication proceeds over high-speed networks.

## 8.2 Ring-0 `__pipeline__` Cluster Waitlist Coordination
- During massive distributed transaction spikes, pending state machine replication proposals are queued in the internal Ring-0 waitlist pipeline: **`__pipeline__`**.
- **Ring-0 Supervisory Isolation**: `__pipeline__` sits strictly in the Ring-0 supervisor domain, distinct from physical network adapters and distinct from userland `$pl` and `$ppl`.
- **PB-FCFE Scheduling**: Dispatched on a **Priority-Based First-Come-First-Executed (PB-FCFE)** discipline as predecessor log terms achieve distributed quorum.

## 8.3 Asynchronous Multi-Step Lookahead Consensus Staging (`$spec_predict`)
- Anticipates consensus transitions $K$ steps in advance (default `K = 4`):
  - **Quorum Log Pre-Staging**: Predictively pre-allocates consensus log entries into free-only `$vmem.$tier0_cache` before remote voter ACKs arrive.
  - **Network Socket Pre-Arming**: Pre-warms RDMA queue pairs and TLS handshakes to destination follower nodes.
  - **Zero-Loss Near-Miss Locality Retention**: If a leader election or term change occurs, pre-allocated log slots are immediately repurposed for candidate term evaluations with zero re-allocation penalty.
- Speculation never touches durable state: nothing is fenced or acknowledged speculatively; staged slots are discarded (`ERR_DIST_SPECULATION_ABORTED` internal counter only) if the prediction misses.

## 8.4 Self-Sustaining Distributed Rate Limiter (`$rate_limiter`)
- An autonomous rate limiter senses cross-node RTT jitter, network packet drops, and receiver ring occupancies.
- It dynamically meters distributed transaction proposals using non-blocking token buckets (refill `rate_tps`, bucket `burst`; AIMD adjustment: `+5%` per quiet second, `x0.5` on drop or RTT jitter `> 2 x` baseline), avoiding broadcast storms and cluster thrashing.

## 8.5 Network Priority Giveaway to Host Hypervisors & Cloud Daemons
- Vetra distributed scheduling strictly ensures that cluster communication **never chokes host cloud hypervisors, VM management agents, or external node services**:
- Senses host system network load and cooperatively throttles background gossip and log compaction whenever host node pressure spikes (`$p2` is shaped first; `$p0` consensus traffic is never throttled below its reserved descriptors).

## 8.6 Catastrophic Cluster Split-Brain / Partition Recovery & Synchronous Fallback
- If a catastrophic network partition, dual-leader split-brain, or cluster quorum loss occurs:
  1. The Distributed Engine catches the anomaly and freezes asynchronous replication queues.
  2. Degrades to a **deterministic synchronous quorum fallback mode**: pauses asynchronous writes, transitions nodes to read-only lock-step consensus, and verifies term monotonically.
  3. Re-establishes a single authoritative leader in lock-step mode, reconciles split logs cleanly, and safely restores normal asynchronous cluster throughput.
- Detection triggers: CheckQuorum failure (no majority ack for `2 x election_timeout`), observation of two leaders with the same term (should be impossible; treated as corruption, `ERR_DIST_SPLIT_BRAIN`), or a term regression on persistent state (`ERR_DIST_TERM_REGRESSION`).

## 8.7 Formal Asynchronous Distributed State Machine (`$stmac`)

```vetra
# Explicit Structs for Each Distributed State Machine Phase (E4001 compliance)
$struct: $state_adist_idle {
    u64 timestamp <- 0;
}

$struct: $state_adist_waitlisted {
    u64 proposal_id <- 0;
    u8 priority_tier <- 1;
    u32 waitlist_depth <- 0;
}

$struct: $state_adist_lookahead_prestaged {
    u64 proposal_id <- 0;
    u32 prestaged_log_slots <- 0;
}

$struct: $state_adist_rate_throttled {
    u64 rtt_jitter_ns <- 0;
    u32 tokens_remaining <- 0;
}

$struct: $state_adist_async_replicating {
    u64 proposal_id <- 0;
    u32 acks_received <- 0;
}

$struct: $state_adist_near_miss_reused {
    u64 proposal_id <- 0;
    u64 reused_log_bytes <- 0;
}

$struct: $state_adist_catastrophic_partition_fault {
    u32 error_code <- 0;
    u64 missing_voters_mask <- 0;
}

$struct: $state_adist_sync_quorum_fallback {
    u64 reconciled_term <- 0;
    bool lock_step_active <- false;
}

$stmac: ($name <- "AsyncDistributedClusterFSM"; $model <- "finite-state-machines") {
    $states: [
        $struct:$state_adist_idle,
        $struct:$state_adist_waitlisted,
        $struct:$state_adist_lookahead_prestaged,
        $struct:$state_adist_rate_throttled,
        $struct:$state_adist_async_replicating,
        $struct:$state_adist_near_miss_reused,
        $struct:$state_adist_catastrophic_partition_fault,
        $struct:$state_adist_sync_quorum_fallback
    ];
    $init: $struct:$state_adist_idle;

    $transition: (from: $state_adist_idle, to: $state_adist_waitlisted, on: transaction_surge);
    $transition: (from: $state_adist_waitlisted, to: $state_adist_lookahead_prestaged, on: lookahead_prestage);
    $transition: (from: $state_adist_lookahead_prestaged, to: $state_adist_rate_throttled, on: rtt_spike_detected);
    $transition: (from: $state_adist_lookahead_prestaged, to: $state_adist_async_replicating, on: tokens_available);
    $transition: (from: $state_adist_rate_throttled, to: $state_adist_async_replicating, on: network_cleared);
    $transition: (from: $state_adist_async_replicating, to: $state_adist_near_miss_reused, on: term_change_diverged);
    $transition: (from: $state_adist_near_miss_reused, to: $state_adist_async_replicating, on: candidate_reused);
    $transition: (from: $state_adist_async_replicating, to: $state_adist_catastrophic_partition_fault, on: quorum_lost);
    $transition: (from: $state_adist_catastrophic_partition_fault, to: $state_adist_sync_quorum_fallback, on: engage_sync_quorum_recovery);
    $transition: (from: $state_adist_sync_quorum_fallback, to: $state_adist_idle, on: quorum_restored_clean);
}
```

This machine uses the edge-list form (Form E) throughout (the Raft machine of Section 5.1 uses Form G; the two machines are separate `$stmac` declarations, so there is no mixing). Events are signals delivered to the machine (`trigger sm.quorum_lost`). A step on this machine is `ASYNC` (`clock`/`trigger` return a handle); only the active-state commit is the single `SYNC-GATE` CAS defined by the state-machines document.

## 8.8 Synchronous Gates vs. Asynchronous Interrupt & Call Pipeline

| Execution Path | Classification | Operations & Rationale |
| :--- | :--- | :--- |
| **RDMA MR pin & NIC queue-memory registration** | **SYNC-GATE (TLB/page-table commit)** | Pins `$vmem` pages and installs HCA/IOMMU translations for `RdmaMr` and the `$packet` RX pool once, before async traffic begins; never on the data path. |
| **Raft/Paxos durability fence & quorum-commit barrier** | **SYNC-GATE (strict durability fence)** | Atomically persists `current_term` / `voted_for` / log before answering an RPC and advances `commit_index` only on majority quorum so split-brain stale leaders cannot commit. Group commit amortises one flush over a whole batch. |
| **Ring-0 `__pipeline__` slot commit & Partition Freeze Gate** | **SYNC-GATE (atomic `__pipeline__` slot commit)** | Commits PB-FCFE cluster waitlist slots (`cmpxchg16b`/`ldaxp`) and freezes stale replication on `quorum_lost` before lock-step recovery. |
| **NIC/RDMA completion vector top half** | **SYNC-GATE (top-half ISR acknowledge)** | Acknowledges the MSI-X vector and defers all work to the bottom half. |
| **RPC, Gossip, Replication & `$micro_routine` I/O** | **ASYNC (`$handle[T]`)** | Non-blocking `$socket` / RDMA RoCEv2 transfers, Raft `AppendEntries` broadcasts, and `$netpoller` continuations return `$handle[T]` without OS thread blocking. |
| **NIC/RDMA CQE bottom half & Heartbeat Tick** | **ASYNC (`$intr`, `$intr_cycle`)** | RDMA/NIC completion queues fire `$intr` bottom-half handlers; `$intr_cycle` drives Raft election timers, `$spec_predict` log staging, and `$rate_limiter` pacing. |

```vetra
# Hyper-Async Distributed Consensus with Minimal Quorum-Fence Sync Gate
$intr:"on_rdma_cqe"(uint64 wr_id, uint32 imm_term) -> $void {
    raft_runtime().record_follower_ack(wr_id, imm_term);
}

$intr_cycle:"raft_heartbeat_tick"(uint64 tick_ns) -> $void {
    raft_runtime().emit_async_heartbeats(tick_ns);
}

$async $fn:"replicate_and_commit"(ClusterHandle cl, bytes payload) -> Result[$handle[uint64], DistError] {
    # Async broadcast across followers via $handle[T]
    $handle[bool] quorum_fut <- cl.broadcast_append_entries_async(payload);
    $await quorum_fut?;
    # Strict durability fence: atomic term-fence & commitIndex advance
    $var: uint64 committed_idx <- cl.commit_quorum_fence_sync()?;
    $ret Ok(committed_idx);
}
```

(`raft_runtime()` is the library accessor for the per-core runtime singleton; the former direct use of engine dunders in user code is not permitted by the dunder rules.)

**Failure & Stability Invariants**:
1. A node never advances `commitIndex` or answers linearizable reads without passing the synchronous term-fence gate for the current epoch.
2. On network partition (`$state_adist_catastrophic_partition_fault`), the Ring-0 sync gate halts speculative log commits immediately so divergent terms cannot corrupt replicated state.
3. No acknowledgement leaves a node before the entry it acknowledges is durable on that node's configured durability tier (`$tier5_storage` fsync, or `$tier3_cxl` persistent-memory flush when the log is placed there).

---

# 9. ERROR TAXONOMY (`DistError`)

> **Convention (`ERR-RANGE`)**: `DistError` carries `@error_band("E9740..E9769")` (network/process/security engines band `E9700`–`E9899`). Variants are `ERR_DIST_*`, numbered sequentially from the band start. Socket-level std errors (`NetError`, `E7300..E7329`) are wrapped by `ERR_DIST_NET(code)` when they cross the engine boundary.

> **PENDING CONVENTION (R2-B3-02)**: the sub-band `E9740..E9769` is proposed for the registry post-pass (the registry only reserves the whole `E9700`–`E9899` block for engines; no per-enum slot exists yet for this document).

```vetra
@error_band("E9740..E9769")
$enum: DistError : uint16 {
    ERR_DIST_ADDR_IN_USE = 9740,
    ERR_DIST_ADDR_NOT_AVAILABLE = 9741,
    ERR_DIST_BAD_ADDR = 9742,
    ERR_DIST_FD_EXHAUSTED = 9743,
    ERR_DIST_PERMISSION = 9744,
    ERR_DIST_INVALID_STATE = 9745,
    ERR_DIST_CLOSED = 9746,
    ERR_DIST_ABORTED = 9747,
    ERR_DIST_TIMEOUT = 9748,
    ERR_DIST_CONN_REFUSED = 9749,
    ERR_DIST_UNREACHABLE = 9750,
    ERR_DIST_RESET = 9751,
    ERR_DIST_NOT_CONNECTED = 9752,
    ERR_DIST_BACKPRESSURE = 9753,
    ERR_DIST_MSG_TOO_LARGE = 9754,
    ERR_DIST_PROTOCOL = 9755,
    ERR_DIST_UNSUPPORTED = 9756,
    ERR_DIST_VERIFIER_REJECTED = 9757,
    ERR_DIST_RDMA_ACCESS = 9758,
    ERR_DIST_RDMA_RETRY_EXCEEDED = 9759,
    ERR_DIST_CAPABILITY = 9760,
    ERR_DIST_STALE_LEADER = 9761,
    ERR_DIST_NOT_LEADER = 9762,
    ERR_DIST_SPLIT_BRAIN = 9763,
    ERR_DIST_TERM_REGRESSION = 9764,
    ERR_DIST_CLOCK_SKEW = 9765,
    ERR_DIST_ALLOC_FAILED = 9766,
    ERR_DIST_EMPTY_PAYLOAD = 9767,
    ERR_DIST_CORRUPT_PAYLOAD = 9768,
    ERR_DIST_NONDETERMINISTIC_APPLY = 9769
}
```

Resolve, TLS and QUIC specific outcomes (`ERR_DIST_RESOLVE_*`, `ERR_DIST_TLS_ALPN`, `ERR_DIST_QUIC_TRANSPORT`, `ERR_DIST_QUIC_APP`, `ERR_DIST_RDMA_*` beyond the two listed, `ERR_DIST_SPECULATION_ABORTED`) are payload-carrying variants of the owning library enums (`NetError`, `SslErrorKind`, a `QuicError` payload) and are shown in prose only; they do not consume `DistError` slots. This band is full at 30 variants; further variants require a registry allocation (tracked as follow-up R2-B3-02).

| Variant | Typical source | Retry guidance |
| :--- | :--- | :--- |
| `ERR_DIST_TIMEOUT` | connect / recv deadline | idempotent: retry with jitter; else surface |
| `ERR_DIST_RESET`, `ERR_DIST_CLOSED` | peer RST/FIN | reconnect with backoff `100 ms .. 30 s`, factor 2, full jitter |
| `ERR_DIST_BACKPRESSURE` | `try_send` on full queue | wait on the async variant instead |
| `ERR_DIST_NOT_LEADER` | `propose` on follower | redirect to the hinted leader (`leader_hint` in the error payload) |
| `ERR_DIST_STALE_LEADER` | lease or CheckQuorum lost | clients retry on another node; linearizable reads rejected |
| `ERR_DIST_CAPABILITY` | forged/revoked `rkey` or endpoint token | never retry; audit log entry |
| `ERR_DIST_CORRUPT_PAYLOAD` | CRC32C/AEAD tag mismatch | drop data, re-fetch from another replica |

---

# 10. REFERENCE SUPPLEMENT: API CONTRACTS, INVARIANTS, FAILURE MODES, PARITY & MIGRATION

> **Convention (`ENG-API-SIG`)**: Engine driver APIs are exported under the canonical `$std::compiler`, `$std::vmem`, `$std::runtime`, `$std::debug`, and `$std::testing` module paths defined in [`modules-and-package-manager.md`](../conventions/modules-and-package-manager.md); the distributed library itself is `$std::dist` and the socket library `$std::net`.

## 10.1 Cross-Language Networking & Distributed Parity Matrix

| Capability | C | C++ | Python | Rust | Java | Go | Vetra (`$socket` / `$stream` / RDMA / `$tc`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| POSIX / raw sockets | `<sys/socket.h>` | `Boost.Asio` | `socket` | `std::net` / `socket2` | `java.net.Socket` / NIO | `net` | native `$socket` + `$stream` + `$packet` |
| Multiplexing netpoller | `epoll` / `kqueue` / `io_uring` / `liburing` | `Asio` / `libuv` | `selectors` / `asyncio` | `mio` / `tokio` / `tokio-uring` | `Selector` / Virtual Threads / Netty | runtime netpoller | Go-style netpoller + `$routine` per connection |
| Kernel bypass | DPDK / XDP / `libibverbs` / `libxdp` | DPDK / Seastar | bindings only | `aya` (eBPF) / `ibverbs` / `afxdp` | JNI wrappers | `cilium/ebpf` | native DPDK, AF_XDP, XDP/eBPF, and RDMA RoCEv2 into `$vmem` |
| QUIC / multiplexed RPC | `ngtcp2` / `gRPC-C` | `gRPC` / `msquic` | `aioquic` / `grpcio` | `quinn` / `tonic` | Netty QUIC / `gRPC-Java` | `quic-go` / `grpc-go` | native QUIC `$stream` + `$channel` over `$tc` |
| Name resolution | `getaddrinfo`, `c-ares` | Asio resolver | `socket.getaddrinfo`, `dnspython` | `trust-dns`/`hickory` | `InetAddress` | `net.Resolver` | `resolve_async` + Happy Eyeballs v2 |
| Distributed consensus | `libraft` | `NuRaft` / `braft` | `pysyncobj` | `raft-rs` / `openraft` | `Apache Ratis` / `Atomix` | `etcd/raft`, `hashicorp/raft` | `$stmac` Raft/Paxos + Ring-0 `__pipeline__` replication |
| Gossip / membership | `libswim` | `serf-cpp` | `swim-protocol` | `memberlist-rs` | `Hazelcast`, `Akka Cluster` | `hashicorp/memberlist` | SWIM `Membership` service |
| CRDTs | `automerge-c` | `automerge-cpp` | `y-py`, `automerge` | `automerge`, `yrs` | `Akka Distributed Data` | `go-ds-crdt` | `$std::dist::crdt` |
| Hybrid logical clock | n/a | n/a | n/a | `uhlc` | n/a | `cockroach hlc` | `Hlc` |
| Service discovery / coordination | `libzookeeper` | `etcd-cpp-apiv3` | `kazoo`, `python-consul` | `etcd-client` | `curator`, `Consul client` | `clientv3` | `$std::dist` KV on Raft (etcd-style watch/lease API) |

## 10.2 Distributed & RDMA API Reference & Contracts

| Symbol | Signature (Proposed) | Exec | Complexity | Thread-Safety | Memory Ownership |
| :--- | :--- | :-: | :---: | :--- | :--- |
| `socket_open` | `$fn:"socket_open"(NetProto proto, SocketAddr bind_addr) -> Result[$own Socket, DistError]` | ASYNC | `O(1)` | Thread-safe netpoller registration | Caller owns `Socket`; closed on `$drop` |
| `rdma_register_vmem` | `$async $fn:"rdma_register_vmem"($ref RdmaPd pd, $ref Buffer[uint8] buf, RdmaAccess flags) -> Result[$own RdmaMr, DistError]` | ASYNC (page-table commit gate inside) | `O(pages)` | Epoch-pinned in `__addr_ref_table__` | Pins `$vmem` pages until `RdmaMr` drops |
| `rdma_read_remote` | `$async $fn:"rdma_read_remote"($ref RdmaQp qp, uint256 remote_vaddr, $mut_ref Buffer[uint8] dst) -> Result[usize, DistError]` | ASYNC | `O(1)` post | Exclusive `$mut_ref` on `dst` | Writes directly into pinned local `$vmem` |
| `rdma_write_remote` | `$async $fn:"rdma_write_remote"($ref RdmaQp qp, uint256 remote_vaddr, $ref Buffer[uint8] src) -> Result[usize, DistError]` | ASYNC | `O(1)` post | `$ref` on `src`, immutable until completion | `src` pinned until CQE |
| `raft_propose` | `$async $fn:"raft_propose"($mut_ref RaftNode node, $own Buffer[uint8] entry) -> Result[uint64, DistError]` | ASYNC (durability fence inside) | `O(quorum)` | Serialized per Raft term/leader | Moves `entry` into WAL + replication ring |
| `raft_read_index` | `$async $fn:"raft_read_index"($mut_ref RaftNode node) -> Result[uint64, DistError]` | ASYNC | one heartbeat round | any thread | none |
| `raft_transfer_leader` | `$async $fn:"raft_transfer_leader"($mut_ref RaftNode node, u32 target) -> Result[$void, DistError]` | ASYNC | `O(catch-up)` | leader only | none |
| `tc_route_packet` | `$fn:"tc_route_packet"($ref $tc ctrl, $own $packet pkt, uint8 prio) -> Result[$void, DistError]` | COMPUTE | `O(1)` | Wait-free `$tc` ring push | Transfers packet ownership to `$tc` |
| `resolve_async` | see 1.3 | ASYNC | `O(1)` cached / `O(RTT)` | thread-safe cache | returns owned list |
| `xdp_attach` | `$fn:"xdp_attach"($ref XdpProgram p, str ifname, XdpMode mode) -> Result[$own XdpLink, DistError]` | ASYNC | `O(1)` | control plane serialised | link detaches on `$drop` |

## 10.3 Consensus Invariants, Failure Modes & Edge Cases

1. **Split-brain prevention**: A Raft leader MUST hold a valid monotonic quorum lease (`lease_expiry > monotonic_now()`); on lease loss, `AsyncDistributedClusterFSM` transitions to `$state_adist_catastrophic_partition_fault` and rejects linearizable reads with `DistError::ERR_DIST_STALE_LEADER`.
2. **Byzantine / corrupted RDMA payload**: Every remote RDMA write is validated with CRC32C/AEAD tag before flipping the local `__addr_ref_table__` valid bit; failure is `ERR_DIST_CORRUPT_PAYLOAD`.
3. **Asymmetric network partition**: Heartbeats failing in one direction trigger pre-vote (`PreVote` phase) to avoid spurious term inflation.
4. **Slow follower log lag**: Leader switches lagging followers from `__pipeline__` streaming append to snapshot transfer (`vmem_checkpoint` chunked stream) without blocking the fast quorum.
5. **Ephemeral port exhaustion**: `socket_open` returns `DistError::ERR_DIST_ADDR_NOT_AVAILABLE` cleanly and supports `SO_REUSEADDR` / `SO_REUSEPORT` pooling; outbound connect uses the full 4-tuple space with `ip_local_port_range` hinting (`32768..60999`).
6. **Clock jump**: all deadlines use the monotonic clock; HLC rejects remote timestamps more than `max_drift` ahead (`ERR_DIST_CLOCK_SKEW`) instead of adopting them.
7. **Duplicate / reordered / delayed messages**: every RPC carries `(term, sender, seq)`; stale terms are ignored, duplicate `AppendEntries` are idempotent (log-matching check), `RequestVote` replays cannot grant a second vote in the same term (persistent `voted_for`).
8. **Crash between persist and ack**: the follower may have persisted entries the leader never learns about; the leader's retry finds `prev_log` matching and succeeds idempotently.
9. **Disk full / fsync failure**: treated as fatal for the node (`$panic` after marking the log read-only); continuing after a failed fsync risks acknowledged-but-lost data.
10. **Membership change during partition**: only one config change in flight; a new change is rejected (`ERR_DIST_INVALID_STATE`) until the previous one commits.
11. **Slowloris / half-open connections**: `UserTimeout`, keepalive, and per-connection idle deadlines bound resource use; accept queue overflow is visible in `Listener.stats().accept_overflow`.
12. **MTU black holes**: `PathMtuDiscover` plus PLPMTUD for UDP/QUIC (RFC 8899); QUIC sends `1200`-byte initial packets and probes upward.
13. **Large cluster join storm**: joiners are admitted at most `N` per second as a `$rate_limiter` class; snapshots are served from the closest replica.

## 10.4 Testing Methodology

- **Deterministic simulation**: `$test` harness `SimNet` replaces the netpoller with a seeded virtual network (latency distributions, drops, duplication, reordering, partitions, clock skew) so any failing schedule is reproducible from `seed`.
- **Linearizability checking**: record client histories `(op, invoke_ts, return_ts, result)` and run the Wing-Gong/Porcupine-style checker (`$std::testing::linearizable`) per key.
- **Property tests**: the five Raft safety properties, CRDT merge laws (commutativity, associativity, idempotence), HLC monotonicity, consistent-hash minimal movement (`<= 1.3 / N` of keys move on add).
- **Fault injection (Jepsen-style)**: nemesis operations `partition-halves`, `partition-random-halves`, `partition-majorities-ring`, `kill`, `pause`, `clock-skew`, `slow-network`; run for `>= 10^4` operations per scenario.

```vetra
$test: "raft_election_safety_under_partitions" {
    $var: SimNet net <- SimNet::new(seed: 0xC0FFEE, nodes: 5);
    $var: $list[RaftNode] nodes <- net.spawn_raft_cluster();
    $loop {
        net.nemesis().partition_random_halves();
        net.advance(ms: 400);
        net.nemesis().heal();
        net.advance(ms: 800);
        $if (net.sim_time_ms() > 60_000) { $break; }
    }
    $var: $list[uint64] terms <- nodes.iter().map($lambda(n): n.current_term()).collect();
    assert_exact(net.history().leaders_per_term().all($lambda(c): c <= 1));       # Election Safety
    assert_exact(terms.iter().all($lambda(t): *t >= 1));
}

$bench: "raft_quorum_commit_3node_1kib"(iterations: 100000, warmup: 5000) {
    $var: SimNet net <- SimNet::new(seed: 7, nodes: 3);
    $var: RaftNode leader <- net.elect_leader();
    $var: Buffer[uint8] entry <- Buffer::filled(1024, 0xAB);
    $var: $handle[Result[uint64, DistError]] h <- leader.propose_async(entry.clone());
    black_box($await h);
}
```

## 10.5 Pure-Vetra Worked Example: RDMA Remote Fetch With Quorum Commit

```vetra
$struct: $state_rdma_idle {
    uint64 wr_id <- 0;
}

$struct: $state_rdma_posted {
    uint64 wr_id <- 0;
    uint64 byte_len <- 0;
}

$struct: $state_rdma_acked {
    uint64 wr_id <- 0;
    uint64 commit_index <- 0;
}

$stmac: ($name <- "rdma_quorum_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_rdma_idle;
    $transition: ($from <- &$state_rdma_idle, $to <- &$state_rdma_posted, $guard <- (wr_posted == true)) {
        $current_state <- &$state_rdma_posted;
    }
    $transition: ($from <- &$state_rdma_posted, $to <- &$state_rdma_acked, $guard <- (cqe_ok == true)) {
        $current_state <- &$state_rdma_acked;
    }
}

$async $fn:"replicate_rdma_block"($mut_ref RaftNode node, $ref RdmaQp qp, uint256 remote_addr) -> Result[uint64, DistError] {
    $own Buffer[uint8] staging <- vmem_alloc[uint8](4096, $tier2_dram, 64)
        .map_err($lambda(_): DistError::ERR_DIST_ALLOC_FAILED)?;
    usize n = $await rdma_read_remote(&qp, remote_addr, &mut staging)?;
    $if (n == 0) {
        $ret Err(DistError::ERR_DIST_EMPTY_PAYLOAD);
    }
    uint64 idx = $await raft_propose(&mut node, $move(staging))?;
    $ret Ok(idx);
}
```

## 10.6 Pure-Vetra Worked Example: Sharded KV Node with Leader Redirect

```vetra
$async $fn:"kv_put"($mut_ref ShardRouter router, str key, $own Buffer[uint8] value) -> Result[uint64, DistError] {
    u32 shard = router.ring().lookup(key.as_bytes());
    $loop {
        RaftNode leader = router.leader_of(shard).ok_or(DistError::ERR_DIST_NOT_LEADER)?;
        $var: Result[uint64, DistError] r <- $await raft_propose(&mut leader, KvCmd::put(key, value.clone()).encode());
        $match: r {
            Ok(idx) => { $ret Ok(idx); }
            Err(DistError::ERR_DIST_NOT_LEADER) => { router.refresh_leader(shard); }      # follow hint, retry
            Err(DistError::ERR_DIST_TIMEOUT) => { $await $std::time::sleep_async(router.backoff(shard)); }
            Err(e) => { $ret Err(e); }
        }
    }
}
```

## 10.7 Migration Table: Other Languages to Vetra

| Task | C / POSIX | C++ | Java | Python | Rust | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| TCP server accept loop | `listen`/`accept4` + `epoll_wait` | `asio::acceptor::async_accept` | `ServerSocketChannel` + `Selector` | `asyncio.start_server` | `TcpListener::accept` in `tokio::spawn` | `accept_loop` of 6.1 |
| Set `TCP_NODELAY`/keepalive | `setsockopt` | `socket.set_option` | `socket.setTcpNoDelay` | `sock.setsockopt` | `socket2::Socket::set_nodelay` | `set_opt(SockOpt::NoDelay(true))` |
| Zero-copy send | `MSG_ZEROCOPY` | `io_uring` ops | `FileChannel.transferTo` | `os.sendfile` | `tokio-uring` `send_zc` | `SendFlags::ZEROCOPY` |
| UDP batch receive | `recvmmsg` | same | `DatagramChannel` (single) | single recv | `recvmmsg` crate | `recv_batch_async` |
| XDP drop filter | restricted C + `clang -target bpf` | same | n/a | BCC | `aya` | `$xdp_program` |
| RDMA one-sided read | `ibv_post_send(IBV_WR_RDMA_READ)` | same | jVerbs | `pyverbs` | `rdma-sys` | `Qp.post_read` / `rdma_read` |
| Raft in application | `libraft` | `NuRaft` | `Ratis` | `pysyncobj` | `openraft` | `RaftNode` + `$stmac` |
| Service discovery / lease | ZooKeeper client | etcd client | Curator | `python-etcd3` | `etcd-client` | `$std::dist` KV lease API |
| Consistent hashing | libketama | `consistent_hash` | Guava `Hashing.consistentHash` | `uhashring` | `hashring` | `ring().lookup` |
| Packet capture | `libpcap` | same | `pcap4j` | `scapy` | `pnet`/`pcap` | `raw_l2` + `AttachFilter` |

## 10.8 Performance, Platform & Test Guidance

- **Performance notes**: Co-locate RDMA NICs and `$vmem` buffers on the same NUMA socket; batch Raft `AppendEntries` via Ring-0 `__pipeline__` group commit to amortize NVMe fsync latency; target: `>= 10 Mpps` per core with DPDK on 25 GbE at 64-byte frames, `>= 14.88 Mpps` line-rate drop with native XDP, `< 3 us` RDMA read latency for `<= 1 KiB` on a RoCEv2 fabric, sub-`1 ms` quorum commit p99 on a LAN with NVMe log.
- **Platform notes**: Linux supports XDP/eBPF + `libibverbs` RoCEv2 + `io_uring`; Windows supports WinSock RIO + NetworkDirect RDMA; macOS supports `kqueue` + userspace QUIC. DPDK and AF_XDP are Linux/FreeBSD(DPDK)-only; ARM64 hosts use the same APIs (memory ordering for ring producers uses `ldapr`/`stlr`, x86-64 relies on TSO).
- **Test & benchmark guidance**: Inject packet drops, reordering, asymmetric partitions, and node crashes using Jepsen-style `$test` harnesses (Section 10.4); benchmark quorum commit p99 latency and RDMA Gbps with `$bench`.
- **Hardware-dependent tests** (DPDK, RDMA, XDP offload) are skipped (not failed) when the device or capability is absent; the simulated `SimNet` path always runs.

## 10.9 Cross-Links
[`network-engine.md`](network-engine.md) · [`memory-safety.md`](memory-safety.md) · [`execution-engine.md`](execution-engine.md) · [`security-and-cryptography.md`](security-and-cryptography.md) · [`../conventions/state-machines.md`](../conventions/state-machines.md) · [`../conventions/error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md) · [`../std/net/std-net-library.md`](../std/net/std-net-library.md) · [`../std/crypto/std-crypto-secure-transport-library.md`](../std/crypto/std-crypto-secure-transport-library.md)
