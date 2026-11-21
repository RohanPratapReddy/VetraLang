# std-daemon-library: coverage by `std/systems/daemon`

Status values: `done`, `subset`, `blocked`.

| Area | Status | Notes |
| :--- | :--- | :--- |
| error band, messages, classification | done | `errors`; the payload carrying variants are codes only |
| lifecycle state machine | subset | `fsm`: ids and edges; guard expressions and the `$stmac` form are blocked (compiler) |
| pure logic | subset | socket activation arithmetic, watchdog interval, signal mapping, backoff and restart budget, PID text |
| export manifest | done | symbol names and kinds in `surface` |
| model | subset | `model` part (language level nine): pid lock table, systemd notifier datagrams, watchdog and drain futures, signal bus closures, child supervisor backoff, log sinks, control socket protocol; 31 stubs replaced by in-memory models using generics, Result style enums, closures, float64 and poll futures |
| stubs | blocked | 18 stubs remain in `surface` (real hardware, OS, network or JIT only), answering the registered not-supported code |

Rigorous pass done (tests/stdlib/systems): seeded differential corpora against an independent oracle for every pure function with no hidden state, every error code and band edge against the document, overflow edge cases of the bounds checks (fixed), byte buffer fuzz where the module has slice functions, and mutation_check.sh. Still open: the in-memory model parts and the stubs.

## Container adapters (part `container`)

| Item | Status | Notes |
| :--- | :--- | :--- |
| adapters control_message, notify_message, log_record | done | round trip, truncation, hostile count, wrong schema, every bit flip refused through seal and encryption (test `daemon_container`) |
| in memory model structs of the module | not touched | owner decision: the container is not the in memory representation |
| public key signature trailer, compression | not built | belongs to the container module |
