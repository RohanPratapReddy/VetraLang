# std-daemon-library: coverage by `std/systems/daemon`

Status values: `done`, `subset`, `blocked`.

| Area | Status | Notes |
| :--- | :--- | :--- |
| error band, messages, classification | done | `errors`; the payload carrying variants are codes only |
| lifecycle state machine | subset | `fsm`: ids and edges; guard expressions and the `$stmac` form are blocked (compiler) |
| pure logic | subset | socket activation arithmetic, watchdog interval, signal mapping, backoff and restart budget, PID text |
| export manifest | done | symbol names and kinds in `surface` |
| model | subset | `model` part (language level nine): pid lock table, systemd notifier datagrams, watchdog and drain futures, signal bus closures, child supervisor backoff, log sinks, control socket protocol; 31 stubs replaced by in-memory models using generics, Result style enums, closures, float64 and poll futures |
| host calls (part `host`, folder `host/`) | subset | `base`, `pidlock` (flock lock file, owner pid, start time record, atomic pid write, stale check), `notify` (NOTIFY_SOCKET datagrams: ready, status, errno, main pid, reloading with MONOTONIC_USEC, extend timeout, FDSTORE with SCM_RIGHTS, BARRIER pipe), `privilege` (chown, chroot, setgroups, setgid, setuid, verification, ambient capabilities, no_new_privs), `activation` (sd_is_socket_unix and inet), `logsink` (RFC 5424 syslog over a unix datagram socket or UDP, rotating file sink), `supervise` (daemonize by re-exec with readiness pipe, run_supervised over a signal stream, ChildSupervisor with strategies, policies, backoff, intensity budget and stop), `control` (control socket with SO_PEERCRED allow-list, commands, one JSON line reply) |
| stubs | done | `surface` holds only the manifest: all 18 former stubs are real code in `host` (tests `daemon/host/*`). Not built: the syslog TLS stream transport (needs a TLS client; the unix datagram and UDP transports are real and TLS answers ERR_DAEMON_NOT_SUPPORTED); child stdout and stderr forwarding to a log sink and the readiness and liveness probes of a ChildSpec; `run_supervised` supervises a forked worker process, not a routine (routines need the runtime); the supervisor state machine ids of `fsm` are not driven by it |

Rigorous pass done (tests/stdlib/systems): seeded differential corpora against an independent oracle for every pure function with no hidden state, every error code and band edge against the document, overflow edge cases of the bounds checks (fixed), byte buffer fuzz where the module has slice functions, and mutation_check.sh. Still open: the in-memory model parts and the stubs.

## Container adapters (part `container`)

| Item | Status | Notes |
| :--- | :--- | :--- |
| adapters control_message, notify_message, log_record | done | round trip, truncation, hostile count, wrong schema, every bit flip refused through seal and encryption (test `daemon_container`) |
| in memory model structs of the module | not touched | owner decision: the container is not the in memory representation |
| public key signature trailer, compression | not built | belongs to the container module |
