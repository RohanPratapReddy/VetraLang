# UNIVERSAL DAEMON SUPERVISION & PROCESS ORCHESTRATION LIBRARY ($std::daemon)

- **NOTE**: This specification defines the complete Universal Daemon Supervision & Process Orchestration Library (`$std::daemon`, aliased as `$std::sys::daemon`). It provides background process detachment, exclusive PID file locking, systemd-notify watchdog heartbeats, signal bus traps, privilege dropping, and supervisor lifecycle state management. For daemon development tools (`systemd`/SCM/`launchd`/`seccomp` generators, live control-socket inspector, dry-run config linter, watchdog chaos harness), see [`$std::devtools::sysdev`](../devtools/std-devtools-sysdev-library.md); for distributed background job queues, durable workflows, and cron leases, see [`$std::backend::workers`](../backend/std-backend-workers-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$std::daemon` provides resilient process isolation, lifecycle management, and service notification:

| Sub-Namespace | Core Responsibilities | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$std::daemon::detach`** | Process detachment (double-fork / setsid), stdio redirection to `/dev/null` or journal | Host OS Process Table |
| **`$std::daemon::lock`** | Exclusive PID file advisory locking (`flock`/`fcntl`) preventing duplicate instances | Host Filesystem (`/run/*.pid`) |
| **`$std::daemon::notify`** | UNIX domain datagram notification protocol (`READY=1`, `WATCHDOG=1`, `STATUS=...`) | Host OS Datagram Sockets |
| **`$std::daemon::signals`**| Signal bus dispatch (`SIGHUP` reload, `SIGTERM` graceful drain), privilege dropping | Host OS Signal Handlers |

- **Signal & Custom Interrupt Bridge**: OS signal bus traps (`SIGHUP`/`SIGTERM`/`SIGINT`), watchdog notifications, and graceful-drain event loops bridge directly to `SoftIrqDispatcher`, `CustomInterrupt`, and `IsrErrorBridge` in [`$std::interrupts`](std-interrupts-library.md).

---

# 2. DAEMON DETACHMENT & PID LOCKING ($std::daemon::detach & lock)

Provides deterministic backgrounding and single-instance guarantee:

```vetra
$struct: ProcessIdentity {
    u32 uid;
    u32 gid;
    $list<u32>: supplementary_gids;
}

$struct: DaemonConfig {
    string service_name;
    string working_directory;
    string pid_file_path;
    bool redirect_stdio_to_null;
    u32 umask_value;
    Option<ProcessIdentity> drop_privileges_to;
}

$class: "PidLock" {
    $field: string lock_file_path;
    $field: i32 lock_fd;

    $fn:"acquire"(string file_path) -> Result[PidLock, string];
    $fn:"release"(&mut PidLock self) -> void;
    $fn:"read_owner_pid"() -> Option<u32>;
}
```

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
    $field: Option<string>: notify_socket_path;

    $fn:"new"() -> SystemdNotifier;
    $fn:"is_supported"() -> bool;
    $fn:"notify"(ServiceNotification notification) -> bool;
    $fn:"start_watchdog_loop"(u64 interval_ms) -> void;
}
```

---

# 4. SIGNAL BUS DISPATCH & PRIVILEGE DROPPING ($std::daemon::signals)

```vetra
$class: "SignalBusDispatcher" {
    $fn:"on_reload"(fn() -> void reload_callback) -> void; # Traps SIGHUP
    $fn:"on_terminate"(fn() -> void drain_callback) -> void; # Traps SIGTERM / SIGINT
    $fn:"drop_privileges"(ProcessIdentity target_user) -> Result[void, string];
}

$class: "DaemonSupervisor" {
    $field: DaemonConfig config;
    $field: Option<PidLock> pid_lock;
    $field: SystemdNotifier notifier;

    $fn:"new"(DaemonConfig config) -> DaemonSupervisor;
    $fn:"daemonize"(&mut DaemonSupervisor self) -> Result[void, string];
    $fn:"run_supervised"(fn() -> void worker_routine) -> void;
}
```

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
    $attr: grace_timeout_ms: uint32;
    $method: "drain_all_workers"(string pool_name) -> Result[RoutineCheckpointSnapshot, string] {
        $ret Ok(RoutineCheckpointSnapshot {
            $drained_routines: 0;
            $pending_chan_items: 0;
            $checkpoint_path: "/run/worker_checkpoint.bin";
        });
    }
}
```

---

```vetra
$pl: ($name <- "daemon_sighup_drain_pipeline"; $pipelining <- "serial"; $parallelism <- "SISE") {
    $stage: "quiesce_ingress" { $micro_routine: "close_accept_sockets"() -> void {} }
    $stage: "drain_workers"   { $routine: "await_rob_and_pool_drain"() -> void {} }
}
```

