# distributed engine: status of the document sections

`done`, `subset`, `blocked` (needs a language feature, hardware or another module). Rigorous tests still to write: every error code, boundary and limit cases, comparison against reference implementations, property tests, the `$stmac` state tables; the smoke case in `tests/engines/distributed/` is a few known answers only.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 8 errors E9740..E9769 | done | constants plus local not-implemented 9770 |
| 5.1 Raft rules | subset | quorum, vote grant, term check, commit index, append consistency, conflict hint, joint quorum, deterministic election timeout; no log, no RPC, no snapshots, no state machine driver |
| 5.3 Paxos | subset | ballot packing and promise rule only |
| 7.1 time | subset | Lamport, HLC (48+16 bit), vector clock compare and merge; no dotted versions, no TrueTime |
| 7.3 placement | subset | jump hash, rendezvous, ring lookup, domain-aware replica pick; no vnode table builder, no range split |
| 1-3 sockets, streams, DPDK, XDP, RDMA verbs, QUIC, 4 traffic controller, 6 netpoller, 7.2 failure detection, 7.4 CRDTs | blocked | stubs answer ERR_DIST_NOT_IMPLEMENTED |
