# UNIVERSAL RESOURCE GOVERNANCE & CONTROL GROUPS V2 SPECIFICATION: `$lib::virt::cgroup`

> **NOTE (round 2)**: This file was rewritten from the earlier drifted form (`$return`, `$let`, `//` comments, `$field: x: $u64`, four-backtick fences, hard-coded stub bodies) into canonical Vetra: `$ret`, `$var:`, `#` comments, `T name;` fields, `$class: "Name" { ... }` declarations, `$stmac: (...) { ... }` with per-state `$struct`s, `$test:`/`$bench:` blocks. Former `$u64`/`$str`/`$bool` type spellings are `u64`/`string`/`bool`.
> **NOTE (execution model)**: Vetra is Hyper-Async. Reads of cgroupfs pseudo-files (`cpu.stat`, `memory.current`, `memory.stat`, `pids.current`, `*.pressure`) are one non-blocking syscall and are **`COMPUTE`**. Anything that can wait on the kernel is **`ASYNC`** (`$handle[Result[T, CgroupError]]`): `mkdir`/`rmdir` of groups, writes that may trigger synchronous reclaim (`memory.max`, `memory.high`, `memory.reclaim`), `cgroup.procs` migration, freezer transitions (`cgroup.freeze` completes when `cgroup.events` reports `frozen 1`), waiting for a group to become empty (`populated 0`), and event subscriptions (`memory.events`, `cgroup.events`, `pids.events`, PSI triggers via `poll`/`epoll`). No call parks an OS thread; waits ride the reactor. The library introduces **no `SYNC-GATE`**.
> **NOTE (receivers)**: `&self` / `&mut self` receivers follow the dominant sibling spelling (owner receiver decision pending, `R2-A3-09`).

## Table of contents

1. Architectural overview & cgroups v2 unified hierarchy
2. Core struct definitions
3. Controllers and interface files (reference)
4. Cgroup resource enforcement state machine
5. Control groups v2 classes & implementations
6. Delegation, threaded mode, systemd & Kubernetes mapping
7. Pressure (PSI), events & OOM handling
8. Formal public export taxonomy
9. Pipelined resource telemetry & runnable examples
10. Typed error model & edge cases
11. Thread-safety, ownership, execution class & complexity summary
12. Equivalent features in other languages / systems (migration table)
13. Performance & platform notes
14. Testing & benchmark guidance
15. Addendum export declarations (`$export`)

---

## 1. Architectural Overview & Cgroups v2 Unified Hierarchy

The `$lib::virt::cgroup` non-standard package library (`$installed`) provides an exhaustive resource isolation, quota limiting, and accounting engine based on the Linux Control Groups v2 (cgroups-v2) unified hierarchy. It provides production-grade controllers for CPU scheduling bandwidth (`cpu.max`, `cpu.weight`, `cpu.max.burst`, `cpu.uclamp.*`), memory allocation limits (`memory.max`, `memory.high`, `memory.low`, `memory.min`, `memory.swap.max`, `memory.oom.group`), block I/O bandwidth/IOPS throttling and proportional weights (`io.max`, `io.weight`, `io.latency`), process/thread count ceilings (`pids.max`), NUMA core/memory pinning (`cpuset`), `hugetlb`, `rdma` and `misc` resources, the freezer (`cgroup.freeze`), and group-wide kill (`cgroup.kill`).

### Cgroup v2 Unified Resource Controller Architecture
```text
              /sys/fs/cgroup (Root Unified Hierarchy)
                         |
           +-------------+-------------+
           | cgroup.subtree_control    | (+cpu +memory +io +pids +cpuset)
           +-------------+-------------+
                         |
           +-------------v-------------+
           |   Virtual Machine / Slice |
           |  - cpu.max: 200000 100000 | (2.0 vCPUs CFS Quota)
           |  - memory.max: 4294967296 | (4.0 GiB Hard Ceiling)
           |  - memory.high: 3758096384| (3.5 GiB Soft Throttle)
           |  - io.max: 8:0 rbps=50M   | (50 MB/s NVMe Read Cap)
           |  - pids.max: 1024         | (Max Task Ceiling)
           |  - cpuset.cpus: 0-3       | (Pinned to Host Cores 0..3)
           +---------------------------+
```

- **PACKAGE SCOPE**: Non-standard ecosystem library (`$lib::virt::cgroup`, package `"lib.virt.cgroup"`), installed via `registrar.pkg.yml` and ingested under **`$installed`** scope (`at $env:$path::$installed <- "lib.virt.cgroup" get ...`), separate from the compiler-embedded `$default` (`$std::*`) standard libraries.
- **Cross-links**: per-task quota/sandbox orchestration that consumes this library: [`lib-sys-proc-sandbox-library.md`](../sys/lib-sys-proc-sandbox-library.md); container runtime (namespaces + cgroups): [`lib-virt-container-library.md`](lib-virt-container-library.md); microVM vCPU threads placed in groups: [`lib-virt-hypervisor-library.md`](lib-virt-hypervisor-library.md); syscall/capability jails: [`lib-virt-sandbox-library.md`](lib-virt-sandbox-library.md); guest memory accounting: [`lib-virt-memory-library.md`](lib-virt-memory-library.md); process spawn/limits underneath: [`std-process-library.md`](../../std/systems/std-process-library.md); telemetry export of PSI/stat counters: [`lib-sys-observability-security-library.md`](../sys/lib-sys-observability-security-library.md).
- **cgroup v1 is not provided**: v1's multiple hierarchies, per-controller thread/process attachment and per-controller memory accounting are incompatible with the single-writer model; hybrid hosts are supported only when v2 is mounted (`ERR_CGROUP_V2_NOT_MOUNTED` otherwise).

---

## 2. Core Struct Definitions

