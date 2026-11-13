# UNIVERSAL PROCESS TABLE & VIRTUAL SANDBOX LIBRARY ($lib::sys::proc)

- **NOTE**: This specification defines the complete Universal Process Table & Virtual Sandbox Library (`$lib::sys::proc`, aliased as `$lib::sys::sandbox`). It provides a distributed process table tracking tasks across multi-node fabrics, multi-dimensional resource quota controllers (cgroup v2 + accelerator memory), and microVM/container/WASM virtual sandbox cells with seccomp / Landlock / capability confinement.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct` (`E4001`).
- **NOTE (execution model)**: Vetra is Hyper-Async. Anything that waits on a child process, a kernel confirmation (cgroup freezer, `pidfd` exit, namespace teardown), a remote node or a sandbox boot is **`ASYNC`** and returns `$handle[Result[T, SysProcError]]`, completing via `$intr` / `$intr_cycle`; no call parks an OS thread (children are watched with `pidfd_open` + the reactor, not `waitpid` blocking). Pure table/quota arithmetic, descriptor reads and policy construction are **`COMPUTE`**. The only `SYNC-GATE`s on these paths are engine/backend-owned: the **capability trap** raised when a privileged operation (namespace creation, cgroup write, seccomp install) is attempted without the required `$cap_*` token (see `R2-F3-08`), and the **constant-time zeroization** applied to sandbox secret mounts on `destroy`. This library defines no gate of its own.
- **NOTE (receivers)**: `&self` / `&mut self` receivers follow the dominant sibling spelling (owner receiver decision pending, `R2-A3-09`).

- **PACKAGE SCOPE**: Non-standard ecosystem library (`$lib::sys::proc`, package `"lib.sys.proc"`), installed via `registrar.pkg.yml` and ingested under **`$installed`** scope (`at $env:$path::$installed <- "lib.sys.proc" get ...`), separate from the compiler-embedded `$default` (`$std::*`) standard libraries.
- **Cross-links**: low-level OS surface used underneath: [`std-process-library.md`](../../std/systems/std-process-library.md); namespaces/overlayfs engine: [`lib-virt-container-library.md`](../virt/lib-virt-container-library.md); cgroup v2 controllers: [`lib-virt-cgroup-library.md`](../virt/lib-virt-cgroup-library.md); full sandbox backends: [`lib-virt-sandbox-library.md`](../virt/lib-virt-sandbox-library.md); microVM/KVM: [`lib-virt-hypervisor-library.md`](../virt/lib-virt-hypervisor-library.md); WASM isolation: [`lib-virt-wasm-library.md`](../virt/lib-virt-wasm-library.md); cluster placement: [`lib-sys-cluster-library.md`](lib-sys-cluster-library.md); security/audit: [`lib-sys-observability-security-library.md`](lib-sys-observability-security-library.md); error registry: [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

---

## Table of Contents

1. Architecture & Sub-Namespace Layout
2. Universal Process Table
3. Resource Quota Controller
4. Virtual Sandbox Containment
5. Inter-Process Task Signals & Drain Arbitration
6. Formal State Machine: Process Execution Lifecycle
7. Export Declarations
8. Practical Ingestion & Usage Examples
9. Typed Error Model & Edge Cases
10. Thread-Safety, Ownership, Execution Class & Complexity Summary
11. Equivalent Features in Other Languages / Systems
12. Performance & Platform Notes
13. Testing & Benchmark Guidance
14. Addendum Export Declarations

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$lib::sys::proc` manages task lifecycles, kernel resource quotas, and hardened sandbox containment:

| Sub-Namespace | Core Responsibilities | Memory Tier Binding | Exec |
| :--- | :--- | :--- | :--- |
| **`$lib::sys::proc::table`** | Universal distributed process table, global `NODE-ID@PORT-ID` task locators, parent/child tree, exit status and rusage | `$vmem.$tier2_dram` | COMPUTE (remote ops ASYNC) |
| **`$lib::sys::proc::quota`** | Multi-dimensional resource accounting (CPU cores, GPU memory, RAM, IOPS, disk, pids) with soft/hard limits | `$vmem.$tier0_cache` (Atomic Counters) | COMPUTE; enforcement writes ASYNC |
| **`$lib::sys::proc::sandbox`**| MicroVM / OCI container / WASM sandboxing, restricted capability masks, seccomp-bpf, Landlock, cgroups v2 | Host Kernel Virtualization | ASYNC |
| **`$lib::sys::proc::signals`**| Inter-process task signals, graceful drain arbitration, priority preemption | Host Kernel Signal Queue | ASYNC (delivery acks) |

- **Task Preemption & Software Trap Bridge**: Sandboxed task signal dispatch (`$lib::sys::proc::signals`) and priority preemption integrate with `InterruptKind::SoftwareTrap`, `TimerInterrupt`, and `IsrErrorBridge` in [`$std::interrupts`](../../std/systems/std-interrupts-library.md).
- **Defence in depth** (every sandbox applies all layers that the host supports; absence of a layer is reported in `SandboxReport.degraded`): (1) namespaces (`PID`, `NET`, `MNT`, `IPC`, `UTS`, `USER`, `CGROUP`, `TIME`), (2) cgroup v2 limits, (3) capability bounding set drop + `no_new_privs`, (4) seccomp-bpf syscall allowlist, (5) Landlock filesystem/network rules, (6) read-only / `nosuid,nodev,noexec` bind mounts, (7) rlimits as the last backstop.

---

# 2. UNIVERSAL PROCESS TABLE ($lib::sys::proc::table)

