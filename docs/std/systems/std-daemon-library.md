# UNIVERSAL DAEMON SUPERVISION & PROCESS ORCHESTRATION LIBRARY ($std::daemon)

- **NOTE**: This specification defines the complete Universal Daemon Supervision & Process Orchestration Library (`$std::daemon`, aliased as `$std::sys::daemon`). It provides background process detachment, exclusive PID file locking, systemd-notify watchdog heartbeats, socket activation, journald/syslog logging sinks, signal bus traps, privilege dropping, child-process supervision trees and supervisor lifecycle state management. For daemon development tools (`systemd`/SCM/`launchd`/`seccomp` generators, live control-socket inspector, dry-run config linter, watchdog chaos harness), see [`$std::devtools::sysdev`](../devtools/base/std-devtools-sysdev-library.md); for distributed background job queues, durable workflows, and cron leases, see [`$std::backend::workers`](../backend/std-backend-workers-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.
- **NOTE (round 2, execution model)**: Hyper-Async with no gates of its own. `ASYNC` (returns `$handle[Result[T, DaemonError]]`): `daemonize`, `PidLock::acquire_wait`, `DaemonControlSocket::accept_command`, `WorkerPoolDrainGuard::drain_all_workers`, `Supervisor::run`, `ChildSupervisor::stop_all`, `JournalSink::flush`. `COMPUTE` (one non-blocking syscall or pure computation): `PidLock::try_acquire`, `SystemdNotifier::notify` (one non-blocking `sendmsg` on a datagram socket), `SignalBusDispatcher::on_*` registration, `drop_privileges*`, `listen_fds`. The only synchronous gate involved is the signal-top-half acknowledge owned by [`$std::errors::traps`](../core/std-errors-library.md) and used through [`$std::process::signals`](std-process-library.md); this library adds none. Former `Result[T, string]` signatures are `Result[T, DaemonError]`; `Option[T]`/`$list[T]` spellings are `Option[T]`/`$list[T]`.
- **NOTE (no `fork`)**: Vetra programs are multi-routine and multi-threaded from first instruction, so the classic double-`fork()` is unsound and is **Not provided** ([`std-process-library.md`](std-process-library.md) Section 13). `daemonize` is implemented as *re-exec detach*: the foreground process spawns itself (`Command::new(current_exe)`, `new_session()`, stdio to `StdioTarget`, marker env `VETRA_DAEMON_CHILD=1`), waits on a readiness pipe for the child's `Ready` (or its early exit), then exits `0`; the child continues as the daemon. Under a service manager that already detached the process (`Type=notify`/`exec`, launchd, SCM) `daemonize` is a no-op and `Ready` goes to the manager.

## Table of contents

1. Architecture & sub-namespace layout
2. Daemon detachment & PID locking (`detach`, `lock`)
3. Service notification protocol (`notify`) and socket activation
4. Signal bus dispatch & privilege dropping (`signals`)
5. Formal state machine: daemon lifecycle (`$stmac`)
6. Graceful routine pool & traffic-controller draining
7. Child supervision trees (`$std::daemon::supervise`)
8. Logging sinks (`$std::daemon::log`)
9. Export declarations (`$export`)
10. Practical examples
11. Typed error model & extended supervision APIs
12. Thread-safety, ownership & complexity summary
13. Equivalent features in other standard libraries (migration tables)
14. Performance & platform notes
15. Testing & benchmark guidance

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$std::daemon` provides resilient process isolation, lifecycle management, and service notification:

| Sub-Namespace | Core Responsibilities | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$std::daemon::detach`** | Process detachment (re-exec + `setsid`), stdio redirection to `/dev/null` or journal | Host OS Process Table |
| **`$std::daemon::lock`** | Exclusive PID file advisory locking (`flock`/`fcntl`) preventing duplicate instances | Host Filesystem (`/run/*.pid`) |
| **`$std::daemon::notify`** | UNIX domain datagram notification protocol (`READY=1`, `WATCHDOG=1`, `STATUS=...`), socket activation (`LISTEN_FDS`) | Host OS Datagram Sockets |
| **`$std::daemon::signals`**| Signal bus dispatch (`SIGHUP` reload, `SIGTERM` graceful drain), privilege dropping | Host OS Signal Handlers |
| **`$std::daemon::supervise`** | Child supervision trees (`one_for_one` / `one_for_all` / `rest_for_one`), restart budgets, health probes | `$vmem.$tier2_dram` (supervisor state) |
| **`$std::daemon::log`** | journald native protocol, RFC 5424 syslog, rotating file sink, `SIGUSR1` reopen | Host OS Datagram Sockets / Filesystem |

- **Signal & Custom Interrupt Bridge**: OS signal bus traps (`SIGHUP`/`SIGTERM`/`SIGINT`), watchdog notifications, and graceful-drain event loops bridge directly to `SoftIrqDispatcher`, `CustomInterrupt`, and `IsrErrorBridge` in [`$std::interrupts`](std-interrupts-library.md); the underlying signal streams are those of [`$std::process::signals`](std-process-library.md) Section 5.1.

---

# 2. DAEMON DETACHMENT & PID LOCKING ($std::daemon::detach & lock)

Provides deterministic backgrounding and single-instance guarantee:

```vetra
$struct: ProcessIdentity {
    u32 uid;
    u32 gid;
    $list[u32]: supplementary_gids;
}

$struct: DaemonConfig {
    string service_name;
    string working_directory;
    string pid_file_path;
    bool redirect_stdio_to_null;
    u32 umask_value;
    Option[ProcessIdentity] drop_privileges_to;
}

$class: "PidLock" {
    $field: string lock_file_path;
    $field: i32 lock_fd;

    $fn:"acquire"(string file_path) -> Result[PidLock, DaemonError];                           # COMPUTE: open + flock(LOCK_EX|LOCK_NB); fails fast with ERR_DAEMON_PID_LOCK_HELD
    $fn:"acquire_wait"(string file_path, u32 timeout_ms) -> $handle[Result[PidLock, DaemonError]]; # ASYNC: retries until the previous instance exits (rolling restarts)
    $fn:"release"() -> $void;                                                 # COMPUTE: unlink-then-unlock is forbidden; unlock-then-unlink only when still the owner
    $fn:"read_owner_pid"() -> Option[u32];                                                     # COMPUTE
}
```

## 2.1 Detach sequence (`daemonize`)

| Step | Action | Failure |
| :--- | :--- | :--- |
| 1 | validate `DaemonConfig` (non-empty `service_name`, absolute `pid_file_path`/`working_directory`, `umask_value <= 0o777`) | `ERR_DAEMON_INVALID_CONFIG` |
| 2 | detect an already-managed environment (`NOTIFY_SOCKET`, `LISTEN_PID`, `INVOCATION_ID`, `LAUNCHD_SOCKET`/`XPC_SERVICE_NAME`, SCM): if present skip steps 3-5 | none |
| 3 | create readiness pipe; spawn re-exec child with `new_session()` (child becomes session leader, no controlling TTY, so it can never reacquire one) | `ERR_DAEMON_DETACH_FAILED`, `ERR_DAEMON_SETSID_FAILED` |
| 4 | parent awaits readiness byte on the pipe up to `ready_timeout_ms` (default `30000`); child closed pipe early -> `ERR_DAEMON_CHILD_EXITED_EARLY`; no byte -> `ERR_DAEMON_READINESS_TIMEOUT` and the child is killed | those |
| 5 | parent exits with `0` (readiness reached) or the failure exit code | n/a |
| 6 (child) | `chdir(working_directory)`, `umask(umask_value)`, stdio to `StdioTarget`, acquire `PidLock`, write PID atomically, close all other descriptors (`close_range(3, ~0)`) | `ERR_DAEMON_PID_LOCK_HELD(pid)`, `ERR_DAEMON_PID_FILE_IO` |
| 7 (child) | open control socket / sinks, drop privileges (Section 4), emit `Ready` -> readiness byte + `READY=1` | `ERR_DAEMON_PRIVILEGE_DROP_FAILED`, ... |

- Order matters: **bind privileged ports and open privileged files before** dropping privileges; the PID file directory must be writable by the post-drop identity or the lock must be taken first and `chown`-ed (`PrivilegeDropPolicy.chown_runtime_dir`).
- A PID file records only the PID (decimal, `\n`); liveness is decided by the **lock**, never by the file's existence or `kill(pid, 0)` alone (PID reuse); `try_acquire_stale_safe` additionally compares the `/proc/<pid>/stat` start time with the one recorded in `<pid_file>.start`.

---

# 3. SERVICE NOTIFICATION PROTOCOL ($std::daemon::notify)

Implements the standard service manager notify protocol for supervision readiness and watchdog keepalives:

```vetra
$enum: ServiceNotification {
    Ready,
    Reloading,
    Stopping,
    WatchdogKick,
    StatusMessage(string),
    Custom(string)
}

$class: "SystemdNotifier" {
    $field: Option[string] notify_socket_path;

    $fn:"new"() -> SystemdNotifier;                                                  # COMPUTE: reads NOTIFY_SOCKET (path or abstract '@')
    $fn:"is_supported"() -> bool;                                                    # COMPUTE
    $fn:"notify"(ServiceNotification notification) -> Result[bool, DaemonError];     # COMPUTE: Ok(false) when no manager is attached (silently a no-op, like sd_notify returning 0)
    $fn:"start_watchdog_loop"(u64 interval_ms) -> $handle[Result[$void, DaemonError]]; # ASYNC: a $routine kicking WATCHDOG=1 every interval; the handle completes when stopped
}
```

## 3.1 Notification payload map

| `ServiceNotification` | Datagram payload | Notes |
| :--- | :--- | :--- |
| `Ready` | `READY=1` | once after initialisation (`Type=notify`) |
| `Reloading` | `RELOADING=1\nMONOTONIC_USEC=<n>` | must be followed by `Ready`; `MONOTONIC_USEC` is `CLOCK_MONOTONIC` (systemd >= 253 requires it) |
| `Stopping` | `STOPPING=1` | start of graceful shutdown |
| `WatchdogKick` | `WATCHDOG=1` | `WATCHDOG=trigger` is `Custom("WATCHDOG=trigger")` (immediate failure) |
| `StatusMessage(s)` | `STATUS=<s>` | `s` must not contain `\n` (newline -> `ERR_DAEMON_NOTIFY_SEND_FAILED`) |
| `Custom(s)` | verbatim | e.g. `ERRNO=2`, `MAINPID=123`, `FDSTORE=1`, `FDNAME=db`, `EXTEND_TIMEOUT_USEC=60000000`, `BARRIER=1` (with a pipe fd), `NOTIFYACCESS=main` |

- Datagrams carry file descriptors via `SCM_RIGHTS` for `FDSTORE=1` (descriptor store survives restarts); `SystemdNotifierExt::store_fds(name, $list[i32])` wraps it. Maximum payload `4096` bytes; larger -> `ERR_DAEMON_NOTIFY_SEND_FAILED`.
- If `NOTIFY_SOCKET` is a relative path or malformed -> `ERR_DAEMON_NOTIFY_SOCKET_MISSING`; unset -> `is_supported() == false` and `notify` returns `Ok(false)`.
- `Type=notify-reload` (systemd >= 253): `Reloading` -> `Ready` pair brackets a reload, ack'd by the manager.

## 3.2 Socket activation (`sd_listen_fds` protocol)

```vetra
$struct: ActivatedFd { i32 fd; string name; SocketKind kind; }
$enum: SocketKind { Stream, Datagram, SeqPacket, Listening, Fifo, Special }

$fn:"listen_fds"(bool unset_env) -> Result[$list[ActivatedFd], DaemonError];       # COMPUTE: validates LISTEN_PID == getpid(), LISTEN_FDS=n, names from LISTEN_FDNAMES; fds start at 3
$fn:"is_socket_unix"(i32 fd, SocketKind kind, string path_or_empty) -> bool;       # sd_is_socket_unix
$fn:"is_socket_inet"(i32 fd, SocketKind kind, u16 port) -> bool;                  # sd_is_socket_inet
```

- `LISTEN_PID` mismatch (inherited by a grandchild) -> `ERR_DAEMON_SOCKET_ACTIVATION_INVALID`. All returned descriptors have `FD_CLOEXEC` set (`sd_listen_fds` leaves them inheritable). With `unset_env = true` the variables are removed so children do not misread them. launchd equivalent: `launch_activate_socket(name)` is mapped by the same function on macOS.

---

# 4. SIGNAL BUS DISPATCH & PRIVILEGE DROPPING ($std::daemon::signals)

```vetra
$class: "SignalBusDispatcher" {
    $fn:"on_reload"(fn() -> $void reload_callback) -> Result[$void, DaemonError];     # Traps SIGHUP (COMPUTE: registration only)
    $fn:"on_terminate"(fn() -> $void drain_callback) -> Result[$void, DaemonError];   # Traps SIGTERM / SIGINT
    $fn:"drop_privileges"(ProcessIdentity target_user) -> Result[$void, DaemonError]; # COMPUTE
}

$class: "DaemonSupervisor" {
    $field: DaemonConfig config;
    $field: Option[PidLock] pid_lock;
    $field: SystemdNotifier notifier;

    $fn:"new"(DaemonConfig config) -> DaemonSupervisor;
    $fn:"daemonize"() -> $handle[Result[$void, DaemonError]];  # ASYNC: re-exec detach, Section 2.1
    $fn:"run_supervised"(fn() -> $void worker_routine) -> $handle[Result[$void, DaemonError]]; # ASYNC: runs worker_routine as a $routine, drives the lifecycle FSM, completes on drain
}
```

- Callbacks run as **bottom halves** on the dedicated signal-bus `$routine`, never in signal context; they may allocate, lock and await. A callback that has not returned within `WATCHDOG_USEC / 2` triggers `ERR_DAEMON_WATCHDOG_MISSED` (logged, the watchdog loop keeps kicking from its own routine, so a slow reload does not kill the service).
- A second `SIGTERM`/`SIGINT` while draining escalates: the first starts the graceful drain, the second skips the remaining grace period and exits `143`; a third exits immediately (`_exit(143)`).
- Privilege drop order is fixed: `setgroups` -> `setgid` -> `setuid` -> verify (`setuid(0)` must now fail) -> `PR_SET_NO_NEW_PRIVS` if requested. Capabilities retained through `PrivilegeDropPolicy::keep_caps` are re-applied into the ambient set after `setuid`.

---

# 5. FORMAL STATE MACHINE: DAEMON LIFECYCLE MODEL ($stmac)

The lifecycle of a supervised background service is governed by **`daemon_lifecycle_fsm`**.
- **Strict Invariant**: In all state machine models, **every individual state MUST strictly be defined as an individual `$struct`**.

```vetra
# Definition of individual state structs
$struct: $state_daemon_unconfigured {
    $id: 0;
    $name: "DAEMON_UNCONFIGURED";
    $desc: "Parameters loaded; process attached to parent controlling terminal";
}

$struct: $state_daemon_detached {
    $id: 1;
    $name: "DAEMON_DETACHED";
    $desc: "Session detached via setsid; stdio closed; PID file locked exclusively";
}

$struct: $state_daemon_running {
    $id: 2;
    $name: "DAEMON_RUNNING";
    $desc: "Ready signal emitted; service operational; watchdog heartbeat active";
}

$struct: $state_daemon_reloading {
    $id: 3;
    $name: "DAEMON_RELOADING";
    $desc: "SIGHUP received; reloading configuration files without process restart";
}

$struct: $state_daemon_draining {
    $id: 4;
    $name: "DAEMON_DRAINING";
    $desc: "SIGTERM received; stopping ingress; completing pending worker tasks";
}

$struct: $state_daemon_stopped {
    $id: 5;
    $name: "DAEMON_STOPPED";
    $desc: "Clean exit complete; PID file unlinked; stopping notification sent";
}

# State machine declaration
$stmac: ($name <- "daemon_lifecycle_fsm"; $model <- "daemon-supervisor") {
    $current_state: &$state_daemon_unconfigured;

    $transition: ($from <- &$state_daemon_unconfigured, $to <- &$state_daemon_detached, $guard <- (detach_successful == true)) {
        $current_state <- &$state_daemon_detached;
    }

    $transition: ($from <- &$state_daemon_detached, $to <- &$state_daemon_running, $guard <- (ready_emitted == true)) {
        $current_state <- &$state_daemon_running;
    }

    $transition: ($from <- &$state_daemon_running, $to <- &$state_daemon_reloading, $guard <- (sighup_received == true)) {
        $current_state <- &$state_daemon_reloading;
    }

    $transition: ($from <- &$state_daemon_reloading, $to <- &$state_daemon_running, $guard <- (reload_complete == true)) {
        $current_state <- &$state_daemon_running;
    }

    $transition: ($from <- &$state_daemon_running, $to <- &$state_daemon_draining, $guard <- (sigterm_received == true)) {
        $current_state <- &$state_daemon_draining;
    }

    $transition: ($from <- &$state_daemon_draining, $to <- &$state_daemon_stopped, $guard <- (drain_complete == true)) {
        $current_state <- &$state_daemon_stopped;
    }
}
```

## 5.1 Transition effects and notifications

| Transition | Effect | Notification | Failure behaviour |
| :--- | :--- | :--- | :--- |
| `unconfigured -> detached` | Section 2.1 steps 3-6 | none | `ERR_DAEMON_*` returned from `daemonize`; state unchanged |
| `detached -> running` | worker `$routine` started, control socket bound, watchdog loop started | `READY=1`, `STATUS=running` | worker spawn failure -> `Stopping` then exit `1` |
| `running -> reloading` | callback executes; *candidate* config validated before swap | `RELOADING=1`, `MONOTONIC_USEC` | invalid config: stay on old config, `ERR_DAEMON_RELOAD_FAILED` logged, return to `running` (`READY=1`, `STATUS=reload failed`) |
| `running -> draining` | ingress quiesced, drain guard started (Section 6) | `STOPPING=1`, `EXTEND_TIMEOUT_USEC=grace` | drain timeout -> `ERR_DAEMON_DRAIN_TIMEOUT`, forced stop |
| `draining -> stopped` | checkpoint written, PID file unlinked (after unlock-owner check), sinks flushed | final `STATUS=` | exit code per `Termination` (0 clean, 1 failure, 143 on forced escalation) |

An illegal event for the current state (for example `SIGHUP` while `draining`) is ignored and counted in `DaemonStatusSnapshot.ignored_events`; it never produces `ERR_DAEMON_ILLEGAL_STATE` unless the caller invokes the FSM API directly.

---

# 6. GRACEFUL ROUTINE POOL & TRAFFIC-CONTROLLER DRAINING

On `SIGTERM` shutdown or zero-downtime `SIGHUP` hot reload, `$std::daemon` coordinates orderly draining across every active `$worker_pool`, `$routine`, `$micro_routine`, `$nano_routine`, and `$rob` pipeline stage:

1. **Ingress Quiesce**: Signals `$tc` to close ingress `$chan` producers and assert `$stall` on frontend `IF` stages.
2. **In-Flight ROB & Worker Drain**: Waits with a bounded deadline (`WorkerPoolDrainGuard`) until active `$rob` entries commit in order and `$worker_pool` Chase-Lev deques hit zero.
3. **Checkpoint Snapshot**: Serializes remaining `$micro_frame` continuations and unprocessed channel records via `RoutineCheckpointSnapshot` before process handoff.

```vetra
$struct: RoutineCheckpointSnapshot {
    $drained_routines: uint64;
    $pending_chan_items: uint64;
    $checkpoint_path: string;
}

$class: "WorkerPoolDrainGuard" {
    $field: uint32 grace_timeout_ms;
    $fn:"drain_all_workers"(string pool_name) -> $handle[Result[RoutineCheckpointSnapshot, DaemonError]] {
        # ASYNC: parks until the pool is empty, the grace deadline passes (ERR_DAEMON_DRAIN_TIMEOUT)
        # or the checkpoint cannot be written (ERR_DAEMON_CHECKPOINT_FAILED).
        $ret $cslf.drain_impl(pool_name);
    }
}
```

The checkpoint file is written with `$std::fs::atomic_write` (temp file + `rename`, directory fsync: the single storage durability gate) to `/run/<service>/worker_checkpoint.bin` (`RuntimeDirectory`), mode `0600`. On restart `DaemonSupervisor` finds it via `RuntimeDirectory` and hands it to the worker's `restore_from(path)`.

```vetra
$pl: ($name <- "daemon_sighup_drain_pipeline"; $pipelining <- "serial"; $parallelism <- "SISE") {
    $stage: "quiesce_ingress" { $micro_routine: "close_accept_sockets"() -> $void {} }
    $stage: "drain_workers"   { $routine: "await_rob_and_pool_drain"() -> $void {} }
}
```

---

# 7. CHILD SUPERVISION TREES ($std::daemon::supervise)

A daemon that owns child *processes* (not routines) uses `ChildSupervisor`, the process-level counterpart of the routine supervision trees in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) Section 6.4 (OTP/Akka vocabulary: `one_for_one`, `one_for_all`, `rest_for_one`, `escalate`).