```vetra
$const: u64 LIMIT_MAX <- 0xFFFFFFFFFFFFFFFF;   # written to a cgroup file as the keyword "max"

# Resource limits configuration. `None` = leave the kernel/parent default untouched (nothing is written);
# `Some(LIMIT_MAX)` writes the keyword "max" (explicitly unlimited).
$struct: CgroupLimitConfig {
    Option[u64] cpu_quota_us;            # CFS bandwidth quota in microseconds
    Option[u64] cpu_period_us;           # CFS period in microseconds (kernel default 100,000; valid 1000..1000000)
    Option[u32] cpu_weight;              # CFS relative weight (1..10000, default 100)
    Option[u64] cpu_burst_us;            # cpu.max.burst: accumulated unused quota usable in a burst
    Option[u64] memory_max_bytes;        # Hard memory limit triggering OOM
    Option[u64] memory_high_bytes;       # Soft memory limit triggering throttling/reclaim
    Option[u64] memory_low_bytes;        # Best-effort protection from reclaim
    Option[u64] memory_min_bytes;        # Protected minimum memory allocation
    Option[u64] memory_swap_max_bytes;   # memory.swap.max (0 disables swap for the group)
    Option[bool] memory_oom_group;       # kill the whole group on OOM (all-or-nothing workloads / VMs)
    Option[u64] io_read_bytes_sec;       # Maximum read bytes/sec on target block device
    Option[u64] io_write_bytes_sec;      # Maximum write bytes/sec on target block device
    Option[u32] io_read_iops;            # Maximum read IOPS
    Option[u32] io_write_iops;           # Maximum write IOPS
    Option[u32] io_weight;               # io.weight 1..10000 (default 100), needs BFQ or io.cost
    Option[u64] pids_max;                # Process/thread count ceiling (u64::MAX = max)
    Option[string] cpuset_cpus;          # CPU core list (e.g. "0-3,8-11")
    Option[string] cpuset_mems;          # NUMA memory node list (e.g. "0,1")
    Option[string] cpuset_partition;     # "member" | "root" | "isolated"
    Option[u32] cpu_uclamp_min_permille; # cpu.uclamp.min as 0..1000
    Option[u32] cpu_uclamp_max_permille; # cpu.uclamp.max as 0..1000
    Option[u64] hugetlb_2mb_max_bytes;   # hugetlb.2MB.max
    Option[u32] max_depth;               # cgroup.max.depth
    Option[u32] max_descendants;         # cgroup.max.descendants
}

# Telemetry and usage statistics for CPU (cpu.stat)
$struct: CpuUsageStats {
    u64 usage_usec;
    u64 user_usec;
    u64 system_usec;
    u64 nr_periods;
    u64 nr_throttled;
    u64 throttled_usec;
    u64 nr_bursts;
    u64 burst_usec;
}

# Telemetry and usage statistics for Memory (memory.current / memory.stat / memory.events)
$struct: MemoryUsageStats {
    u64 current_bytes;
    u64 peak_bytes;
    u64 anon_bytes;
    u64 file_bytes;
    u64 kernel_bytes;
    u64 sock_bytes;
    u32 oom_kill_count;
    u64 pgfault_count;
    u64 pgmajfault_count;
    u64 swap_current_bytes;
    u64 events_high;           # memory.events: times the high boundary was breached
    u64 events_max;            # times the max boundary was hit
    u64 events_oom;
    u64 events_oom_group_kill;
}

# Device I/O throttle rule (io.max line)
$struct: IoThrottleRule {
    u32 major_device_id;
    u32 minor_device_id;
    u64 rbps_limit;
    u64 wbps_limit;
    u32 riops_limit;
    u32 wiops_limit;
}

# Pressure Stall Information (PSI): `some`/`full` lines of cpu.pressure, memory.pressure, io.pressure
$struct: PsiLine {
    f64 avg10;                 # percent of wall time stalled, 10 s exponential average
    f64 avg60;
    f64 avg300;
    u64 total_usec;            # cumulative stall time
}

$struct: PsiStats {
    string resource;           # "cpu" | "memory" | "io"
    PsiLine some;              # at least one task stalled
    Option[PsiLine] full;      # all non-idle tasks stalled (absent for cpu at system level on older kernels)
}

$struct: PidsStats {
    u64 current;
    u64 peak;
    u64 events_max;            # fork rejected because pids.max was reached
}
```

---

## 3. Controllers and Interface Files (Reference)