Every executing task, job, or command is registered as a unique row in the process table. A `process_id` is a `u64` allocated from a per-cluster Snowflake-style generator (`41-bit ms | 10-bit node | 12-bit sequence`), so IDs are globally unique and time-ordered and never reused within the lifetime of the table (unlike OS PIDs, which are recycled; the OS PID is carried separately as `os_pid`/`pidfd`).

## 2.1 Types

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

$struct: ExtendedQuota {
    ResourceQuota base;
    u32 max_pids;                 # cgroup pids.max (fork bomb guard); 0 = unlimited
    u64 ram_soft_bytes;           # memory.high: throttle point before the hard limit; 0 = 90% of max_ram_bytes
    u64 swap_max_bytes;           # memory.swap.max; 0 = no swap
    u64 max_read_bps;             # io.max rbps; 0 = unlimited
    u64 max_write_bps;            # io.max wbps
    u32 cpu_weight;               # cpu.weight 1..=10000 (default 100)
    u64 max_open_files;           # RLIMIT_NOFILE
    u64 max_wall_time_ms;         # absolute run-time ceiling; 0 = none (SigForceKill at expiry)
}

$struct: ExitStatus {
    bool exited;                  # true: normal exit, false: killed by signal
    i32 exit_code;                # valid when exited
    i32 term_signal;              # valid when !exited
    bool core_dumped;
    bool oom_killed;              # cgroup memory.events oom_kill > 0
    u64 wall_time_ns;
}

