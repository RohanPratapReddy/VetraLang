# sys_cluster: status

Rigorous tests still to write: ring balance and minimal movement statistics over many keys, weight proportions, ketama vectors, overlay address edge cases, IPv6 cidr.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 overlay address allocation | subset | IPv4 cidr, band addresses; reservations, TTL, fencing, IPv6 blocked |
| 3 scope graph and routing | blocked | not built |
| 4 hash ring | subset | Fnv1a_64 only, weights, replicas; Ketama, Xxh3, Blake3, zones, bounded load blocked |
| 5 discovery, SWIM, phi accrual | blocked | needs sockets, async, floats |
| 6 membership state machine, pipelines | blocked | not built |
