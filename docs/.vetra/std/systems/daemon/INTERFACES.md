# daemon: interfaces and conventions

Facade `../daemon.vtra`, parts `errors`, `fsm`, `logic`, `surface` in this folder. Import `$import: $stdlib::daemon;` (compile with `--root stdlib=<vetra>/std/systems`). Specification: `docs/std/systems/std-daemon-library.md`. Covers daemonize, PID lock, notify, socket activation, signals, supervision, logging. Nothing here calls the operating system or touches hardware.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, daemonError]` | `int64` status, 0 success, else the registered band code (`ERR_*` constants in `errors`) | generics and payload enums |
| classes with methods | functions `<class_snake>_<method>(...)` taking the class state as a record reference (part `host`; kernel: part `model_ext`) | classes and handles |
| `$stmac` machine | state and event id constants and `daemon_fsm_next(state, event)`, 255 for no transition; guards are the caller's | state machine support |
| enum payload variants | codes only | payload enums |
| floating point values | integers (fixed point as named in each function comment) | floats |

Manifest: `*_symbol_name(i)` and `*_symbol_kind(i)` list the 40 exported symbols of the document; no stub function is left in `surface`.

Model part (`model`, level nine): pid lock table, systemd notifier datagrams, watchdog and drain futures, signal bus closures, child supervisor backoff, log sinks, control socket protocol. Calls take the model state struct by reference (`&State`), fallible calls return the module result enum (`<Mod>Res[T]`, `Ok` or `Err(code)`) with `*_res_or` / `*_res_code` helpers; callbacks are closures. Tests import at `$lang: 9`.

## Container adapters

Part `container` (`daemon_container_<record>_encode(lim, fields..., body, dst, start, &end)` and `_decode(lim, buf, start, &fields..., &end)`; binary and text fields take a slice and return `<field>_len`). `body` is the caller's scratch buffer. Records: control_message, notify_message, log_record. First two children: schema name (text) and version (uint 1).

## Host calls (part `host`)

Import `$import: $stdlib::daemon;` with `--root sc=<vetra>/std/core` (the host parts use `$sc::os_services` and `$stdlib::process`). Statuses: a value >= 0, else `0 - ERR_DAEMON_*`. Records: `HostPidLock`, `HostNotifier`, `HostPrivPolicy`, `HostSyslogSink`, `HostRotatingSink`, `HostDaemonConfig`, `HostDaemonRole`, `HostChildSupervisor`, `HostChildStatus`, `HostDaemonStatus`. Names: the document names of the former stubs are the real functions (`pid_lock_acquire_wait`, `signal_bus_dispatcher_drop_privileges`, `signal_bus_dispatcher_ext_drop_privileges_with_policy`, `daemon_supervisor_new/daemonize/run_supervised`, `child_supervisor_run`, `syslog_sink_new/log`, `rotating_file_sink_new`, `systemd_notifier_ext_*`, `is_socket_unix/inet`, `daemon_control_socket_reply_status`); companions use the prefix `host_` (`host_pid_lock_acquire`, `host_pid_lock_release`, `host_notifier_open`, `host_notifier_notify`, `host_priv_policy_*`, `host_child_supervisor_*`, `host_control_socket_bind`, `daemon_control_socket_accept_command`). Detach role of `daemon_supervisor_daemonize`: 1 parent (exit 0), 0 child (continue as the daemon), 2 managed (nothing done). A supervised child needs `fork` of the host process: the worker runs in a forked child.
