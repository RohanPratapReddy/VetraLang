# STANDARD PROCESS, IPC & HARDWARE AFFINITY LIBRARY ($std::process)

- **NOTE**: This specification defines the complete Standard Process, Inter-Process Communication & Hardware Affinity Library (`$std::process`, aliased as `$std::ipc` and `$std::os`). It encompasses subprocess management, piped I/O, shared memory rings, Unix domain sockets, CPU core pinning, NUMA topology binding, and OS signals.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$std::process` manages host operating system resources and high-performance cross-process communications:

| Sub-Namespace | Core Responsibilities | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$std::process::exec`** | Subprocess spawning, `Command` builder, environment isolation, piped I/O | Host OS Kernel Descriptors |
| **`$std::process::shm`** | High-throughput shared memory (`$shm`), circular ring channels, atomic futex locks | `$vmem.$tier2_dram` (Shared POSIX/Win32) |
| **`$std::process::socket`** | Unix Domain Sockets (UDS), IPC streaming, kernel descriptor passing (`SCM_RIGHTS`) | Host OS Kernel Sockets |
| **`$std::process::affinity`** | CPU core affinity masks (`sched_setaffinity`), NUMA domain memory binding | CPU Hardware Core Mask |
| **`$std::process::signals`** | Signal trapping (`SIGINT`, `SIGTERM`, `SIGHUP`), graceful shutdown arbiters | Host OS Signal Queue |

- **Software Trap & Affinity Bridge**: `$std::process::signals` traps (`SIGINT`/`SIGTERM`/`SIGHUP`) and `$std::process::affinity` CPU masks align with `InterruptKind::SoftwareTrap`, `IrqControllerChip::set_affinity`, and `IsrErrorBridge` in [`$std::interrupts`](std-interrupts-library.md).

---

# 2. SUBPROCESS CREATION & STREAM PIPELINING ($std::process::exec)

Provides a builder pattern for spawning child processes with asynchronous streaming pipes:

```vetra
$enum: StdioConfig {
    Inherit,
    Piped,
    Null,
    FileDescriptor(i32)
}

$struct: ExitStatus {
    i32 exit_code;
    bool success;
    Option<i32> terminated_signal;
}

$struct: ProcessOutput {
    ExitStatus status;
    $buf[u8]: stdout_bytes;
    $buf[u8]: stderr_bytes;
}

$class: "Command" {
    $field: string binary_path;
    $field: $list[string]: arguments;
    $field: $dict[string, string]: environment_vars;
    $field: StdioConfig stdin_config;
    $field: StdioConfig stdout_config;
    $field: StdioConfig stderr_config;

    $fn:"new"(string program) -> Command;
    $fn:"arg"(string argument) -> &mut Command;
    $fn:"args"($list[string] arguments) -> &mut Command;
    $fn:"env"(string key, string val) -> &mut Command;
    $fn:"stdin"(StdioConfig config) -> &mut Command;
    $fn:"stdout"(StdioConfig config) -> &mut Command;
    $fn:"stderr"(StdioConfig config) -> &mut Command;
    $fn:"spawn"() -> Result[ChildProcess, string];
    $fn:"output"() -> Result[ProcessOutput, string];
}

$class: "ChildProcess" {
    $field: u32 pid;
    $field: Option<$std::io::Writer>: stdin_pipe;
    $field: Option<$std::io::Reader>: stdout_pipe;
    $field: Option<$std::io::Reader>: stderr_pipe;

    $fn:"id"() -> u32;
    $fn:"wait"() -> Result[ExitStatus, string];
    $fn:"try_wait"() -> Result[Option<ExitStatus>, string];
    $fn:"kill"() -> Result[void, string];
}

# Canonical top-level convenience subprocess helpers (aligned with vetra-cli-architecture-and-commands.md, GAP-CLI-05)
$fn:"run"(string cmd) -> int32;
$fn:"run_capture"(string cmd) -> Result[ProcessOutput, ProcessError];
```

- **`run(cmd: string) -> int32`**: Executes `cmd` via the host shell/process launcher inheriting `stdin`/`stdout`/`stderr`, returning the child's exit status (`0`–`127`, or `128 + signo` on signal termination; returns `-1` if process creation itself fails).
- **`run_capture(cmd: string) -> Result<ProcessOutput, ProcessError>`**: Executes `cmd` with piped `stdout`/`stderr` drained concurrently, returning structured `ProcessOutput` on spawn/wait completion or typed `ProcessError` on failure.

