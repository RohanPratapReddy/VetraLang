# std-process-library: coverage by `std/systems/process`

Status values: `done`, `subset`, `blocked`.

| Area | Status | Notes |
| :--- | :--- | :--- |
| error band, messages, classification | done | `errors`; the payload carrying variants are codes only |
| lifecycle state machine | subset | `fsm`: ids and edges; guard expressions and the `$stmac` form are blocked (compiler) |
| pure logic | subset | CpuMask over words, cpulist parse and format, wait status decode, signal sets, rlimit rules, nice, SMT sibling |
| export manifest | done | symbol names and kinds in `surface` |
| model | subset | `model` part (language level nine): command builder, process table with closure programs, wait and kill, pipelines, shm channel, pipe, doorbell, signal stream, rlimits, CPU and NUMA topology, socket pair; 52 stubs replaced by in-memory models using generics, Result style enums, closures, float64 and poll futures |
| host calls (part `host`, folder `host/`) | subset | real Linux x86_64 system calls through os_services: `base` (status mapping, byte fields), `sys` (extra system call numbers), `command` and `spawn` (builder, program lookup, environment, descriptor plumbing, attributes in the document order, exec status over a close-on-exec pipe, pre_exec hook), `child` (wait, try_wait, wait with timeout through pidfd, rusage, signals, group kill and wait, descriptor transfer, kill on drop), `capture` (output with concurrent drain, status, run, run_capture), `pipeline` (up to four stages), `signals` (masks, raise, alarm, itimer, ignore, default, signalfd streams, executable page top half for installed handlers), `callbacks` (register_signal_handler bottom half), `limits` (rlimit, prlimit, rusage, name form), `topology` (affinity, getcpu, SMT, cache domains from sysfs, NUMA nodes and policy, mbind, migrate_pages, worker cluster by thread name), `socket` (AF_UNIX listener, abstract, connect, SCM_RIGHTS, SO_PEERCRED, SO_PASSCRED), `pipe` (pipe2, mkfifo, F_SETPIPE_SZ, eventfd doorbell), `shm` (ring in /dev/shm in the document layout), `info` (identity with start time, credentials, /proc stat, exe, cmdline, descendants, exit, abort, setsid, dumpable, no_new_privs) |
| stubs | done | `surface` holds only the manifest: all 86 former stubs are real code in `host` (tests `process/host/*` against ps, sh, taskset, flock, stat, id and /proc). Not built: `raw_arg`, `creation_flags`, `job_object` act only as the document rule (recorded, and spawn answers ERR_PROC_NOT_SUPPORTED on every target but Windows); the shared memory ring has no zero system call fast path and no futex wake (language: no raw pointer load or store with acquire and release ordering), so blocking send and recv sleep in 50 microsecond steps; the zero copy descriptor hand off between pipeline stages is the kernel pipe itself (no splice); handlers registered through `register_signal_handler` need the hand assembled top half (see language-feature-requests) and a dispatch error drops the signals recorded behind the failing handler |

Rigorous pass done (tests/stdlib/systems): seeded differential corpora against an independent oracle for every pure function with no hidden state, every error code and band edge against the document, overflow edge cases of the bounds checks (fixed), byte buffer fuzz where the module has slice functions, and mutation_check.sh. Still open: the in-memory model parts and the stubs.

## Container adapters (part `container`)

| Item | Status | Notes |
| :--- | :--- | :--- |
| adapters spawn_request, exit_record, pipe_message, shm_message | done | round trip, truncation, hostile count, wrong schema, every bit flip refused through seal and encryption (test `process_container`) |
| in memory model structs of the module | not touched | owner decision: the container is not the in memory representation |
| public key signature trailer, compression | not built | belongs to the container module |