| Controller | Interface files managed by the library | Semantics / units | Library field |
| :--- | :--- | :--- | :--- |
| `cpu` | `cpu.max` (`"<quota> <period>"` or `"max <period>"`), `cpu.weight`, `cpu.weight.nice`, `cpu.max.burst`, `cpu.uclamp.min/max`, `cpu.idle`, `cpu.stat`, `cpu.pressure` | bandwidth throttling per period; weight is proportional share among siblings (1..10000, default 100); `cpu.stat` has `usage_usec`, `nr_periods`, `nr_throttled`, `throttled_usec` | `cpu_quota_us`, `cpu_period_us`, `cpu_weight`, `cpu_burst_us`, `cpu_uclamp_*` |
| `memory` | `memory.current`, `memory.peak`, `memory.min`, `memory.low`, `memory.high`, `memory.max`, `memory.swap.current/high/max`, `memory.oom.group`, `memory.events`, `memory.events.local`, `memory.stat`, `memory.numa_stat`, `memory.reclaim`, `memory.pressure` | `min` = hard protection, `low` = best-effort protection, `high` = throttle + reclaim (never OOM), `max` = hard limit (OOM when reclaim fails) | `memory_*` |
| `io` | `io.max` (`MAJ:MIN rbps=.. wbps=.. riops=.. wiops=..`), `io.weight` (`default N` and per-device), `io.latency` (target ms), `io.cost.qos`, `io.cost.model`, `io.stat`, `io.pressure` | `max` throttles absolute rates, `weight` shares a saturated device proportionally (needs `io.cost` or BFQ), `latency` protects a workload by throttling siblings | `io_*` |
| `pids` | `pids.max`, `pids.current`, `pids.peak`, `pids.events` | counts tasks (threads included); fork fails with `EAGAIN` at the limit | `pids_max` |
| `cpuset` | `cpuset.cpus`, `cpuset.mems`, `cpuset.cpus.effective`, `cpuset.mems.effective`, `cpuset.cpus.exclusive`, `cpuset.cpus.partition` (`member`/`root`/`isolated`) | child sets must be subsets of the parent's *effective* sets; `root`/`isolated` partitions carve exclusive CPUs and (isolated) remove them from the scheduler load balancer | `cpuset_*` |
| `hugetlb` | `hugetlb.<size>.max/current/rsvd.max` | per-page-size reservation caps | `hugetlb_2mb_max_bytes` |
| `rdma` | `rdma.max`, `rdma.current` | per-device HCA handles/objects | via `set_raw` |
| `misc` | `misc.max`, `misc.current` | scalar resources (SEV ASIDs, TDX keys, ...) | via `set_raw` |
| core | `cgroup.procs`, `cgroup.threads`, `cgroup.controllers`, `cgroup.subtree_control`, `cgroup.type`, `cgroup.events` (`populated`, `frozen`), `cgroup.freeze`, `cgroup.kill`, `cgroup.max.depth`, `cgroup.max.descendants`, `cgroup.stat` | structural/lifecycle control | lifecycle API (Section 5) |

- Units: bytes for memory, microseconds for CPU time, bytes/s and IO/s for I/O; `"max"` = unlimited; every write is validated by the library *before* the syscall (e.g. `memory_high <= memory_max`, `memory_min <= memory_low <= memory_high`, `cpu_period_us in 1000..=1000000`, `cpu_weight in 1..=10000`) to produce a precise `ERR_CGROUP_INVALID_LIMIT(<field>)` instead of a bare `EINVAL`/`ERANGE`.
- Write ordering matters and is fixed by `apply_limits`: raise-before-lower for dependent pairs (when decreasing `memory.max` below `memory.high`, set `high` first; when increasing, set `max` first), `cpuset.mems` before `cpuset.cpus` is **not** required in v2 but `cpuset.cpus.partition` is written last, and controllers are enabled in the parent's `cgroup.subtree_control` before any child limit file exists.

---

## 4. Cgroup Resource Enforcement State Machine

Every state in the Cgroup resource enforcement lifecycle is modeled strictly as an individual `$struct`.

```vetra
$struct: $state_cg_node_created {
    $id: 0;
    $name: "CG_NODE_CREATED";
    string cgroup_path;
    u64 creation_timestamp;
}

$struct: $state_cg_controllers_bound {
    $id: 1;
    $name: "CG_CONTROLLERS_BOUND";
    string cgroup_path;
    u32 enabled_controllers_mask;
    bool subtree_control_synced;
}

$struct: $state_cg_limits_active {
    $id: 2;
    $name: "CG_LIMITS_ACTIVE";
    string cgroup_path;
    u64 cpu_quota_us;
    u64 mem_max_bytes;
    u32 active_tasks_count;
}

$struct: $state_cg_soft_throttling {
    $id: 3;
    $name: "CG_SOFT_THROTTLING";
    string cgroup_path;
    u64 current_mem_bytes;
    u64 memory_high_bytes;
    u64 throttled_duration_us;
}

$struct: $state_cg_oom_terminating {
    $id: 4;
    $name: "CG_OOM_TERMINATING";
    string cgroup_path;
    u32 victim_pid;
    u64 memory_current;
    u64 oom_timestamp;
}

$struct: $state_cg_frozen_suspended {
    $id: 5;
    $name: "CG_FROZEN_SUSPENDED";
    string cgroup_path;
    u32 frozen_tasks_count;
    u64 freeze_timestamp;
}

$stmac: ($name <- "cgroup_resource_enforcement_fsm"; $model <- "cgroup-v2") {
    $current_state: &$state_cg_node_created;

    $transition: ($from <- &$state_cg_node_created, $to <- &$state_cg_controllers_bound, $guard <- (controllers_enabled == true)) {
        $current_state <- &$state_cg_controllers_bound;
    }

    $transition: ($from <- &$state_cg_controllers_bound, $to <- &$state_cg_limits_active, $guard <- (limits_written == true)) {
        $current_state <- &$state_cg_limits_active;
    }

    $transition: ($from <- &$state_cg_limits_active, $to <- &$state_cg_soft_throttling, $guard <- (memory_high_breached == true)) {
        $current_state <- &$state_cg_soft_throttling;
    }

    $transition: ($from <- &$state_cg_soft_throttling, $to <- &$state_cg_limits_active, $guard <- (memory_below_high == true)) {
        $current_state <- &$state_cg_limits_active;
    }

    $transition: ($from <- &$state_cg_limits_active, $to <- &$state_cg_oom_terminating, $guard <- (oom_event_seen == true)) {
        $current_state <- &$state_cg_oom_terminating;
    }

    $transition: ($from <- &$state_cg_soft_throttling, $to <- &$state_cg_oom_terminating, $guard <- (oom_event_seen == true)) {
        $current_state <- &$state_cg_oom_terminating;
    }

    $transition: ($from <- &$state_cg_oom_terminating, $to <- &$state_cg_limits_active, $guard <- (victims_reaped == true)) {
        $current_state <- &$state_cg_limits_active;
    }

    $transition: ($from <- &$state_cg_limits_active, $to <- &$state_cg_frozen_suspended, $guard <- (freeze_requested == true)) {
        $current_state <- &$state_cg_frozen_suspended;
    }

    $transition: ($from <- &$state_cg_frozen_suspended, $to <- &$state_cg_limits_active, $guard <- (thaw_requested == true)) {
        $current_state <- &$state_cg_limits_active;
    }
}
```