```vetra
$enum: RestartStrategy { OneForOne, OneForAll, RestForOne, Escalate }
$enum: RestartPolicy { Permanent, Transient, Temporary }          # always / only on failure / never (OTP)

$struct: ChildSpec {
    string name;
    Command command;                                             # $std::process::Command
    RestartPolicy restart <- RestartPolicy.Permanent;
    u32 shutdown_grace_ms <- 10000;                               # SIGTERM, then SIGKILL after this
    Option[ProbeSpec] readiness;                                  # exec/tcp/unix probe; child is 'up' only after it passes
    Option[ProbeSpec] liveness;
    u64 backoff_initial_ms <- 100;                                # exponential backoff 100ms .. backoff_max_ms
    u64 backoff_max_ms <- 30000;
    f64 backoff_jitter <- 0.2;                                    # +/-20 %
}

$struct: ProbeSpec { ProbeKind kind; string target; u32 interval_ms; u32 timeout_ms; u32 failure_threshold; }
$enum: ProbeKind { Exec, Tcp, UnixSocket, Http }

$struct: SupervisorSpec {
    RestartStrategy strategy <- RestartStrategy.OneForOne;
    u32 max_restarts <- 5;                                        # intensity within `period_ms`, same defaults as the routine supervisor
    u32 period_ms <- 10000;
    $list[ChildSpec] children;
}

$class: "ChildSupervisor" {
    $fn:"new"(SupervisorSpec spec) -> ChildSupervisor;                                            # COMPUTE
    $fn:"run"() -> $handle[Result[$void, DaemonError]];                                  # ASYNC: starts children in order, restarts per policy; completes on stop or ERR_DAEMON_RESTART_BUDGET_EXHAUSTED
    $fn:"stop_all"() -> $handle[Result[$void, DaemonError]];                             # ASYNC: reverse start order, SIGTERM then SIGKILL after grace
    $fn:"restart_child"(string name) -> $handle[Result[$void, DaemonError]];           # ASYNC
    $fn:"status"() -> $list[ChildStatus];                                                    # COMPUTE
}

$struct: ChildStatus { string name; Option[u32] pid; u32 restarts; Option[ExitStatus] last_exit; ChildHealth health; u64 uptime_ms; }
$enum: ChildHealth { Starting, Healthy, Unhealthy, BackingOff, Stopped }
```

