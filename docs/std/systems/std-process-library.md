# STANDARD PROCESS, IPC & HARDWARE AFFINITY LIBRARY ($std::process)

- **NOTE**: This specification defines the complete Standard Process, Inter-Process Communication & Hardware Affinity Library (`$std::process`, aliased as `$std::ipc` and `$std::os`). It encompasses subprocess management, piped I/O, shared memory rings, Unix domain sockets, CPU core pinning, NUMA topology binding, resource limits, process groups/sessions, and OS signals.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.
- **NOTE (round 2, execution model)**: Every operation that can wait for the OS or for another process (`spawn`, `output`, `wait`, `send`/`recv` on a full/empty ring, `connect`, `accept`, `send_with_fd`) is `ASYNC`: it returns a `$handle[Result[T, ProcessError]]` and parks only the awaiting routine. Every call that is one non-blocking syscall (`kill`, `try_wait`, `getrlimit`, `sched_setaffinity`, `try_send`) is `COMPUTE`. This library contains **no `SYNC-GATE`**: the only synchronous gate it touches is the top-half signal acknowledge that lives in [`$std::errors::traps`](../core/std-errors-library.md) (Section 5.2 below). All former `Result[T, string]` signatures are now `Result[T, ProcessError]` (Section 10.1); all former `Option[T]` spellings are `Option[T]`.
- **NOTE (scope)**: `$std::process` is the portable *OS-level* process library. The engine-level `$process` object, the `start`/`pause`/`restart` verbs, `Pid`, `ProcState` and the `$pl`/`$ppl` pipeline integration are specified in [`../../engines/process-and-hardware-control.md`](../../engines/process-and-hardware-control.md); namespaces, cgroups, seccomp and Landlock sandboxing are in [`../../non-std/sys/lib-sys-proc-sandbox-library.md`](../../non-std/sys/lib-sys-proc-sandbox-library.md); Vetra-native distributed IPC (RPC, queues) is in [`../../non-std/sys/lib-sys-ipc-library.md`](../../non-std/sys/lib-sys-ipc-library.md). `fork()`/`vfork()` are **Not provided** (Section 12): a process image is created only by `spawn` (`posix_spawn`/`clone3`+`execveat`/`CreateProcessW`).

## Table of contents

1. Architecture, execution classes & backend model
2. Subprocess creation & stream pipelining (`$std::process::exec`)
3. Shared memory & IPC (`$std::process::shm`, `::socket`, `::pipe`)
4. CPU core affinity & NUMA topology (`$std::process::affinity`)
5. OS signals & resource limits (`$std::process::signals`, `::rlimit`)
6. Formal state machine: process lifecycle (`$stmac`)
7. SMT sibling enumeration & cluster pinning
8. Process identity, groups, sessions, credentials & process tree (`$std::process::info`)
9. Export declarations (`$export`)
10. Worked examples
11. Typed error model & extended APIs
12. Thread-safety, ownership & complexity summary
13. Equivalent features in other standard libraries (migration tables)
14. Performance & platform notes
15. Testing & benchmark guidance

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$std::process` manages host operating system resources and high-performance cross-process communications:

| Sub-Namespace | Core Responsibilities | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$std::process::exec`** | Subprocess spawning, `Command` builder, environment isolation, piped I/O, exit status | Host OS Kernel Descriptors |
| **`$std::process::shm`** | High-throughput shared memory (`$shm`), circular ring channels, atomic futex locks | `$vmem.$tier2_dram` (Shared POSIX/Win32) |
| **`$std::process::socket`** | Unix Domain Sockets (UDS), IPC streaming, kernel descriptor passing (`SCM_RIGHTS`) | Host OS Kernel Sockets |
| **`$std::process::pipe`** | Anonymous pipes, named pipes (FIFO / Win32 named pipe), `socketpair`, `eventfd` doorbells | Host OS Kernel Descriptors |
| **`$std::process::affinity`** | CPU core affinity masks (`sched_setaffinity`), NUMA domain memory binding | CPU Hardware Core Mask |
| **`$std::process::signals`** | Signal trapping (`SIGINT`, `SIGTERM`, `SIGHUP`), signal streams, graceful shutdown arbiters | Host OS Signal Queue |
| **`$std::process::rlimit`** | `getrlimit`/`setrlimit`/`prlimit`, Windows Job Object limits, `ResourceUsage` accounting | Kernel accounting structs |
| **`$std::process::info`** | PID/PGID/SID, credentials, process tree, `ProcessHandle`-style queries | Kernel `/proc` / `NtQuery*` views |

- **Software Trap & Affinity Bridge**: `$std::process::signals` traps (`SIGINT`/`SIGTERM`/`SIGHUP`) and `$std::process::affinity` CPU masks align with `InterruptKind::SoftwareTrap`, `IrqControllerChip::set_affinity`, and `IsrErrorBridge` in [`$std::interrupts`](std-interrupts-library.md).

## 1.1 Execution classes of this library

| Class | Operations | Behaviour |
| :--- | :--- | :--- |
| **ASYNC** | `Command::spawn`, `Command::output`, `Command::status`, `ChildProcess::wait`, `wait_timeout`, `wait_with_rusage`, `SharedMemoryChannel::send`/`recv`, `UnixDomainSocket::connect`/`accept`/`send_with_fd`/`recv_with_fd`, `Pipe::read`/`write`, `signal_stream().next()`, `ChildProcess::wait_group` | return `$handle[Result[T, ProcessError]]`; completion through `$intr_cycle`; dropping the handle before completion cancels the wait only (an already-spawned child is **never** killed by cancellation; use `kill_on_drop(true)`) |
| **COMPUTE** | `ChildProcess::try_wait`, `kill`, `send_signal`, `id`, `SharedMemoryChannel::try_send`/`try_recv`, `ProcessAffinityManager::*`, `rlimit::get`/`set`, `info::*`, `CpuMask` bit operations | one non-blocking syscall or pure computation on the caller; never parks |
| **SYNC-GATE** | none in this library | the top-half signal acknowledge belongs to `$std::errors::traps`; the TLB/page-table commit of `mmap` is performed by `$vmem` |

## 1.2 Backend selection

| Platform | Spawn | Wait | Notes |
| :--- | :--- | :--- | :--- |
| Linux >= 5.3 | `clone3` + `execveat` (or `posix_spawn` when no `pre_exec`/credentials) | `pidfd_open` + `io_uring` `IORING_OP_POLL_ADD` on the pidfd (>= 5.3), `waitid(P_PIDFD)` | pidfd removes PID-reuse races; `SIGCHLD` is never used by the library |
| Linux < 5.3 | `posix_spawn` / `vfork`+`execve` internally (never exposed) | `signalfd(SIGCHLD)` + `waitid` | PID-reuse window documented under `ERR_PROC_NO_SUCH_PROCESS` |
| macOS / BSD | `posix_spawn` (+ `POSIX_SPAWN_CLOEXEC_DEFAULT` on macOS) | `kqueue` `EVFILT_PROC` `NOTE_EXIT` | no `SCM_RIGHTS` race; `pre_exec` unsupported on macOS (`ERR_PROC_NOT_SUPPORTED`) |
| Windows 10+ | `CreateProcessW` (+ `PROC_THREAD_ATTRIBUTE_HANDLE_LIST` so only listed handles inherit) | `RegisterWaitForSingleObject` / IOCP job notifications | process groups map to **Job Objects**; `send_signal` supports only `Interrupt`->`CTRL_BREAK_EVENT` and `Terminate`->`TerminateProcess` |
| Bare metal / Vetra kernel | `$std::kernel` task create | kernel wait queue | `$std::process::exec` is available only with a `$std::kernel` process table ([`std-kernel-library.md`](std-kernel-library.md)) |

---

# 2. SUBPROCESS CREATION & STREAM PIPELINING ($std::process::exec)

Provides a builder pattern for spawning child processes with asynchronous streaming pipes:

```vetra
$enum: StdioConfig {
    Inherit,
    Piped,
    Null,
    FileDescriptor(i32),
    MergeIntoStdout,          # stderr only: dup2(stdout, stderr) (shell `2>&1`); invalid for stdin/stdout
    MergeIntoStderr           # stdout only (`1>&2`)
}

$struct: ExitStatus {
    i32 exit_code;
    bool success;
    Option[i32] terminated_signal;
    bool core_dumped;         # WCOREDUMP; always false on Windows
}

$struct: ProcessOutput {
    ExitStatus status;
    $buf[u8]: stdout_bytes;
    $buf[u8]: stderr_bytes;
}

$class: "Command" {
    $field: string binary_path;
    $field: $list[string] arguments;
    $field: $dict[string, string] environment_vars;
    $field: StdioConfig stdin_config;
    $field: StdioConfig stdout_config;
    $field: StdioConfig stderr_config;

    $fn:"new"(string program) -> Command;                                              # COMPUTE: nothing is looked up until spawn
    $fn:"arg"(string argument) -> &$cslf;
    $fn:"args"($list[string] arguments) -> &$cslf;
    $fn:"env"(string key, string val) -> &$cslf;
    $fn:"stdin"(StdioConfig config) -> &$cslf;
    $fn:"stdout"(StdioConfig config) -> &$cslf;
    $fn:"stderr"(StdioConfig config) -> &$cslf;
    $fn:"spawn"() -> $handle[Result[ChildProcess, ProcessError]];                      # ASYNC
    $fn:"output"() -> $handle[Result[ProcessOutput, ProcessError]];                    # ASYNC: spawn + drain stdout/stderr concurrently + wait
    $fn:"status"() -> $handle[Result[ExitStatus, ProcessError]];                       # ASYNC: spawn with Inherit stdio + wait
}

$class: "ChildProcess" {
    $field: u32 pid;
    $field: Option[$std::io::Writer] stdin_pipe;
    $field: Option[$std::io::Reader] stdout_pipe;
    $field: Option[$std::io::Reader] stderr_pipe;

    $fn:"id"() -> u32;                                                                 # COMPUTE
    $fn:"wait"() -> $handle[Result[ExitStatus, ProcessError]];                         # ASYNC
    $fn:"try_wait"() -> Result[Option[ExitStatus], ProcessError];                      # COMPUTE: WNOHANG
    $fn:"kill"() -> Result[$void, ProcessError];                                       # COMPUTE: SIGKILL / TerminateProcess
}

# Canonical top-level convenience subprocess helpers (aligned with vetra-cli-architecture-and-commands.md, GAP-CLI-05)
$fn:"run"(string cmd) -> int32;
$fn:"run_capture"(string cmd) -> Result[ProcessOutput, ProcessError];
```