- Round-2 fix: the original machine declared `$state_cg_frozen_suspended` but had no edges to or from it; the freezer pair (`freeze` / `thaw`) above makes the state reachable. Guards are the engine-evaluated predicates driven by the `cgroup.events` / `memory.events` subscriptions of Section 7.
- Frozen groups keep their limits; time spent frozen does not accrue `cpu.stat` usage, and processes inside cannot be OOM-killed unless the kill is issued through `cgroup.kill` (which also works on frozen groups since Linux 5.14).

---

## 5. Control Groups v2 Classes & Implementations

```vetra
$class: "CgroupV2Manager" {
    $field: string base_path;
    $field: string cgroup_name;
    $field: bool is_active;
    $field: CgroupLimitConfig current_limits;

    $fn:"new"(string name) -> CgroupV2Manager;                                                    # COMPUTE: validates the name (no "..", no "/" escape, <= 255 bytes), base_path = "/sys/fs/cgroup"
    $fn:"new_under"(string parent_path, string name) -> Result[CgroupV2Manager, CgroupError];     # COMPUTE: nested group below a delegated subtree (ERR_CGROUP_NOT_FOUND if the parent is absent)
    $fn:"default_limits"() -> CgroupLimitConfig;                                                  # COMPUTE: cpu 100000/100000 weight 100; memory.max 1 GiB, memory.high 768 MiB; io 100 MB/s, 10000 IOPS; pids 512; cpuset "0-3"/"0"

    $fn:"create_cgroup"(&mut self) -> $handle[Result[bool, CgroupError]];                         # ASYNC: mkdir <base>/<name>; enables +cpu +memory +io +pids +cpuset in the parent's cgroup.subtree_control (only controllers that appear in the parent's cgroup.controllers); idempotent when the group already exists and is empty
    $fn:"apply_limits"(&mut self, CgroupLimitConfig limits) -> $handle[Result[bool, CgroupError]]; # ASYNC: validates (Section 3), writes in the fixed order, rolls back to the previous limits on a mid-way failure
    $fn:"set_raw"(&mut self, string file, string value) -> $handle[Result[void, CgroupError]];    # ASYNC: escape hatch for rdma.max / misc.max / io.cost.*; file must be inside the group (no ".." or absolute path)
    $fn:"set_io_rules"(&mut self, $list<IoThrottleRule> rules) -> $handle[Result[void, CgroupError]]; # ASYNC: one io.max write per device; unknown MAJ:MIN -> ERR_CGROUP_IO_DEVICE_UNKNOWN
    $fn:"attach_process"(&self, u32 pid) -> $handle[Result[bool, CgroupError]];                   # ASYNC: writes the pid to cgroup.procs (moves the whole process); ESRCH -> ERR_CGROUP_PROCESS_NOT_FOUND
    $fn:"attach_thread"(&self, u32 tid) -> $handle[Result[bool, CgroupError]];                    # ASYNC: cgroup.threads (threaded groups only)
    $fn:"attach_pidfd"(&self, i32 pidfd) -> $handle[Result[bool, CgroupError]];                   # ASYNC: race-free against PID reuse (resolves pid through the pidfd, then writes)
    $fn:"list_procs"(&self) -> Result[$list<u32>, CgroupError];                                   # COMPUTE: reads cgroup.procs
    $fn:"query_cpu_usage"(&self) -> Result[CpuUsageStats, CgroupError];                           # COMPUTE: parses cpu.stat
    $fn:"query_memory_usage"(&self) -> Result[MemoryUsageStats, CgroupError];                     # COMPUTE: memory.current/peak/stat/events/swap.current
    $fn:"query_pids"(&self) -> Result[PidsStats, CgroupError];                                    # COMPUTE
    $fn:"query_psi"(&self, string resource) -> Result[PsiStats, CgroupError];                     # COMPUTE: ERR_CGROUP_PSI_UNAVAILABLE when CONFIG_PSI is off or psi=0
    $fn:"freeze"(&mut self) -> $handle[Result[void, CgroupError]];                                # ASYNC: writes 1 to cgroup.freeze, completes on cgroup.events frozen=1 (ERR_CGROUP_FREEZE_TIMEOUT after freeze_timeout_ms, default 5000)
    $fn:"thaw"(&mut self) -> $handle[Result[void, CgroupError]];                                  # ASYNC
    $fn:"reclaim"(&mut self, u64 bytes) -> $handle[Result[u64, CgroupError]];                     # ASYNC: memory.reclaim proactive reclaim (Linux 5.19+); returns bytes reclaimed
    $fn:"kill_all"(&mut self) -> $handle[Result[u32, CgroupError]];                               # ASYNC: cgroup.kill=1 (atomic SIGKILL to every task incl. forks in flight, Linux 5.14+); fallback: freeze, kill each pid, thaw; returns tasks killed
    $fn:"wait_empty"(&self, u32 timeout_ms) -> $handle[Result[void, CgroupError]];                # ASYNC: cgroup.events populated=0 via inotify/poll
    $fn:"subscribe_events"(&self) -> $handle[Result[CgroupEventStream, CgroupError]];             # ASYNC: memory.events, pids.events, cgroup.events (Section 7)
    $fn:"destroy"(&mut self) -> $handle[Result[bool, CgroupError]];                               # ASYNC: kill_all + wait_empty + rmdir child groups first (depth-first) then self; ERR_CGROUP_NOT_EMPTY if tasks reappear (race)
}
```