- **Restart intensity**: if more than `max_restarts` restarts happen within `period_ms`, the supervisor stops all children, emits `Stopping` and completes with `ERR_DAEMON_RESTART_BUDGET_EXHAUSTED` (the parent decides: `Escalate` re-raises to the enclosing supervisor; at the root the process exits `101`, matching the routine supervisor).
- `Transient` children restart only on non-zero exit or signal death; `Temporary` never restart. `OneForAll` restarts every sibling in start order after stopping them in reverse; `RestForOne` restarts the failed child and those started after it.
- Zombies are impossible: children are tracked by pidfd ([`std-process-library.md`](std-process-library.md) Section 1.2) and reaped on exit. `PR_SET_CHILD_SUBREAPER` is enabled so grandchildren orphaned by a crashing child are reparented to the daemon and reaped (and killed on `stop_all` through the child's process group).
- Child stdout/stderr are forwarded line-by-line to the daemon's `LogSink` tagged with the child name (journald field `SYSLOG_IDENTIFIER=<name>`).

---

# 8. LOGGING SINKS ($std::daemon::log)

```vetra
$enum: StdioTarget {
    DevNull,
    Syslog(string),
    Journald,
    FileAppend(string)
}

$enum: LogLevel { Emerg, Alert, Crit, Err, Warning, Notice, Info, Debug }   # RFC 5424 severities 0..7, same numbers as journald PRIORITY=

$class: "JournalSink" {
    $fn:"new"(string identifier) -> Result[JournalSink, DaemonError];                                                # COMPUTE: connects /run/systemd/journal/socket (SOCK_DGRAM)
    $fn:"log"(LogLevel level, string message, $dict[string, string] fields) -> Result[$void, DaemonError];           # COMPUTE: one datagram; fields uppercase [A-Z0-9_]; binary-safe encoding for values containing '\n'
    $fn:"flush"() -> $handle[Result[$void, DaemonError]];                                                            # ASYNC
}

$class: "SyslogSink" {
    $fn:"new"(string ident, SyslogFacility facility, SyslogTransport transport) -> Result[SyslogSink, DaemonError];   # RFC 5424 over /dev/log (unix dgram), UDP 514 or TCP 6514 (TLS)
    $fn:"log"(LogLevel level, string message) -> Result[$void, DaemonError];
}

$class: "RotatingFileSink" {
    $fn:"new"(string path, u64 max_bytes, u32 keep) -> Result[RotatingFileSink, DaemonError];
    $fn:"reopen"() -> $handle[Result[$void, DaemonError]];                                                           # ASYNC: SIGUSR1 handler target (logrotate `copytruncate`-free flow)
}
```

- The journald native protocol datagram is `FIELD=value\n` lines; values with newlines use the length-prefixed binary form (`FIELD\n<u64 LE length><bytes>\n`); datagrams larger than the socket buffer (`~200 KiB`) are sent through a sealed `memfd` with `SCM_RIGHTS`. `PRIORITY`, `MESSAGE`, `SYSLOG_IDENTIFIER`, `CODE_FILE`, `CODE_LINE` and `CODE_FUNC` are always set by `log`.
- `StdioTarget::Journald` connects stdout/stderr through `sd_journal_stream_fd` equivalent (`/run/systemd/journal/stdout`), preserving the line framing and level prefix `<N>`.
- `LogLevel` numbers are shared with [`std-firmware-library.md`](std-firmware-library.md) (`FwLogLevel`) so firmware and daemon logs merge in one stream.

---

# 9. EXPORT DECLARATIONS ($export)

Public APIs conforming to the 22-category taxonomy. This is the single authoritative `$export` block of the library:

```vetra
$export: {
    $obj: {
        PidLock,
        PidLockExt,
        SystemdNotifier,
        SystemdNotifierExt,
        SignalBusDispatcher,
        SignalBusDispatcherExt,
        DaemonSupervisor,
        DaemonControlSocket,
        WorkerPoolDrainGuard,
        ChildSupervisor,
        JournalSink,
        SyslogSink,
        RotatingFileSink
    };
    $struct: {
        ProcessIdentity,
        DaemonConfig,
        PrivilegeDropPolicy,
        DaemonStatusSnapshot,
        ActivatedFd,
        ChildSpec,
        ProbeSpec,
        SupervisorSpec,
        ChildStatus,
        $state_daemon_unconfigured,
        $state_daemon_detached,
        $state_daemon_running,
        $state_daemon_reloading,
        $state_daemon_draining,
        $state_daemon_stopped,
        RoutineCheckpointSnapshot
    };
    $enum: {
        ServiceNotification,
        StdioTarget,
        WatchdogMode,
        SocketKind,
        RestartStrategy,
        RestartPolicy,
        ProbeKind,
        ChildHealth,
        LogLevel,
        DaemonError
    };
    $fn: {
        listen_fds,
        is_socket_unix,
        is_socket_inet,
        daemon_error_message,
        daemon_error_is_retryable
    };
    $stmac: {
        daemon_lifecycle_fsm
    };
    $pl: {
        daemon_sighup_drain_pipeline
    }
}
```

---

# 10. PRACTICAL EXAMPLES

## 10.1 Production Service Daemonization with Watchdog
```vetra
at $env:$path::$default <- "std.daemon" get { "DaemonSupervisor", "DaemonConfig", "ProcessIdentity", "DaemonError" }

$async $fn:"start_system_service"() -> Result[$void, DaemonError] {
    $var: DaemonConfig cfg <- DaemonConfig(
        service_name: "cluster-telemetry-daemon",
        working_directory: "/var/lib/telemetry",
        pid_file_path: "/run/telemetry.pid",
        redirect_stdio_to_null: true,
        umask_value: 0o027,
        drop_privileges_to: Some(ProcessIdentity(uid: 1001, gid: 1001, supplementary_gids: []))
    );

    $var: DaemonSupervisor supervisor <- DaemonSupervisor.new(cfg);
    await supervisor.daemonize()?;                       # ASYNC: re-exec detach; returns in the child once Ready is possible
    await supervisor.run_supervised($lambda: $std::io::println("Service running in background."))?;   # main daemon service loop
    $ret Ok(());
}
```

## 10.2 SIGHUP Reload, Watchdog & Control Socket Loop
```vetra
at $env:$path::$default <- "std.daemon" get {
    "DaemonSupervisor", "SystemdNotifier", "SystemdNotifierExt",
    "SignalBusDispatcher", "DaemonControlSocket", "ServiceNotification", "DaemonError"
}

$async $fn:"run_managed_service"(DaemonSupervisor sup) -> Result[$void, DaemonError] {
    $var: SystemdNotifier notifier <- SystemdNotifier.new();
    SignalBusDispatcher.on_reload($lambda: notifier.notify(ServiceNotification.Reloading); notifier.notify(ServiceNotification.Ready))?;   # reload config atomically between the two notifications

    $var: DaemonControlSocket ctl <- DaemonControlSocket.bind("/run/telemetry.sock", 0o660)?;
    notifier.notify(ServiceNotification.Ready)?;
    $var: $handle[Result[$void, DaemonError]] wd <- notifier.start_watchdog_loop(5000);   # ASYNC routine

    $loop {
        $match (await ctl.accept_command(1000)) {
            Ok(Some(cmd)) => {
                $if (cmd == "stop") { $break; }
            },
            Ok(None) => {},
            Err(_) => { $break; }
        }
    }
    notifier.notify(ServiceNotification.Stopping)?;
    ctl.close();
    $ret Ok(());
}
```

## 10.3 Socket-activated HTTP worker with a restart budget
```vetra
at $env:$path::$default <- "std.daemon" get { "listen_fds", "ChildSupervisor", "SupervisorSpec", "ChildSpec", "RestartStrategy", "RestartPolicy", "DaemonError" }
at $env:$path::$default <- "std.process" get { "Command" }

$async $fn:"main_supervisor"() -> Result[$void, DaemonError] {
    $var: $list[ActivatedFd] fds <- listen_fds(true)?;                      # inherited listening sockets (LISTEN_FDS)
    $var: Command worker <- Command.new("/usr/lib/telemetry/worker");
    $var: i32 i <- 0;
    for (f in fds) { worker.pass_fd(f.fd, 3 + i); i += 1; }                 # keep the fds across the children
    $var: SupervisorSpec spec <- SupervisorSpec {
        strategy: RestartStrategy.OneForOne,
        max_restarts: 5u,
        period_ms: 10000u,
        children: [ChildSpec { name: "http-worker", command: worker, restart: RestartPolicy.Permanent }]
    };
    $var: ChildSupervisor sup <- ChildSupervisor.new(spec);
    $ret await sup.run();                                                    # Err(ERR_DAEMON_RESTART_BUDGET_EXHAUSTED) when crash-looping
}
```

---

# 11. TYPED ERROR MODEL & EXTENDED SUPERVISION APIS

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `DaemonError` -> `@error_band("E10330..E10359")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

## 11.1 Typed `DaemonError` Enum & Helpers

```vetra
@error_band("E10330..E10359")
$enum: DaemonError : uint16 {
    ERR_DAEMON_DETACH_FAILED = 10330,        # re-exec spawn failed (legacy ErrForkFailed: EAGAIN, ENOMEM, ENOENT on current_exe)
    ERR_DAEMON_SETSID_FAILED = 10331,        # setsid() failed (already session leader) (legacy ErrSetsidFailed)
    ERR_DAEMON_PID_LOCK_HELD(u32),           # 10332: another instance holds flock() on PID file; carries owner PID (legacy ErrPidLockHeld)
    ERR_DAEMON_PID_FILE_IO = 10333,          # cannot create, read, or unlink PID file (legacy ErrPidFileIo)
    ERR_DAEMON_PRIVILEGE_DROP_FAILED = 10334, # setgid/setuid/setgroups/prctl(PR_SET_NO_NEW_PRIVS) failed (legacy ErrPrivilegeDropFailed)
    ERR_DAEMON_CAPABILITY_DROP_FAILED = 10335, # POSIX capability bounding set drop failed (legacy ErrCapabilityDropFailed)
    ERR_DAEMON_NOTIFY_SOCKET_MISSING = 10336, # NOTIFY_SOCKET env var present but invalid (legacy ErrNotifySocketMissing)
    ERR_DAEMON_NOTIFY_SEND_FAILED = 10337,   # sendmsg() on notify socket failed / payload invalid (legacy ErrNotifySendFailed)
    ERR_DAEMON_SIGNAL_MASK_FAILED = 10338,   # sigprocmask / signalfd registration failed (legacy ErrSignalMaskFailed)
    ERR_DAEMON_DRAIN_TIMEOUT = 10339,        # WorkerPoolDrainGuard exceeded grace_timeout_ms (legacy ErrDrainTimeout)
    ERR_DAEMON_CONTROL_SOCKET_BIND = 10340,  # admin UNIX socket / named pipe bind failed (legacy ErrControlSocketBind)
    ERR_DAEMON_NOT_SUPPORTED = 10341,        # feature unsupported on current host OS (legacy ErrNotSupported)
    ERR_DAEMON_INVALID_CONFIG = 10342,       # empty service_name, invalid umask, or bad path (legacy ErrInvalidConfig)
    ERR_DAEMON_READINESS_TIMEOUT = 10343,    # detach parent saw no readiness byte within ready_timeout_ms
    ERR_DAEMON_CHILD_EXITED_EARLY = 10344,   # detached child died before Ready
    ERR_DAEMON_WATCHDOG_MISSED = 10345,      # a callback or loop overran WATCHDOG_USEC/2
    ERR_DAEMON_SOCKET_ACTIVATION_INVALID = 10346, # LISTEN_PID mismatch / LISTEN_FDS out of range
    ERR_DAEMON_CONTROL_AUTH_DENIED = 10347,  # SO_PEERCRED uid/gid not allowed on control socket
    ERR_DAEMON_CONTROL_PROTOCOL = 10348,     # malformed control command or reply
    ERR_DAEMON_RELOAD_FAILED = 10349,        # candidate configuration rejected; old configuration kept
    ERR_DAEMON_CHECKPOINT_FAILED = 10350,    # RoutineCheckpointSnapshot could not be written
    ERR_DAEMON_ILLEGAL_STATE = 10351,        # lifecycle API called in a state that forbids it
    ERR_DAEMON_RESTART_BUDGET_EXHAUSTED = 10352, # ChildSupervisor exceeded max_restarts within period_ms
    ERR_DAEMON_CHILD_UNHEALTHY = 10353,      # liveness probe exceeded failure_threshold
    ERR_DAEMON_CHROOT_FAILED = 10354,        # chroot_to_working_dir failed
    ERR_DAEMON_LOG_SINK_FAILED = 10355,      # journald/syslog/file sink write failed
    ERR_DAEMON_RESOURCE_LIMIT = 10356,       # RLIMIT / pids.max prevented a child start
    ERR_DAEMON_CANCELLED = 10357,            # handle dropped / CancelToken fired
    ERR_DAEMON_SPAWN_FAILED(i32),            # 10358: child Command spawn errno
    ERR_DAEMON_IO_ERRNO(i32)                 # 10359: any other errno (payload)
}

$fn:"daemon_error_message"(DaemonError err) -> string;
$fn:"daemon_error_is_retryable"(DaemonError err) -> bool;      # true for NOTIFY_SEND_FAILED, DRAIN_TIMEOUT, RESOURCE_LIMIT, PID_LOCK_HELD (rolling restart)
```

`ErrXxx` legacy names are accepted as aliases for one migration cycle.

## 11.2 Extended PID Lock, Privilege Drop, Watchdog & Control Socket APIs

```vetra
$enum: WatchdogMode {
    Disabled,
    AutoFromEnv,                # Reads WATCHDOG_USEC (and WATCHDOG_PID) and kicks at interval / 2
    FixedIntervalMs(u64)
}

$struct: PrivilegeDropPolicy {
    ProcessIdentity identity;
    bool keep_caps_net_bind_service;    # Retain CAP_NET_BIND_SERVICE across setuid (ambient set)
    bool set_no_new_privs;              # prctl(PR_SET_NO_NEW_PRIVS, 1)
    bool chroot_to_working_dir;
    bool chown_runtime_dir <- true;     # /run/<service> handed to the post-drop identity
    $list[string] keep_caps;            # additional capability names (CAP_SYS_NICE ...) kept in the ambient set
}

$struct: DaemonStatusSnapshot {
    u32 pid;
    u64 uptime_ms;
    u64 reload_count;
    u64 active_workers;
    bool watchdog_healthy;
    u64 ignored_events;
    DaemonStateName state;
}

$enum: DaemonStateName { Unconfigured, Detached, Running, Reloading, Draining, Stopped }

$class: "PidLockExt" {
    $fn:"try_acquire_stale_safe"(string file_path) -> Result[PidLock, DaemonError]; # COMPUTE: verifies start-time of the recorded pid before declaring the lock stale
    $fn:"write_pid_atomic"(u32 pid) -> Result[$void, DaemonError]; # temp file + rename within the same directory
    $fn:"is_held"() -> bool;
}

$class: "SystemdNotifierExt" {
    $fn:"notify_errno"(i32 errno_val) -> Result[bool, DaemonError];          # Emits ERRNO=<n>
    $fn:"notify_main_pid"(u32 pid) -> Result[bool, DaemonError];             # Emits MAINPID=<pid>
    $fn:"notify_reloading_monotonic"(u64 mono_usec) -> Result[bool, DaemonError]; # systemd v253+ MONOTONIC_USEC=
    $fn:"extend_timeout"(u64 usec) -> Result[bool, DaemonError];              # EXTEND_TIMEOUT_USEC= (slow start/stop)
    $fn:"store_fds"(string name, $list[i32] fds) -> Result[bool, DaemonError]; # FDSTORE=1 + SCM_RIGHTS
    $fn:"barrier"(u32 timeout_ms) -> $handle[Result[$void, DaemonError]];     # ASYNC: BARRIER=1 with a pipe; returns when the manager closed it (all prior messages processed)
    $fn:"stop_watchdog_loop"() -> $void;
    $fn:"watchdog_interval_ms"() -> Option[u64];                             # WATCHDOG_USEC/1000 when WATCHDOG_PID is unset or equals getpid()
}

$class: "SignalBusDispatcherExt" {
    $fn:"on_usr1"(fn() -> $void log_reopen_cb) -> Result[$void, DaemonError];
    $fn:"on_usr2"(fn() -> $void diag_dump_cb) -> Result[$void, DaemonError];
    $fn:"block_async_signals"() -> Result[$void, DaemonError]; # Blocks signals on worker threads so only the signal stream receives them
    $fn:"drop_privileges_with_policy"(PrivilegeDropPolicy policy) -> Result[$void, DaemonError];
}

$class: "DaemonControlSocket" {
    $fn:"bind"(string socket_path, u32 mode_octal) -> Result[DaemonControlSocket, DaemonError];                   # COMPUTE
    $fn:"allow_peers"($list[u32] uids, $list[u32] gids) -> $void;                  # SO_PEERCRED allow-list; default = daemon's own uid + root
    $fn:"accept_command"(u32 timeout_ms) -> $handle[Result[Option[string], DaemonError]]; # ASYNC
    $fn:"reply_status"(DaemonStatusSnapshot status) -> Result[$void, DaemonError];
    $fn:"close"() -> $void;
}
```

**Edge cases**:
- `PidLock::acquire` uses `O_CREAT | O_RDWR | O_CLOEXEC` and non-blocking `flock(LOCK_EX | LOCK_NB)`: a second instance immediately receives `ERR_DAEMON_PID_LOCK_HELD(owner_pid)` rather than blocking. Never unlink the PID file *before* releasing the lock, or a racing starter can acquire a new inode.
- `drop_privileges_with_policy` MUST drop supplementary groups (`setgroups`), then `setgid`, then `setuid` in that strict order; calling `setuid` first loses permission to call `setgid`.
- On Windows, `daemonize()` returns `ERR_DAEMON_NOT_SUPPORTED` when invoked from an interactive console; use `DaemonSupervisor` with the Windows SCM adapter in [`$std::devtools::sysdev`](../devtools/base/std-devtools-sysdev-library.md).
- `SIGHUP` reload callbacks run on the dedicated signal-bus `$routine`; they must not block the watchdog loop beyond `WATCHDOG_USEC / 2`.
- The control socket verifies `SO_PEERCRED`; a peer outside the allow-list gets `ERR_DAEMON_CONTROL_AUTH_DENIED` and the connection is closed without reading its command. Commands are single-line UTF-8 (`status`, `reload`, `stop`, `dump`); replies are one JSON line.
- `WatchdogMode::AutoFromEnv` honours `WATCHDOG_PID`: if it is set and differs from `getpid()` (inherited by a child) the watchdog is disabled in this process.

---

# 12. THREAD-SAFETY, OWNERSHIP & COMPLEXITY SUMMARY

| Type | Send | Sync | Ownership | Time Complexity |
| :--- | :-: | :-: | :--- | :--- |
| `PidLock` | yes | no | Owns `lock_fd` (`Drop` closes & unlinks) | `O(1)` syscall |
| `SystemdNotifier` | yes | yes (atomic socket send) | Borrows/owns `SOCK_DGRAM` fd | `O(1)` per datagram (`<= 4 KiB`) |
| `SignalBusDispatcher` | yes | yes (mutex-guarded handler table) | Process-global signal mask | `O(1)` dispatch |
| `DaemonSupervisor` | yes | no | Owns `PidLock` + `SystemdNotifier` | `O(1)` transitions |
| `WorkerPoolDrainGuard` | yes | no | Borrows `$worker_pool` handle | `O(W)` where `W` = active workers |
| `DaemonControlSocket` | yes | no | Owns UNIX socket / named pipe fd | `O(1)` per command |
| `ChildSupervisor` | yes | no | Owns every child `ChildProcess` | `O(C)` per restart round (`C` children), `O(1)` per exit event |
| `JournalSink` / `SyslogSink` / `RotatingFileSink` | yes | yes (single datagram / serialised append) | Owns fd | `O(n)` message bytes |

Memory ownership: `DaemonConfig` and `ProcessIdentity` own their strings and `supplementary_gids` lists; `RoutineCheckpointSnapshot` owns its serialized checkpoint path string and writes atomically via temp-file + `rename()`.

---

# 13. EQUIVALENT FEATURES IN OTHER STANDARD LIBRARIES (MIGRATION TABLES)

| Capability | C (POSIX/Linux) | C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Double-fork daemonize | `fork()` + `setsid()` / `daemon(3)` | none in STL | `python-daemon` (PEP 3143, 3rd party) | `daemonize` crate | Apache Commons Daemon (`Daemon`, `jsvc`) | `DaemonSupervisor::daemonize` (re-exec detach; no `fork`) |
| PID file lock | `flock()` / `fcntl(F_SETLK)` | none | `fcntl.flock`, `pidlockfile` | `nix::fcntl::flock` / `pidlock` | `FileChannel.tryLock` | `PidLock::acquire` |
| Service readiness | `sd_notify(3)` (`libsystemd`) | none | `sdnotify` (3rd party) | `sd-notify` crate | none | `SystemdNotifier::notify` |
| Watchdog | `sd_watchdog_enabled(3)` | none | `systemd.daemon.notify("WATCHDOG=1")` | `sd-notify` watchdog | none | `start_watchdog_loop`, `WatchdogMode` |
| Socket activation | `sd_listen_fds(3)`, `launch_activate_socket` | none | `systemd.daemon.listen_fds` | `listenfd` / `sd-listen-fds` crates | `System.inheritedChannel()` | `listen_fds` |
| Signal handling | `sigaction` / `signalfd` | `std::signal` | `signal` module | `signal-hook` / `tokio::signal` | `sun.misc.Signal`, shutdown hook | `SignalBusDispatcher` |
| Privilege drop | `setgroups` + `setgid` + `setuid` + `capset` | none | `os.setgid` / `os.setuid` | `nix::unistd`, `caps` crate | none | `drop_privileges_with_policy` |
| Graceful drain | Custom pipe + `pthread_join` | `std::stop_token` | `asyncio` shutdown | `tokio_util::CancellationToken` | `ExecutorService.awaitTermination` | `WorkerPoolDrainGuard` |
| Process supervision tree | `supervisord`, `s6`, `runit` (external) | none | `supervisor`, `circus` (external) | `bastion` | none (Akka/OTP external) | `ChildSupervisor` |
| Logging to journald / syslog | `sd_journal_send`, `syslog(3)` | none | `logging.handlers.SysLogHandler`, `systemd.journal` | `tracing-journald`, `syslog` crate | `java.util.logging.SocketHandler`, Log4j `SyslogAppender` | `JournalSink`, `SyslogSink` |
| Log rotation reopen | `SIGUSR1` + `freopen` | none | `WatchedFileHandler` | `file-rotate` | Logback `RollingFileAppender` | `RotatingFileSink::reopen` |
| Windows service | `StartServiceCtrlDispatcher` | none | `pywin32` | `windows-service` crate | Procrun / WinSW | SCM adapter in `$std::devtools::sysdev` |

---

# 14. PERFORMANCE & PLATFORM NOTES

- **Linux**: `SystemdNotifier` sends `SOCK_DGRAM` over `AF_UNIX` (`NOTIFY_SOCKET`, including abstract `@` sockets) with `MSG_NOSIGNAL` in `< 5 µs`. `DaemonControlSocket` supports `SO_PEERCRED` UID/GID verification.
- **macOS (`launchd`)**: `launchd` forbids double-forking for managed jobs; `DaemonSupervisor::daemonize()` detects `LAUNCHD_SOCKET` / `XPC_SERVICE_NAME` and stays in foreground while still acquiring `PidLock` and wiring `SignalBusDispatcher`. `listen_fds` uses `launch_activate_socket`.
- **Windows (SCM)**: Background services run under `StartServiceCtrlDispatcher`; `SystemdNotifier::is_supported()` returns `false` unless a compatible socket env var is injected. SCM control codes map to the signal bus: `SERVICE_CONTROL_STOP`/`SHUTDOWN` -> terminate, `SERVICE_CONTROL_PARAMCHANGE` -> reload, `SERVICE_CONTROL_INTERROGATE` -> status; `SetServiceStatus` is the Windows analogue of `STATUS=`/`READY=1` (`SERVICE_START_PENDING` -> `SERVICE_RUNNING`).
- **Watchdog margin**: Kick at `<= 0.5 * WATCHDOG_USEC` (default `interval_ms = watchdog_usec / 2000`) to tolerate scheduler jitter without false `SIGABRT` kills from `systemd`. The watchdog loop runs as a `$nano_routine`-class task with `@tc_priority(p0)` so a saturated `$worker_pool` cannot starve it.
- **Startup cost**: re-exec detach adds one `execve` of the current binary (`~0.3–1 ms` plus image mapping); the parent exits as soon as the readiness byte arrives, so `systemctl start` latency is `max(init time) + ~1 ms`.
- **Restart backoff**: delay = `min(backoff_max_ms, backoff_initial_ms * 2^k) * (1 ± backoff_jitter)` where `k` counts consecutive failures; the counter resets after `4 * backoff_max_ms` of healthy uptime.
- **Determinism**: the supervisor's restart schedule is deterministic given a seeded jitter source (`ChildSupervisor::with_seed(u64)`), which the chaos harness in `$std::devtools::sysdev` uses.

---

# 15. TESTING & BENCHMARK GUIDANCE

- Run daemon integration tests without root by overriding `pid_file_path` to a temp directory and setting `NOTIFY_SOCKET` to a bound `AF_UNIX` `SOCK_DGRAM` test socket; assert exact `READY=1`, `RELOADING=1`, `WATCHDOG=1`, `STOPPING=1` payloads.
- Mandatory test matrix: (1) concurrent `PidLock::acquire` race between 2 processes, (2) stale PID file recovery, (3) `SIGHUP` reload under active `$worker_pool` load, (4) `SIGTERM` drain completing before `grace_timeout_ms` vs. `ERR_DAEMON_DRAIN_TIMEOUT`, (5) `DaemonControlSocket` status query and unauthorized peer, (6) detach readiness: child dies before `Ready` -> `ERR_DAEMON_CHILD_EXITED_EARLY`, (7) socket activation with wrong `LISTEN_PID`, (8) crash-looping child exhausts the restart budget, (9) second `SIGTERM` escalation, (10) `RELOADING=1` always followed by `READY=1` even when the reload fails.
- Use [`$std::devtools::sysdev`](../devtools/base/std-devtools-sysdev-library.md) watchdog starvation & graceful-drain chaos harness in CI.
- Benchmark `WorkerPoolDrainGuard::drain_all_workers` latency across `100`, `10_000`, and `100_000` in-flight `$micro_routine` items.

```vetra
$test: "pid_lock_second_acquire_fails_fast" {
    $var: string path <- "/tmp/vetra_test_daemon.pid";
    $var: PidLock a <- PidLock.acquire(path).unwrap();
    $match (PidLock.acquire(path)) {
        Err(DaemonError::ERR_DAEMON_PID_LOCK_HELD(pid)) => { assert_eq(pid, $std::process::ProcessInfoApi.current_id().pid); },
        other => { $panic("expected PID_LOCK_HELD, got {other}"); }
    }
    a.release();
}

$test: "listen_fds_rejects_foreign_listen_pid" {
    c_setenv("LISTEN_PID", "1", true);                      # not us
    c_setenv("LISTEN_FDS", "1", true);
    assert_eq(listen_fds(true), Err(DaemonError::ERR_DAEMON_SOCKET_ACTIVATION_INVALID));
}

$test: "reload_failure_keeps_old_config_and_reports_ready" {
    $var: FakeNotifySocket sock <- FakeNotifySocket.bind_temp();
    $var: DaemonHarness h <- DaemonHarness.start_with_notify(sock.path());
    h.write_config("invalid = = =");
    h.send_sighup();
    assert_eq(sock.next_messages(2u).await_blocking_in_test(), ["RELOADING=1", "READY=1"]);
    assert_eq(h.status().reload_count, 0u64);                # failed reload is not counted
}

$bench: "journal_sink_log_small"(iterations: 100, warmup: 10) {
    $var: JournalSink j <- JournalSink.new("vetra-bench").unwrap();
    for (i in 0..100000) { black_box(j.log(LogLevel.Info, "tick", {"N": "1"})); }
}
```

## Container adapters

Records of this module that cross a process, node or storage boundary are encoded as unified value container values (`docs/conventions/unified-value-container-format.md`, section 15): one sequential struct per record, never an in memory dump. Part `container` of the module; statuses are the `ERR_VALUE_CONTAINER_*` band; seal and encrypt with the crypto facing `seal_value` and `encrypt_value` of `std/crypto/secure_transport` before transfer.

| Functions | Record | Layout |
| :--- | :--- | :--- |
| `daemon_container_control_message_encode` / `_decode` | record `control_message` | schema text `control_message`, version 1, then the fields in parameter order |
| `daemon_container_notify_message_encode` / `_decode` | record `notify_message` | schema text `notify_message`, version 1, then the fields in parameter order |
| `daemon_container_log_record_encode` / `_decode` | record `log_record` | schema text `log_record`, version 1, then the fields in parameter order |
