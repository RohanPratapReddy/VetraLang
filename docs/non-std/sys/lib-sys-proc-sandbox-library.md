# UNIVERSAL PROCESS TABLE & VIRTUAL SANDBOX LIBRARY ($lib::sys::proc)

- **NOTE**: This specification defines the complete Universal Process Table & Virtual Sandbox Library (`$lib::sys::proc`, aliased as `$lib::sys::sandbox`). It provides a distributed process table tracking tasks across multi-node fabrics, multi-dimensional resource quota controllers, and microVM/container virtual sandbox cells.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

- **PACKAGE SCOPE**: Non-standard ecosystem library (`$lib::sys::proc`, package `"lib.sys.proc"`), installed via `registrar.pkg.yml` and ingested under **`$installed`** scope (`at $env:$path::$installed <- "lib.sys.proc" get ...`), separate from the compiler-embedded `$default` (`$std::*`) standard libraries.
---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$lib::sys::proc` manages task lifecycles, kernel resource quotas, and hardened sandbox containment:

| Sub-Namespace | Core Responsibilities | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$lib::sys::proc::table`** | Universal distributed process table, global `NODE-ID@PORT-ID` task locators | `$vmem.$tier2_dram` |
| **`$lib::sys::proc::quota`** | Multi-dimensional resource accounting (CPU cores, GPU memory, RAM, IOPS, disk) | `$vmem.$tier0_cache` (Atomic Counters) |
| **`$lib::sys::proc::sandbox`**| MicroVM / OCI container sandboxing, restricted capability masks, cgroups v2 | Host Kernel Virtualization |
| **`$lib::sys::proc::signals`**| Inter-process task signals, graceful drain arbitration, priority preemption | Host Kernel Signal Queue |

- **Task Preemption & Software Trap Bridge**: Sandboxed task signal dispatch (`$lib::sys::proc::signals`) and priority preemption integrate with `InterruptKind::SoftwareTrap`, `TimerInterrupt`, and `IsrErrorBridge` in [`$std::interrupts`](../../std/systems/std-interrupts-library.md).

---

# 2. UNIVERSAL PROCESS TABLE ($lib::sys::proc::table)

Every executing task, job, or command is registered as a unique row in the process table:

```vetra
$enum: ProcessExecutionState {
    Admitted,
    SandboxProvisioned,
    Running,
    QuotaThrottled,
    Terminated,
    Reaped
}

$struct: NodePortLocator {
    string node_id;
    u16 port;
}

$struct: ResourceQuota {
    f64 max_cpu_cores;
    u64 max_ram_bytes;
    u64 max_gpu_vram_bytes;
    u64 max_iops;
    u64 max_disk_bytes;
}

$struct: ProcessDescriptor {
    u64 process_id;             # Globally unique command / task identifier
    string process_name;
    NodePortLocator locator;
    ProcessExecutionState state;
    u32 priority;
    ResourceQuota quota;
    u64 start_timestamp;
    u64 cpu_time_nanoseconds;
    u64 memory_peak_bytes;
}

$class: "UniversalProcessTable" {
    $field: $dict<u64, ProcessDescriptor>: table;

    $fn:"new"() -> UniversalProcessTable;
    $fn:"admit_process"(string name, NodePortLocator locator, ResourceQuota quota, u32 priority) -> Result[ProcessDescriptor, string];
    $fn:"get_process"(u64 process_id) -> Option<ProcessDescriptor>;
    $fn:"update_resource_usage"(u64 process_id, u64 cpu_delta_ns, u64 current_ram) -> Result[void, string];
    $fn:"terminate_process"(u64 process_id, i32 signal_code) -> Result[void, string];
    $fn:"list_processes"() -> $list<ProcessDescriptor>;
}
```

---

# 3. VIRTUAL SANDBOX CONTAINMENT ($lib::sys::proc::sandbox)

Provides secure, hardware-isolated or containerized sandbox environments for running un-trusted or multi-tenant code:

```vetra
$enum: SandboxIsolationLevel {
    ContainerOci,
    MicroVmKvm,
    WasmIsolation
}

$struct: SandboxIsolationPolicy {
    SandboxIsolationLevel level;
    bool allow_network;
    $list<string>: allowed_syscalls;
    $list<string>: bound_directories;
    ResourceQuota limits;
}

$class: "VirtualSandboxCell" {
    $field: string sandbox_id;
    $field: SandboxIsolationPolicy policy;

    $fn:"create"(string sandbox_id, SandboxIsolationPolicy policy) -> Result[VirtualSandboxCell, string];
    $fn:"execute_task"(string binary_path, $list<string> args) -> Result[i32, string];
    $fn:"pause"() -> Result[void, string];
    $fn:"resume"() -> Result[void, string];
    $fn:"destroy"() -> Result[void, string];
}
```

---