- `create_cgroup` creates **leaf** slices for workloads; internal (domain) groups hold no processes once `subtree_control` is enabled (no-internal-process constraint, Section 6). The cgroup name is the user-visible id; the absolute path is `base_path + "/" + cgroup_name`.
- All mutators return `Ok(true)` or an `Err`; the **boolean is `true` only** (legacy signature shape retained for migration); callers should use `?` and ignore the value.
- `apply_limits` is **idempotent**: a limit equal to the current value is not rewritten (`current_limits` is compared against the last confirmed values, then re-read lazily on drift detection via `reconcile()`).
- `query_*` are consistent point-in-time reads of a *single* file each; cross-file consistency (e.g. `memory.current` vs `memory.stat`) is not provided by the kernel and is not claimed.
- Thread-safety: the manager is `Send` but not `Sync` (external serialization of mutators); `query_*` on a shared reference are lock-free and safe from any routine.

```vetra
$class: "CgroupEventStream" {
    $fn:"next"(&mut self) -> $handle[Result[CgroupEvent, CgroupError]];                           # ASYNC
    $fn:"close"(&mut self) -> void;                                                               # COMPUTE
}

$enum: CgroupEventKind : u8 {
    MemoryHigh = 1,
    MemoryMax = 2,
    Oom = 3,
    OomKill = 4,
    OomGroupKill = 5,
    PidsMax = 6,
    Populated = 7,
    Frozen = 8
}

$struct: CgroupEvent {
    CgroupEventKind kind;
    u64 count;              # counters from *.events; 0/1 for populated/frozen
    u64 timestamp_ns;
}
```

---

## 6. Delegation, Threaded Mode, systemd & Kubernetes Mapping

- **Delegation**: an unprivileged service may only manage a subtree it owns (`chown` of the directory and of `cgroup.procs`, `cgroup.subtree_control`, `cgroup.threads`). Under systemd, set `Delegate=yes` (or `Delegate=cpu memory pids`) on the unit; the library then creates children **below** the unit's cgroup and never writes above it. A direct write to a non-delegated path returns `ERR_CGROUP_PERMISSION_DENIED`; `ERR_CGROUP_SYSTEMD_DELEGATION_FAILED(unit)` is returned when `StartTransientUnit` for a scope/slice is refused. Using `systemd-run --user --scope` in tests gives an unprivileged delegated slice.
- **No-internal-process constraint**: a non-root cgroup that has controllers enabled in `cgroup.subtree_control` cannot contain processes itself; the library therefore places the manager's own process in a dedicated leaf (`<unit>/supervisor`) before enabling controllers for siblings; violating attempts surface as `ERR_CGROUP_NO_INTERNAL_PROCESS_VIOLATION` (kernel `EBUSY`).
- **Threaded mode** (`cgroup.type = threaded`): permits per-thread placement for the `cpu`, `cpuset`, `pids` controllers only (memory and io stay process-wide). `attach_thread` on a domain cgroup yields `ERR_CGROUP_THREADED_MODE_VIOLATION`.
- **Depth/descendant limits**: `cgroup.max.depth` / `cgroup.max.descendants` bound runaway child creation (`ERR_CGROUP_DEPTH_LIMIT` on `EAGAIN`/`E2BIG`-class refusals).
- **cgroup namespaces**: when running inside a cgroup namespace the manager sees its own cgroup as `/`; absolute paths from the host must not be passed (the manager only accepts names relative to its base).
- **Kubernetes/OCI mapping** (for the container library): QoS class -> placement and limits:

| Kubernetes QoS | `cpu.weight` | `cpu.max` | `memory.max` / `memory.min` | `memory.oom.group` |
| :--- | :--- | :--- | :--- | :--- |
| Guaranteed (requests == limits) | from `shares = milliCPU * 1024 / 1000` via the conversion below | `limit_milli * period / 1000` | `max = limit`, `min = request` | true (pod-level) |
| Burstable | from `requests.cpu` | from `limits.cpu` if set | `max = limit`, `low`/`min` = request (memory QoS) | false |
| BestEffort | `1` | none | none | false |

  The conversion `cpu.weight = 1 + ((cpu_shares - 2) * 9999) / 262142` follows the OCI/runc translation of v1 `cpu.shares` (2..262144) to v2 weight (1..10000).

---

## 7. Pressure (PSI), Events & OOM Handling

- **PSI** files `cpu.pressure`, `memory.pressure`, `io.pressure` (and `cgroup.pressure`) report `some avg10= avg60= avg300= total=` and `full ...`. `query_psi` returns them as `PsiStats`. Early-warning triggers use the `poll`-able PSI trigger write (`"some 150000 1000000"` = 150 ms stall in any 1 s window): `subscribe_events` can register PSI thresholds (`add_psi_trigger(resource, kind, threshold_us, window_us)` on `CgroupV2Manager`, window 500 ms .. 10 s) and deliver `CgroupEvent`s, replacing polling.
- **Memory pressure ladder** (what the library arms by default for a VM-class group): `memory.low` (protect) < `memory.high` (throttle: allocators are slowed, `memory.events high` increments, `$state_cg_soft_throttling`) < `memory.max` (hard: reclaim then OOM, `memory.events max`/`oom`/`oom_kill` increment, `$state_cg_oom_terminating`). `memory.oom.group = true` kills **all** tasks of the group at once (use for VMs and process groups with shared state), otherwise the kernel kills one victim (largest `oom_score_adj`-weighted) at a time.
- **User-space OOM policy**: pair `memory.high` with a PSI trigger on `memory.pressure` (`some > 10%` for 1 s) to act (shed load, `reclaim`, or `kill_all`) *before* the kernel OOM killer runs; this mirrors `oomd`/`systemd-oomd` and `earlyoom`.
- **Accounting caveat**: `memory.current` includes page cache and kernel memory (slab, stack, sockets); a group at the limit is normal when page cache is warm (reclaimable). Alerts should use `anon_bytes + kernel_bytes` or `memory.pressure`, not `current/max`.
- **CPU throttling signal**: `nr_throttled / nr_periods` > `0.25` over 5 s is the saturation signal exposed to the sandbox library's soft-breach policy; `cpu.max.burst` mitigates short spikes without raising the average quota.