---

# 7. EXPORT DECLARATIONS ($export)

Public APIs conforming to the 22-category taxonomy:

```vetra
$export: {
    $obj: {
        PidLock,
        SystemdNotifier,
        SignalBusDispatcher,
        DaemonSupervisor,
        WorkerPoolDrainGuard
    };
    $struct: {
        ProcessIdentity,
        DaemonConfig,
        $state_daemon_unconfigured,
        $state_daemon_detached,
        $state_daemon_running,
        $state_daemon_reloading,
        $state_daemon_draining,
        $state_daemon_stopped,
        RoutineCheckpointSnapshot
    };
    $enum: {
        ServiceNotification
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

# 8. PRACTICAL INGESTION & USAGE EXAMPLES

## 1. Production Service Daemonization with Watchdog
```vetra
at $env:$path::$default <- "std.daemon" get { "DaemonSupervisor", "DaemonConfig", "ProcessIdentity" }

$fn:"start_system_service"() -> void {
    $var: DaemonConfig cfg <- DaemonConfig(
        service_name: "cluster-telemetry-daemon",
        working_directory: "/var/lib/telemetry",
        pid_file_path: "/run/telemetry.pid",
        redirect_stdio_to_null: true,
        umask_value: 0o027,
        drop_privileges_to: Some(ProcessIdentity(uid: 1001, gid: 1001, supplementary_gids: []))
    );

    $var: DaemonSupervisor supervisor <- DaemonSupervisor.new(cfg);
    $var: Result[void, string] res <- supervisor.daemonize();

    $match (res) {
        Ok(_) -> {
            supervisor.run_supervised(($fn() -> void {
                # Main daemon service loop
                $std::io::println("Service running in background.");
            }));
        },
        Err(err) -> $std::io::println("Failed to daemonize: {err}")
    }
}
```

---

# 9. TYPED ERROR MODEL & EXTENDED SUPERVISION APIS

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `DaemonError` -> `@error_band("E10330..E10359")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

## 1. Typed `DaemonError` Enum & Helpers

```vetra
@error_band("E10330..E10359")
$enum: DaemonError {
    ErrForkFailed,              # fork() / clone() failed (e.g. EAGAIN, ENOMEM)
    ErrSetsidFailed,            # setsid() failed (already session leader)
    ErrPidLockHeld(u32),        # Another instance holds flock() on PID file; carries owner PID
    ErrPidFileIo,               # Cannot create, read, or unlink PID file
    ErrPrivilegeDropFailed,     # setgid/setuid/setgroups/prctl(PR_SET_NO_NEW_PRIVS) failed
    ErrCapabilityDropFailed,    # POSIX capability bounding set drop failed
    ErrNotifySocketMissing,     # NOTIFY_SOCKET env var absent or invalid
    ErrNotifySendFailed,        # sendmsg() on notify socket failed
    ErrSignalMaskFailed,        # sigprocmask / signalfd registration failed
    ErrDrainTimeout,            # WorkerPoolDrainGuard exceeded grace_timeout_ms
    ErrControlSocketBind,       # Admin UNIX socket / named pipe bind failed
    ErrNotSupported,            # Feature unsupported on current host OS (e.g. fork on Windows)
    ErrInvalidConfig            # Empty service_name, invalid umask, or bad path
}

$fn:"daemon_error_message"(DaemonError err) -> string;
$fn:"daemon_error_is_retryable"(DaemonError err) -> bool;
```

## 2. Extended PID Lock, Privilege Drop, Watchdog & Control Socket APIs

