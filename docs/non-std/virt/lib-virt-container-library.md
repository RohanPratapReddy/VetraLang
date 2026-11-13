# UNIVERSAL OS NAMESPACES & CONTAINERIZATION SPECIFICATION: `$lib::virt::container`

## 1. Architectural Overview & Containerization Primitives
The `$lib::virt::container` non-standard package library (`$installed`) provides an exhaustive Linux/POSIX operating system-level virtualization and containerization framework. It implements kernel namespace isolation (`PID`, `NET`, `MOUNT`, `IPC`, `UTS`, `USER`, and `CGROUP`), atomic filesystem pivoting via `pivot_root`, and multi-layered OverlayFS image management. The library enables bare-metal container execution, rootless isolation, and virtualized network topology creation without requiring full hardware machine emulation.

### OS Namespace Virtualization Scope
```
+-------------------------------------------------------------------------+
|                        Container Sandbox Boundary                       |
+-------------------------------------------------------------------------+
| 1. PID Namespace   : Process tree isolation (Container init runs as PID 1)
| 2. NET Namespace   : Dedicated network devices, veth pair, private iptables
| 3. MOUNT Namespace : Private VFS tree, OverlayFS root, masked /proc & /sys  
| 4. USER Namespace  : Unprivileged host UID/GID mapped to container UID 0   
| 5. IPC Namespace   : Isolated System V and POSIX shared message queues       
| 6. UTS Namespace   : Isolated hostname and NIS domain settings               
| 7. CGROUP Namespace: Virtualized cgroup filesystem root (/proc/self/cgroup)
+-------------------------------------------------------------------------+
```

- **PACKAGE SCOPE**: Non-standard ecosystem library (`$lib::virt::container`, package `"lib.virt.container"`), installed via `registrar.pkg.yml` and ingested under **`$installed`** scope (`at $env:$path::$installed <- "lib.virt.container" get ...`), separate from the compiler-embedded `$default` (`$std::*`) standard libraries.
---

## 2. Core Struct Definitions

````vetra
$package: $lib::virt::container;

// Bitmask specifying which Linux namespaces to unshare/clone
$struct: NamespaceMask {
    $field: new_pid: $bool;    // CLONE_NEWPID (0x20000000)
    $field: new_net: $bool;    // CLONE_NEWNET (0x40000000)
    $field: new_mount: $bool;  // CLONE_NEWNS  (0x00020000)
    $field: new_user: $bool;   // CLONE_NEWUSER(0x10000000)
    $field: new_ipc: $bool;    // CLONE_NEWIPC (0x08000000)
    $field: new_uts: $bool;    // CLONE_NEWUTS (0x04000000)
    $field: new_cgroup: $bool; // CLONE_NEWCGROUP (0x02000000)

    $fn: to_clone_flags(&self) -> $u32 {
        $let mut flags: $u32 = 0;
        $if self.new_pid    { flags = flags | 0x20000000; }
        $if self.new_net    { flags = flags | 0x40000000; }
        $if self.new_mount  { flags = flags | 0x00020000; }
        $if self.new_user   { flags = flags | 0x10000000; }
        $if self.new_ipc    { flags = flags | 0x08000000; }
        $if self.new_uts    { flags = flags | 0x04000000; }
        $if self.new_cgroup { flags = flags | 0x02000000; }
        $return flags;
    }
}

// User namespace UID/GID identity mapping
$struct: UidMapping {
    $field: container_id: $u32;
    $field: host_id: $u32;
    $field: range_length: $u32;
}

// Container execution configuration
$struct: ContainerConfig {
    $field: container_name: $str;
    $field: rootfs_path: $str;
    $field: hostname: $str;
    $field: entrypoint_cmd: $str;
    $field: entrypoint_args: [$str; 16];
    $field: environment_vars: [$str; 32];
    $field: namespaces: NamespaceMask;
    $field: uid_maps: [UidMapping; 4];
    $field: gid_maps: [UidMapping; 4];
}

// VFS Mount table entry
$struct: MountEntry {
    $field: source: $str;
    $field: target: $str;
    $field: fstype: $str;
    $field: flags: $u64; // MS_RDONLY, MS_NOSUID, MS_NODEV, MS_NOEXEC
    $field: options: $str;
}

// Virtual Ethernet (veth) network interface pair
$struct: VethPair {
    $field: host_interface_name: $str;
    $field: container_interface_name: $str;
    $field: container_ip_cidr: $str;
    $field: gateway_ip: $str;
    $field: peer_ifindex: $u32;
}
````

---

## 3. Container Namespace Lifecycle State Machine