$struct: ResourceUsage {          # getrusage(RUSAGE_CHILDREN) + cgroup stat
    u64 user_ns;
    u64 system_ns;
    u64 max_rss_bytes;
    u64 io_read_bytes;
    u64 io_write_bytes;
    u64 voluntary_ctx_switches;
    u64 involuntary_ctx_switches;
    u64 page_faults_major;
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

$struct: ProcessFilter {
    Option[ProcessExecutionState] state;
    Option[string] node_id;
    Option[u64] parent_id;
    Option[string] name_prefix;
    u32 min_priority;
}
```

## 2.2 `UniversalProcessTable`

```vetra
$class: "UniversalProcessTable" {
    $field: $dict<u64, ProcessDescriptor>: table;

    $static $fn:"new"() -> UniversalProcessTable;                                                   # COMPUTE
    $fn:"admit_process"(&mut self, string name, NodePortLocator locator, ResourceQuota quota, u32 priority) -> Result[ProcessDescriptor, string];   # COMPUTE (original signature)
    $fn:"admit_checked"(&mut self, string name, NodePortLocator locator, ExtendedQuota quota, u32 priority, Option[u64] parent_id) -> Result[ProcessDescriptor, SysProcError];  # COMPUTE; node-local admission control (sum of admitted quotas <= node capacity x overcommit)
    $fn:"admit_remote"(&mut self, string name, NodePortLocator locator, ExtendedQuota quota, u32 priority) -> $handle[Result[ProcessDescriptor, SysProcError]];  # ASYNC; two-phase admit against the target node
    $fn:"get_process"(&self, u64 process_id) -> Option[ProcessDescriptor];                          # COMPUTE
    $fn:"update_resource_usage"(&mut self, u64 process_id, u64 cpu_delta_ns, u64 current_ram) -> Result[void, string];   # COMPUTE (original); drives the throttle/OOM transitions
    $fn:"terminate_process"(&mut self, u64 process_id, i32 signal_code) -> Result[void, string];    # COMPUTE: marks the row; delivery is ProcessSignalArbiter's job
    $fn:"wait"(&self, u64 process_id) -> $handle[Result[ExitStatus, SysProcError]];                 # ASYNC; resolves on pidfd readiness (local) or an exit event (remote)
    $fn:"usage"(&self, u64 process_id) -> Result[ResourceUsage, SysProcError];                       # COMPUTE: last sample; ERR_SYS_PROC_NOT_FOUND
    $fn:"list_processes"(&self) -> $list<ProcessDescriptor>;                                         # COMPUTE; O(N)
    $fn:"query"(&self, ProcessFilter f) -> $list<ProcessDescriptor>;                                 # COMPUTE; index-assisted
    $fn:"children"(&self, u64 process_id) -> $list<u64>;                                             # COMPUTE
    $fn:"reap"(&mut self, u64 process_id) -> Result[ExitStatus, SysProcError];                       # COMPUTE; archives the row, ERR_SYS_PROC_INVALID_STATE unless Terminated
    $fn:"watch"(&self, ProcessFilter f) -> $stream[ProcessDescriptor];                               # ASYNC stream of state transitions (PENDING R2-F3-07)
}
```

Semantics:

1. **Admission control**: `admit_checked` sums `ExtendedQuota.base` over non-`Reaped` rows on the target node and refuses with `ERR_SYS_PROC_QUOTA_EXCEEDED` when `sum + requested > capacity * overcommit_ratio` (defaults: CPU `1.0`, RAM `1.0`, GPU VRAM `1.0`, IOPS `1.0`, disk `1.0`; overcommit is configurable per dimension but VRAM overcommit is rejected).
2. **Tree semantics**: `terminate_process` on a parent with `parent_id` children first signals children (`SigGracefulDrain`) and applies the same escalation; orphans are re-parented to the sandbox init (PID 1 of the PID namespace) which reaps zombies.
3. **Remote admission** is two-phase: the target node reserves quota (`Admitted`, lease with TTL = 30 s), the originator commits within the lease, otherwise the reservation lapses (no leaked quota).
4. **IDs**: `process_id` is never recycled; `get_process` on a reaped ID returns `None` after the archive retention (default 1 h) elapses.

---

# 3. RESOURCE QUOTA CONTROLLER ($lib::sys::proc::quota)

`QuotaController` translates `ExtendedQuota` into kernel enforcement and watches for violations. Mapping (Linux cgroup v2; other platforms degrade as noted):

| Quota field | cgroup v2 file | Windows Job Object | macOS / BSD | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `max_cpu_cores` | `cpu.max` = `"<quota_us> <period_us>"` (`period 100000`, `quota = cores * 100000`) | `JobObjectCpuRateControlInformation` (hard cap) | `setrlimit(RLIMIT_CPU)` (time only) | fractional cores supported (`0.25`) |
| `cpu_weight` | `cpu.weight` | CPU rate weight | `nice` | relative share under contention |
| `max_ram_bytes` / `ram_soft_bytes` | `memory.max` / `memory.high` | `JobMemoryLimit` | `RLIMIT_AS` (best effort) | hard limit -> OOM kill inside cgroup |
| `swap_max_bytes` | `memory.swap.max` | n/a | n/a | |
| `max_iops` / `max_read_bps` / `max_write_bps` | `io.max` (`riops`, `wiops`, `rbps`, `wbps` per device) | I/O rate control | n/a | requires the block device major:minor |
| `max_disk_bytes` | project quota (`xfs`/`ext4` `prjquota`) or overlay upper size | disk quota | APFS quota | not a cgroup control |
| `max_pids` | `pids.max` | `ActiveProcessLimit` | `RLIMIT_NPROC` | fork-bomb guard |
| `max_gpu_vram_bytes` | device-plugin / driver limit (CUDA MPS `CUDA_MPS_PINNED_DEVICE_MEM_LIMIT`, ROCm cgroup `amdgpu`) | n/a | n/a | enforced by the accelerator runtime, `E9200`-range engines |

```vetra
$enum: QuotaDimension : u8 { Cpu = 0, Ram = 1, GpuVram = 2, Iops = 3, Disk = 4, Pids = 5, WallTime = 6 }

$struct: QuotaViolation {
    u64 process_id;
    QuotaDimension dimension;
    u64 limit;
    u64 observed;
    bool hard;                    # true: hard limit hit (kill), false: soft limit (throttle)
}

$struct: PressureSample {        # PSI: /proc/pressure/* or cgroup *.pressure
    f64 cpu_some_avg10;
    f64 mem_some_avg10;
    f64 mem_full_avg10;
    f64 io_some_avg10;
}

$class: "QuotaController" {
    $static $fn:"new"(string cgroup_root) -> Result[QuotaController, SysProcError];                # COMPUTE; ERR_SYS_PROC_CGROUP_SETUP_FAILED when cgroup v2 is not mounted
    $fn:"apply"(&mut self, u64 process_id, ExtendedQuota q) -> $handle[Result[void, SysProcError]];   # ASYNC; creates the cgroup, writes the controller files (needs $cap_sys_admin)
    $fn:"update"(&mut self, u64 process_id, ExtendedQuota q) -> $handle[Result[void, SysProcError]];  # ASYNC; live resize
    $fn:"sample"(&self, u64 process_id) -> Result[ResourceUsage, SysProcError];                      # COMPUTE; reads cgroup stat files (memory.current, cpu.stat, io.stat)
    $fn:"pressure"(&self, u64 process_id) -> Result[PressureSample, SysProcError];                   # COMPUTE
    $fn:"violations"(&self) -> $stream[QuotaViolation];                                              # ASYNC stream driven by memory.events / cgroup.events inotify
    $fn:"remove"(&mut self, u64 process_id) -> $handle[Result[void, SysProcError]];                  # ASYNC; kills remaining members (cgroup.kill), waits for populated=0, rmdir
}
```

Enforcement policy: a soft breach (`memory.high`, CPU throttling ratio `nr_throttled/nr_periods > 0.25`, IOPS cap) moves the row to `QuotaThrottled` (kernel already throttles; the library records it); a hard breach (`memory.events` `oom_kill` incremented, `max_wall_time_ms` expiry, `pids.max` fork failures) moves it to `Terminated` with `ExitStatus.oom_killed = true` where applicable. Violations are published on the stream and recorded through [`lib-sys-observability-security-library.md`](lib-sys-observability-security-library.md).

---

# 4. VIRTUAL SANDBOX CONTAINMENT ($lib::sys::proc::sandbox)

Provides secure, hardware-isolated or containerized sandbox environments for running un-trusted or multi-tenant code.

## 4.1 Types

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

$enum: SeccompAction : u8 {
    Allow = 0, Errno = 1, Trap = 2, Kill = 3, KillProcess = 4, Log = 5, Notify = 6   # SECCOMP_RET_* (Notify = user notification supervisor)
}

$struct: BindMount {
    string host_path;
    string sandbox_path;
    bool read_only;               # always MS_RDONLY|MS_BIND|MS_REC remount when true
    bool allow_exec;              # false: MS_NOEXEC
}

$struct: LandlockRule {
    string path;
    u64 access;                   # bitmask LANDLOCK_ACCESS_FS_* (READ_FILE, READ_DIR, WRITE_FILE, EXECUTE, REMOVE_*, MAKE_*, TRUNCATE, ...)
}

$struct: NetworkPolicy {
    bool allow_loopback;
    bool allow_outbound;
    $list<string> allow_egress_cidrs;     # nftables set inside the sandbox netns
    $list<u16> allow_connect_ports;       # also expressed as LANDLOCK_ACCESS_NET_CONNECT_TCP rules on Linux >= 6.7
    $list<u16> allow_bind_ports;
    Option[string] dns_server;            # resolv.conf inside the sandbox
}

$struct: SandboxProfile {
    SandboxIsolationPolicy policy;
    ExtendedQuota quota;
    SeccompAction default_action;         # action for syscalls not in allowed_syscalls (default Errno(EPERM))
    $list<BindMount> mounts;
    $list<LandlockRule> landlock;
    NetworkPolicy network;
    $list<string> capabilities_keep;      # bounding set kept; empty = drop all
    bool no_new_privs;                    # default true
    u32 uid_in_sandbox;                   # default 65534
    $dict<string, string> env;
    string workdir;
    Option[string] hostname;
}

$struct: SandboxReport {
    string sandbox_id;
    SandboxIsolationLevel level;
    $list<string> layers_applied;         # "pidns", "netns", "cgroup2", "seccomp", "landlock", ...
    $list<string> degraded;               # layers requested but unavailable on this host (e.g. "landlock-net: kernel < 6.7")
    u64 boot_time_ns;
}
```

## 4.2 `VirtualSandboxCell`

```vetra
$class: "VirtualSandboxCell" {
    $field: string sandbox_id;
    $field: SandboxIsolationPolicy policy;

    $static $fn:"create"(string sandbox_id, SandboxIsolationPolicy policy) -> Result[VirtualSandboxCell, string];     # original signature (see create_with_profile)
    $static $fn:"create_with_profile"(string sandbox_id, SandboxProfile profile) -> $handle[Result[(VirtualSandboxCell, SandboxReport), SysProcError]];  # ASYNC (boot)
    $fn:"execute_task"(&mut self, string binary_path, $list<string> args) -> Result[i32, string];                   # original signature
    $fn:"spawn"(&mut self, string binary_path, $list<string> args, $dict<string, string> env) -> $handle[Result[u64, SysProcError]];    # ASYNC; returns process_id once exec succeeded
    $fn:"run"(&mut self, string binary_path, $list<string> args, Option[u64] timeout_ms) -> $handle[Result[ExitStatus, SysProcError]];  # ASYNC; spawn + wait + timeout escalation
    $fn:"copy_in"(&mut self, string host_path, string sandbox_path) -> $handle[Result[u64, SysProcError]];            # ASYNC; bytes copied
    $fn:"copy_out"(&mut self, string sandbox_path, string host_path) -> $handle[Result[u64, SysProcError]];           # ASYNC
    $fn:"pause"(&mut self) -> $handle[Result[void, SysProcError]];                                                    # ASYNC; cgroup.freeze = 1, resolves when frozen (cgroup.events frozen 1)
    $fn:"resume"(&mut self) -> $handle[Result[void, SysProcError]];                                                   # ASYNC
    $fn:"snapshot"(&mut self, string path) -> $handle[Result[u64, SysProcError]];                                     # ASYNC; MicroVmKvm only: vCPU+memory+device state; others ERR_SYS_PROC_UNSUPPORTED
    $fn:"stats"(&self) -> Result[ResourceUsage, SysProcError];                                                        # COMPUTE
    $fn:"destroy"(&mut self) -> $handle[Result[void, SysProcError]];                                                  # ASYNC; kill all, unmount, zeroize secret mounts (SYNC-GATE zeroization), rmdir cgroup
}
```

Backend mapping:

| `SandboxIsolationLevel` | Mechanism | Boot | Isolation strength | Syscall surface |
| :--- | :--- | :--- | :--- | :--- |
| `ContainerOci` | `clone3` with `CLONE_NEW*`, `pivot_root`, cgroup v2, seccomp, Landlock (see [`lib-virt-container-library.md`](../virt/lib-virt-container-library.md)) | `~10..30 ms` | shared kernel (kernel-exploit risk) | host kernel, filtered by seccomp |
| `MicroVmKvm` | KVM microVM (Firecracker-class: virtio-net/blk/vsock only, no PCI/ACPI), see [`lib-virt-hypervisor-library.md`](../virt/lib-virt-hypervisor-library.md) and [`lib-virt-virtio-library.md`](../virt/lib-virt-virtio-library.md) | `~125 ms` | hardware (separate kernel) | guest kernel only; host exposure = VMM + KVM ioctls |
| `WasmIsolation` | linear-memory SFI + WASI capabilities, see [`lib-virt-wasm-library.md`](../virt/lib-virt-wasm-library.md) | `< 1 ms` | software fault isolation + host syscall mediation | WASI imports only |

`allowed_syscalls` semantics: the list names syscalls (e.g. `"read"`, `"write"`, `"openat"`, `"futex"`); the library compiles it into a classic-BPF/seccomp filter ordered by call frequency (hot syscalls first, binary-searched jump table beyond 32 entries), checks `seccomp_data.arch` first (reject foreign ABIs, e.g. x32/compat32) and applies `default_action` otherwise. Argument-level filtering (e.g. `clone` flags, `socket` domain) uses `LandlockRule`/`NetworkPolicy` or `SeccompAction::Notify` for a supervisor.

---

# 5. INTER-PROCESS TASK SIGNALS & DRAIN ARBITRATION ($lib::sys::proc::signals)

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

$struct: DrainPolicy {
    u32 grace_ms;                 # wait after SigGracefulDrain (default 10_000)
    u32 preempt_ms;               # wait after SigPreemptYield before escalation (default 2_000)
    bool kill_process_group;      # SIGKILL the whole cgroup via cgroup.kill instead of one pid
}

$class: "ProcessSignalArbiter" {
    $static $fn:"new"() -> ProcessSignalArbiter;                                                      # COMPUTE
    $fn:"dispatch_signal"(&self, TaskSignalEnvelope sig) -> Result[bool, string];                     # original signature; true when delivered
    $fn:"dispatch_async"(&self, TaskSignalEnvelope sig) -> $handle[Result[bool, SysProcError]];       # ASYNC; resolves when the target acknowledged (or the table row moved to Terminated)
    $fn:"drain_and_preempt"(&self, u64 process_id, u32 grace_ms) -> Result[void, string];             # original signature
    $fn:"drain"(&self, u64 process_id, DrainPolicy policy) -> $handle[Result[ExitStatus, SysProcError]];  # ASYNC; ERR_SYS_PROC_DRAIN_TIMEOUT only if even SIGKILL did not reap within 5 s (D-state process)
    $fn:"drain_node"(&self, string node_id, DrainPolicy policy) -> $handle[Result[u32, SysProcError]];    # ASYNC; drains every process on the node, returns the count
}
```

Signal mapping to OS primitives (Linux/POSIX; Windows maps to Job Object events):

| `TaskSignalKind` | Linux delivery | Default grace | Escalates to |
| :--- | :--- | :--- | :--- |
| `SigGracefulDrain` | `SIGTERM` via `pidfd_send_signal` (not racy against PID reuse) | `grace_period_ms` | `SigForceKill` |
| `SigPreemptYield` | `SIGUSR1` (cooperative checkpoint request) + lowers `cpu.weight` to 1 | `preempt_ms` | `SigGracefulDrain` |
| `SigQuotaThrottle` | writes the reduced `cpu.max` / `memory.high`; no signal | n/a | none |
| `SigForceKill` | `cgroup.kill = 1` (atomic whole-cgroup `SIGKILL`) or `pidfd_send_signal(SIGKILL)` | none | none |

---

# 6. FORMAL STATE MACHINE: PROCESS EXECUTION LIFECYCLE ($stmac)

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

    $transition: ($from <- &$state_proc_admitted, $to <- &$state_proc_terminated, $guard <- (provision_failed == true)) {
        $current_state <- &$state_proc_terminated;
    }

    $transition: ($from <- &$state_proc_sandbox_provisioned, $to <- &$state_proc_terminated, $guard <- (exec_failed == true)) {
        $current_state <- &$state_proc_terminated;
    }

    $transition: ($from <- &$state_proc_terminated, $to <- &$state_proc_reaped, $guard <- (cleanup_done == true)) {
        $current_state <- &$state_proc_reaped;
    }
}
```

Guard ownership: `sandbox_ready` is set by `create_with_profile`'s handle completing; `exec_started` by `spawn` returning `Ok`; `quota_exceeded` / `usage_normalized` by `QuotaController` (hysteresis: normalised only after 3 consecutive samples under 80% of the soft limit, to prevent flapping); `task_finished` / `killed_by_oom` by the `pidfd` exit event; `cleanup_done` by `destroy`'s handle. Failure edges (`provision_failed`, `exec_failed`) were added so a process that never started still reaches `Reaped` and its quota reservation is released.

---

# 7. EXPORT DECLARATIONS ($export)

Public APIs conforming to the 22-category taxonomy:

```vetra
$export: {
    $obj: {
        UniversalProcessTable,
        QuotaController,
        VirtualSandboxCell,
        ProcessSignalArbiter
    };
    $struct: {
        NodePortLocator,
        ResourceQuota,
        ExtendedQuota,
        ExitStatus,
        ResourceUsage,
        ProcessDescriptor,
        ProcessFilter,
        QuotaViolation,
        PressureSample,
        SandboxIsolationPolicy,
        BindMount,
        LandlockRule,
        NetworkPolicy,
        SandboxProfile,
        SandboxReport,
        TaskSignalEnvelope,
        DrainPolicy,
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
        SeccompAction,
        QuotaDimension,
        TaskSignalKind
    };
    $stmac: {
        process_table_execution_fsm
    }
}
```

---

# 8. PRACTICAL INGESTION & USAGE EXAMPLES

## 8.1 Process Table Registration & Quota Tracking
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

    $match: proc {
        Ok(desc) => $std::io::println("Admitted process ID: {desc.process_id}"),
        Err(err)  => $std::io::println("Process admission failed: {err}")
    }
}
```

## 8.2 Untrusted job: micro-VM-free container sandbox with deadline and OOM detection (ASYNC)
```vetra
at $env:$path::$installed <- "lib.sys.proc" get {
    "VirtualSandboxCell", "SandboxProfile", "SandboxIsolationPolicy", "SandboxIsolationLevel", "ExtendedQuota",
    "ResourceQuota", "NetworkPolicy", "BindMount", "SeccompAction", "ExitStatus"
}