# 3A. INTER-PROCESS TASK SIGNALS & DRAIN ARBITRATION ($lib::sys::proc::signals)

```vetra
$enum: TaskSignalKind {
    SigGracefulDrain,
    SigPreemptYield,
    SigQuotaThrottle,
    SigForceKill
}

$struct: TaskSignalEnvelope {
    u64 target_process_id;
    TaskSignalKind signal_kind;
    u32 grace_period_ms;
    u64 issued_at_ns;
}

$class: "ProcessSignalArbiter" {
    $fn:"new"() -> ProcessSignalArbiter;
    $fn:"dispatch_signal"(TaskSignalEnvelope sig) -> Result[bool, string];
    $fn:"drain_and_preempt"(u64 process_id, u32 grace_ms) -> Result[void, string];
}
```

---

# 4. FORMAL STATE MACHINE: PROCESS EXECUTION LIFECYCLE ($stmac)

The lifecycle of an executing process within a managed sandbox is governed by **`process_table_execution_fsm`**.
- **Strict Invariant**: In all state machine models, **every individual state MUST strictly be defined as an individual `$struct`**.

```vetra
# Definition of individual state structs
$struct: $state_proc_admitted {
    $id: 0;
    $name: "PROCESS_ADMITTED";
    $desc: "Process entered into universal table; assigned global process ID";
}

$struct: $state_proc_sandbox_provisioned {
    $id: 1;
    $name: "SANDBOX_PROVISIONED";
    $desc: "Virtual sandbox cell, namespaces, and cgroups v2 limits ready";
}

$struct: $state_proc_running {
    $id: 2;
    $name: "PROCESS_RUNNING";
    $desc: "Task actively executing within sandbox boundary; telemetry sampled";
}

$struct: $state_proc_quota_throttled {
    $id: 3;
    $name: "QUOTA_THROTTLED";
    $desc: "Resource consumption exceeded budget; CPU capped or I/O delayed";
}

$struct: $state_proc_terminated {
    $id: 4;
    $name: "PROCESS_TERMINATED";
    $desc: "Task completed execution or killed by signal; exit code recorded";
}

$struct: $state_proc_reaped {
    $id: 5;
    $name: "PROCESS_REAPED";
    $desc: "Sandbox destroyed; resources reclaimed; table entry archived";
}

# State machine declaration
$stmac: ($name <- "process_table_execution_fsm"; $model <- "universal-process") {
    $current_state: &$state_proc_admitted;

    $transition: ($from <- &$state_proc_admitted, $to <- &$state_proc_sandbox_provisioned, $guard <- (sandbox_ready == true)) {
        $current_state <- &$state_proc_sandbox_provisioned;
    }

    $transition: ($from <- &$state_proc_sandbox_provisioned, $to <- &$state_proc_running, $guard <- (exec_started == true)) {
        $current_state <- &$state_proc_running;
    }

    $transition: ($from <- &$state_proc_running, $to <- &$state_proc_quota_throttled, $guard <- (quota_exceeded == true)) {
        $current_state <- &$state_proc_quota_throttled;
    }

    $transition: ($from <- &$state_proc_quota_throttled, $to <- &$state_proc_running, $guard <- (usage_normalized == true)) {
        $current_state <- &$state_proc_running;
    }

    $transition: ($from <- &$state_proc_running, $to <- &$state_proc_terminated, $guard <- (task_finished == true)) {
        $current_state <- &$state_proc_terminated;
    }

    $transition: ($from <- &$state_proc_quota_throttled, $to <- &$state_proc_terminated, $guard <- (killed_by_oom == true)) {
        $current_state <- &$state_proc_terminated;
    }

    $transition: ($from <- &$state_proc_terminated, $to <- &$state_proc_reaped, $guard <- (cleanup_done == true)) {
        $current_state <- &$state_proc_reaped;
    }
}
```

---

# 5. EXPORT DECLARATIONS ($export)

Public APIs conforming to the 22-category taxonomy:

```vetra
$export: {
    $obj: {
        UniversalProcessTable,
        VirtualSandboxCell,
        ProcessSignalArbiter
    };
    $struct: {
        NodePortLocator,
        ResourceQuota,
        ProcessDescriptor,
        SandboxIsolationPolicy,
        TaskSignalEnvelope,
        $state_proc_admitted,
        $state_proc_sandbox_provisioned,
        $state_proc_running,
        $state_proc_quota_throttled,
        $state_proc_terminated,
        $state_proc_reaped
    };
    $enum: {
        ProcessExecutionState,
        SandboxIsolationLevel,
        TaskSignalKind
    };
    $stmac: {
        process_table_execution_fsm
    }
}
```

---

# 6. PRACTICAL INGESTION & USAGE EXAMPLES

