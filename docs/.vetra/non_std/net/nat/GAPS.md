# net_nat: status of the document sections

Rigorous tests still to write: checksum against packet corpora, port allocation under exhaustion and wrap, timeout and reap tables per TCP state, revoke races, hairpin and fragment cases.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 verbs | subset | opcode table, create, translate, lookup, nop, revoke, expire; elevate blocked (no permission mask) |
| 3 flow keys, FORWARD and REVERSE hash indexing | subset | linear scan on internal key and external port; no hash table, no remote pair key |
| 4 NAT types, port allocation | subset | sequential allocation with wrap; random, parity, port blocks, filtering behaviour blocked |
| 5 StatefulNatEngine class | blocked | classes |
| 6 rewrite | subset | RFC 1624 incremental checksum only; header rewrite, fragments, ICMP blocked |
| 7 connection tracking, TCP states | blocked | single idle timeout reap only |
| 8 NAT64, NPTv6, hairpin, PCP portmap | blocked | not built |
| 9 permission masks, 10 state machine, 11 pipelines | blocked | no `$stmac`, `$pl` |
| 14 errors | done | band constants and retryable table |

Added in `rich.vtra` (`$lang: 9`): permission masks and `nat_elevate_mask`, TCP state machine and timeouts, `NatFilter` trait (EIM, ADF, APDF), IPv4 header rewrite with incremental checksum, typed results. Still blocked: hash indexed table, NAT64, NPTv6, PCP, fragments, ICMP. Stubs removed: 4.
