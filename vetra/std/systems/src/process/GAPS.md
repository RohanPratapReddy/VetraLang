# std-process-library: coverage by `std/systems/src/process`

Status values: `done`, `subset`, `blocked`.

| Area | Status | Notes |
| :--- | :--- | :--- |
| error band, messages, classification | done | `errors`; the payload carrying variants are codes only |
| lifecycle state machine | subset | `fsm`: ids and edges; guard expressions and the `$stmac` form are blocked (compiler) |
| pure logic | subset | CpuMask over words, cpulist parse and format, wait status decode, signal sets, rlimit rules, nice, SMT sibling |
| export manifest | done | symbol names and kinds in `surface` |
| stubs | blocked | spawning, pipes, sockets, shared memory, signal delivery, rlimit syscalls: 138 stubs answering `ERR_PROC_NOT_SUPPORTED`; needs hardware, ring 0, the OS, floats, generics or handles |

Later (rigorous): known answer corpora against the C or Linux reference values for every pure function, boundary and wrap cases, every error code, every transition of the machine, and the stubs replaced as the compiler gains the missing rungs.