---

## 8. Formal Public Export Taxonomy

```vetra
$export: {
    $struct: {
        CgroupLimitConfig,
        CpuUsageStats,
        MemoryUsageStats,
        IoThrottleRule,
        PsiLine,
        PsiStats,
        PidsStats,
        CgroupEvent,
        $state_cg_node_created,
        $state_cg_controllers_bound,
        $state_cg_limits_active,
        $state_cg_soft_throttling,
        $state_cg_oom_terminating,
        $state_cg_frozen_suspended
    };
    $enum: {
        CgroupEventKind
    };
    $const: {
        LIMIT_MAX
    };
    $stmac: {
        cgroup_resource_enforcement_fsm
    };
    $class: {
        CgroupV2Manager,
        CgroupEventStream
    }
}
```

---

## 9. Pipelined Resource Telemetry & Runnable Examples

### 9.1 VM slice quota enforcement
```vetra
at $env:$path::$installed <- "lib.virt.cgroup" get {
    "CgroupV2Manager", "CgroupLimitConfig", "CgroupError"
}

$async $fn:"enforce_vm_slice_quota"(u32 vm_pid) -> Result[bool, CgroupError] {
    $var: CgroupV2Manager cg <- CgroupV2Manager.new("vetra_vm_slice_01");
    await cg.create_cgroup()?;
    await cg.attach_process(vm_pid)?;
    $var: MemoryUsageStats mem_stats <- cg.query_memory_usage()?;      # COMPUTE read of memory.current/stat/events
    $ret Ok(mem_stats.oom_kill_count == 0);
}
```

### 9.2 Full limits for a 2 vCPU / 4 GiB microVM with group-OOM and proactive pressure handling
```vetra
at $env:$path::$installed <- "lib.virt.cgroup" get {
    "CgroupV2Manager", "CgroupLimitConfig", "CgroupEventKind", "CgroupError", "LIMIT_MAX"
}

$async $fn:"provision_vm_group"(string vm_id, u32 hypervisor_pid) -> Result[CgroupV2Manager, CgroupError] {
    $var: CgroupV2Manager cg <- CgroupV2Manager.new("vm-{vm_id}");
    await cg.create_cgroup()?;
    await cg.apply_limits(CgroupLimitConfig(
        cpu_quota_us: Some(200000), cpu_period_us: Some(100000), cpu_weight: Some(200), cpu_burst_us: Some(50000),
        memory_max_bytes: Some(4294967296), memory_high_bytes: Some(3758096384),
        memory_low_bytes: Some(2147483648), memory_min_bytes: None, memory_swap_max_bytes: Some(0), memory_oom_group: Some(true),
        io_read_bytes_sec: None, io_write_bytes_sec: None, io_read_iops: None, io_write_iops: None, io_weight: Some(200),
        pids_max: Some(1024), cpuset_cpus: Some("0-3"), cpuset_mems: Some("0"), cpuset_partition: None,
        cpu_uclamp_min_permille: None, cpu_uclamp_max_permille: None, hugetlb_2mb_max_bytes: None,
        max_depth: Some(2), max_descendants: Some(64)
    ))?;
    await cg.attach_process(hypervisor_pid)?;

    # react to pressure before the kernel OOM killer does
    $var: CgroupEventStream ev <- await cg.subscribe_events()?;
    $var: $handle[void] watcher <- ~> $micro_routine:"watch_memory_events"(ev);   # spawned $micro_routine, see below
    $ret Ok(cg);
}
```

```vetra
$fn: $micro_routine:$name <- "watch_memory_events"(CgroupEventStream ev) -> void {
    while (true) {
        $var: Result[CgroupEvent, CgroupError] r <- await ev.next();      # ASYNC
        $match (r) {
            Ok(e) -> {
                if (e.kind == CgroupEventKind.MemoryHigh && e.count > 100) {
                    $std::io::eprintln("vm group under sustained memory.high pressure");
                }
            },
            Err(_) -> { $ret; }
        }
    }
}
```

> **PENDING CONVENTION (R2-H2-01)**: the `$fn: $micro_routine:$name <- "..."` declaration and `~> $micro_routine:"..."` spawn spellings follow the `$routine` forms by analogy; the conventions only show the `$routine` literal.

### 9.3 Pipelined telemetry sampling (COMPUTE reads on a tick)
```vetra
$fn:"sample_cgroup"(&CgroupV2Manager cg) -> Result[f64, CgroupError] {
    $var: CpuUsageStats a <- cg.query_cpu_usage()?;
    # ... one sampling interval later ...
    $var: CpuUsageStats b <- cg.query_cpu_usage()?;
    $var: f64 throttle_ratio <- 0.0;
    if (b.nr_periods > a.nr_periods) {
        throttle_ratio <- (b.nr_throttled - a.nr_throttled) as f64 / (b.nr_periods - a.nr_periods) as f64;
    }
    $ret Ok(throttle_ratio);
}
```

---

## 10. Typed Error Model & Edge Cases (`$lib::virt::cgroup`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `CgroupError` -> `@error_band("E10860..E10879")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8. The band is full (20 of 20).