```vetra
$enum: StdioTarget {
    DevNull,
    Syslog(string),
    Journald,
    FileAppend(string)
}

$enum: WatchdogMode {
    Disabled,
    AutoFromEnv,                # Reads WATCHDOG_USEC and kicks at interval / 2
    FixedIntervalMs(u64)
}

$struct: PrivilegeDropPolicy {
    ProcessIdentity identity;
    bool keep_caps_net_bind_service;    # Retain CAP_NET_BIND_SERVICE across setuid
    bool set_no_new_privs;              # prctl(PR_SET_NO_NEW_PRIVS, 1)
    bool chroot_to_working_dir;
}

$struct: DaemonStatusSnapshot {
    u32 pid;
    u64 uptime_ms;
    u64 reload_count;
    u64 active_workers;
    bool watchdog_healthy;
}

$class: "PidLockExt" {
    $fn:"try_acquire_stale_safe"(string file_path) -> Result[PidLock, DaemonError]; # Verifies /proc/<pid> liveness before failing
    $fn:"write_pid_atomic"(&mut PidLock self, u32 pid) -> Result[void, DaemonError];
    $fn:"is_held"(&PidLock self) -> bool;
}

$class: "SystemdNotifierExt" {
    $fn:"notify_errno"(i32 errno_val) -> bool;          # Emits ERRNO=<n>
    $fn:"notify_main_pid"(u32 pid) -> bool;             # Emits MAINPID=<pid>
    $fn:"notify_reloading_monotonic"(u64 mono_usec) -> bool; # systemd v253+ MONOTONIC_USEC=
    $fn:"stop_watchdog_loop"(&mut SystemdNotifier self) -> void;
    $fn:"watchdog_interval_ms"() -> Option<u64>;
}

$class: "SignalBusDispatcherExt" {
    $fn:"on_usr1"(fn() -> void log_reopen_cb) -> Result[void, DaemonError];
    $fn:"on_usr2"(fn() -> void diag_dump_cb) -> Result[void, DaemonError];
    $fn:"block_async_signals"() -> Result[void, DaemonError]; # Blocks signals on worker threads so only signalfd/bus receives them
    $fn:"drop_privileges_with_policy"(PrivilegeDropPolicy policy) -> Result[void, DaemonError];
}

$class: "DaemonControlSocket" {
    $fn:"bind"(string socket_path, u32 mode_octal) -> Result[DaemonControlSocket, DaemonError];
    $fn:"accept_command"(&mut DaemonControlSocket self, u32 timeout_ms) -> Result[Option<string>, DaemonError];
    $fn:"reply_status"(&mut DaemonControlSocket self, DaemonStatusSnapshot status) -> Result[void, DaemonError];
    $fn:"close"(&mut DaemonControlSocket self) -> void;
}
```

**Edge cases**:
- `PidLock.acquire` uses `O_CREAT | O_RDWR | O_CLOEXEC` and non-blocking `flock(LOCK_EX | LOCK_NB)`: a second instance immediately receives `ErrPidLockHeld(owner_pid)` rather than blocking. Never unlink the PID file *before* releasing the lock, or a racing starter can acquire a new inode.
- `drop_privileges_with_policy` MUST drop supplementary groups (`setgroups`), then `setgid`, then `setuid` in that strict order; calling `setuid` first loses permission to call `setgid`.
- On Windows, `daemonize()` returns `ErrNotSupported` when invoked from an interactive console; use `DaemonSupervisor` with the Windows SCM adapter in [`$std::devtools::sysdev`](../devtools/std-devtools-sysdev-library.md).
- `SIGHUP` reload callbacks run on the dedicated signal-bus `$routine`; they must not block the watchdog loop beyond `WATCHDOG_USEC / 2`.

---

# 10. THREAD-SAFETY, OWNERSHIP & COMPLEXITY SUMMARY

| Type | Send | Sync | Ownership | Time Complexity |
| :--- | :-: | :-: | :--- | :--- |
| `PidLock` | yes | no | Owns `lock_fd` (`Drop` closes & unlinks) | `O(1)` syscall |
| `SystemdNotifier` | yes | yes (atomic socket send) | Borrows/owns `SOCK_DGRAM` fd | `O(1)` per datagram (`<= 4 KiB`) |
| `SignalBusDispatcher` | yes | yes (mutex-guarded handler table) | Process-global signal mask | `O(1)` dispatch |
| `DaemonSupervisor` | yes | no | Owns `PidLock` + `SystemdNotifier` | `O(1)` transitions |
| `WorkerPoolDrainGuard` | yes | no | Borrows `$worker_pool` handle | `O(W)` where `W` = active workers |
| `DaemonControlSocket` | yes | no | Owns UNIX socket / named pipe fd | `O(1)` per command |

Memory ownership: `DaemonConfig` and `ProcessIdentity` own their strings and `supplementary_gids` lists; `RoutineCheckpointSnapshot` owns its serialized checkpoint path string and writes atomically via temp-file + `rename()`.

---

# 11. EQUIVALENT FEATURES IN OTHER STANDARD LIBRARIES

| Capability | C (POSIX/Linux) | C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Double-fork daemonize | `fork()` + `setsid()` / `daemon(3)` | none in STL | `python-daemon` (PEP 3143, 3rd party) | `daemonize` crate | Apache Commons Daemon | `DaemonSupervisor.daemonize` |
| PID file lock | `flock()` / `fcntl(F_SETLK)` | none | `fcntl.flock` | `nix::fcntl::flock` / `pidlock` | `FileChannel.tryLock` | `PidLock.acquire` |
| Service readiness | `sd_notify(3)` (`libsystemd`) | none | `sdnotify` (3rd party) | `sd-notify` crate | none | `SystemdNotifier.notify` |
| Signal handling | `sigaction` / `signalfd` | `std::signal` | `signal` module | `signal-hook` / `tokio::signal` | `sun.misc.Signal` | `SignalBusDispatcher` |
| Privilege drop | `setgroups` + `setgid` + `setuid` | none | `os.setgid` / `os.setuid` | `nix::unistd` | none | `drop_privileges_with_policy` |
| Graceful drain | Custom pipe + `pthread_join` | `std::stop_token` | `asyncio` shutdown | `tokio_util::CancellationToken` | `ExecutorService.awaitTermination` | `WorkerPoolDrainGuard` |

