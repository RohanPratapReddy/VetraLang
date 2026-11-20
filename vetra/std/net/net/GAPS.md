# net: status of the document sections

Rigorous tests still to write: IPv4 and IPv6 parse corpora (Python `ipaddress` and `inet_pton` comparison on generated text), canonical form round trips, CIDR containment on random pairs, DNS wire corpus with compression loops and truncation, socket address edge cases, every error code reachable.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2.1 IP addressing | subset | parse, RFC 5952 format, classification, CIDR network, contains, overlaps, netmask, socket addresses; no `hosts`, `subnets`, `supernet` iterators (see net_automation ipnet); mapped addresses print in hex form |
| 2.2 TCP, 2.3 UDP, 2.4 Unix sockets | subset | `loopback`: in-memory hub, byte pipes, async client and server, handler trait, `NetResult[T]`; socket listen, bind, shutdown, close, resolve for literals are real state logic; open, connect, accept, send, recv, TLS, QUIC, interfaces stay stubs (need the OS) |
| RTT timer | done | `net_rtt_*` float64 RFC 6298 |
| 2.5 DNS | subset | name rules, wire encode and decode with compression, query builder, response header and record walker, A and AAAA rdata, reverse names, type table; no resolver, no cache, no DNSSEC |
| 2.6 interfaces and routes | blocked | stub |
| 2.7 constants | subset | families and socket kinds; option and message flag constants are not defined |
| 2B TLS, 2C to 2E socket, Twisted, Scapy | blocked | `net_tls_wrap` stub only |
| 3 DPDK and AF_XDP, 4 QUIC, 5 netpoller | blocked | `net_quic_connect` stub; no state machines |
| 8.1 error taxonomy | subset | NetError band complete; QuicError and DpdkError bands not defined |

| constant tables (socket_constants:socket) | vars | built | data tables added by the constants pass |