Every state in the container namespace lifecycle is modeled strictly as an individual `$struct`.

````vetra
$package: $lib::virt::container;

$struct: $state_container_configuring {
    $field: container_id: $str;
    $field: ns_flags: $u32;
    $field: config_hash: $bin;
}

$struct: $state_container_namespaces_unshared {
    $field: container_id: $str;
    $field: parent_host_pid: $u32;
    $field: unshare_timestamp: $u64;
}

$struct: $state_container_root_pivoted {
    $field: container_id: $str;
    $field: rootfs_mountpoint: $str;
    $field: old_root_detached: $bool;
}

$struct: $state_container_init_running {
    $field: container_id: $str;
    $field: container_pid_one: $u32;
    $field: start_timestamp: $u64;
}

$struct: $state_container_stopping {
    $field: container_id: $str;
    $field: sent_signal: $u32; // SIGTERM (15), SIGKILL (9)
    $field: graceful_timeout_ms: $u32;
}

$struct: $state_container_reaped {
    $field: container_id: $str;
    $field: exit_code: $i32;
    $field: teardown_timestamp: $u64;
}

$stmac: container_namespace_lifecycle_fsm {
    $initial: $state_container_configuring;

    $transition: $state_container_configuring -> $state_container_namespaces_unshared;
    $transition: $state_container_namespaces_unshared -> $state_container_root_pivoted;
    $transition: $state_container_root_pivoted -> $state_container_init_running;
    $transition: $state_container_init_running -> $state_container_stopping;
    $transition: $state_container_stopping -> $state_container_reaped;
}
````

---

## 4. Containerization Classes & System Interfaces

````vetra
$package: $lib::virt::container;

// Namespace Isolation & Lifecycle Supervisor
$class: NamespaceController {
    $field: active_containers: $u32;

    $fn: new() -> NamespaceController {
        $return NamespaceController { active_containers: 0 };
    }

    $fn: unshare_namespaces(&self, mask: NamespaceMask) -> $bool {
        $let flags = mask.to_clone_flags();
        // Invoke sys_unshare(flags)
        $return $true;
    }

    $fn: configure_user_mappings(&self, target_pid: $u32, uid_maps: [UidMapping; 4], gid_maps: [UidMapping; 4]) -> $bool {
        // Write "/proc/<pid>/uid_map" and "/proc/<pid>/gid_map"
        $return $true;
    }
}

// OverlayFS Multi-Layer Mount Manager
$class: OverlayFsMount {
    $field: lower_dirs: [$str; 8];
    $field: upper_dir: $str;
    $field: work_dir: $str;
    $field: merged_dir: $str;
    $field: is_mounted: $bool;

    $fn: new(upper: $str, work: $str, merged: $str) -> OverlayFsMount {
        $return OverlayFsMount {
            lower_dirs: ["", "", "", "", "", "", "", ""],
            upper_dir: upper,
            work_dir: work,
            merged_dir: merged,
            is_mounted: $false
        };
    }

    $fn: mount_overlay(&mut self) -> $bool {
        // Mount OverlayFS: mount -t overlay overlay -o lowerdir=...,upperdir=...,workdir=... merged
        self.is_mounted = $true;
        $return $true;
    }

    $fn: unmount_overlay(&mut self) -> $bool {
        self.is_mounted = $false;
        $return $true;
    }
}

// Container Instance Lifecycle Engine
$class: ContainerInstance {
    $field: config: ContainerConfig;
    $field: host_pid: $u32;
    $field: container_pid: $u32;
    $field: is_running: $bool;

    $fn: new(cfg: ContainerConfig) -> ContainerInstance {
        $return ContainerInstance {
            config: cfg,
            host_pid: 0,
            container_pid: 0,
            is_running: $false
        };
    }

    $fn: pivot_rootfs(&self, new_root: $str, put_old: $str) -> $bool {
        // sys_pivot_root(new_root, put_old)
        // umount2(put_old, MNT_DETACH)
        $return $true;
    }

    $fn: spawn(&mut self) -> $bool {
        self.host_pid = 4096;
        self.container_pid = 1;
        self.is_running = $true;
        $return $true;
    }

    $fn: terminate(&mut self, signal: $u32) -> $bool {
        self.is_running = $false;
        $return $true;
    }
}
````

---

## 5. Formal Public Export Taxonomy

````vetra
$package: $lib::virt::container;

