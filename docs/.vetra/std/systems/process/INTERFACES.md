# process: interfaces and conventions

Facade `../process.vtra`, parts `errors`, `fsm`, `logic`, `surface` in this folder. Import `$import: $stdlib::process;` (compile with `--root stdlib=<vetra>/std/systems`). Specification: `docs/std/systems/std-process-library.md`. Covers exec, shm, sockets, pipes, affinity, signals, rlimit, identity. The `surface`, `model`, `logic`, `fsm`, `errors` and `container` parts are pure; the part `host` (folder `host/`) calls the operating system.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, processError]` | `int64` status, 0 success, else the registered band code (`ERR_*` constants in `errors`) | generics and payload enums |
| classes with methods | functions `<class_snake>_<method>(...)` taking the class state as a record reference (part `host`; kernel: part `model_ext`) | classes and handles |
| `$stmac` machine | state and event id constants and `process_fsm_next(state, event)`, 255 for no transition; guards are the caller's | state machine support |
| enum payload variants | codes only | payload enums |
| floating point values | integers (fixed point as named in each function comment) | floats |

Manifest: `*_symbol_name(i)` and `*_symbol_kind(i)` list the 62 exported symbols of the document; no stub function is left in `surface`.

Model part (`model`, level nine): command builder, process table with closure programs, wait and kill, pipelines, shm channel, pipe, doorbell, signal stream, rlimits, CPU and NUMA topology, socket pair. Calls take the model state struct by reference (`&State`), fallible calls return the module result enum (`<Mod>Res[T]`, `Ok` or `Err(code)`) with `*_res_or` / `*_res_code` helpers; callbacks are closures. Tests import at `$lang: 9`.

## Container adapters

Part `container` (`process_container_<record>_encode(lim, fields..., body, dst, start, &end)` and `_decode(lim, buf, start, &fields..., &end)`; binary and text fields take a slice and return `<field>_len`). `body` is the caller's scratch buffer. Records: spawn_request, exit_record, pipe_message, shm_message. First two children: schema name (text) and version (uint 1).

## Host calls (part `host`)

Import `$import: $stdlib::process;` and compile with `--root sc=<vetra>/std/core` besides `--root stdlib=...` (the host parts use `$sc::os_services`). Statuses of every host function: a value >= 0 on success (descriptor, pid, count, 1 or 0 for "yes / timed out"), else `0 - ERR_*` of `errors`; `proc_host_status` maps a negated errno (ENOENT binary not found, EACCES and EPERM permission denied, ESRCH no such process, EPIPE pipe broken, EADDRINUSE bind failed, ECONNREFUSED connect refused, EINVAL invalid argument, EAGAIN and ENOMEM limit exceeded, other: ERR_PROC_IO_ERRNO). Records are structs filled by the caller's reference (`HostCommand`, `HostChild`, `HostExit`, `HostOutput`, `HostPipeline`, `HostPipelineChild`, `HostUsage`, `HostSmt`, `HostCacheDomain`, `HostNumaNode`, `HostSignalStream`, `HostSignalHandlers`, `HostShm`, `HostDoorbell`, `HostProcId`, `HostCreds`, `HostProcInfo`). Builder names that exist in the model keep the model spelling there and use the prefix `host_` for the real one (`host_command_new`, `host_command_arg`, `host_command_env`, `host_command_uid`, ...); the document names without a model twin (`command_args`, `command_output`, `command_status`, `command_ext_*`, `child_process_ext_*`, `pipeline_*`, `unix_domain_socket_*`, `numa_topology_*`, `process_info_api_*`, `block_signals`, `raise`, `alarm`, `set_itimer`, `ignore`, `restore_default`, `set_resource_limit`, `rlimit_get_for`, `usage_self`, `usage_children`, `run`, `run_capture`, `register_signal_handler`, `signal_stream_next_timeout`, `cache_domains`, `sibling_cpus`, `core_cpus`, `package_of`, `pin_to_smt_sibling`, `isolate_worker_cluster`, `shared_memory_channel_open/send/recv`, `pipe_named`, `event_doorbell_as_fd`) are the real functions. Strings are `&[uint8]` slices (NUL terminated copies are made inside); fixed storage limits: 32 arguments in 2048 bytes, 16 environment entries in 2048 bytes, 4 pipeline stages, 8 passed descriptors, 8 rlimits, 32 groups. Process group result of a child: `HostChild.pgid` is 0 unless the command asked for its own group or session (so a group kill never reaches the caller's group). Global scratch buffers (environment block, program path) make the spawn functions not re-entrant across threads.