- **`run(cmd: string) -> int32`**: Executes `cmd` via the host shell/process launcher inheriting `stdin`/`stdout`/`stderr`, returning the child's exit status (`0`–`127`, or `128 + signo` on signal termination; returns `-1` if process creation itself fails). Execution class: `run` and `run_capture` are the **blocking CLI-edge convenience form** and exist only for `$main`/build-script use (`$main` is itself driven by the runtime; the call parks the single main routine, not a worker thread). Library and server code must use `Command::status().await` / `Command::output().await`.
- **`run_capture(cmd: string) -> Result[ProcessOutput, ProcessError]`**: Executes `cmd` with piped `stdout`/`stderr` drained concurrently, returning structured `ProcessOutput` on spawn/wait completion or typed `ProcessError` on failure. Same execution-class note as `run`.

## 2.1 Command resolution, argument and environment rules

| Rule | Behaviour |
| :--- | :--- |
| Program lookup | if `binary_path` contains a path separator it is used verbatim; otherwise it is searched in the **child's** `PATH` if `env("PATH", ...)` was set, else the parent's `PATH` (Rust `Command` semantics); not found -> `ERR_PROC_BINARY_NOT_FOUND` |
| Arguments | passed as an argv vector, never through a shell: no word splitting, globbing or quoting; `arg("a b")` is one argument. `argv[0]` defaults to `binary_path` (`arg0` override in `CommandExt`) |
| Embedded NUL | any argument/env key/value containing `\0` -> `ERR_PROC_INVALID_ARGUMENT` at `spawn` (never truncated silently) |
| Environment | inherited by default; `env`/`env_remove` apply deltas, `env_clear` starts empty; keys containing `=` or empty keys -> `ERR_PROC_ENV_INVALID`; Windows keys are case-insensitive, POSIX case-sensitive |
| Windows argument quoting | the library applies the `CommandLineToArgvW` inverse (MSVCRT rules) per argument; `raw_arg` (Windows only, in `CommandExt`) bypasses quoting for `cmd.exe /c` style callers |
| File descriptors | every descriptor not named in `stdio`/`pass_fd` is `O_CLOEXEC` in the child (Linux `close_range(3, ~0, CLOSE_RANGE_CLOEXEC)`); Windows inherits only the explicit handle list |
| Signal state in child | all signal handlers reset to default and the signal mask is cleared before `exec` (`POSIX_SPAWN_SETSIGDEF`/`SETSIGMASK`) |
| Working directory | inherited; `current_dir(path)` changes it in the child (`posix_spawn_file_actions_addchdir_np` / `clone3`+`chdir`) |
| Resource limits | inherited; per-spawn `rlimit(...)` entries are applied in the child (Section 5.3) |

## 2.2 Standard-stream pipelines

Pipelines connect `stdout` of one command to `stdin` of the next without a shell and without copying through the parent when both ends are local children (`splice(2)` / direct descriptor hand-off):

```vetra
$class: "Pipeline" {
    $fn:"new"() -> Pipeline;                                                           # COMPUTE
    $fn:"stage"(Command cmd) -> &$cslf;                                         # COMPUTE: appended left to right
    $fn:"stdin_from"(StdioConfig cfg) -> &$cslf;                                # first stage stdin
    $fn:"stdout_to"(StdioConfig cfg) -> &$cslf;                                 # last stage stdout
    $fn:"spawn"() -> $handle[Result[PipelineChild, ProcessError]];                     # ASYNC: spawns all stages, closes parent copies of the inter-stage pipes
}

$class: "PipelineChild" {
    $fn:"stages"() -> &[ChildProcess];
    $fn:"wait_all"() -> $handle[Result[$list[ExitStatus], ProcessError]];              # ASYNC: one status per stage
    $fn:"wait_last"() -> $handle[Result[ExitStatus, ProcessError]];                    # shell default: status of the last stage
    $fn:"wait_pipefail"() -> $handle[Result[ExitStatus, ProcessError]];                # `set -o pipefail`: rightmost non-zero status, else 0
}
```

## 2.3 `CommandExt`: spawn-time process attributes

```vetra
$class: "CommandExt" {
    $fn:"current_dir"(string dir) -> &$cslf;
    $fn:"env_clear"() -> &$cslf;
    $fn:"env_remove"(string key) -> &$cslf;
    $fn:"arg0"(string name) -> &$cslf;                       # argv[0] override (Rust CommandExt::arg0)
    $fn:"uid"(u32 uid) -> &$cslf;                              # setuid in child (POSIX)
    $fn:"gid"(u32 gid) -> &$cslf;
    $fn:"groups"($list[u32] gids) -> &$cslf;                   # setgroups
    $fn:"umask"(u32 mask) -> &$cslf;
    $fn:"process_group"(u32 pgid) -> &$cslf;                   # 0 = new group led by the child (setpgid)
    $fn:"new_session"() -> &$cslf;                               # setsid
    $fn:"pass_fd"(i32 parent_fd, i32 child_fd) -> &$cslf;      # dup parent_fd to child_fd (>= 3)
    $fn:"kill_on_drop"(bool v) -> &$cslf;                      # tokio kill_on_drop; default false
    $fn:"parent_death_signal"(Option[SignalType] sig) -> &$cslf; # Linux PR_SET_PDEATHSIG
    $fn:"rlimit"(RlimitResource r, u64 soft, u64 hard) -> &$cslf;
    $fn:"niceness"(i32 nice) -> &$cslf;                        # setpriority(PRIO_PROCESS)
    $fn:"affinity"(CpuMask mask) -> &$cslf;                    # applied before exec: child starts on the right cores
    $fn:"pre_exec"(fn() -> Result[$void, ProcessError] hook) -> &$cslf; # runs after clone, before exec; see restrictions below
    $fn:"spawn_in_new_pgid"() -> $handle[Result[ChildProcess, ProcessError]];
    $fn:"raw_arg"(string text) -> &$cslf;                     # Windows only; else ERR_PROC_NOT_SUPPORTED at spawn
    $fn:"creation_flags"(u32 flags) -> &$cslf;                 # Windows CREATE_NEW_PROCESS_GROUP, CREATE_NO_WINDOW, DETACHED_PROCESS
    $fn:"job_object"(JobObject job) -> &$cslf;                 # Windows: assign child to a Job Object atomically
}
```

