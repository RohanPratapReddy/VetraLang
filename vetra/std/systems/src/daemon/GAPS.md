# std-daemon-library: coverage by `std/systems/src/daemon`

Status values: `done`, `subset`, `blocked`.

| Area | Status | Notes |
| :--- | :--- | :--- |
| error band, messages, classification | done | `errors`; the payload carrying variants are codes only |
| lifecycle state machine | subset | `fsm`: ids and edges; guard expressions and the `$stmac` form are blocked (compiler) |
| pure logic | subset | socket activation arithmetic, watchdog interval, signal mapping, backoff and restart budget, PID text |
| export manifest | done | symbol names and kinds in `surface` |
| stubs | blocked | detach, notify socket, signal bus, privilege drop, supervision tree, log sinks, pipelines: 49 stubs answering `ERR_DAEMON_NOT_SUPPORTED`; needs hardware, ring 0, the OS, floats, generics or handles |

Later (rigorous): known answer corpora against the C or Linux reference values for every pure function, boundary and wrap cases, every error code, every transition of the machine, and the stubs replaced as the compiler gains the missing rungs.