$async $fn:"run_untrusted_plugin"(string wasm_free_binary, $list<string> args) -> Result[ExitStatus, SysProcError] {
    $var: SandboxProfile profile <- SandboxProfile(
        policy: SandboxIsolationPolicy(
            level: SandboxIsolationLevel::ContainerOci, allow_network: false,
            allowed_syscalls: ["read", "write", "openat", "close", "mmap", "munmap", "brk", "futex", "exit_group",
                               "rt_sigaction", "rt_sigprocmask", "clock_gettime", "getrandom", "fstat", "lseek"],
            bound_directories: ["/opt/plugins/ro"],
            limits: ResourceQuota(max_cpu_cores: 1.0, max_ram_bytes: 512u64 * 1024u64 * 1024u64,
                                  max_gpu_vram_bytes: 0u64, max_iops: 2000u64, max_disk_bytes: 64u64 * 1024u64 * 1024u64)),
        quota: ExtendedQuota(
            base: ResourceQuota(max_cpu_cores: 1.0, max_ram_bytes: 512u64 * 1024u64 * 1024u64, max_gpu_vram_bytes: 0u64,
                                max_iops: 2000u64, max_disk_bytes: 64u64 * 1024u64 * 1024u64),
            max_pids: 64u32, ram_soft_bytes: 0u64, swap_max_bytes: 0u64, max_read_bps: 0u64, max_write_bps: 0u64,
            cpu_weight: 100u32, max_open_files: 256u64, max_wall_time_ms: 30000u64),
        default_action: SeccompAction::Errno,
        mounts: [BindMount(host_path: "/opt/plugins/ro", sandbox_path: "/plugin", read_only: true, allow_exec: true)],
        landlock: [],
        network: NetworkPolicy(allow_loopback: false, allow_outbound: false, allow_egress_cidrs: [],
                               allow_connect_ports: [], allow_bind_ports: [], dns_server: None),
        capabilities_keep: [], no_new_privs: true, uid_in_sandbox: 65534u32, env: {}, workdir: "/", hostname: Some("sbx"));

    $var: (VirtualSandboxCell cell, SandboxReport report) <- $await VirtualSandboxCell.create_with_profile("job-7731", profile)?;
    $std::io::println("sandbox layers: {report.layers_applied}  degraded: {report.degraded}");

    $var: ExitStatus st <- $await cell.run("/plugin/main", args, Some(25000u64))?;   # 25 s < 30 s wall ceiling
    $await cell.destroy()?;
    $ret Ok(st);
}
```

## 8.3 Rolling node drain
```vetra
at $env:$path::$installed <- "lib.sys.proc" get { "ProcessSignalArbiter", "DrainPolicy" }

