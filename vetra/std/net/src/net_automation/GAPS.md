# net_automation: status of the document sections

Rigorous tests still to write: `ipaddress` comparison on generated networks (collapse, exclude, summarize, supernet), IPv6 range summaries, algorithm negotiation corpus from OpenSSH, prompt and paging corpora per platform from captured sessions, secret redaction corpus, NETCONF framing round trips and RFC 6242 examples, rpc-error corpus of RFC 6241.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 paramiko SSH2 and SFTP | blocked | stubs |
| 3A Netmiko | subset | platform table (12 detailed platforms, 47 extended names), prompt and paging handling, error line detection, redaction; connection and file transfer blocked |
| mock device, runner, Nornir style runner, NETCONF session machine, async session, table cells | done | `automation` (trait, closures, async, float64 retry schedule); real transports stay stubs |
| 3B NAPALM | subset | driver name map and the transaction state machine; getters, compare, commit blocked |
| 4 Nornir, scrapli, TextFSM | subset | Nornir style runner with closures done; TextFSM engine and scrapli blocked (cell split only) |
| 4 NETCONF | subset | both framings, framing choice, rpc text for lock, unlock, get-config, commit, discard-changes, close-session, rpc-error classification; capabilities, notifications, sessions blocked |
| 4B SSH algorithm policy | subset | default and legacy lists, FIPS profile, filtering, negotiation, strict kex marker, host key decisions, RSA size; certificates, forwarding, SFTP extensions blocked |
| 4C ipaddress depth | done | IpAddress and IpNetwork operations, collapse, exclude, summarize range, reverse pointer, mapped, reserved; `hosts_iter`, `subnets` iterators and `IpInterface` not built |
| 5 transaction FSM | done | four transitions, commit failure rollback |
| 7.1 error taxonomy | done | all 20 codes and names |
| 7.4 edge cases | subset | strict network parse, prompt and error handling rows; timeouts, keepalive, Nornir rows blocked |