---

# 3. HIGH-THROUGHPUT SHARED MEMORY & IPC ($std::process::shm)

Provides lock-free, zero-copy inter-process communication over POSIX `shm_open` or Windows named sections:

```vetra
$class: "SharedMemoryChannel"[T] {
    $field: string segment_name;
    $field: u64 segment_size;
    $field: *mut void mapped_base_ptr;
    $field: $atomic[u64]* write_head;
    $field: $atomic[u64]* read_head;

    $fn:"create"(string name, u64 capacity_bytes) -> Result[SharedMemoryChannel[T], string];
    $fn:"open"(string name) -> Result[SharedMemoryChannel[T], string];
    $fn:"send"(T message) -> bool;
    $fn:"recv"() -> Option<T>;
    $fn:"unlink"() -> void;
}
```

---

## 2. Unix Domain Sockets & Kernel Descriptor Passing (`$std::process::socket`)
Implements the `$std::process::socket` sub-namespace promised in Section 1 for local stream/seqpacket IPC and `SCM_RIGHTS` file-descriptor passing across isolated processes:
```vetra
$class: "UnixDomainSocket" {
    $field: string socket_path;
    $field: i32 raw_fd;

    $fn:"bind_listener"(string path) -> Result[UnixDomainSocket, string];
    $fn:"connect"(string path) -> Result[UnixDomainSocket, string];
    $fn:"send_with_fd"(&$buf[u8] payload, i32 passed_fd) -> Result[u64, string];
    $fn:"recv_with_fd"(&mut $buf[u8] buf) -> Result[(u64, Option<i32>), string];
}
```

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
    $fn:"set_thread_affinity"(CpuMask mask) -> Result[void, string];
    $fn:"pin_to_core"(u32 core_id) -> Result[void, string];
    $fn:"bind_to_numa_node"(u32 numa_node) -> Result[void, string];
}
```

---

# 5. OS SIGNAL HANDLING & RESOURCE LIMITS ($std::process::signals)

```vetra
$enum: SignalType {
    Interrupt, # SIGINT / Ctrl+C
    Terminate, # SIGTERM
    Hangup,    # SIGHUP
    User1,     # SIGUSR1
    User2      # SIGUSR2
}

$fn:"register_signal_handler"(SignalType signal, fn(SignalType) -> void handler) -> void;
$fn:"set_resource_limit"(string resource_name, u64 soft_limit, u64 hard_limit) -> Result[void, string];
```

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

---

# 7. SMT HYPERTHREAD SIBLING ENUMERATION & CLUSTER PINNING

Extends `$std::process` so `$worker_pool` and `$tc` schedulers discover physical cores vs. logical SMT siblings and isolate `$routine`, `$micro_routine`, and `$nano_routine` worker clusters on shared L2/L3 domains (`$pipelining: serial | parallel`):

```vetra
$struct: SmtTopology {
    $physical_cores: uint16;
    $logical_hyperthreads: uint16;
    $smt_enabled: bool;
}

$fn:"pin_to_smt_sibling"(uint32 core_id, bool use_sibling) -> Result[void, string] {
    $ret Ok(());
}

$fn:"isolate_worker_cluster"(CpuMask cluster_mask, string pool_name) -> Result[void, string] {
    $ret Ok(());
}
```


---

# 8. EXPORT DECLARATIONS ($export)

Public APIs conforming to the 22-category taxonomy:

```vetra
$export: {
    $obj: {
        Command,
        ChildProcess,
        SharedMemoryChannel,
        UnixDomainSocket,
        ProcessAffinityManager
    };
    $fn: {
        register_signal_handler,
        set_resource_limit,
        pin_to_smt_sibling,
        isolate_worker_cluster
    };
    $struct: {
        ExitStatus,
        ProcessOutput,
        CpuMask,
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
        SignalType
    };
    $stmac: {
        process_lifecycle_fsm
    }
}
```

---

# 9. PRACTICAL INGESTION & USAGE EXAMPLES

## 1. CPU Core Pinning for Real-Time Execution
```vetra
at $env:$path::$default <- "std.process" get { "ProcessAffinityManager" }

