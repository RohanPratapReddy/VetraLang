# std-daemon-library: coverage by `std/systems/src/daemon`

Status values: `done`, `subset`, `blocked`.

| Area | Status | Notes |
| :--- | :--- | :--- |
| error band, messages, classification | done | `errors`; the payload carrying variants are codes only |
| lifecycle state machine | subset | `fsm`: ids and edges; guard expressions and the `$stmac` form are blocked (compiler) |
| pure logic | subset | socket activation arithmetic, watchdog interval, signal mapping, backoff and restart budget, PID text |
| export manifest | done | symbol names and kinds in `surface` |
| model | subset | `model` part (language level nine): pid lock table, systemd notifier datagrams, watchdog and drain futures, signal bus closures, child supervisor backoff, log sinks, control socket protocol; 31 stubs replaced by in-memory models using generics, Result style enums, closures, float64 and poll futures |
| stubs | blocked | 18 stubs remain in `surface` (real hardware, OS, network or JIT only), answering the registered not-supported code |

Later (rigorous): known answer corpora against the C or Linux reference values for every pure function, boundary and wrap cases, every error code, every transition of the machine, and the stubs replaced as the compiler gains the missing rungs.
