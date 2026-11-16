# sys_proc_sandbox: status

Rigorous tests still to write: full lifecycle transition matrix, quota overflow and release table, mount traversal corpus, sandbox and cgroup tests on bare metal.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 process table | subset | lifecycle table only; the table of records, pids, queries blocked |
| 3 quota controller | subset | reserve and release arithmetic; leases, cgroup limits blocked |
| 4 virtual sandbox | blocked | namespaces, seccomp, mounts, cgroups need OS calls; only mount path containment built |
| 5 signals and drain | subset | escalation ladder; delivery (pidfd) blocked |
| 6 state machine | subset | `proc_next`; guards and actions not built |
| 9 error model | done | codes as status constants |