$fn:"initialize_isolated_worker"() -> void {
    # Pin current worker thread exclusively to physical CPU core #3
    $var: Result[void, string] res <- ProcessAffinityManager.pin_to_core(3);
    $match (res) {
        Ok(_) -> {
            u32 current_cpu <- ProcessAffinityManager.get_current_cpu();
            u32 current_numa <- ProcessAffinityManager.get_numa_node();
            $std::io::println("Pinned worker to CPU {current_cpu} on NUMA Node {current_numa}");
        },
        Err(err) -> $std::io::println("Affinity pinning failed: {err}")
    }
}
```

## 2. Piped Subprocess Spawning & Output Capture
```vetra
at $env:$path::$default <- "std.process" get { "Command", "StdioConfig" }

$fn:"run_git_status"() -> void {
    $var: Command cmd <- Command.new("git");
    cmd.arg("status").arg("--short");
    cmd.stdout(StdioConfig.Piped);

    $var: Result[ChildProcess, string] child_res <- cmd.spawn();
    $match (child_res) {
        Ok(child) -> {
            $var: ExitStatus status <- child.wait().unwrap();
            $std::io::println("Git exited with status: {status.exit_code}");
        },
        Err(e) -> $std::io::println("Spawn failed: {e}")
    }
}
```

---

# 10. TYPED ERROR MODEL & EXTENDED PROCESS / IPC APIS

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `ProcessError` -> `@error_band("E10101..E10130")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

## 1. Typed `ProcessError` Enum & Helpers

```vetra
@error_band("E10101..E10130")
$enum: ProcessError {
    ErrBinaryNotFound,          # ENOENT on PATH or explicit binary_path
    ErrPermissionDenied,        # EACCES / non-executable binary or socket path
    ErrSpawnFailed(i32),        # fork/posix_spawn/CreateProcess OS errno
    ErrWaitTimeout,             # ChildProcess did not exit within timeout_ms
    ErrPipeBroken,              # EPIPE writing to closed child stdin
    ErrShmExists,               # SharedMemoryChannel.create() on existing segment
    ErrShmNotFound,             # SharedMemoryChannel.open() on missing segment
    ErrShmFull,                 # Ring buffer capacity exhausted
    ErrSocketBindFailed,        # UDS path already bound or > 107 bytes (sun_path limit)
    ErrInvalidAffinityMask,     # CpuMask contains offline/non-existent CPU ID
    ErrResourceLimitDenied,     # Raising hard RLIMIT without CAP_SYS_RESOURCE
    ErrNotSupported
}

$fn:"process_error_message"(ProcessError err) -> string;
$fn:"process_error_is_retryable"(ProcessError err) -> bool;
```

## 2. Extended `Command`, `ChildProcess`, `SharedMemoryChannel` & `UnixDomainSocket` APIs

```vetra
$struct: ResourceUsage {
    u64 user_time_us;
    u64 system_time_us;
    u64 max_rss_kb;
    u64 voluntary_ctx_switches;
    u64 involuntary_ctx_switches;
}

$class: "CommandExt" {
    $fn:"current_dir"(&mut Command self, string dir) -> &mut Command;
    $fn:"env_clear"(&mut Command self) -> &mut Command;
    $fn:"env_remove"(&mut Command self, string key) -> &mut Command;
    $fn:"pre_exec"(&mut Command self, fn() -> Result[void, ProcessError] hook) -> &mut Command; # Runs after fork, before exec
    $fn:"spawn_in_new_pgid"(&mut Command self) -> Result[ChildProcess, ProcessError];
}

$class: "ChildProcessExt" {
    $fn:"wait_timeout"(&mut ChildProcess self, u32 timeout_ms) -> Result[Option<ExitStatus>, ProcessError];
    $fn:"wait_with_rusage"(&mut ChildProcess self) -> Result[(ExitStatus, ResourceUsage), ProcessError];
    $fn:"send_signal"(&ChildProcess self, SignalType sig) -> Result[void, ProcessError];
    $fn:"kill_process_group"(&ChildProcess self) -> Result[void, ProcessError];
}

$class: "ProcessAffinityManagerExt" {
    $fn:"available_cpus"() -> CpuMask;
    $fn:"numa_node_count"() -> u32;
    $fn:"set_process_affinity"(u32 pid, CpuMask mask) -> Result[void, ProcessError];
    $fn:"get_smt_topology"() -> SmtTopology;
}
```