- **`pre_exec` restrictions**: the hook runs in the child between `clone`/`fork`-equivalent and `exec`, in a **restricted routine context**: only async-signal-safe class operations are legal (raw syscalls, `$atomic` loads/stores, reads/writes of the captured POD values); no `$vmem` allocation, no `$handle`, no locks, no `$yield`. The restriction is expressed with the proposed attribute `@async_signal_safe` on the hook closure (the compiler rejects allocation, locks, `$handle` use and `$yield` inside it). > **PENDING CONVENTION (R2-G3-01)**: `@async_signal_safe` is not defined in `docs/conventions/`; until adopted the restriction is a documented contract checked by the runtime in debug builds. Returning `Err` aborts the spawn with that error; the parent receives it through a close-on-exec error pipe (`ERR_PROC_SPAWN_FAILED(errno)` with the child's errno, the standard exec-failure reporting trick).
- Setting `uid`/`gid`/`groups` without `CAP_SETUID`/`CAP_SETGID` yields `ERR_PROC_PERMISSION_DENIED`; the order of application in the child is fixed and documented: `process_group`/`new_session` -> `pass_fd`/stdio dup2 -> `rlimit` -> `niceness`/`affinity` -> `umask` -> `current_dir` -> `groups` -> `gid` -> `uid` -> `parent_death_signal` -> `pre_exec` -> `exec`.

---

# 3. SHARED MEMORY & IPC ($std::process::shm, ::socket, ::pipe)

Provides lock-free, zero-copy inter-process communication over POSIX `shm_open` or Windows named sections:

```vetra
$class: "SharedMemoryChannel"[T] {
    $field: string segment_name;
    $field: u64 segment_size;
    $field: *mut void mapped_base_ptr;
    $field: $atomic[u64]* write_head;
    $field: $atomic[u64]* read_head;

    $fn:"create"(string name, u64 capacity_bytes) -> Result[SharedMemoryChannel[T], ProcessError];   # COMPUTE: shm_open+ftruncate+mmap (page-table commit is $vmem's gate)
    $fn:"open"(string name) -> Result[SharedMemoryChannel[T], ProcessError];                          # COMPUTE
    $fn:"try_send"(T message) -> Result[$void, ProcessError];                                         # COMPUTE: Err(ERR_PROC_SHM_FULL) when the ring is full
    $fn:"try_recv"() -> Result[Option[T], ProcessError];                                              # COMPUTE: Ok(None) when empty
    $fn:"send"(T message) -> $handle[Result[$void, ProcessError]];                                    # ASYNC: parks on full via futex/doorbell, never spins
    $fn:"recv"() -> $handle[Result[T, ProcessError]];                                                 # ASYNC: parks on empty
    $fn:"len"() -> u64;                                                                                # COMPUTE: messages in flight
    $fn:"unlink"() -> Result[$void, ProcessError];                                                    # COMPUTE: shm_unlink; mapping lives until the last handle drops
}
```

- **Ring format** (stable across processes): header (one 64-byte cache line: magic `0x56534D43`, `version u16`, `elem_size u32`, `capacity u64`, `generation u64`), then `write_head` and `read_head` each alone in a 64-byte line, then the slot array. `T` must be a `Copy` type without pointers (`$@derive(Copy, Clone)` and no `*T`/`$vmem` handle fields); `open` verifies `elem_size`/`version` and returns `ERR_PROC_SHM_SIZE_MISMATCH` otherwise.
- **Ordering**: producer stores slot then `write_head.store(release)`; consumer `read_head`/`write_head.load(acquire)`; wake-ups use `futex(FUTEX_WAKE)` (Linux) / `WakeByAddressSingle` (Windows) / `os_unfair_lock`-free `__ulock_wake` (macOS) on the head word.
- **Cross-process crash safety**: if the peer dies, `recv` on an empty ring completes with `ERR_PROC_SHM_CLOSED` once the peer's *liveness token* (pidfd or robust-futex owner field) reports exit; `generation` increments on `create` over a stale segment.

## 3.1 Unix Domain Sockets & Kernel Descriptor Passing (`$std::process::socket`)
Implements the `$std::process::socket` sub-namespace promised in Section 1 for local stream/seqpacket IPC and `SCM_RIGHTS` file-descriptor passing across isolated processes:
```vetra
$enum: UdsKind { Stream, SeqPacket, Datagram }

$class: "UnixDomainSocket" {
    $field: string socket_path;
    $field: i32 raw_fd;

    $fn:"bind_listener"(string path) -> Result[UnixDomainSocket, ProcessError];                          # COMPUTE: socket+bind+listen (no waiting)
    $fn:"bind_abstract"(string name) -> Result[UnixDomainSocket, ProcessError];                          # Linux abstract namespace (leading NUL; no filesystem entry)
    $fn:"accept"() -> $handle[Result[UnixDomainSocket, ProcessError]];                                   # ASYNC
    $fn:"connect"(string path) -> $handle[Result[UnixDomainSocket, ProcessError]];                       # ASYNC (listener backlog may be full)
    $fn:"pair"(UdsKind kind) -> Result[(UnixDomainSocket, UnixDomainSocket), ProcessError];              # socketpair(AF_UNIX): both ends, CLOEXEC
    $fn:"send_with_fd"(&$buf[u8] payload, i32 passed_fd) -> $handle[Result[u64, ProcessError]];          # ASYNC
    $fn:"recv_with_fd"(&mut $buf[u8] buf) -> $handle[Result[(u64, Option[i32]), ProcessError]];          # ASYNC
    $fn:"peer_credentials"() -> Result[PeerCred, ProcessError];                                          # COMPUTE: SO_PEERCRED / LOCAL_PEERCRED / getpeereid
    $fn:"set_passcred"(bool on) -> Result[$void, ProcessError];                                          # SO_PASSCRED
    $fn:"shutdown"(ShutdownHow how) -> Result[$void, ProcessError];                                      # SHUT_RD/WR/RDWR
}

$struct: PeerCred { u32 pid; u32 uid; u32 gid; }
$enum: ShutdownHow { Read, Write, Both }
```

- A received descriptor is returned as an owned raw `i32` with `FD_CLOEXEC` set (`MSG_CMSG_CLOEXEC`); the caller owns it and must wrap it in a `$std::fs::File` or close it. Passing more than `SCM_MAX_FD` (253 on Linux) descriptors per message yields `ERR_PROC_FD_PASS_FAILED`.
- Socket files created by `bind_listener` are `chmod`-ed `0600` by default and unlinked on `Drop` of the listener that created them; a stale path whose peer is dead (`connect` -> `ECONNREFUSED`) is removed by `bind_listener` only when `reclaim_stale(true)` is requested.

## 3.2 Pipes, FIFOs and doorbells (`$std::process::pipe`)

```vetra
$class: "Pipe" {
    $fn:"anonymous"() -> Result[(PipeReader, PipeWriter), ProcessError];                # COMPUTE: pipe2(O_CLOEXEC|O_NONBLOCK); Windows CreatePipe
    $fn:"named"(string path, u32 mode) -> Result[$void, ProcessError];                  # mkfifo; Windows \\.\pipe\name server instance
    $fn:"set_capacity"(&PipeReader r, u64 bytes) -> Result[u64, ProcessError];          # F_SETPIPE_SZ (Linux); returns actual size
}
$class: "PipeReader" { $fn:"read"(&mut $buf[u8] buf) -> $handle[Result[u64, ProcessError]]; }   # ASYNC; 0 = EOF
$class: "PipeWriter" { $fn:"write"(&$buf[u8] data) -> $handle[Result[u64, ProcessError]]; }     # ASYNC; EPIPE -> ERR_PROC_PIPE_BROKEN (SIGPIPE is never delivered: the runtime sets MSG_NOSIGNAL / ignores SIGPIPE)

$class: "EventDoorbell" {                                                                       # eventfd(2) / Windows event object / macOS kqueue EVFILT_USER
    $fn:"new"(u64 initial) -> Result[EventDoorbell, ProcessError];
    $fn:"ring"(u64 n) -> Result[$void, ProcessError];                                          # COMPUTE: write(eventfd)
    $fn:"wait"() -> $handle[Result[u64, ProcessError]];                                        # ASYNC: returns and resets the counter
    $fn:"as_fd"() -> i32;
}
```

- Writes up to `PIPE_BUF` (4096 B POSIX minimum; 512 B on Windows named pipes in message mode is not guaranteed) are atomic with respect to other writers.
- `Pipe::anonymous` pipes are the building block of `StdioConfig::Piped`; `ChildProcess.stdout_pipe` is a `PipeReader` viewed as `$std::io::Reader`.

## 3.3 Selecting an IPC mechanism

| Need | Choose | Why |
| :--- | :--- | :--- |
| Byte stream parent <-> child | `StdioConfig::Piped` | zero setup, ordered, kernel back-pressure |
| Structured messages, same host, highest throughput | `SharedMemoryChannel[T]` (SPSC) | no syscalls on the hot path; `> 50M msg/s` |
| Request/response, descriptor passing, peer credentials | `UnixDomainSocket` | auth by `SO_PEERCRED`, `SCM_RIGHTS` |
| Wake a sleeping peer from a ring | `EventDoorbell` | one `write` per batch |
| Cross-host RPC, queues, pub/sub | `$std::net` / [`lib-sys-ipc-library.md`](../../non-std/sys/lib-sys-ipc-library.md) | out of scope here |

---

# 4. CPU CORE AFFINITY & NUMA TOPOLOGY ($std::process::affinity)

To prevent cross-NUMA interconnect penalties and CPU cache thrashing:

```vetra
$struct: CpuMask {
    $arr[u64, 4]: affinity_bits; # Supports up to 256 hardware threads
}

$class: "ProcessAffinityManager" {
    $fn:"get_current_cpu"() -> u32;
    $fn:"get_numa_node"() -> u32;
    $fn:"set_thread_affinity"(CpuMask mask) -> Result[$void, ProcessError];
    $fn:"pin_to_core"(u32 core_id) -> Result[$void, ProcessError];
    $fn:"bind_to_numa_node"(u32 numa_node) -> Result[$void, ProcessError];
}
```

All affinity calls are `COMPUTE` (one `sched_setaffinity`/`SetThreadGroupAffinity`/`thread_policy_set` syscall). A thread is pinned; a `$routine` is *not*: pinning applies to the `$tc` worker thread currently running the routine, so portable code pins through a `$worker_pool` affinity attribute (Section 7), not by calling `pin_to_core` inside a routine that may migrate.

## 4.1 `CpuMask` operations

| Operation | Signature | Notes |
| :--- | :--- | :--- |
| construct | `CpuMask::empty()`, `CpuMask::single(u32 cpu)`, `CpuMask::range(u32 lo, u32 hi_exclusive)`, `CpuMask::all_online()` | `all_online` queries the kernel (`sched_getaffinity` intersection with `/sys/devices/system/cpu/online`) |
| test/set/clear | `set(u32)`, `clear(u32)`, `test(u32) -> bool`, `count() -> u32`, `first() -> Option[u32]` | `O(1)` / `O(4)`; bit `i` = logical CPU `i`; CPUs `>= 256` -> `ERR_PROC_INVALID_AFFINITY_MASK` (use `CpuMaskLarge` below) |
| algebra | `union`, `intersect`, `difference`, `is_subset_of` | element-wise on the 4 words |
| parse/format | `CpuMask::parse("0-3,8,10-11")`, `to_cpulist() -> string` | the Linux `cpulist` syntax; malformed -> `ERR_PROC_INVALID_ARGUMENT` |
| large systems | `$struct: CpuMaskLarge { $vec[u64]: bits; }` | arbitrary width (>256 hardware threads, e.g. 1024-thread servers); same API |

## 4.2 Extended topology & NUMA memory policy

```vetra
$struct: NumaNodeInfo {
    u32 node_id;
    CpuMask cpus;
    u64 mem_total_bytes;
    u64 mem_free_bytes;
    $list[u32] distances;                     # SLIT-style relative distance to every node (10 = local)
}

$enum: NumaPolicy { Default, Bind, Preferred, Interleave, Local }

$class: "NumaTopology" {
    $fn:"nodes"() -> $list[NumaNodeInfo];                                                 # COMPUTE: reads /sys/devices/system/node (Linux), GetLogicalProcessorInformationEx (Windows)
    $fn:"node_of_cpu"(u32 cpu) -> Option[u32];
    $fn:"set_mem_policy"(NumaPolicy policy, CpuMask nodes_as_cpus) -> Result[$void, ProcessError];   # set_mempolicy(2)
    $fn:"bind_range"(*mut void addr, u64 len, NumaPolicy policy, u32 node) -> Result[$void, ProcessError]; # mbind(2)
    $fn:"migrate_pages"(u32 pid, u32 from_node, u32 to_node) -> $handle[Result[u64, ProcessError]];  # ASYNC: page migration is slow; returns pages not moved
}
```

- `bind_to_numa_node` is a thin wrapper: `set_mem_policy(Bind, node)` + `set_thread_affinity(cpus_of(node))`; it does **not** relocate memory that is already allocated (use `migrate_pages`). `$vmem` `$tier2_dram` allocations made after the call land on the bound node ([`../../conventions/containers-and-constants.md`](../../conventions/containers-and-constants.md) tier table).
- Hybrid CPUs (Intel P/E cores, Arm big.LITTLE): `ProcessAffinityManager::core_class(u32 cpu) -> CoreClass { Performance, Efficiency, Unknown }` is derived from `cpu_capacity`/CPUID leaf `0x1A`; `pin_to_core` never silently substitutes a different class.
- Priority and QoS: `set_priority(i32 nice)`, `set_realtime(RtPolicy policy, u32 priority)` (`SCHED_FIFO`/`SCHED_RR`/`SCHED_DEADLINE` with runtime/deadline/period in ns) require `CAP_SYS_NICE` (`ERR_PROC_PERMISSION_DENIED` otherwise).

---

# 5. OS SIGNAL HANDLING & RESOURCE LIMITS ($std::process::signals, ::rlimit)

```vetra
$enum: SignalType {
    Interrupt, # SIGINT / Ctrl+C
    Terminate, # SIGTERM
    Hangup,    # SIGHUP
    User1,     # SIGUSR1
    User2,     # SIGUSR2
    Quit,      # SIGQUIT (core-dump request)
    Alarm,     # SIGALRM
    Child,     # SIGCHLD
    Continue,  # SIGCONT
    Stop,      # SIGSTOP (cannot be handled or blocked)
    TerminalStop, # SIGTSTP (Ctrl+Z)
    WindowChange, # SIGWINCH
    Pipe,      # SIGPIPE (runtime default: ignored)
    Kill,      # SIGKILL (cannot be handled or blocked; send-only)
    Realtime(u8) # SIGRTMIN+n, n in 0..=30 (Linux)
}

$fn:"register_signal_handler"(SignalType signal, fn(SignalType) -> $void handler) -> Result[$void, ProcessError];
$fn:"set_resource_limit"(string resource_name, u64 soft_limit, u64 hard_limit) -> Result[$void, ProcessError];
```

- `register_signal_handler` is retained as the compatibility form; the handler is **not** run in signal context: the runtime-owned top half (the only `SYNC-GATE`, owned by `$std::errors::traps`) records the signal into a lock-free ring and a `$routine` delivers it to `handler` as a bottom half, so the handler may allocate, take locks and `await`. Registering `Stop`/`Kill` -> `ERR_PROC_SIGNAL_INVALID`. Per-process handler tables are not inherited by children (reset to default at spawn).
- **PENDING CONVENTION (R2-C1-06)**: signals-as-events is the preferred form below (`signal_stream`); the historical callback registration above is kept for migration and has the same bottom-half semantics. The pending convention is defined once in [`../core/std-errors-library.md`](../core/std-errors-library.md) Section 7.2.

## 5.1 Signal streams, masks and waits

```vetra
$class: "SignalSet" {
    $fn:"empty"() -> SignalSet;
    $fn:"of"($list[SignalType] sigs) -> SignalSet;
    $fn:"add"(SignalType s) -> &$cslf;
    $fn:"remove"(SignalType s) -> &$cslf;
    $fn:"contains"(SignalType s) -> bool;
}

$class: "SignalStream" {
    $fn:"subscribe"(SignalSet set) -> Result[SignalStream, ProcessError];                # COMPUTE: installs the top half for each member (idempotent, ref-counted)
    $fn:"next"() -> $handle[Result[SignalType, ProcessError]];                  # ASYNC: parks until a subscribed signal arrives (Rust tokio::signal, Python signal.sigwait)
    $fn:"next_timeout"(u32 timeout_ms) -> $handle[Result[Option[SignalType], ProcessError]]; # sigtimedwait
    $fn:"pending"() -> SignalSet;                                                   # COMPUTE: sigpending
}

$fn:"block_signals"(SignalSet set) -> Result[SignalGuard, ProcessError];               # COMPUTE: pthread_sigmask(SIG_BLOCK); the guard restores on Drop
$fn:"raise"(SignalType s) -> Result[$void, ProcessError];                               # COMPUTE: raise(3)
$fn:"alarm"(u32 seconds) -> u32;                                                         # COMPUTE: alarm(2); returns previous remaining; Windows: N-A, use timers
$fn:"set_itimer"(ItimerKind which, u64 value_us, u64 interval_us) -> Result[$void, ProcessError]; # setitimer(ITIMER_REAL/VIRTUAL/PROF)
$fn:"ignore"(SignalType s) -> Result[$void, ProcessError];                              # SIG_IGN
$fn:"restore_default"(SignalType s) -> Result[$void, ProcessError];                     # SIG_DFL
```

- **Fault signals** (`SIGSEGV`, `SIGFPE`, `SIGILL`, `SIGBUS`, `SIGTRAP`) are never delivered through `SignalStream`: they are synchronous traps handled by `run_in_trap_guard` in `$std::errors::traps`; `subscribe` with them returns `ERR_PROC_SIGNAL_INVALID`.
- `SignalStream` coalesces standard (non-realtime) signals exactly like the kernel (one wake for N identical pending signals); realtime signals are queued with `siginfo` (`Realtime(n)` payload carries `si_value` in `SignalInfo`, see `SignalInfo { SignalType kind; u32 sender_pid; u32 sender_uid; i64 value; }` returned by `next_info`).
- **Graceful shutdown arbiter**: `ShutdownArbiter::watch(SignalSet::of([Interrupt, Terminate]))` returns a `$handle[SignalType]` that composes with `$tc` draining (see [`std-daemon-library.md`](std-daemon-library.md) Section 6); a second `Interrupt` within `grace_ms` escalates to `process::exit(130)`.

## 5.2 Execution class of the signal path

| Step | Class | Detail |
| :--- | :-: | :--- |
| kernel -> top half (alt-stack handler: store `signo`+`siginfo` in the ring, wake the doorbell) | SYNC-GATE | only the acknowledge; `< 200 ns`; async-signal-safe by construction; owned by `$std::errors::traps` |
| ring -> `SignalStream::next` / handler routine | ASYNC | normal `$routine` scheduling; the handler runs as a bottom half |
| `block_signals`, `raise`, `ignore`, `alarm` | COMPUTE | one syscall |

## 5.3 Resource limits (`$std::process::rlimit`)

```vetra
$enum: RlimitResource { Cpu, FileSize, Data, Stack, Core, Rss, Nproc, Nofile, Memlock, AddressSpace, Locks, SigPending, MsgQueue, Nice, RtPrio, RtTime }

$struct: Rlimit { u64 soft; u64 hard; }                 # RLIM_INFINITY = u64::MAX
$struct: ResourceUsage {
    u64 user_time_us;
    u64 system_time_us;
    u64 max_rss_kb;
    u64 voluntary_ctx_switches;
    u64 involuntary_ctx_switches;
    u64 minor_page_faults;
    u64 major_page_faults;
    u64 block_input_ops;
    u64 block_output_ops;
    u64 signals_received;
}

$fn:"rlimit_get"(RlimitResource r) -> Result[Rlimit, ProcessError];                         # COMPUTE: getrlimit
$fn:"rlimit_set"(RlimitResource r, Rlimit v) -> Result[$void, ProcessError];                # COMPUTE: setrlimit
$fn:"rlimit_get_for"(u32 pid, RlimitResource r) -> Result[Rlimit, ProcessError];            # prlimit(2) (Linux), needs ptrace-level access to the target
$fn:"usage_self"() -> Result[ResourceUsage, ProcessError];                                  # getrusage(RUSAGE_SELF)
$fn:"usage_children"() -> Result[ResourceUsage, ProcessError];                              # RUSAGE_CHILDREN
```

- `set_resource_limit(string, ...)` maps names (`"nofile"`, `"core"`, `"as"`, `"cpu"`, ... the lowercase `RLIMIT_*` suffix) to `RlimitResource` and is retained for source compatibility; an unknown name returns `ERR_PROC_INVALID_ARGUMENT`.
- Raising a soft limit above the hard limit, or the hard limit without `CAP_SYS_RESOURCE`, is `ERR_PROC_RESOURCE_LIMIT_DENIED`. On Windows the equivalents are Job Object limits (`JOBOBJECT_BASIC_LIMIT_INFORMATION`, `JOBOBJECT_EXTENDED_LIMIT_INFORMATION`): `Nofile`, `Core`, `Memlock` are `ERR_PROC_NOT_SUPPORTED`; `AddressSpace`, `Cpu`, `Nproc` map to `ProcessMemoryLimit`, `PerProcessUserTimeLimit`, `ActiveProcessLimit`.
- Per-child limits: `Command::rlimit` (Section 2.3). Cgroup v2 limits (`memory.max`, `cpu.max`, `pids.max`) are not rlimits and live in [`../../non-std/virt/lib-virt-cgroup-library.md`](../../non-std/virt/lib-virt-cgroup-library.md).

---

# 6. FORMAL STATE MACHINE: PROCESS LIFECYCLE MODEL ($stmac)

The lifecycle of an OS child process is modeled by **`process_lifecycle_fsm`**.
- **Strict Invariant**: In all state machine models, **every individual state MUST strictly be defined as an individual `$struct`**.

```vetra
# Definition of individual state structs
$struct: $state_proc_configured {
    $id: 0;
    $name: "PROCESS_CONFIGURED";
    $desc: "Command, arguments, environment, and stdio pipes configured";
}

$struct: $state_proc_spawned {
    $id: 1;
    $name: "PROCESS_SPAWNED";
    $desc: "Kernel fork/exec complete; valid PID assigned; pipes open";
}

$struct: $state_proc_running {
    $id: 2;
    $name: "PROCESS_RUNNING";
    $desc: "Process actively executing on allocated CPU affinity cores";
}

$struct: $state_proc_signaled {
    $id: 3;
    $name: "PROCESS_SIGNALED";
    $desc: "Termination or stop signal delivered to process";
}

$struct: $state_proc_exited {
    $id: 4;
    $name: "PROCESS_EXITED";
    $desc: "Execution finished; exit code available for parent query";
}

$struct: $state_proc_zombie_reaped {
    $id: 5;
    $name: "ZOMBIE_REAPED";
    $desc: "Waitpid executed; kernel process table entry cleared";
}

# State machine declaration
$stmac: ($name <- "process_lifecycle_fsm"; $model <- "os-process") {
    $current_state: &$state_proc_configured;

    $transition: ($from <- &$state_proc_configured, $to <- &$state_proc_spawned, $guard <- (spawn_called == true)) {
        $current_state <- &$state_proc_spawned;
    }

    $transition: ($from <- &$state_proc_spawned, $to <- &$state_proc_running, $guard <- (exec_success == true)) {
        $current_state <- &$state_proc_running;
    }

    $transition: ($from <- &$state_proc_running, $to <- &$state_proc_signaled, $guard <- (signal_received == true)) {
        $current_state <- &$state_proc_signaled;
    }

    $transition: ($from <- &$state_proc_running, $to <- &$state_proc_exited, $guard <- (main_returned == true)) {
        $current_state <- &$state_proc_exited;
    }

    $transition: ($from <- &$state_proc_signaled, $to <- &$state_proc_exited, $guard <- (termination_complete == true)) {
        $current_state <- &$state_proc_exited;
    }

    $transition: ($from <- &$state_proc_exited, $to <- &$state_proc_zombie_reaped, $guard <- (parent_waited == true)) {
        $current_state <- &$state_proc_zombie_reaped;
    }
}
```

## 6.1 State semantics and API mapping

| From -> To | Trigger API | Class | Failure edge |
| :--- | :--- | :-: | :--- |
| `configured -> spawned` | `Command::spawn` | ASYNC | `ERR_PROC_BINARY_NOT_FOUND`, `ERR_PROC_PERMISSION_DENIED`, `ERR_PROC_SPAWN_FAILED(errno)`, `ERR_PROC_LIMIT_EXCEEDED` (stays `configured`) |
| `spawned -> running` | exec-success notification over the close-on-exec error pipe (EOF = success) | ASYNC | exec failure delivered as `ERR_PROC_SPAWN_FAILED`; child already reaped internally |
| `running -> signaled` | `send_signal`, `kill`, external signal | COMPUTE | `ERR_PROC_NO_SUCH_PROCESS` when already reaped |
| `running/signaled -> exited` | child terminates | observed by `wait`/`try_wait` | none |
| `exited -> zombie_reaped` | `wait`/`try_wait` returning `Some(status)` | ASYNC/COMPUTE | `ERR_PROC_ALREADY_WAITED` on a second `wait` of a reaped child |

- A `ChildProcess` dropped while `running` is **detached**, not killed, unless `kill_on_drop(true)`; its zombie is reaped by the runtime's pidfd reaper (`$std::process` keeps one reaper routine per process so detached children never leak zombies).

---

# 7. SMT HYPERTHREAD SIBLING ENUMERATION & CLUSTER PINNING

Extends `$std::process` so `$worker_pool` and `$tc` schedulers discover physical cores vs. logical SMT siblings and isolate `$routine`, `$micro_routine`, and `$nano_routine` worker clusters on shared L2/L3 domains (`$pipelining: serial | parallel`):

```vetra
$struct: SmtTopology {
    $physical_cores: uint16;
    $logical_hyperthreads: uint16;
    $smt_enabled: bool;
}

$fn:"pin_to_smt_sibling"(uint32 core_id, bool use_sibling) -> Result[$void, ProcessError] {
    $var: SmtTopology t <- ProcessAffinityManagerExt.get_smt_topology();
    $if (!t.$smt_enabled && use_sibling) { $ret Err(ProcessError::ERR_PROC_NOT_SUPPORTED); }
    $var: u32 cpu <- ProcessAffinityManagerExt.sibling_of(core_id, use_sibling)?;
    $ret ProcessAffinityManager.pin_to_core(cpu);
}

$fn:"isolate_worker_cluster"(CpuMask cluster_mask, string pool_name) -> Result[$void, ProcessError] {
    $if (cluster_mask.count() == 0u) { $ret Err(ProcessError::ERR_PROC_INVALID_AFFINITY_MASK); }
    $ret WorkerPoolRegistry.set_affinity(pool_name, cluster_mask);            # applies to every worker thread of the pool, ASYNC-safe: takes effect at the next park/unpark
}
```

## 7.1 Cache-domain topology

```vetra
$struct: CacheDomain { u8 level; u64 size_bytes; u32 line_bytes; CpuMask shared_by; }          # L1d/L1i/L2/L3 from /sys/devices/system/cpu/cpu*/cache or CPUID leaf 4 / 0x8000001D
$fn:"cache_domains"() -> $list[CacheDomain];                                                     # COMPUTE
$fn:"sibling_cpus"(u32 cpu) -> CpuMask;                                                          # thread_siblings_list
$fn:"core_cpus"(u32 physical_core) -> CpuMask;
$fn:"package_of"(u32 cpu) -> u32;                                                                # socket
```

- Cluster guidance: place one `$micro_routine` pool per L2 domain, never split a pool across NUMA nodes unless `NumaPolicy::Interleave` is requested; leave one physical core per socket unpinned for the kernel and for the `$tc` control routine. SMT siblings of an isolated realtime core must be masked out (`isolate_worker_cluster` with `use_sibling=false`) to avoid noisy-neighbour jitter.

---

# 8. PROCESS IDENTITY, GROUPS, SESSIONS, CREDENTIALS & PROCESS TREE ($std::process::info)

```vetra
$struct: ProcessId { u32 pid; u64 start_time_ticks; }        # (pid, start time) pair: immune to PID reuse (Linux /proc/<pid>/stat field 22)

$struct: Credentials { u32 uid; u32 euid; u32 suid; u32 gid; u32 egid; u32 sgid; $list[u32] groups; }

$struct: ProcessInfo {
    ProcessId id;
    Option[ProcessId] parent;
    u32 pgid;
    u32 sid;
    string exe_path;                          # /proc/<pid>/exe, GetModuleFileNameEx
    $list[string] cmdline;
    string state_char;                        # R S D Z T t X (Linux), informational
    u64 rss_kb;
    u64 vsize_kb;
    u32 thread_count;
    u64 cpu_time_us;
}

$class: "ProcessInfoApi" {
    $fn:"current_id"() -> ProcessId;                                                         # COMPUTE
    $fn:"parent_id"() -> Option[ProcessId];
    $fn:"credentials"() -> Credentials;
    $fn:"info"(ProcessId id) -> $handle[Result[ProcessInfo, ProcessError]];                  # ASYNC: reads /proc (storage-backed) / NtQuerySystemInformation
    $fn:"children"(ProcessId id) -> $handle[Result[$list[ProcessId], ProcessError]];         # ASYNC (Java ProcessHandle.children)
    $fn:"descendants"(ProcessId id) -> $handle[Result[$list[ProcessId], ProcessError]];      # ASYNC (Java descendants())
    $fn:"is_alive"(ProcessId id) -> bool;                                                    # COMPUTE: kill(pid, 0) + start-time check; false on PID reuse
    $fn:"exit"(i32 code) -> !;                                                               # runs `$drop`/`$defer` of the main routine, flushes stdio, then _exit; see Termination
    $fn:"abort"() -> !;                                                                      # SIGABRT without unwinding
    $fn:"setsid"() -> Result[u32, ProcessError];                                             # COMPUTE
    $fn:"setpgid"(u32 pid, u32 pgid) -> Result[$void, ProcessError];
    $fn:"set_name"(string name) -> Result[$void, ProcessError];                              # prctl(PR_SET_NAME), truncated to 15 bytes
    $fn:"set_dumpable"(bool v) -> Result[$void, ProcessError];                               # PR_SET_DUMPABLE; false for secret-holding daemons
    $fn:"no_new_privs"() -> Result[$void, ProcessError];                                     # PR_SET_NO_NEW_PRIVS (irreversible)
}
```

- `exit` follows the `$main`/`Termination` rules of the error document ([`../../conventions/error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) Section 2.7): `exit` is **not** callable from a non-main routine while other routines hold `$defer` obligations unless `exit_now` is used (`_exit`, no unwinding). Exit codes outside `0..=255` are truncated modulo 256 on POSIX and used verbatim (`u32`) on Windows.
- `ProcessId` carries the start time so that `is_alive`/`send_signal_to` are PID-reuse safe; raw `u32` pids are accepted by APIs for interoperability but documented as racy.
- Daemonization (`fork`+`setsid`+`fork`) is **not** a process API; it is specified in [`std-daemon-library.md`](std-daemon-library.md) using `spawn` + `new_session`.

---

# 9. EXPORT DECLARATIONS ($export)

Public APIs conforming to the 22-category taxonomy. This is the single authoritative `$export` block of the library:

```vetra
$export: {
    $obj: {
        Command,
        CommandExt,
        ChildProcess,
        ChildProcessExt,
        Pipeline,
        PipelineChild,
        SharedMemoryChannel,
        UnixDomainSocket,
        Pipe,
        PipeReader,
        PipeWriter,
        EventDoorbell,
        ProcessAffinityManager,
        ProcessAffinityManagerExt,
        NumaTopology,
        SignalSet,
        SignalStream,
        ProcessInfoApi
    };
    $fn: {
        run,
        run_capture,
        register_signal_handler,
        set_resource_limit,
        block_signals,
        raise,
        alarm,
        set_itimer,
        ignore,
        restore_default,
        rlimit_get,
        rlimit_set,
        rlimit_get_for,
        usage_self,
        usage_children,
        cache_domains,
        sibling_cpus,
        core_cpus,
        package_of,
        pin_to_smt_sibling,
        isolate_worker_cluster,
        process_error_message,
        process_error_is_retryable
    };
    $struct: {
        ExitStatus,
        ProcessOutput,
        CpuMask,
        CpuMaskLarge,
        PeerCred,
        NumaNodeInfo,
        CacheDomain,
        Rlimit,
        ResourceUsage,
        ProcessId,
        Credentials,
        ProcessInfo,
        $state_proc_configured,
        $state_proc_spawned,
        $state_proc_running,
        $state_proc_signaled,
        $state_proc_exited,
        $state_proc_zombie_reaped,
        SmtTopology
    };
    $enum: {
        StdioConfig,
        SignalType,
        UdsKind,
        ShutdownHow,
        NumaPolicy,
        RlimitResource,
        ProcessError
    };
    $stmac: {
        process_lifecycle_fsm
    }
}
```

---

# 10. WORKED EXAMPLES

## 10.1 CPU Core Pinning for Real-Time Execution
```vetra
at $env:$path::$default <- "std.process" get { "ProcessAffinityManager", "ProcessError" }

$fn:"initialize_isolated_worker"() -> $void {
    # Pin current worker thread exclusively to physical CPU core #3
    $var: Result[$void, ProcessError] res <- ProcessAffinityManager.pin_to_core(3);
    $match (res) {
        Ok(_) => {
            u32 current_cpu <- ProcessAffinityManager.get_current_cpu();
            u32 current_numa <- ProcessAffinityManager.get_numa_node();
            $std::io::println("Pinned worker to CPU {current_cpu} on NUMA Node {current_numa}");
        },
        Err(err) => $std::io::println("Affinity pinning failed: {process_error_message(err)}")
    }
}
```

## 10.2 Piped Subprocess Spawning & Output Capture
```vetra
at $env:$path::$default <- "std.process" get { "Command", "StdioConfig", "ProcessError" }

$async $fn:"run_git_status"() -> Result[$void, ProcessError] {
    $var: Command cmd <- Command.new("git");
    cmd.arg("status").arg("--short");
    cmd.stdout(StdioConfig.Piped);

    $var: ChildProcess child <- await cmd.spawn()?;           # ASYNC: parks only this routine
    $var: ExitStatus status <- await child.wait()?;
    $std::io::println("Git exited with status: {status.exit_code}");
    $ret Ok(());
}
```

## 10.3 Two-stage pipeline with timeout and group kill (`grep ERROR < log | sort | uniq -c`)
```vetra
at $env:$path::$default <- "std.process" get { "Command", "Pipeline", "StdioConfig", "ProcessError", "ChildProcessExt" }

$async $fn:"count_errors"(string log_path) -> Result[ProcessOutput, ProcessError] {
    $var: Command grep <- Command.new("grep");
    grep.arg("ERROR").arg(log_path);
    $var: Command sort <- Command.new("sort");
    $var: Command uniq <- Command.new("uniq");
    uniq.arg("-c");
    $var: Pipeline p <- Pipeline.new();
    p.stage(grep).stage(sort).stage(uniq).stdout_to(StdioConfig.Piped);
    $var: PipelineChild pc <- await p.spawn()?;
    $var: ExitStatus last <- await pc.wait_pipefail()?;
    $if (!last.success) { $ret Err(ProcessError::ERR_PROC_SPAWN_FAILED(last.exit_code)); }
    $ret Ok(ProcessOutput { status: last, stdout_bytes: $buf[u8].new(), stderr_bytes: $buf[u8].new() });
}

$async $fn:"run_with_deadline"(Command cmd, u32 timeout_ms) -> Result[ExitStatus, ProcessError] {
    cmd.process_group(0);                                      # child leads its own group so grandchildren can be killed
    $var: ChildProcess ch <- await cmd.spawn()?;
    $match (await ch.wait_timeout(timeout_ms)?) {
        Some(st) => { $ret Ok(st); },
        None => {
            ch.kill_process_group()?;                          # SIGKILL to -pgid
            $var: ExitStatus st <- await ch.wait()?;           # always reap
            $ret Err(ProcessError::ERR_PROC_WAIT_TIMEOUT);
        }
    }
}
```

## 10.4 Shared-memory SPSC telemetry ring between a sampler and a collector
```vetra
at $env:$path::$default <- "std.process" get { "SharedMemoryChannel", "ProcessError" }

$@derive(Copy, Clone)
$struct: Sample { u64 ts_ns; u32 cpu; f32 temp_c; f32 watts; }

$async $fn:"collector"() -> Result[$void, ProcessError] {
    $var: SharedMemoryChannel[Sample] ch <- SharedMemoryChannel[Sample].create("/vetra_telemetry", 1u << 20)?;
    $loop {
        $var: Sample s <- await ch.recv()?;                    # ASYNC: parks on empty, wakes via futex
        $std::io::println("{s.ts_ns} cpu{s.cpu} {s.temp_c}C {s.watts}W");
    }
}

$async $fn:"sampler"(SharedMemoryChannel[Sample] ch) -> Result[$void, ProcessError] {
    $loop {
        $var: Sample s <- Sample { ts_ns: now_ns(), cpu: 0u, temp_c: read_temp(), watts: read_watts() };
        $match (ch.try_send(s)) {                              # COMPUTE: drop the sample if the collector is behind
            Ok(_) => {},
            Err(ProcessError::ERR_PROC_SHM_FULL) => { },       # telemetry is lossy by design
            Err(e) => { $ret Err(e); }
        }
        await $std::time::sleep_ms(100);
    }
}
```

## 10.5 Graceful shutdown with a signal stream
```vetra
at $env:$path::$default <- "std.process" get { "SignalStream", "SignalSet", "SignalType", "ProcessError" }

$async $fn:"serve_until_signal"() -> Result[SignalType, ProcessError] {
    $var: SignalStream sig <- SignalStream.subscribe(SignalSet.of([SignalType.Interrupt, SignalType.Terminate, SignalType.Hangup]))?;
    $loop {
        $var: SignalType s <- await sig.next()?;
        $match (s) {
            SignalType.Hangup => { reload_config(); },
            _ => { $ret Ok(s); }
        }
    }
}
```

---

# 11. TYPED ERROR MODEL & EXTENDED PROCESS / IPC APIS

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `ProcessError` -> `@error_band("E10101..E10130")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

## 11.1 Typed `ProcessError` Enum & Helpers

```vetra
@error_band("E10101..E10130")
$enum: ProcessError : uint16 {
    ERR_PROC_BINARY_NOT_FOUND = 10101,       # ENOENT on PATH or explicit binary_path (legacy ErrBinaryNotFound)
    ERR_PROC_PERMISSION_DENIED = 10102,      # EACCES / non-executable binary, socket path, or missing capability (legacy ErrPermissionDenied)
    ERR_PROC_SPAWN_FAILED(i32),              # 10103: fork/posix_spawn/CreateProcess OS errno (legacy ErrSpawnFailed)
    ERR_PROC_WAIT_TIMEOUT = 10104,           # ChildProcess did not exit within timeout_ms (legacy ErrWaitTimeout)
    ERR_PROC_PIPE_BROKEN = 10105,            # EPIPE writing to closed child stdin / pipe (legacy ErrPipeBroken)
    ERR_PROC_SHM_EXISTS = 10106,             # SharedMemoryChannel::create() on existing segment (legacy ErrShmExists)
    ERR_PROC_SHM_NOT_FOUND = 10107,          # SharedMemoryChannel::open() on missing segment (legacy ErrShmNotFound)
    ERR_PROC_SHM_FULL = 10108,               # ring buffer capacity exhausted (legacy ErrShmFull)
    ERR_PROC_SOCKET_BIND_FAILED = 10109,     # UDS path already bound or > 107 bytes (sun_path limit) (legacy ErrSocketBindFailed)
    ERR_PROC_INVALID_AFFINITY_MASK = 10110,  # CpuMask contains offline/non-existent CPU ID or is empty (legacy ErrInvalidAffinityMask)
    ERR_PROC_RESOURCE_LIMIT_DENIED = 10111,  # raising hard RLIMIT without CAP_SYS_RESOURCE (legacy ErrResourceLimitDenied)
    ERR_PROC_NOT_SUPPORTED = 10112,          # feature absent on this platform/backend (legacy ErrNotSupported)
    ERR_PROC_INVALID_ARGUMENT = 10113,       # embedded NUL, malformed cpulist, unknown rlimit name
    ERR_PROC_ALREADY_WAITED = 10114,         # second wait() on a reaped child
    ERR_PROC_NO_SUCH_PROCESS = 10115,        # ESRCH: target exited or PID reused
    ERR_PROC_SIGNAL_INVALID = 10116,         # SIGKILL/SIGSTOP/fault signal handled, or signo out of range
    ERR_PROC_SHM_SIZE_MISMATCH = 10117,      # ring header elem_size/version differs from T
    ERR_PROC_SHM_CLOSED = 10118,             # peer exited and ring is empty
    ERR_PROC_SOCKET_CONNECT_REFUSED = 10119, # ECONNREFUSED / ENOENT on connect
    ERR_PROC_SOCKET_PEER_CLOSED = 10120,     # ECONNRESET / EOF on seqpacket
    ERR_PROC_FD_PASS_FAILED = 10121,         # SCM_RIGHTS truncated (MSG_CTRUNC) or too many fds
    ERR_PROC_SANDBOX_DENIED = 10122,         # seccomp/Landlock/AppContainer rejected the call
    ERR_PROC_NUMA_UNAVAILABLE = 10123,       # NUMA APIs absent (non-NUMA kernel, container without mempolicy)
    ERR_PROC_CANCELLED = 10124,              # handle dropped / CancelToken fired during an ASYNC wait
    ERR_PROC_EXEC_FORMAT = 10125,            # ENOEXEC / bad ELF/PE interpreter / wrong architecture
    ERR_PROC_LIMIT_EXCEEDED = 10126,         # EAGAIN: RLIMIT_NPROC, pids.max, spawn back-pressure
    ERR_PROC_ENV_INVALID = 10127,            # environment key empty or contains '='
    ERR_PROC_INTERRUPTED = 10128,            # EINTR surfaced only by raw-fd escape hatches
    ERR_PROC_NO_SUCH_THREAD = 10129,         # thread id not in this process (set_thread_affinity on a dead tid)
    ERR_PROC_IO_ERRNO(i32)                   # 10130: any other errno (payload)
}

$fn:"process_error_message"(ProcessError err) -> string;
$fn:"process_error_is_retryable"(ProcessError err) -> bool;         # true for ERR_PROC_LIMIT_EXCEEDED, ERR_PROC_INTERRUPTED, ERR_PROC_SHM_FULL, ERR_PROC_SOCKET_CONNECT_REFUSED
```

Legacy-name aliases (`ErrBinaryNotFound` ... `ErrNotSupported`) are accepted by `$use` for one migration cycle and resolve to the same variants and codes.

## 11.2 Extended `ChildProcess`, `ProcessAffinityManager` and `ResourceUsage` APIs

```vetra
$class: "ChildProcessExt" {
    $fn:"wait_timeout"(u32 timeout_ms) -> $handle[Result[Option[ExitStatus], ProcessError]];   # ASYNC
    $fn:"wait_with_rusage"() -> $handle[Result[(ExitStatus, ResourceUsage), ProcessError]];      # ASYNC: wait4/waitid+getrusage
    $fn:"send_signal"(SignalType sig) -> Result[$void, ProcessError];                              # COMPUTE: pidfd_send_signal
    $fn:"kill_process_group"() -> Result[$void, ProcessError];                                       # COMPUTE: killpg / TerminateJobObject
    $fn:"take_stdin"() -> Option[$std::io::Writer];                                              # COMPUTE: transfers ownership; dropping it closes the child's stdin (EOF)
    $fn:"take_stdout"() -> Option[$std::io::Reader];
    $fn:"take_stderr"() -> Option[$std::io::Reader];
    $fn:"wait_group"() -> $handle[Result[$list[ExitStatus], ProcessError]];                     # ASYNC: wait for every member of the child's group (Job Object active-process-zero)
    $fn:"pidfd"() -> Result[i32, ProcessError];                                                     # Linux >= 5.3; else ERR_PROC_NOT_SUPPORTED
}

$class: "ProcessAffinityManagerExt" {
    $fn:"available_cpus"() -> CpuMask;
    $fn:"numa_node_count"() -> u32;
    $fn:"set_process_affinity"(u32 pid, CpuMask mask) -> Result[$void, ProcessError];
    $fn:"get_smt_topology"() -> SmtTopology;
    $fn:"sibling_of"(u32 core_id, bool use_sibling) -> Result[u32, ProcessError];
    $fn:"core_class"(u32 cpu) -> CoreClass;
}

$enum: CoreClass { Performance, Efficiency, Unknown }
```

(`ResourceUsage` is defined in Section 5.3; the earlier minimal 5-field form is a prefix of it.)

**Edge cases**:
- `Command::output()` drains `stdout` and `stderr` concurrently via non-blocking poll/select (`io_uring` multishot read on Linux >= 5.19) to prevent pipe-buffer deadlock when a child writes > 64 KiB to `stderr` while the parent awaits `stdout`. The limit `max_output_bytes(n)` (default unlimited) aborts with `ERR_PROC_LIMIT_EXCEEDED` and kills the child to bound memory.
- `UnixDomainSocket::bind_listener` rejects paths exceeding OS `sun_path` (`107` bytes on Linux, `103` on macOS/BSD) with `ERR_PROC_SOCKET_BIND_FAILED`; use `bind_abstract` or a shorter directory + `chdir` free relative path via `openat`-style `/proc/self/fd/N/name` trick.
- `SharedMemoryChannel::try_send` is lock-free SPSC (single-producer, single-consumer) with acquire/release ordering on `write_head` and `read_head`; for MPMC across >2 processes, wrap with an external futex/spinlock or use `SharedMemoryChannel` per producer plus a merging consumer (a Vyukov bounded MPMC variant `MpmcShmChannel[T]` is **not provided**; log: use `$std::sync` shared-memory mutex).
- `ChildProcess::wait()` must always be called (or `kill()` + `wait()`) to reap the kernel zombie entry (`$state_proc_zombie_reaped`); otherwise the runtime reaper reaps on `Drop` and discards the status.
- Writing to `stdin` after the child closed it returns `ERR_PROC_PIPE_BROKEN`; **SIGPIPE is never delivered** to Vetra programs (ignored by the runtime, `MSG_NOSIGNAL` on sockets).
- Zombie-and-orphan semantics: a child whose parent exits is re-parented to init/the nearest subreaper (`PR_SET_CHILD_SUBREAPER` via `info::set_subreaper(true)`); `kill_on_drop` plus `parent_death_signal(Some(Terminate))` is the supported way to bound child lifetime to the parent.
- Determinism: output ordering between `stdout` and `stderr` of a child is not defined unless `MergeIntoStdout` is used (then it is the child's write order).

---

# 12. THREAD-SAFETY, OWNERSHIP & COMPLEXITY SUMMARY

| Type | Send | Sync | Ownership | Time Complexity |
| :--- | :-: | :-: | :--- | :--- |
| `Command` | yes | no | Owns arg list & env map | `O(A + E)` spawn (`A` args, `E` env vars) |
| `ChildProcess` | yes | no | Owns OS PID/pidfd & stdio pipe fds | `O(1)` wait/kill |
| `Pipeline` / `PipelineChild` | yes | no | Owns all stage children | `O(S)` spawn (`S` stages) |
| `SharedMemoryChannel[T]` | yes | yes (SPSC atomic heads) | Owns mmap region (`Drop` munmaps) | `O(1)` send/recv |
| `UnixDomainSocket` | yes | no | Owns UDS fd (`Drop` closes) | `O(n)` payload + `O(1)` `SCM_RIGHTS` |
| `PipeReader` / `PipeWriter` / `EventDoorbell` | yes | no (one reader / one writer) | Owns fd | `O(n)` bytes |
| `ProcessAffinityManager` / `NumaTopology` | yes | yes (stateless OS wrapper) | Stateless | `O(1)` `sched_setaffinity`; `O(N)` topology read (`N` nodes) |
| `SignalStream` | yes | no | Owns subscription (ref-counted top half) | `O(1)` next |
| `SignalSet` / `CpuMask` / `ProcessId` | yes | yes | plain value | `O(1)` |

- Handlers and `pre_exec` closures must be `Send`. `SignalStream::subscribe` is process-wide and ref-counted; the last drop restores the previous disposition.

---

# 13. EQUIVALENT FEATURES IN OTHER STANDARD LIBRARIES (MIGRATION TABLES)

| Capability | C (POSIX) | C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Subprocess builder | `posix_spawn` / `fork`+`execve` | Boost.Process (non-std) | `subprocess.Popen` | `std::process::Command` | `ProcessBuilder` | `Command`, `ChildProcess` |
| Run and capture | `popen` / `system` | `std::system` | `subprocess.run(capture_output=True)`, `check_output` | `Command::output` | `Process.getInputStream` + `waitFor` | `Command::output` (ASYNC), `run_capture` |
| Pipeline | `pipe`+`dup2`+`fork` | Boost.Process `pipe` | `Popen(stdin=prev.stdout)` | `Stdio::from(child.stdout)` | `ProcessBuilder.startPipeline` | `Pipeline` |
| Environment / cwd | `environ`, `chdir` | `std::getenv`, `std::filesystem::current_path` | `env=`, `cwd=` | `.env`, `.current_dir` | `environment()`, `directory()` | `env*`, `current_dir` |
| Wait with timeout | `waitid` + `alarm` / `pidfd` + `poll` | none | `Popen.wait(timeout)` | none (std); `wait-timeout` crate | `waitFor(timeout, unit)` | `wait_timeout` |
| Kill / terminate | `kill(2)` | none | `terminate()`, `kill()` | `Child::kill` | `destroy()`, `destroyForcibly()` | `kill`, `send_signal`, `kill_process_group` |
| Process handle & tree | `/proc`, `waitid` | none | `psutil.Process` (non-std) | `sysinfo` crate | `ProcessHandle` (`children`, `descendants`, `info`, `onExit`) | `ProcessInfoApi`, `ProcessId` |
| Credentials / session | `setuid`, `setsid`, `setpgid` | none | `os.setuid`, `os.setsid` | `CommandExt::uid/gid/process_group` | none | `CommandExt::uid/gid/new_session/process_group` |
| Shared memory ring | `shm_open` + `mmap` | Boost.Interprocess | `multiprocessing.shared_memory` | `shared_memory` crate | `MappedByteBuffer` | `SharedMemoryChannel[T]` |
| Message queues / managers | `mq_open`, SysV `msgget` | Boost.Interprocess `message_queue` | `multiprocessing.Queue/Pipe/Manager` | `ipc-channel` crate | none | `SharedMemoryChannel`, `Pipe`, [`lib-sys-ipc`](../../non-std/sys/lib-sys-ipc-library.md) |
| Unix domain + FD pass | `socket(AF_UNIX)` + `SCM_RIGHTS` | none | `socket.AF_UNIX` + `sendmsg`, `multiprocessing.reduction` | `std::os::unix::net::UnixStream` | `UnixDomainSocketAddress` (JDK 16) | `UnixDomainSocket` |
| Pipes / FIFO / eventfd | `pipe2`, `mkfifo`, `eventfd` | none | `os.pipe`, `os.mkfifo`, `os.eventfd` | `os_pipe` crate | `Pipe` (nio) | `Pipe`, `EventDoorbell` |
| CPU/NUMA affinity | `sched_setaffinity` / `libnuma` | `std::thread::hardware_concurrency` | `os.sched_setaffinity` | `core_affinity` crate | none | `ProcessAffinityManager`, `NumaTopology` |
| Signals | `sigaction`, `sigwait`, `sigprocmask`, `signalfd` | `std::signal` | `signal.signal`, `signal.sigwait`, `pthread_sigmask`, `setitimer` | `signal-hook`, `tokio::signal` | `sun.misc.Signal`, `Runtime.addShutdownHook` | `SignalStream`, `block_signals`, `register_signal_handler` |
| Resource limits & usage | `getrlimit`/`setrlimit`/`prlimit`/`getrusage` | none | `resource.getrlimit/setrlimit/getrusage` | `rlimit` crate | none | `rlimit_*`, `usage_*` |
| Exit / abort | `exit`, `_exit`, `abort` | `std::exit`, `quick_exit`, `abort` | `sys.exit`, `os._exit` | `std::process::exit/abort` | `System.exit`, `Runtime.halt` | `exit`, `abort`, `$main` Termination |
| `fork` | `fork`, `vfork` | none | `os.fork`, `multiprocessing` fork start | `nix::unistd::fork` (unsafe) | none | **Not provided** (async runtime + threads make fork unsound) |
| `Runtime.exec` shell string | `system()` | `std::system` | `shell=True` | none (explicit `sh -c`) | `Runtime.exec(String)` | `run(cmd)` (CLI edge only); prefer argv form |

---

# 14. PERFORMANCE & PLATFORM NOTES

- **Spawn**: On Linux/macOS, `Command::spawn()` uses `posix_spawn` (or `clone3` with `CLONE_VM|CLONE_VFORK`) when no `pre_exec` hook is set, avoiding page-table duplication overhead on multi-gigabyte parent processes (`< 150 µs` vs. `> 5 ms` with `fork()`). A `pre_exec` hook forces the slower `clone3` copy-on-write path.
- **SharedMemoryChannel**: Pad `write_head` and `read_head` to separate 64-byte cache lines to eliminate false sharing between producer and consumer cores (`> 50M` msgs/s for 64-byte structs). Batched `try_send` loops with one doorbell per batch reach `> 150M` msgs/s on x86-64; on ARM64 use `dmb ishst` before the head store (the `release` store lowers to `stlr`).
- **Windows**: `UnixDomainSocket` maps to Win32 `AF_UNIX` (Windows 10 1803+) without `SCM_RIGHTS`; `send_with_fd` returns `ERR_PROC_NOT_SUPPORTED` (use `WSADuplicateSocket` / handle inheritance instead). Signals other than `Interrupt`/`Terminate`/`Hangup(CTRL_CLOSE_EVENT)` do not exist; `SignalStream::subscribe` of other kinds returns `ERR_PROC_NOT_SUPPORTED`.
- **Reaping cost**: the pidfd reaper registers one `IORING_OP_POLL_ADD` per live child (`O(1)` per child exit, no `SIGCHLD` storm); on `kqueue` platforms `EVFILT_PROC`.
- **Huge pages / NUMA**: `SharedMemoryChannel::create` with `hugepage(true)` uses `MAP_HUGETLB`/`memfd_create(MFD_HUGETLB)` when the capacity is a multiple of 2 MiB; segments are placed on the creator's NUMA node unless `NumaTopology::bind_range` is applied before first touch.
- **Syscall budget**: `try_send`/`try_recv` perform zero syscalls on the fast path; `send`/`recv` perform one futex wait only when the ring is full/empty.

---

# 15. TESTING & BENCHMARK GUIDANCE

- Mandatory test matrix: (1) >1 MiB interleaved `stdout`/`stderr` output without pipe deadlock, (2) `wait_timeout` expiry + `kill_process_group`, (3) `SharedMemoryChannel` ring wrap-around & `ERR_PROC_SHM_FULL`, (4) `UnixDomainSocket::send_with_fd` passing a pipe fd across processes, (5) `CpuMask` pin + `get_current_cpu()` verification, (6) exec failure reporting through the close-on-exec pipe (`ERR_PROC_BINARY_NOT_FOUND` vs `ERR_PROC_PERMISSION_DENIED` vs `ERR_PROC_EXEC_FORMAT`), (7) signal coalescing (100 `raise(User1)` before `next` -> one wake) and realtime queueing, (8) PID-reuse safety of `ProcessId`, (9) zombie reaping of detached children, (10) `StdioConfig::MergeIntoStdout` ordering.
- Benchmark `SharedMemoryChannel` throughput (msgs/s and p99 latency in ns) vs. `UnixDomainSocket` across 64 B and 4 KiB payloads.

```vetra
$test: "output_drains_both_streams_without_deadlock" {
    $var: Command c <- Command.new("sh");
    c.arg("-c").arg("head -c 1048576 /dev/zero >&2; echo done");
    c.stdout(StdioConfig.Piped).stderr(StdioConfig.Piped);
    $var: ProcessOutput o <- c.output().await_blocking_in_test().unwrap();
    assert_eq(o.stderr_bytes.len(), 1048576u64);
    assert_eq(o.stdout_bytes.as_slice(), "done\n".as_bytes());
    assert(o.status.success);
}

$test: "missing_binary_reports_typed_error" {
    $var: Command c <- Command.new("/nonexistent/vetra-test-binary");
    $match (c.spawn().await_blocking_in_test()) {
        Err(ProcessError::ERR_PROC_BINARY_NOT_FOUND) => {},
        other => { $panic("unexpected: {other}"); }
    }
}

$test: "wait_timeout_then_group_kill" {
    $var: Command c <- Command.new("sleep");
    c.arg("30").process_group(0);
    $var: ChildProcess ch <- c.spawn().await_blocking_in_test().unwrap();
    assert_eq(ch.wait_timeout(50u).await_blocking_in_test().unwrap(), None);
    ch.kill_process_group().unwrap();
    $var: ExitStatus st <- ch.wait().await_blocking_in_test().unwrap();
    assert_eq(st.terminated_signal, Some(9));
}

$test: "shm_ring_wraps_and_reports_full" {
    $var: SharedMemoryChannel[u64] tx <- SharedMemoryChannel[u64].create("/vetra_test_ring", 4096u).unwrap();
    $var: u64 sent <- 0u;
    $loop {
        $match (tx.try_send(sent)) { Ok(_) => { sent += 1u; }, Err(ProcessError::ERR_PROC_SHM_FULL) => { $break; }, Err(e) => { $panic("{e}"); } }
    }
    assert(sent >= 400u);                                     # (4096 - header) / 8 slots
    assert_eq(tx.try_recv().unwrap(), Some(0u64));            # FIFO order
    tx.unlink().unwrap();
}

$bench: "shm_try_send_try_recv_64b"(iterations: 100, warmup: 10) {
    $var: SharedMemoryChannel[$arr[u8, 64]] ch <- SharedMemoryChannel[$arr[u8, 64]].create("/vetra_bench", 1u << 20).unwrap();
    $var: $arr[u8, 64] msg <- $arr[u8, 64].zeroed();
    for (i in 0..1000000) { black_box(ch.try_send(msg)); black_box(ch.try_recv()); }
    ch.unlink().unwrap();
}
```

---

# 16. ADDITIONAL PYTHON-PARITY NAMES (add-only: `subprocess`, `signal`, `multiprocessing`)

```vetra
# subprocess: classes (data + methods)
$struct: CompletedProcess {                       # subprocess.CompletedProcess
    $field: $list[str] args; $field: i32 returncode; $field: Option[$buf[u8]] stdout; $field: Option[$buf[u8]] stderr;
    $fn:"check_returncode"() -> Result[$void, CalledProcessError];                    # COMPUTE
}
$struct: CalledProcessError {                     # subprocess.CalledProcessError; implements Error; carries ProcessError::NonZeroExit
    $field: i32 returncode; $field: $list[str] cmd; $field: Option[$buf[u8]] output; $field: Option[$buf[u8]] stderr;
    $fn:"stdout"() -> Option[$buf[u8]];           # alias of `output`
}
$struct: TimeoutExpired {                         # subprocess.TimeoutExpired; carries ProcessError::TimedOut
    $field: $list[str] cmd; $field: u64 timeout_ns; $field: Option[$buf[u8]] output; $field: Option[$buf[u8]] stderr;
}
# subprocess: functions
$fn:"check_call"(&$list[str] argv, Option[u64] timeout_ns <- $none) -> $handle[Result[i32, CalledProcessError]];     # ASYNC: runs, inherits stdio, Err on non-zero
$fn:"getoutput"(str cmd) -> $handle[Result[str, ProcessError]];                  # ASYNC: shell string, stdout+stderr, trailing newline stripped (CLI edge only, like run)
$fn:"getstatusoutput"(str cmd) -> $handle[Result[(i32, str), ProcessError]];     # ASYNC: (status, output)
# ChildProcess method (add)
#   $fn:"communicate"(Option[&$buf[u8]] input <- $none, Option[u64] timeout_ns <- $none) -> $handle[Result[(Option[$buf[u8]], Option[$buf[u8]]), ProcessError]];
#       writes `input` to stdin, reads stdout/stderr to EOF concurrently (no pipe deadlock), waits; on timeout Err(TimeoutExpired) and the child is NOT killed (caller decides)
# signal
$fn:"getsignal"(i32 sig) -> Result[SignalDisposition, ProcessError];             # COMPUTE: Default | Ignore | Handler (SIG_DFL / SIG_IGN / installed)
$enum: SignalDisposition : u8 { Default = 0, Ignore = 1, Handler = 2 }
$fn:"set_wakeup_fd"(i32 fd, bool warn_on_full_buffer <- true) -> Result[i32, ProcessError];   # COMPUTE: signal number byte is written to fd by the top-half; returns previous fd (-1 none); fd must be non-blocking
# multiprocessing
$fn:"cpu_count"() -> Option[u32];                                                # COMPUTE: logical CPUs (same value as os::cpu_count)
$fn:"set_start_method"(StartMethod m, bool force <- false) -> Result[$void, ProcessError];   # ERR_PROC_ALREADY_SET unless force
$enum: StartMethod : u8 { Spawn = 0, Fork = 1, Forkserver = 2 }                  # Vetra default Spawn; Fork gated by the fork-safety rule
$fn:"freeze_support"() -> void;                                                  # COMPUTE: no-op on all targets except frozen Windows executables (child re-entry check)
```

Mapping: `subprocess.CompletedProcess` is the return of the existing `run` family (`Command::run_completed`); `check_output` = `Command::output` + `check_returncode`. The error variants reuse `ProcessError` (`NonZeroExit`, `TimedOut`); the structs above are the payload views. `ERR_PROC_ALREADY_SET` is PENDING in the `ProcessError` band (`E10101..E10130`; number to be assigned within the band).

Tests: `check_call` Err carries return code; `getoutput`/`getstatusoutput` strip rules and combined stderr; `communicate` with large stdin and large stdout (no deadlock) and timeout not killing the child; `getsignal` after `signal_stream` install vs default; `set_wakeup_fd` receives the byte on `SIGUSR1` (non-blocking fd required, blocking fd rejected); `cpu_count` equals `os::cpu_count`; `set_start_method` twice errors unless forced.


---

## ADDENDUM (add-only): UNIFIED COMPUTE AND MEMORY

Process CPU pools are the CPU worker pool of the scheduler: one worker per core, NUMA-grouped deques with work stealing; many concurrent workers for control-flow-heavy tasks, GPU submitter workers translate packets to driver calls (doc 32 Section 3).

Set: [`30`](../../platform/vvm/30-unified-compute-and-memory-backend-targets.md) targets · [`31`](../../platform/vvm/31-unified-compute-and-memory-model.md) memory · [`32`](../../platform/vvm/32-unified-compute-and-memory-scheduler.md) scheduler · [`33`](../../platform/vvm/33-unified-compute-and-memory-command-routing.md) commands, state machines, errors `E9900..E9979` (PENDING owner confirmation) · [`34`](../../platform/vvm/34-unified-compute-and-memory-worked-example.md) example · [`35`](../../platform/vvm/35-unified-compute-and-memory-gaps.md) gaps. Status: DESIGN.

## Container adapters

Records of this module that cross a process, node or storage boundary are encoded as unified value container values (`docs/conventions/unified-value-container-format.md`, section 15): one sequential struct per record, never an in memory dump. Part `container` of the module; statuses are the `ERR_VALUE_CONTAINER_*` band; seal and encrypt with the crypto facing `seal_value` and `encrypt_value` of `std/crypto/secure_transport` before transfer.

| Functions | Record | Layout |
| :--- | :--- | :--- |
| `process_container_spawn_request_encode` / `_decode` | record `spawn_request` | schema text `spawn_request`, version 1, then the fields in parameter order |
| `process_container_exit_record_encode` / `_decode` | record `exit_record` | schema text `exit_record`, version 1, then the fields in parameter order |
| `process_container_pipe_message_encode` / `_decode` | record `pipe_message` | schema text `pipe_message`, version 1, then the fields in parameter order |
| `process_container_shm_message_encode` / `_decode` | record `shm_message` | schema text `shm_message`, version 1, then the fields in parameter order |
