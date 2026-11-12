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

    $fn:"acquire"(string file_path) -> Result<PidLock, string>;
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
    $fn:"drop_privileges"(ProcessIdentity target_user) -> Result<void, string>;
}

$class: "DaemonSupervisor" {
    $field: DaemonConfig config;
    $field: Option<PidLock> pid_lock;
    $field: SystemdNotifier notifier;

    $fn:"new"(DaemonConfig config) -> DaemonSupervisor;
    $fn:"daemonize"(&mut DaemonSupervisor self) -> Result<void, string>;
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
    $method: "drain_all_workers"(string pool_name) -> Result<RoutineCheckpointSnapshot, string> {
        ret Ok(RoutineCheckpointSnapshot {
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
    $var: Result<void, string> res <- supervisor.daemonize();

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