## 1. Process Table Registration & Quota Tracking
```vetra
at $env:$path::$installed <- "lib.sys.proc" get { "UniversalProcessTable", "NodePortLocator", "ResourceQuota" }

$fn:"spawn_managed_task"() -> void {
    $var: UniversalProcessTable proc_table <- UniversalProcessTable.new();

    $var: ResourceQuota quota <- ResourceQuota(
        max_cpu_cores: 4.0,
        max_ram_bytes: 8 * 1024 * 1024 * 1024,
        max_gpu_vram_bytes: 0,
        max_iops: 5000,
        max_disk_bytes: 50 * 1024 * 1024 * 1024
    );

    $var: NodePortLocator locator <- NodePortLocator(node_id: "compute-worker-09", port: 9000);
    $var: Result[ProcessDescriptor, string] proc <- proc_table.admit_process("analytics-worker", locator, quota, 10);

    $match (proc) {
        Ok(desc) -> $std::io::println("Admitted process ID: {desc.process_id}"),
        Err(err)  -> $std::io::println("Process admission failed: {err}")
    }
}
```

---

# 7. TYPED ERROR MODEL & EDGE CASES (`$lib::sys::proc`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `SysProcError` -> `@error_band("E10780..E10799")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E10780..E10799")
$enum: SysProcError {
    ErrProcessNotFound(u64),
    ErrQuotaExceeded(string),   # Exceeded CPU/RAM/VRAM/IOPS/disk budget
    ErrSandboxProvisionFailed(string),
    ErrSyscallBlocked(string),
    ErrCgroupSetupFailed(string),
    ErrDrainTimeout(u64)
}

$fn:"sys_proc_error_message"(SysProcError err) -> string;
```

**Edge cases**:
- `UniversalProcessTable.update_resource_usage` transitions `process_table_execution_fsm` to `$state_proc_quota_throttled` when `current_ram` approaches `quota.max_ram_bytes` (soft limit) and terminates with OOM (`$state_proc_terminated`) when hard limit is breached.
- `VirtualSandboxCell` mounts `bound_directories` with `MS_NOSUID | MS_NODEV` and applies `seccomp-bpf` allowlists (`allowed_syscalls`) before `execve`.
- `ProcessSignalArbiter.drain_and_preempt` sends `SigGracefulDrain`, waits `grace_ms`, and escalates to `SigForceKill` (`SIGKILL`) if the task has not exited.

---

# 8. THREAD-SAFETY, OWNERSHIP & COMPLEXITY SUMMARY

| Type | Send | Sync | Ownership | Time Complexity |
| :--- | :-: | :-: | :--- | :--- |
| `UniversalProcessTable` | yes | yes (sharded RwLock table) | Owns `ProcessDescriptor` map | `O(1)` admit/get/update; `O(N)` list |
| `VirtualSandboxCell` | yes | no | Owns OCI/KVM/WASM sandbox (`Drop` destroys) | `O(1)` pause/resume |
| `ProcessSignalArbiter` | yes | yes | Stateless signal router | `O(1)` dispatch |

---

# 9. EQUIVALENT FEATURES IN OTHER STANDARD LIBRARIES

| Capability | C / C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| OCI / KVM / WASM Sandbox | `libcontainer` / `libkrun` | `docker-py` | `youki` / `firecracker` | none | `VirtualSandboxCell` |
| Multi-resource Quota | `libcgroup` | none | `cgroups-rs` | none | `ResourceQuota` |
| Distributed Process Table | Slurm / Nomad | Ray / Dask | custom | `ProcessHandle` | `UniversalProcessTable` |

---

# 10. PERFORMANCE & PLATFORM NOTES

- **Isolation Latency**: `WasmIsolation` boots in `< 1 ms`, `ContainerOci` (namespaces + cgroups v2) in `~10–30 ms`, and `MicroVmKvm` in `~125 ms`.
- **Platforms**: Full `ContainerOci` + `MicroVmKvm` requires Linux (`cgroups v2`, `seccomp`, `/dev/kvm`); `WasmIsolation` runs portably across Linux, macOS, and Windows.

---

# 11. TESTING & BENCHMARK GUIDANCE

- Mandatory test matrix: (1) quota throttle + OOM kill state transitions, (2) disallowed syscall trap in `VirtualSandboxCell`, (3) `drain_and_preempt` escalation to `SigForceKill`, (4) `destroy()` cgroup cleanup with zero leaked processes.
- Benchmark sandbox cold-start latency (ms) across `WasmIsolation`, `ContainerOci`, and `MicroVmKvm`.

---

# 12. ADDENDUM EXPORT DECLARATIONS ($export)

> **Convention (`GAP-EXPORT-002`)**: Additive `$export: { ... }` blocks per module are normatively permitted under [`imports-and-exports.md`](../../conventions/imports-and-exports.md); duplicate symbol exports trigger `ERR_MOD_501`.

```vetra
$export: {
    $enum: { SysProcError };
    $fn: { sys_proc_error_message }
}
```
