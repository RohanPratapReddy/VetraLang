# distributed engine: status of the document sections

`done`, `subset`, `blocked` (needs hardware, the operating system or another module). Rigorous tests still to write: every error code, boundary and limit cases, comparison against reference implementations, property and fuzz tests; the smoke cases in `tests/engines/<engine>/` are small known answers only.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 8 errors E9740..E9769 | done | constants plus local not-implemented 9770 |
| 5.1 Raft | subset | rules plus replicated log slab, follower append with conflict truncation, vote request, leader commit, key value state machine, compaction (raft.vtra); no RPC, no timers, no membership change driver; the caller moves messages |
| 5.3 Paxos | subset | acceptor slabs and a synchronous single decree round with reachability mask; no multi-decree log |
| 7.1 time | subset | Lamport, HLC, vector clock compare and merge; no dotted versions, no TrueTime |
| 7.3 placement | subset | jump hash, rendezvous, ring lookup, domain-aware replica pick; no vnode builder, no range split |
| 7.2 failure detection | done | phi accrual over a float64 window (gossip.vtra) |
| 7.4 CRDTs | subset | G counter, PN counter, LWW register, OR-set, SWIM member merge (crdt.vtra); no delta CRDTs, no sequence types |
| gossip | subset | generic push-pull rounds with merge closures and anti-entropy convergence loop (level nine); no SWIM probe loop (dist_gossip_swim_run stub), no transport |
| 1-3 sockets, streams, DPDK, XDP, RDMA verbs, QUIC, 4 traffic controller, 6 netpoller | blocked | stubs answer ERR_DIST_NOT_IMPLEMENTED (dist_raft_node_run needs timers and RPC) |

Rigorous tests (tests/engines/distributed): Raft log, vote, commit, apply and snapshot against a Python model over operation streams, consensus rules, Paxos safety over random reachability masks, HLC and vector clocks, jump hash against the published float formula, rendezvous and ring placement, CRDT semilattice laws (exhaustive for SWIM), OR-set convergence, gossip, phi accrual against Python math, mutation_check.sh.