```vetra
@error_band("E10860..E10879")
$enum: CgroupError : uint16 {
    ERR_CGROUP_V2_NOT_MOUNTED,              # 10860: /sys/fs/cgroup is not cgroup2 unified hierarchy (legacy ErrCgroupV2NotMounted)
    ERR_CGROUP_PERMISSION_DENIED,           # 10861: missing root or delegated cgroup subtree ownership (legacy ErrPermissionDenied)
    ERR_CGROUP_CONTROLLER_UNAVAILABLE(string), # 10862: controller not in parent cgroup.controllers (legacy ErrControllerUnavailable)
    ERR_CGROUP_INVALID_LIMIT(string),       # 10863: e.g. memory_high > memory_max or cpu_weight outside 1..10000; carries the field (legacy ErrInvalidLimit)
    ERR_CGROUP_PROCESS_NOT_FOUND(u32),      # 10864: pid/tid vanished or not visible (legacy ErrProcessNotFound)
    ERR_CGROUP_NOT_EMPTY,                   # 10865: rmdir failed because tasks remain in cgroup.procs (legacy ErrCgroupNotEmpty)
    ERR_CGROUP_ALREADY_EXISTS(string),      # 10866: mkdir EEXIST on a non-empty/different-config group
    ERR_CGROUP_NOT_FOUND(string),           # 10867: group path missing (ENOENT)
    ERR_CGROUP_NO_INTERNAL_PROCESS_VIOLATION, # 10868: controllers enabled while the group still holds processes
    ERR_CGROUP_DEPTH_LIMIT,                 # 10869: cgroup.max.depth / max.descendants exceeded
    ERR_CGROUP_THREADED_MODE_VIOLATION,     # 10870: thread placement/controller not valid in this cgroup.type
    ERR_CGROUP_INVALID_CPUSET(string),      # 10871: empty/unsubsetted cpuset.cpus/mems (value text)
    ERR_CGROUP_OOM_KILLED(u32),             # 10872: group-OOM completed; carries tasks killed
    ERR_CGROUP_FREEZE_TIMEOUT,              # 10873: frozen=1 not reached in time
    ERR_CGROUP_IO_DEVICE_UNKNOWN(string),   # 10874: MAJ:MIN not a block device
    ERR_CGROUP_PSI_UNAVAILABLE,             # 10875: PSI disabled in kernel
    ERR_CGROUP_SYSTEMD_DELEGATION_FAILED(string), # 10876: transient unit / delegation refused
    ERR_CGROUP_NOT_SUPPORTED,               # 10877: feature needs newer kernel (cgroup.kill < 5.14, memory.reclaim < 5.19) or non-Linux
    ERR_CGROUP_TIMEOUT,                     # 10878: wait_empty / event wait timeout
    ERR_CGROUP_CANCELLED                    # 10879: handle dropped
}

$fn:"cgroup_error_message"(CgroupError err) -> string;
$fn:"cgroup_error_is_retryable"(CgroupError err) -> bool;      # true: NOT_EMPTY (race), FREEZE_TIMEOUT, TIMEOUT; false: INVALID_*, V2_NOT_MOUNTED, PERMISSION_DENIED
```

**Edge cases**:
- Linux cgroups v2 enforces the **no internal process constraint**: a cgroup with active processes in `cgroup.procs` cannot enable controllers in `cgroup.subtree_control`; `CgroupV2Manager.create_cgroup` creates leaf slices so controller delegation succeeds cleanly.
- `cpu_weight` must be in `1..=10000` (default `100`); `memory_high_bytes` triggers kernel reclaim/throttling before `memory_max_bytes` triggers OOM kill (`$state_cg_oom_terminating`).
- `destroy()` sends `SIGKILL` to `cgroup.kill` (Linux 5.14+) or iterates `cgroup.procs` until empty before calling `rmdir`.
- `rmdir` of a group with **dying** descendants (already removed but with outstanding page-cache charges) is permitted; those zombie cgroups are reaped lazily by the kernel and counted in `cgroup.stat nr_dying_descendants`; the library reports it and does not treat it as an error. Long-lived dying groups can exhaust `cgroup.max.descendants` (visible via `ERR_CGROUP_DEPTH_LIMIT`).
- `memory.max` write to a value below the current usage triggers synchronous reclaim and may OOM-kill within the write; therefore `apply_limits` first lowers `memory.high` (throttle), waits (bounded) for `memory.current <= new_max`, and only then writes `memory.max` unless `force = true`.
- `cpu.max` quota `< 1000 us` is rejected by the kernel; `cpu_quota_us < cpu_period_us / 100` is flagged in the validation message (very coarse throttling).
- `cpu.weight` has no effect when a group is the only runnable one; `cpu.max` is a *cap*, not a guarantee.
- Writing a PID of a *thread-group leader* moves all its threads; writing a non-leader TID to `cgroup.procs` moves the whole process (not just the thread) — hence `attach_thread` uses `cgroup.threads` in threaded groups only.
- IO limits apply per block device and only to *direct/writeback* I/O attributed to the cgroup; buffered writes are accounted at writeback time (needs cgroup-aware writeback, i.e. v2 + `io` and `memory` controllers enabled together, otherwise writeback is charged to the root).

---

## 11. Thread-Safety, Ownership, Execution Class & Complexity Summary

| Type | Send | Sync | Exec class | Ownership | Time Complexity |
| :--- | :-: | :-: | :-: | :--- | :--- |
| `CgroupV2Manager` | yes | no (mutators need external serialization; `query_*` are `&self`-safe) | ASYNC mutate / COMPUTE read | Owns `/sys/fs/cgroup/<name>` directory fd (`O_PATH|O_DIRECTORY`; all file ops use `openat2(RESOLVE_BENEATH)` relative to it) | `O(1)` sysfs read/write; `O(T)` `kill_all` fallback (`T` tasks) |
| `CgroupEventStream` | yes | no | ASYNC | Owns inotify/epoll fd + file watches | `O(1)` per event |
| `CgroupLimitConfig` / `CpuUsageStats` / `MemoryUsageStats` / `PsiStats` | yes | yes | COMPUTE | Value structs | `O(1)` |

---

## 12. Equivalent Features in Other Languages / Systems (Migration Table)