**Edge cases**:
- `Command.output()` drains `stdout` and `stderr` concurrently via non-blocking poll/select to prevent pipe-buffer deadlock when a child writes > 64 KiB to `stderr` while the parent blocks reading `stdout`.
- `UnixDomainSocket.bind_listener` rejects paths exceeding OS `sun_path` (`107` bytes on Linux, `103` on macOS/BSD) with `ErrSocketBindFailed`.
- `SharedMemoryChannel.send` is lock-free SPSC (single-producer, single-consumer) with acquire/release ordering on `write_head` and `read_head`; for MPMC across >2 processes, wrap with an external futex/spinlock.
- `ChildProcess.wait()` must always be called (or `kill()` + `wait()`) to reap the kernel zombie entry (`$state_proc_zombie_reaped`).

---

# 11. THREAD-SAFETY, OWNERSHIP & COMPLEXITY SUMMARY

| Type | Send | Sync | Ownership | Time Complexity |
| :--- | :-: | :-: | :--- | :--- |
| `Command` | yes | no | Owns arg list & env map | `O(A + E)` spawn (`A` args, `E` env vars) |
| `ChildProcess` | yes | no | Owns OS PID & stdio pipe fds | `O(1)` wait/kill |
| `SharedMemoryChannel[T]` | yes | yes (SPSC atomic heads) | Owns mmap region (`Drop` munmaps) | `O(1)` send/recv |
| `UnixDomainSocket` | yes | no | Owns UDS fd (`Drop` closes) | `O(n)` payload + `O(1)` `SCM_RIGHTS` |
| `ProcessAffinityManager` | yes | yes (stateless OS wrapper) | Stateless | `O(1)` `sched_setaffinity` |

---

# 12. EQUIVALENT FEATURES IN OTHER STANDARD LIBRARIES

| Capability | C (POSIX) | C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Subprocess builder | `posix_spawn` / `fork`+`execve` | Boost.Process (non-std) | `subprocess.Popen` | `std::process::Command` | `ProcessBuilder` | `Command`, `ChildProcess` |
| Shared memory ring | `shm_open` + `mmap` | Boost.Interprocess | `multiprocessing.shared_memory` | `shared_memory` crate | `MappedByteBuffer` | `SharedMemoryChannel[T]` |
| Unix domain + FD pass | `socket(AF_UNIX)` + `SCM_RIGHTS` | none | `socket.AF_UNIX` + `sendmsg` | `std::os::unix::net::UnixStream` | `UnixDomainSocketAddress` (JDK 16) | `UnixDomainSocket` |
| CPU/NUMA affinity | `sched_setaffinity` / `libnuma` | none | `os.sched_setaffinity` | `core_affinity` crate | none | `ProcessAffinityManager` |

---

# 13. PERFORMANCE & PLATFORM NOTES

- **Spawn**: On Linux/macOS, `Command.spawn()` uses `posix_spawn` (or `vfork`+`execve`) when no `pre_exec` hook is set, avoiding page-table duplication overhead on multi-gigabyte parent processes (`< 150 µs` vs. `> 5 ms` with `fork()`).
- **SharedMemoryChannel**: Pad `write_head` and `read_head` to separate 64-byte cache lines to eliminate false sharing between producer and consumer cores (`> 50M` msgs/s for 64-byte structs).
- **Windows**: `UnixDomainSocket` maps to Win32 `AF_UNIX` (Windows 10 1803+) without `SCM_RIGHTS`; `send_with_fd` returns `ErrNotSupported` (use `WSADuplicateSocket` / handle inheritance instead).

---

# 14. TESTING & BENCHMARK GUIDANCE

- Mandatory test matrix: (1) >1 MiB interleaved `stdout`/`stderr` output without pipe deadlock, (2) `wait_timeout` expiry + `kill_process_group`, (3) `SharedMemoryChannel` ring wrap-around & `ErrShmFull`, (4) `UnixDomainSocket.send_with_fd` passing a pipe fd across processes, (5) `CpuMask` pin + `get_current_cpu()` verification.
- Benchmark `SharedMemoryChannel` throughput (msgs/s and p99 latency in ns) vs. `UnixDomainSocket` across 64 B and 4 KiB payloads.

---

# 15. ADDENDUM EXPORT DECLARATIONS ($export)

Additive `$export` blocks within a single module file are merged by the compiler symbol table:

```vetra
$export: {
    $obj: { CommandExt, ChildProcessExt, ProcessAffinityManagerExt };
    $struct: { ResourceUsage };
    $enum: { ProcessError };
    $fn: { run, run_capture, process_error_message, process_error_is_retryable }
}
```