$async $fn:"drain_before_maintenance"(string node_id) -> Result[u32, SysProcError] {
    $var: ProcessSignalArbiter arb <- ProcessSignalArbiter.new();
    $ret $await arb.drain_node(node_id, DrainPolicy(grace_ms: 20000u32, preempt_ms: 3000u32, kill_process_group: true));
}
```

---

# 9. TYPED ERROR MODEL & EDGE CASES (`$lib::sys::proc`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `SysProcError` -> `@error_band("E10780..E10799")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E10780..E10799")
$enum: SysProcError : u16 {
    ERR_SYS_PROC_NOT_FOUND              = 10780,   # (was ErrProcessNotFound(u64))
    ERR_SYS_PROC_QUOTA_EXCEEDED         = 10781,   # Exceeded CPU/RAM/VRAM/IOPS/disk budget or node admission capacity (was ErrQuotaExceeded)
    ERR_SYS_PROC_SANDBOX_PROVISION_FAILED = 10782, # (was ErrSandboxProvisionFailed)
    ERR_SYS_PROC_SYSCALL_BLOCKED        = 10783,   # seccomp Kill/Trap/Errno action fired (was ErrSyscallBlocked)
    ERR_SYS_PROC_CGROUP_SETUP_FAILED    = 10784,   # cgroup v2 absent, controller not delegated, write EACCES (was ErrCgroupSetupFailed)
    ERR_SYS_PROC_DRAIN_TIMEOUT          = 10785,   # even SIGKILL did not reap (uninterruptible sleep) (was ErrDrainTimeout)
    ERR_SYS_PROC_INVALID_STATE          = 10786,   # operation not legal in the current process_table_execution_fsm state
    ERR_SYS_PROC_CAPABILITY_DENIED      = 10787,   # missing $cap_* token (capability trap)
    ERR_SYS_PROC_UNSUPPORTED            = 10788,   # feature not available at this isolation level or host (snapshot on a container, Landlock < ABI 1)
    ERR_SYS_PROC_EXEC_FAILED            = 10789,   # execve in the sandbox failed (ENOENT/EACCES/ENOEXEC)
    ERR_SYS_PROC_TIMEOUT                = 10790,   # run() deadline reached and the process was killed
    ERR_SYS_PROC_OOM_KILLED             = 10791,   # cgroup OOM killer terminated the task
    ERR_SYS_PROC_PIDS_LIMIT             = 10792,   # pids.max reached; fork/clone returned EAGAIN
    ERR_SYS_PROC_MOUNT_DENIED           = 10793,   # bind mount target outside bound_directories or escapes via symlink
    ERR_SYS_PROC_POLICY_INVALID         = 10794,   # unknown syscall name, empty profile, conflicting NetworkPolicy
    ERR_SYS_PROC_REMOTE_UNREACHABLE     = 10795,   # target node did not answer the two-phase admit
    ERR_SYS_PROC_ADMISSION_LEASE_LAPSED = 10796,   # reserved quota expired before commit
    ERR_SYS_PROC_SIGNAL_FAILED          = 10797,   # pidfd_send_signal failed (ESRCH raced with exit is NOT an error)
    ERR_SYS_PROC_COPY_FAILED            = 10798,   # copy_in/copy_out I/O or path-escape failure
    ERR_SYS_PROC_INTERNAL               = 10799
}