| Capability | C / C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Cgroups v2 controllers | `libcgroup` (partial v2), raw sysfs | `cgroupspy` (v1), `pystemd` | `cgroups-rs`, `cgroup-rs` | `jdk.internal.platform.CgroupV2Subsystem` (read-only metrics) | `CgroupV2Manager` |
| Resource telemetry | `/sys/fs/cgroup/*.stat` | `psutil` | `procfs` | MXBean / `OperatingSystemMXBean` | `CpuUsageStats`, `MemoryUsageStats` |
| PSI | raw `/proc/pressure`, `libpsi` | none | `psi` crate | none | `query_psi`, PSI triggers |
| systemd delegation / transient units | `sd-bus` `StartTransientUnit` | `pystemd` | `zbus` | `dbus-java` | Section 6 |
| OCI/runc cgroup config | `libcontainer` | `docker-py` | `youki` / `oci-spec-rs` | `docker-java` | container library via `CgroupLimitConfig` |
| User-space OOM killers | `systemd-oomd`, `earlyoom` | none | none | none | Section 7 policy + `subscribe_events` |
| cpuset partitions | raw sysfs | none | `cgroups-rs` partial | none | `cpuset_partition` |
| cgroup v1 | `libcgroup`, `cgexec` | `cgroupspy` | `cgroups-rs` v1 | `CgroupV1Subsystem` | **Not provided** (Section 1) |
| Windows Job Objects / macOS `setrlimit`/`launchd` limits | Win32 Job API | `pywin32` | `win32job` | none | **Not provided** (non-Linux returns `ERR_CGROUP_V2_NOT_MOUNTED`) |

---

## 13. Performance & Platform Notes

- **Linux Only**: Requires Linux kernel >= 4.15 with cgroups v2 unified hierarchy mounted at `/sys/fs/cgroup` (and >= 5.14 for atomic `cgroup.kill`, >= 5.19 for `memory.reclaim`, >= 5.14 for `cpu.max.burst`, >= 6.12 for resettable `memory.peak`); on non-Linux hosts, `create_cgroup()` returns `ERR_CGROUP_V2_NOT_MOUNTED`.
- **PSI (Pressure Stall Information)**: Pair `memory.high` throttling checks with `/sys/fs/cgroup/<name>/memory.pressure` for early overload detection; PSI trigger polling costs no CPU while idle (kernel wakes the poller).
- **File I/O strategy**: the manager holds one directory fd and uses `openat`/`pread` on cached per-file fds for `query_*` (no path walk per sample, ~ 1.5-3 us per stat read; `memory.stat` ~ 8-15 us because the kernel aggregates per-CPU counters). Sampling more often than every 100 ms is discouraged: the aggregation flush (`rstat`) is amortised by the kernel at that period.
- **Atomicity**: single-file writes are atomic; multi-file `apply_limits` is *not* transactional in the kernel, so the library implements rollback (re-write the previous values in reverse order) and reports `ERR_CGROUP_INVALID_LIMIT(<field>)` for the failing step.
- **Scalability**: thousands of cgroups per host are fine; per-group overhead is a few KiB of kernel memory plus per-CPU stats (`~ 100 B x NCPU` per controller).

---

## 14. Testing & Benchmark Guidance

- Run integration tests in a delegated user-namespace cgroup (`systemd-run --user --scope`) so CI requires no root privileges.
- Mandatory test matrix: (1) `cpu.max` throttling verification (`nr_throttled > 0`), (2) `memory.high` soft throttle vs. `memory.max` OOM trigger, (3) `pids.max` fork bomb rejection, (4) clean `destroy()` with zero leftover directories, (5) freeze/thaw round trip observed through `cgroup.events`, (6) `memory.oom.group` kills every task, (7) `apply_limits` rollback on an injected failing file, (8) PSI trigger delivers within window, (9) threaded-group attach rules, (10) `cpuset` subset validation.

```vetra
$test: "cpu_quota_throttles_busy_loop" {
    $var: CgroupV2Manager cg <- CgroupV2Manager.new("vetra_test_cpu");
    cg.create_cgroup().await_blocking_in_test().unwrap();
    cg.apply_limits(limits_cpu_only(50000, 100000)).await_blocking_in_test().unwrap();       # 0.5 CPU
    $var: u32 pid <- spawn_busy_child();
    cg.attach_process(pid).await_blocking_in_test().unwrap();
    sleep_in_test(2000);
    assert(cg.query_cpu_usage().unwrap().nr_throttled > 0u64);
    cg.destroy().await_blocking_in_test().unwrap();
}

$test: "invalid_limits_are_rejected_before_any_write" {
    $var: CgroupV2Manager cg <- CgroupV2Manager.new("vetra_test_invalid");
    $match (cg.apply_limits(limits_memory(high: 2000, max: 1000)).await_blocking_in_test()) {
        Err(CgroupError::ERR_CGROUP_INVALID_LIMIT(field)) -> { assert_eq(field, "memory_high_bytes"); },
        other -> { $panic("expected INVALID_LIMIT, got {other}"); }
    }
}

$test: "destroy_leaves_no_directory" {
    $var: CgroupV2Manager cg <- CgroupV2Manager.new("vetra_test_destroy");
    cg.create_cgroup().await_blocking_in_test().unwrap();
    cg.destroy().await_blocking_in_test().unwrap();
    assert(!path_exists("/sys/fs/cgroup/vetra_test_destroy"));
}

$bench: "cgroup_query_cpu_stat"(iterations: 100000, warmup: 1000) {
    $var: CgroupV2Manager cg <- bench_cgroup();
    black_box(cg.query_cpu_usage());
}
```

---

## 15. Addendum Export Declarations (`$export`)

> **Convention (`GAP-EXPORT-002`)**: Additive `$export: { ... }` blocks per module are normatively permitted under [`imports-and-exports.md`](../../conventions/imports-and-exports.md); duplicate symbol exports trigger `ERR_MOD_501`.

```vetra
$export: {
    $enum: { CgroupError };
    $fn: { cgroup_error_message, cgroup_error_is_retryable }
}
```
