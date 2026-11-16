# virt_cgroup: status of the document sections

Rigorous tests still to write: cgroupfs file corpus (cpu.stat, memory.stat, memory.events, io.stat, PSI lines), limit validation table, write order, name and path escapes, state machine transition table against the document.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 structs | subset | `CgLimits` flat record (0 = not set) with the cpu, memory, io weight fields; cpuset, hugetlb, uclamp, io rules blocked |
| 3 controllers | subset | `cpu.max` line formatter, limit validation; file writes blocked |
| 4 state machine | done | `cg_next` |
| 5 classes | blocked | stubs answering 10877 |
| 6 delegation, systemd, Kubernetes | blocked | needs OS and D-Bus |
| 7 PSI, events, OOM | subset | flat keyed file reader only |
| 10 errors | done | band constants, retryable predicate; message strings blocked (no string return) |
| typed part (level 8) | done | `Result`/`Option`, `CgDriver` trait with `HostCgroup`, `cg_setup`, float64 PSI reader (`cg_parse_decimal`, `cg_psi_avg10`, `cg_cpu_fraction`), closure walk `cg_limits_each`; the class bodies (cgroupfs writes) still need the OS |
