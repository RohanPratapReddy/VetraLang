# sys_cluster: status

Rigorous tests still to write: ring balance and minimal movement statistics over many keys, weight proportions, ketama vectors, overlay address edge cases, IPv6 cidr.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 overlay address allocation | subset | IPv4 cidr, band addresses; reservations, TTL, fencing, IPv6 blocked |
| 3 scope graph and routing | blocked | not built |
| 4 hash ring | subset | Fnv1a_64 only, weights, replicas; Ketama, Xxh3, Blake3, zones, bounded load blocked |
| 5 discovery, SWIM, phi accrual | blocked | needs sockets, async, floats |
| 6 membership state machine, pipelines | blocked | not built |

Added in `swim.vtra` (`$lang: 9`): `Result`/`Option` enums (`ClResult`, `ClOption`), `cl_ip_parse_r`, phi accrual under an exponential model (floats), membership state machine `cl_member_next`, `ClHasher` trait with `ClFnv`, `cl_ring_owner`, `cl_vote_quorum`. Still blocked: SWIM probing and discovery transport, scope graph, Ketama/Xxh3/Blake3 hashers, zones, bounded load. Stubs removed: 5 (floats, async-free parts of section 5, membership machine, typed results, hasher choice).