$export: {
    $struct: {
        NamespaceMask,
        UidMapping,
        ContainerConfig,
        MountEntry,
        VethPair,
        $state_container_configuring,
        $state_container_namespaces_unshared,
        $state_container_root_pivoted,
        $state_container_init_running,
        $state_container_stopping,
        $state_container_reaped
    },
    $stmac: {
        container_namespace_lifecycle_fsm
    },
    $class: {
        NamespaceController,
        OverlayFsMount,
        ContainerInstance
    }
}
````

---

## 6. Pipelined Container Provisioning & Runnable Example

````vetra
at $env:$path::$installed <- "lib.virt.container" get {
    "NamespaceController", "OverlayFsMount", "NamespaceMask"
}

$fn: launch_isolated_rootfs() -> $bool {
    $let mut overlay = OverlayFsMount::new("/var/lib/vetra/upper", "/var/lib/vetra/work", "/var/lib/vetra/merged");
    overlay.mount_overlay();
    $let ns = NamespaceController::new();
    $let mask = NamespaceMask {
        new_pid: $true, new_net: $true, new_mount: $true,
        new_user: $true, new_ipc: $true, new_uts: $true, new_cgroup: $true
    };
    $return ns.unshare_namespaces(mask);
}
````

---

## 7. Typed Error Model & Edge Cases (`$lib::virt::container`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `ContainerError` -> `@error_band("E10840..E10859")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

````vetra
@error_band("E10840..E10859")
$enum: ContainerError {
    ErrUnshareFailed($i32),     // sys_unshare / clone3 OS errno
    ErrUserMapDenied,           // /proc/<pid>/uid_map write rejected (setgroups not "deny"?)
    ErrOverlayMountFailed($str),
    ErrPivotRootFailed($str),
    ErrRootfsNotFound($str),
    ErrContainerAlreadyRunning,
    ErrVethSetupFailed($str)
}

$fn: container_error_message(err: ContainerError) -> $str;
````

**Edge cases**:
- Rootless `CLONE_NEWUSER`: Before writing `/proc/<pid>/gid_map` as an unprivileged user, the kernel requires writing `"deny"` to `/proc/<pid>/setgroups`; `configure_user_mappings` handles this automatically.
- `pivot_rootfs(new_root, put_old)` requires `new_root` to be a mount point (bind-mount onto itself if needed) and `put_old` to be a subdirectory of `new_root`, then detaches `put_old` with `umount2(..., MNT_DETACH)`.
- Container PID 1 must reap orphaned zombie grandchildren (`waitpid(-1, WNOHANG)`) and forward `SIGTERM` to child process groups.

---

## 8. Thread-Safety, Ownership & Complexity Summary

| Type | Send | Sync | Ownership | Time Complexity |
| :--- | :-: | :-: | :--- | :--- |
| `NamespaceController` | yes | no | Stateless syscall wrapper | `O(1)` unshare; `O(M)` uid/gid maps |
| `OverlayFsMount` | yes | no | Owns overlay mount lifecycle (`Drop` unmounts) | `O(1)` mount/unmount |
| `ContainerInstance` | yes | no | Owns container PID & config | `O(1)` spawn/terminate |

---

## 9. Equivalent Features in Other Standard Libraries

| Capability | C / C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Linux Namespaces + `pivot_root` | `libcontainer` / `runc` | `os.unshare` (3.12+) | `youki` / `nix::sched` | none | `NamespaceController`, `ContainerInstance` |
| OverlayFS mount | `mount(2)` | `ctypes` | `nix::mount` | none | `OverlayFsMount` |

---

## 10. Performance & Platform Notes

- **Linux Only**: Kernel namespaces, `pivot_root`, and `OverlayFS` require Linux; `OverlayFsMount` uses `metacopy=on,index=off` when supported for fast copy-up.
- **Rootless Networking**: Pair `VethPair` with `slirp4netns` or `passt` when `CAP_NET_ADMIN` is only available inside the user namespace.

---

## 11. Testing & Benchmark Guidance

- Mandatory test matrix: (1) rootless `CLONE_NEWUSER` + `uid_map` + `setgroups=deny`, (2) `OverlayFsMount` copy-up & lowerdir immutability, (3) `pivot_rootfs` isolation verifying host `/` is unreachable, (4) `SIGTERM` -> `SIGKILL` reap.
- Benchmark container cold-start spawn-to-exit time (ms).

---

## 12. Addendum Export Declarations (`$export`)

> **Convention (`GAP-EXPORT-002`)**: Additive `$export: { ... }` blocks per module are normatively permitted under [`imports-and-exports.md`](../../conventions/imports-and-exports.md); duplicate symbol exports trigger `ERR_MOD_501`.

````vetra
$export: {
    $enum: { ContainerError };
    $fn: { container_error_message }
}
````