---

# 12. PERFORMANCE & PLATFORM NOTES

- **Linux**: `SystemdNotifier` sends `SOCK_DGRAM` over `AF_UNIX` (`NOTIFY_SOCKET`, including abstract `@` sockets) with `MSG_NOSIGNAL` in `< 5 µs`. `DaemonControlSocket` supports `SO_PEERCRED` UID/GID verification.
- **macOS (`launchd`)**: `launchd` forbids double-forking for managed jobs; `DaemonSupervisor.daemonize()` detects `LAUNCHD_SOCKET` / `XPC_SERVICE_NAME` and stays in foreground while still acquiring `PidLock` and wiring `SignalBusDispatcher`.
- **Windows (SCM)**: Background services run under `StartServiceCtrlDispatcher`; `SystemdNotifier.is_supported()` returns `false` unless a compatible socket env var is injected.
- **Watchdog margin**: Kick at `<= 0.5 * WATCHDOG_USEC` (default `interval_ms = watchdog_usec / 2000`) to tolerate scheduler jitter without false `SIGABRT` kills from `systemd`.

---

# 13. TESTING & BENCHMARK GUIDANCE

- Run daemon integration tests without root by overriding `pid_file_path` to a temp directory and setting `NOTIFY_SOCKET` to a bound `AF_UNIX` `SOCK_DGRAM` test socket; assert exact `READY=1`, `RELOADING=1`, `WATCHDOG=1`, `STOPPING=1` payloads.
- Mandatory test matrix: (1) concurrent `PidLock.acquire` race between 2 processes, (2) stale PID file recovery, (3) `SIGHUP` reload under active `$worker_pool` load, (4) `SIGTERM` drain completing before `grace_timeout_ms` vs. `ErrDrainTimeout`, (5) `DaemonControlSocket` status query.
- Use [`$std::devtools::sysdev`](../devtools/std-devtools-sysdev-library.md) watchdog starvation & graceful-drain chaos harness in CI.
- Benchmark `WorkerPoolDrainGuard.drain_all_workers` latency across `100`, `10_000`, and `100_000` in-flight `$micro_routine` items.

---

# 14. ADDITIONAL PRACTICAL EXAMPLES

## 2. SIGHUP Reload, Watchdog & Control Socket Loop
```vetra
at $env:$path::$default <- "std.daemon" get {
    "DaemonSupervisor", "SystemdNotifier", "SystemdNotifierExt",
    "SignalBusDispatcher", "DaemonControlSocket", "ServiceNotification"
}

$fn:"run_managed_service"(DaemonSupervisor sup) -> void {
    $var: SystemdNotifier notifier <- SystemdNotifier.new();
    SignalBusDispatcher.on_reload(($fn() -> void {
        notifier.notify(ServiceNotification.Reloading);
        # Reload config atomically here
        notifier.notify(ServiceNotification.Ready);
    }));

    $var: DaemonControlSocket ctl <- DaemonControlSocket.bind("/run/telemetry.sock", 0o660).unwrap();
    notifier.notify(ServiceNotification.Ready);
    notifier.start_watchdog_loop(5000);

    $loop {
        $match (ctl.accept_command(1000)) {
            Ok(Some(cmd)) -> {
                $if (cmd == "stop") { break; }
            },
            Ok(None) -> {},
            Err(_) -> break
        }
    }
    notifier.notify(ServiceNotification.Stopping);
    ctl.close();
}
```

---

# 15. ADDENDUM EXPORT DECLARATIONS ($export)

> **Convention (`GAP-EXPORT-002`)**: Additive `$export: { ... }` blocks per module are normatively permitted under [`imports-and-exports.md`](../../conventions/imports-and-exports.md); duplicate symbol exports trigger `ERR_MOD_501`.

```vetra
$export: {
    $obj: { PidLockExt, SystemdNotifierExt, SignalBusDispatcherExt, DaemonControlSocket };
    $struct: { PrivilegeDropPolicy, DaemonStatusSnapshot };
    $enum: { DaemonError, StdioTarget, WatchdogMode };
    $fn: { daemon_error_message, daemon_error_is_retryable }
}
```