$fn:"sys_proc_error_message"(SysProcError err) -> string;
$fn:"sys_proc_error_is_retryable"(SysProcError err) -> bool;     # REMOTE_UNREACHABLE, ADMISSION_LEASE_LAPSED, PIDS_LIMIT (after backoff)
```

All 20 codes of the band are used. The original payload-carrying variants (`ErrProcessNotFound(u64)`, `ErrDrainTimeout(u64)`) become plain discriminants; the offending `process_id` is carried in the structured diagnostic (`$diag` context) of the returned `Err`.


> **PENDING CONVENTION (R2-H1-04)**: conventions forbid mixing explicit discriminants with payloads (`oop-and-meta-programming.md` §enum rules), so the payload-carrying variants of the original draft keep their data in a structured error diagnostic attached to the returned `Err` (documented here as the "structured diagnostic (`$diag` context)"); a normative `$diag` attachment API for error values is not yet defined.

**Edge cases**:
- `UniversalProcessTable.update_resource_usage` transitions `process_table_execution_fsm` to `$state_proc_quota_throttled` when `current_ram` approaches `quota.max_ram_bytes` (soft limit) and terminates with OOM (`$state_proc_terminated`) when hard limit is breached.
- `VirtualSandboxCell` mounts `bound_directories` with `MS_NOSUID | MS_NODEV` and applies `seccomp-bpf` allowlists (`allowed_syscalls`) before `execve`. `no_new_privs` is set **before** the seccomp filter is installed (required for unprivileged seccomp), and the capability bounding set is dropped before `execve`.
- `ProcessSignalArbiter.drain_and_preempt` sends `SigGracefulDrain`, waits `grace_ms`, and escalates to `SigForceKill` (`SIGKILL`) if the task has not exited. The signal goes through `pidfd_send_signal`, so a recycled OS PID can never be hit.
- **ESRCH race**: signalling a process that exited between the table lookup and the signal is success (`Ok(false)` from `dispatch_signal`), not an error.
- **D-state (uninterruptible sleep)**: `SIGKILL` cannot reap a process stuck in an NFS/driver call; `drain` reports `ERR_SYS_PROC_DRAIN_TIMEOUT` after 5 s and leaves the row in `Terminated` (not `Reaped`) so quota stays accounted until the kernel releases it.
- **seccomp TOCTOU**: pointer arguments cannot be validated safely in BPF; path decisions belong to Landlock or a `Notify` supervisor that re-reads memory via `process_vm_readv` and `SECCOMP_IOCTL_NOTIF_ID_VALID`.
- **Bind-mount escape**: `bound_directories` are resolved with `openat2(RESOLVE_BENEATH | RESOLVE_NO_MAGICLINKS)`; any symlink leaving the root yields `ERR_SYS_PROC_MOUNT_DENIED`.
- **cgroup v1 hosts**: unsupported; `QuotaController.new` fails with `ERR_SYS_PROC_CGROUP_SETUP_FAILED` (hybrid mode: unified hierarchy at `/sys/fs/cgroup/unified` is used when present).
- **Windows / macOS**: `ContainerOci` and `MicroVmKvm` return `ERR_SYS_PROC_UNSUPPORTED`; `WasmIsolation` works everywhere.

---

# 10. THREAD-SAFETY, OWNERSHIP, EXECUTION CLASS & COMPLEXITY SUMMARY

| Type | Send | Sync | Ownership | Time Complexity | Exec |
| :--- | :-: | :-: | :--- | :--- | :-: |
| `UniversalProcessTable` | yes | yes (sharded RwLock table) | Owns `ProcessDescriptor` map | `O(1)` admit/get/update; `O(N)` list; `O(log N + k)` indexed `query` | COMPUTE (`wait`, `admit_remote`, `watch` ASYNC) |
| `QuotaController` | yes | yes (per-cgroup mutex) | Owns cgroup directories it created (removed on `remove`/`$drop`) | `O(1)` apply (a handful of file writes) | COMPUTE `sample`; ASYNC `apply`/`remove` |
| `VirtualSandboxCell` | yes | no | Owns OCI/KVM/WASM sandbox (`$drop` destroys, best effort; call `destroy()` for a checked teardown) | `O(1)` pause/resume | ASYNC |
| `ProcessSignalArbiter` | yes | yes | Stateless signal router | `O(1)` dispatch | ASYNC |

---

# 11. EQUIVALENT FEATURES IN OTHER LANGUAGES / SYSTEMS

| Capability | C / C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| OCI / KVM / WASM Sandbox | `libcontainer` / `libkrun` / `bubblewrap` / `nsjail` | `docker-py`, `podman-py` | `youki` / `firecracker` / `birdcage` / `extrasafe` | none | `VirtualSandboxCell` |
| seccomp-bpf | `libseccomp` | `pyseccomp` | `seccompiler`, `libseccomp` | none | `SandboxProfile.allowed_syscalls` + `SeccompAction` |
| Landlock | `landlock_*` syscalls / `landlock.h` | `landlock` | `landlock` crate | none | `LandlockRule` |
| Multi-resource Quota | `libcgroup` / `systemd` `sd_bus` | `cgroupspy` | `cgroups-rs` | none | `QuotaController`, `ExtendedQuota` |
| `pidfd` supervision | `pidfd_open(2)` | `os.pidfd_open` | `pidfd` / `tokio::process` (`pidfd` on Linux) | `ProcessHandle` (no pidfd) | `UniversalProcessTable.wait` |
| Distributed Process Table | Slurm (`squeue`/`slurmctld`) / Nomad | Ray / Dask | custom | `ProcessHandle` | `UniversalProcessTable` |
| Job queue admission/overcommit | Kubernetes `ResourceQuota`/`LimitRange` | Kubernetes client | `kube` | fabric8 | `admit_checked` |
| Graceful drain | Kubernetes `preStop` + `terminationGracePeriodSeconds` | `signal` handlers | `tokio::signal` | `Runtime.addShutdownHook` | `ProcessSignalArbiter.drain` |
| PSI pressure | `/proc/pressure/*` | `psutil` (partial) | `procfs` | none | `QuotaController.pressure` |

Not provided: Java security manager sandboxing (removed upstream), Windows AppContainer/Job Object nesting beyond the quota mapping in §3, Solaris zones/FreeBSD jails (Vetra's FreeBSD story is `ContainerOci` on `jail(2)` with `rctl`, tracked outside this document).

---

# 12. PERFORMANCE & PLATFORM NOTES

- **Isolation Latency**: `WasmIsolation` boots in `< 1 ms`, `ContainerOci` (namespaces + cgroups v2) in `~10–30 ms`, and `MicroVmKvm` in `~125 ms` (snapshot restore `~5–20 ms` with memory mapped copy-on-write from a template).
- **Platforms**: Full `ContainerOci` + `MicroVmKvm` requires Linux (`cgroups v2`, `seccomp`, `/dev/kvm`); `WasmIsolation` runs portably across Linux, macOS, and Windows.
- **Seccomp cost**: a 20-syscall allowlist compiled as a binary-search jump table adds `~30–60 ns` per syscall; filters should be ordered so `read/write/futex/clock_gettime` are matched first. The vDSO calls (`clock_gettime`, `gettimeofday`) bypass seccomp.
- **Table scalability**: the process table is sharded by `process_id % 64` with per-shard RwLocks; admission against a node uses an atomic capacity counter (`$tier0_cache` resident), so `admit_checked` scales to `> 500k` admits/s per node. `query` uses secondary indexes on `(state)`, `(node_id)` and `(parent_id)`.
- **Quota sampling**: cgroup stat files are read at `1 Hz` by default (`0.1 s` for `QuotaThrottled` rows); `memory.events` / `cgroup.events` changes are inotify-driven so OOM/violation reaction latency is `< 10 ms` and independent of the sampling period.
- **x86-64 / ARM64**: syscall numbers differ per architecture; the profile compiler maps names through the architecture's table and refuses names that do not exist on the target (`ERR_SYS_PROC_POLICY_INVALID`) instead of silently dropping them (e.g. `open`, `fork` do not exist on ARM64; `openat`, `clone3` do).

---

# 13. TESTING & BENCHMARK GUIDANCE

- Mandatory test matrix: (1) quota throttle + OOM kill state transitions, (2) disallowed syscall trap in `VirtualSandboxCell`, (3) `drain_and_preempt` escalation to `SigForceKill`, (4) `destroy()` cgroup cleanup with zero leaked processes, (5) fork-bomb containment via `pids.max`, (6) bind-mount symlink escape rejection, (7) admission control arithmetic under concurrent `admit_checked`, (8) two-phase remote admit lease lapse.

```vetra
$test: "oom_kill_moves_row_to_terminated_with_oom_flag" {
    $var: UniversalProcessTable t <- UniversalProcessTable.new();
    $var: ProcessDescriptor d <- t.admit_checked("hog", NodePortLocator(node_id: "n1", port: 1u16),
        ExtendedQuota(base: ResourceQuota(max_cpu_cores: 1.0, max_ram_bytes: 64u64 * 1024u64 * 1024u64, max_gpu_vram_bytes: 0u64,
                                          max_iops: 0u64, max_disk_bytes: 0u64),
                      max_pids: 8u32, ram_soft_bytes: 0u64, swap_max_bytes: 0u64, max_read_bps: 0u64, max_write_bps: 0u64,
                      cpu_weight: 100u32, max_open_files: 64u64, max_wall_time_ms: 0u64), 1u32, None).unwrap();
    t.update_resource_usage(d.process_id, 1000u64, 60u64 * 1024u64 * 1024u64).unwrap();      # 93% of limit: soft breach
    assert(t.get_process(d.process_id).unwrap().state == ProcessExecutionState::QuotaThrottled);
    t.update_resource_usage(d.process_id, 1000u64, 70u64 * 1024u64 * 1024u64).unwrap();      # over hard limit
    assert(t.get_process(d.process_id).unwrap().state == ProcessExecutionState::Terminated);
}

$test: "force_kill_escalation_after_grace" {
    # Spawns a sandboxed child that ignores SIGTERM; drain() must still return within grace + 1 s with term_signal == 9.
    $var: ExitStatus st <- arb.drain(pid_ignoring_sigterm, DrainPolicy(grace_ms: 200u32, preempt_ms: 0u32, kill_process_group: false)).await_blocking_in_test().unwrap();
    assert(!st.exited && st.term_signal == 9);
}

$bench: "sandbox_cold_start_container_oci"(iterations: 200, warmup: 20) {
    black_box(VirtualSandboxCell.create_with_profile("b", minimal_profile).await_blocking_in_test());
}
```

> **PENDING CONVENTION (R2-C3-02)**: `h.await_blocking_in_test()` (test/bench bodies only) is the shared test-only blocking wait on a `$handle[T]`; reused from that gap, nothing new is proposed here.

- Benchmark sandbox cold-start latency (ms) across `WasmIsolation`, `ContainerOci`, and `MicroVmKvm`; `admit_checked` throughput (ops/s) at 1, 8, 64 threads; seccomp filter overhead per syscall (ns) at 5/20/100 allowlist entries.

---

# 14. ADDENDUM EXPORT DECLARATIONS ($export)

> **Convention (`GAP-EXPORT-002`)**: Additive `$export: { ... }` blocks per module are normatively permitted under [`imports-and-exports.md`](../../conventions/imports-and-exports.md); duplicate symbol exports trigger `ERR_MOD_501`.

```vetra
$export: {
    $enum: { SysProcError };
    $fn: { sys_proc_error_message, sys_proc_error_is_retryable }
}
```
