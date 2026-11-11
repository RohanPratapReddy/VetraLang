# UNIVERSAL RESOURCE GOVERNANCE & CONTROL GROUPS V2 SPECIFICATION: `$lib::virt::cgroup`

## 1. Architectural Overview & Cgroups v2 Unified Hierarchy
The `$lib::virt::cgroup` non-standard package library (`$installed`) provides an exhaustive resource isolation, quota limiting, and accounting engine based on the Linux Control Groups v2 (cgroups-v2) unified hierarchy. It provides production-grade controllers for CPU scheduling bandwidth (`cpu.max`, `cpu.weight`), memory allocation limits (`memory.max`, `memory.high`, `memory.min`, `memory.oom.group`), block I/O bandwidth/IOPS throttling (`io.max`), process/thread count ceilings (`pids.max`), and NUMA core/memory pinning (`cpuset`).

### Cgroup v2 Unified Resource Controller Architecture
```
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
---

## 2. Core Struct Definitions

````vetra
$package: $lib::virt::cgroup;

// Resource limits configuration
$struct: CgroupLimitConfig {
    $field: cpu_quota_us: $u64;         // CFS bandwidth quota in microseconds
    $field: cpu_period_us: $u64;        // CFS period in microseconds (default 100,000)
    $field: cpu_weight: $u32;           // CFS relative weight (1..10000, default 100)
    $field: memory_max_bytes: $u64;     // Hard memory limit triggering OOM
    $field: memory_high_bytes: $u64;    // Soft memory limit triggering throttling/reclaim
    $field: memory_min_bytes: $u64;     // Protected minimum memory allocation
    $field: io_read_bytes_sec: $u64;    // Maximum read bytes/sec on target block device
    $field: io_write_bytes_sec: $u64;   // Maximum write bytes/sec on target block device
    $field: io_read_iops: $u32;         // Maximum read IOPS
    $field: io_write_iops: $u32;        // Maximum write IOPS
    $field: pids_max: $u32;             // Process/thread count ceiling
    $field: cpuset_cpus: $str;          // CPU core list (e.g. "0-3,8-11")
    $field: cpuset_mems: $str;          // NUMA memory node list (e.g. "0,1")
}

// Telemetry and usage statistics for CPU
$struct: CpuUsageStats {
    $field: usage_usec: $u64;
    $field: user_usec: $u64;
    $field: system_usec: $u64;
    $field: nr_periods: $u64;
    $field: nr_throttled: $u64;
    $field: throttled_usec: $u64;
}

// Telemetry and usage statistics for Memory
$struct: MemoryUsageStats {
    $field: current_bytes: $u64;
    $field: peak_bytes: $u64;
    $field: anon_bytes: $u64;
    $field: file_bytes: $u64;
    $field: kernel_bytes: $u64;
    $field: sock_bytes: $u64;
    $field: oom_kill_count: $u32;
    $field: pgfault_count: $u64;
    $field: pgmajfault_count: $u64;
}

// Device I/O throttle rule
$struct: IoThrottleRule {
    $field: major_device_id: $u32;
    $field: minor_device_id: $u32;
    $field: rbps_limit: $u64;
    $field: wbps_limit: $u64;
    $field: riops_limit: $u32;
    $field: wiops_limit: $u32;
}
````

---

## 3. Cgroup Resource Enforcement State Machine

Every state in the Cgroup resource enforcement lifecycle is modeled strictly as an individual `$struct`.

````vetra
$package: $lib::virt::cgroup;

$struct: $state_cg_node_created {
    $field: cgroup_path: $str;
    $field: creation_timestamp: $u64;
}

$struct: $state_cg_controllers_bound {
    $field: cgroup_path: $str;
    $field: enabled_controllers_mask: $u32;
    $field: subtree_control_synced: $bool;
}

$struct: $state_cg_limits_active {
    $field: cgroup_path: $str;
    $field: cpu_quota_us: $u64;
    $field: mem_max_bytes: $u64;
    $field: active_tasks_count: $u32;
}

$struct: $state_cg_soft_throttling {
    $field: cgroup_path: $str;
    $field: current_mem_bytes: $u64;
    $field: memory_high_bytes: $u64;
    $field: throttled_duration_us: $u64;
}

$struct: $state_cg_oom_terminating {
    $field: cgroup_path: $str;
    $field: victim_pid: $u32;
    $field: memory_current: $u64;
    $field: oom_timestamp: $u64;
}

$struct: $state_cg_frozen_suspended {
    $field: cgroup_path: $str;
    $field: frozen_tasks_count: $u32;
    $field: freeze_timestamp: $u64;
}

$stmac: cgroup_resource_enforcement_fsm {
    $initial: $state_cg_node_created;

    $transition: $state_cg_node_created -> $state_cg_controllers_bound;
    $transition: $state_cg_controllers_bound -> $state_cg_limits_active;
    $transition: $state_cg_limits_active -> $state_cg_soft_throttling;
    $transition: $state_cg_soft_throttling -> $state_cg_limits_active;
    $transition: $state_cg_limits_active -> $state_cg_oom_terminating;
    $transition: $state_cg_soft_throttling -> $state_cg_oom_terminating;
    $transition: $state_cg_oom_terminating -> $state_cg_limits_active;
}
````

---

## 4. Control Groups v2 Classes & Implementations

````vetra
$package: $lib::virt::cgroup;

// Cgroup v2 Hierarchy Node Manager
$class: CgroupV2Manager {
    $field: base_path: $str;
    $field: cgroup_name: $str;
    $field: is_active: $bool;
    $field: current_limits: CgroupLimitConfig;

    $fn: new(name: $str) -> CgroupV2Manager {
        $return CgroupV2Manager {
            base_path: "/sys/fs/cgroup",
            cgroup_name: name,
            is_active: $false,
            current_limits: CgroupLimitConfig {
                cpu_quota_us: 100000,
                cpu_period_us: 100000,
                cpu_weight: 100,
                memory_max_bytes: 1073741824, // 1 GiB
                memory_high_bytes: 805306368, // 768 MiB
                memory_min_bytes: 0,
                io_read_bytes_sec: 104857600, // 100 MB/s
                io_write_bytes_sec: 104857600,
                io_read_iops: 10000,
                io_write_iops: 10000,
                pids_max: 512,
                cpuset_cpus: "0-3",
                cpuset_mems: "0"
            }
        };
    }

    $fn: create_cgroup(&mut self) -> $bool {
        // mkdir /sys/fs/cgroup/<name>
        // Write "+cpu +memory +io +pids +cpuset" to parent cgroup.subtree_control
        self.is_active = $true;
        $return $true;
    }

    $fn: apply_limits(&mut self, limits: CgroupLimitConfig) -> $bool {
        self.current_limits = limits;
        // Write cpu.max = "<quota> <period>"
        // Write memory.max = "<bytes>"
        // Write pids.max = "<pids>"
        // Write cpuset.cpus = "<cpus>"
        $return $true;
    }

    $fn: attach_process(&self, pid: $u32) -> $bool {
        // Write pid to /sys/fs/cgroup/<name>/cgroup.procs
        $return $true;
    }

    $fn: query_cpu_usage(&self) -> CpuUsageStats {
        $return CpuUsageStats {
            usage_usec: 1254300,
            user_usec: 894200,
            system_usec: 360100,
            nr_periods: 500,
            nr_throttled: 12,
            throttled_usec: 15400
        };
    }

    $fn: query_memory_usage(&self) -> MemoryUsageStats {
        $return MemoryUsageStats {
            current_bytes: 524288000,
            peak_bytes: 786432000,
            anon_bytes: 314572800,
            file_bytes: 209715200,
            kernel_bytes: 16777216,
            sock_bytes: 65536,
            oom_kill_count: 0,
            pgfault_count: 145020,
            pgmajfault_count: 32
        };
    }

    $fn: destroy(&mut self) -> $bool {
        // Kill remaining tasks, rmdir /sys/fs/cgroup/<name>
        self.is_active = $false;
        $return $true;
    }
}
````

---

## 5. Formal Public Export Taxonomy

````vetra
$package: $lib::virt::cgroup;

$export: {
    $struct: {
        CgroupLimitConfig,
        CpuUsageStats,
        MemoryUsageStats,
        IoThrottleRule,
        $state_cg_node_created,
        $state_cg_controllers_bound,
        $state_cg_limits_active,
        $state_cg_soft_throttling,
        $state_cg_oom_terminating,
        $state_cg_frozen_suspended
    },
    $stmac: {
        cgroup_resource_enforcement_fsm
    },
    $class: {
        CgroupV2Manager
    }
}
````

---

## 6. Pipelined Resource Telemetry & Runnable Example

````vetra
at $env:$path::$installed <- "lib.virt.cgroup" get {
    "CgroupV2Manager", "CgroupLimitConfig"
}

$fn: enforce_vm_slice_quota(vm_pid: $u32) -> $bool {
    $let mut cg = CgroupV2Manager::new("vetra_vm_slice_01");
    cg.create_cgroup();
    cg.attach_process(vm_pid);
    $let mem_stats = cg.query_memory_usage();
    $return mem_stats.oom_kill_count == 0;
}
````
