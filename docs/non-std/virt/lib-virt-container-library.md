# UNIVERSAL OS NAMESPACES & CONTAINERIZATION SPECIFICATION: `$lib::virt::container`

## Table of Contents

1. Architectural Overview & Containerization Primitives
2. Core Struct Definitions
3. Container Namespace Lifecycle State Machine
4. Containerization Classes & System Interfaces
5. Formal Public Export Taxonomy
6. Pipelined Container Provisioning & Runnable Examples
7. Typed Error Model & Edge Cases
8. Thread-Safety, Ownership, Execution Class & Complexity Summary
9. Equivalent Features in Other Languages / Systems
10. Performance & Platform Notes
11. Testing & Benchmark Guidance
12. Addendum Export Declarations

---

## 1. Architectural Overview & Containerization Primitives
The `$lib::virt::container` non-standard package library (`$installed`) provides an exhaustive Linux/POSIX operating system-level virtualization and containerization framework. It implements kernel namespace isolation (`PID`, `NET`, `MOUNT`, `IPC`, `UTS`, `USER`, `CGROUP`, and `TIME`), atomic filesystem pivoting via `pivot_root`, multi-layered OverlayFS image management with OCI whiteout handling, OCI-runtime-spec-compatible lifecycle (`create` / `start` / `kill` / `delete` / `state`), rootless operation, and virtualized network topology creation (veth/bridge/netns) without requiring full hardware machine emulation.

- **NOTE (execution model)**: Vetra is Hyper-Async. Every operation that waits on the kernel or another process (child exit, namespace teardown, network setup handshakes, image layer extraction, `stop` grace periods, hook processes) is **`ASYNC`** and returns `$handle[Result[T, ContainerError]]`; completion is delivered through `$intr` / `$intr_cycle` (children are watched via `pidfd`, not `waitpid` blocking). Pure computations (flag arithmetic, config validation, path canonicalisation, state-machine guards) are **`COMPUTE`**. The `SYNC-GATE`s reachable from this library are engine/backend-owned only: the **capability trap** raised when a privileged syscall (`unshare`, `mount`, `pivot_root`, `setns`, netlink `RTM_NEWLINK`) is attempted without the matching `$cap_*` token (`R2-F3-08`), and the **constant-time zeroization** of container secret mounts on teardown. The library defines no gate of its own.
- **NOTE**: receivers keep the dominant `&self` / `&mut self` spelling (`R2-A3-09`); local bindings use `$var: T x <- expr;`; fixed-capacity arrays of the original draft (`[$str; 16]`) are replaced by `$list<string>` with explicit validation limits in `ContainerConfig`.

### OS Namespace Virtualization Scope
```text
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
| 8. TIME Namespace  : Per-container CLOCK_MONOTONIC / CLOCK_BOOTTIME offsets (Linux >= 5.6)
+-------------------------------------------------------------------------+
```

- **PACKAGE SCOPE**: Non-standard ecosystem library (`$lib::virt::container`, package `"lib.virt.container"`), installed via `registrar.pkg.yml` and ingested under **`$installed`** scope (`at $env:$path::$installed <- "lib.virt.container" get ...`), separate from the compiler-embedded `$default` (`$std::*`) standard libraries.
- **Cross-links**: resource limits: [`lib-virt-cgroup-library.md`](lib-virt-cgroup-library.md); seccomp/Landlock confinement and multi-backend sandboxes: [`lib-virt-sandbox-library.md`](lib-virt-sandbox-library.md); process table & quota controller on top: [`lib-sys-proc-sandbox-library.md`](../sys/lib-sys-proc-sandbox-library.md); virtual NICs: [`lib-virt-virtio-library.md`](lib-virt-virtio-library.md); overlay NAT/port publishing: [`lib-net-nat-library.md`](../net/lib-net-nat-library.md); filesystem/namespace primitives under it: [`std-process-library.md`](../../std/systems/std-process-library.md), [`std-fs-library.md`](../../std/core/std-fs-library.md); error registry: [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

Design invariants:

1. **Order of operations is fixed** (it is what the lifecycle FSM encodes): `clone3`/`unshare` -> write `uid_map`/`gid_map` (parent side) -> mount propagation `MS_REC|MS_PRIVATE` on `/` -> assemble rootfs (overlay + bind mounts + `/dev` + masked paths) -> `pivot_root` -> detach old root -> drop capabilities / `no_new_privs` -> apply seccomp -> `execve` entrypoint. Reordering is rejected by the builder (`ERR_CONTAINER_INVALID_STATE`).
2. **No host path may remain reachable** after `pivot_root`; the old root is `umount2(MNT_DETACH)`ed and its directory removed.
3. **Rootless is the default**: without `$cap_sys_admin` the library creates a `USER` namespace first and performs all further privileged steps inside it (as `runc --rootless`/`crun`/`podman` do).

---

## 2. Core Struct Definitions

```vetra
$package: $lib::virt::container;

# Bitmask specifying which Linux namespaces to unshare/clone
$struct: NamespaceMask {
    bool new_pid;       # CLONE_NEWPID    (0x20000000)
    bool new_net;       # CLONE_NEWNET    (0x40000000)
    bool new_mount;     # CLONE_NEWNS     (0x00020000)
    bool new_user;      # CLONE_NEWUSER   (0x10000000)
    bool new_ipc;       # CLONE_NEWIPC    (0x08000000)
    bool new_uts;       # CLONE_NEWUTS    (0x04000000)
    bool new_cgroup;    # CLONE_NEWCGROUP (0x02000000)
    bool new_time;      # CLONE_NEWTIME   (0x00000080; applies to children, via unshare only)

    $fn:"to_clone_flags"(&self) -> u32 {
        $var: u32 flags <- 0u32;
        if (self.new_pid)    { flags <- flags | 0x20000000u32; }
        if (self.new_net)    { flags <- flags | 0x40000000u32; }
        if (self.new_mount)  { flags <- flags | 0x00020000u32; }
        if (self.new_user)   { flags <- flags | 0x10000000u32; }
        if (self.new_ipc)    { flags <- flags | 0x08000000u32; }
        if (self.new_uts)    { flags <- flags | 0x04000000u32; }
        if (self.new_cgroup) { flags <- flags | 0x02000000u32; }
        if (self.new_time)   { flags <- flags | 0x00000080u32; }
        $ret flags;
    }
}

# User namespace UID/GID identity mapping (one line of /proc/<pid>/uid_map)
$struct: UidMapping {
    u32 container_id;
    u32 host_id;
    u32 range_length;
}

# Linux capability names kept in the bounding/permitted sets
$enum: Capability : u8 {
    Chown = 0, DacOverride = 1, DacReadSearch = 2, Fowner = 3, Fsetid = 4, Kill = 5, Setgid = 6, Setuid = 7,
    Setpcap = 8, NetBindService = 10, NetAdmin = 12, NetRaw = 13, IpcLock = 14, SysChroot = 18, SysPtrace = 19,
    SysAdmin = 21, SysNice = 23, SysResource = 24, SysTime = 25, Mknod = 27, AuditWrite = 29, Setfcap = 31
}

$enum: MountPropagation : u8 { Private = 0, Slave = 1, Shared = 2, Unbindable = 3 }

# VFS Mount table entry
$struct: MountEntry {
    string source;
    string target;
    string fstype;
    u64 flags;                     # MS_RDONLY (1), MS_NOSUID (2), MS_NODEV (4), MS_NOEXEC (8), MS_BIND (4096), MS_REC (16384), MS_RELATIME ...
    string options;                # e.g. "mode=755,size=64m" for tmpfs
    MountPropagation propagation;  # default Private
}

$struct: DeviceNode {
    string path;                   # "/dev/null"
    string kind;                   # "c" | "b" | "p"
    u32 major;
    u32 minor;
    u32 file_mode;                 # 0o666
    u32 uid;
    u32 gid;
}

$struct: RlimitSpec {
    string name;                   # "NOFILE", "NPROC", "CORE", "MEMLOCK", ...
    u64 soft;
    u64 hard;
}

# Virtual Ethernet (veth) network interface pair
$struct: VethPair {
    string host_interface_name;
    string container_interface_name;
    string container_ip_cidr;
    string gateway_ip;
    u32 peer_ifindex;
    Option[string] bridge;         # attach the host end to this bridge ("vetra0")
    u32 mtu;                       # default 1500
    Option[string] mac;
}

$enum: NetworkMode : u8 { None = 0, Host = 1, Veth = 2, Slirp = 3, Pasta = 4, Join = 5 }   # Join = share another container's netns

$struct: PortMapping {
    u16 host_port;
    u16 container_port;
    string protocol;               # "tcp" | "udp"
    string host_ip;                # "" = 0.0.0.0
}

# Hooks (OCI): executed by the runtime in the runtime namespace at defined points
$struct: Hook {
    string path;
    $list<string> args;
    $list<string> env;
    u32 timeout_s;                 # 0 = no timeout (not recommended)
}

$struct: Hooks {
    $list<Hook> create_runtime;    # after namespaces created, before pivot_root
    $list<Hook> create_container;  # inside the container namespaces, before pivot_root
    $list<Hook> start_container;   # before the user process is exec'd
    $list<Hook> poststart;         # after exec, in the runtime namespace
    $list<Hook> poststop;          # after delete of the container process
}

# Container execution configuration
$struct: ContainerConfig {
    string container_name;
    string rootfs_path;
    string hostname;
    string entrypoint_cmd;
    $list<string> entrypoint_args;          # <= 4096 entries, total <= ARG_MAX/2
    $list<string> environment_vars;         # "KEY=VALUE"
    NamespaceMask namespaces;
    $list<UidMapping> uid_maps;             # <= 340 lines (kernel limit 5 before 4.15, 340 after)
    $list<UidMapping> gid_maps;
    $list<MountEntry> mounts;
    $list<DeviceNode> devices;
    $list<RlimitSpec> rlimits;
    $list<Capability> capabilities_keep;    # empty = drop all
    bool no_new_privs;                      # default true
    bool read_only_rootfs;
    $list<string> masked_paths;             # default: /proc/kcore, /proc/keys, /proc/timer_list, /proc/sched_debug, /sys/firmware, ...
    $list<string> readonly_paths;           # default: /proc/bus, /proc/fs, /proc/irq, /proc/sys, /proc/sysrq-trigger
    Option[string] cgroup_path;             # e.g. "vetra/ctr-7f3a"; limits via lib-virt-cgroup-library.md
    NetworkMode network_mode;
    Option[VethPair] veth;
    $list<PortMapping> ports;
    Hooks hooks;
    string workdir;                         # inside the container
    u32 uid;                                # uid of the entrypoint inside the container (default 0)
    u32 gid;
    bool terminal;                          # allocate a pty
    u64 stop_timeout_ms;                    # default 10_000
    i32 stop_signal;                        # default 15 (SIGTERM)
}

# OCI-style container status
$enum: ContainerStatus : u8 { Creating = 0, Created = 1, Running = 2, Paused = 3, Stopped = 4 }

$struct: ContainerState {
    string id;
    ContainerStatus status;
    u32 pid;                                # host PID of the container init (0 when not running)
    string bundle;
    u64 created_ms;
    Option[i32] exit_code;
}

# OCI image layer (a tar diff) as applied to the rootfs
$struct: ImageLayer {
    string diff_id;                         # "sha256:<hex>" of the uncompressed tar
    string blob_path;
    u64 size_bytes;
}
```

---

## 3. Container Namespace Lifecycle State Machine

Every state in the container namespace lifecycle is modeled strictly as an individual `$struct` (`E4001`).

```vetra
$package: $lib::virt::container;

$struct: $state_container_configuring {
    $id: 0;
    $name: "CONFIGURING";
    $desc: "Config validated; namespaces not yet created";
    string container_id;
    u32 ns_flags;
    $buf[u8, 32] config_hash;          # SHA-256 of the canonical config
}

$struct: $state_container_namespaces_unshared {
    $id: 1;
    $name: "NAMESPACES_UNSHARED";
    $desc: "clone3/unshare done; uid/gid maps written; mount propagation made private";
    string container_id;
    u32 parent_host_pid;
    u64 unshare_timestamp;
}

$struct: $state_container_root_pivoted {
    $id: 2;
    $name: "ROOT_PIVOTED";
    $desc: "Overlay rootfs assembled; pivot_root done; old root detached";
    string container_id;
    string rootfs_mountpoint;
    bool old_root_detached;
}

$struct: $state_container_init_running {
    $id: 3;
    $name: "INIT_RUNNING";
    $desc: "Entrypoint exec'd as PID 1 of the PID namespace";
    string container_id;
    u32 container_pid_one;
    u64 start_timestamp;
}

$struct: $state_container_paused {
    $id: 4;
    $name: "PAUSED";
    $desc: "cgroup freezer engaged; all tasks frozen";
    string container_id;
    u64 paused_timestamp;
}

$struct: $state_container_stopping {
    $id: 5;
    $name: "STOPPING";
    $desc: "Stop signal sent; grace period running";
    string container_id;
    i32 sent_signal;                   # SIGTERM (15), SIGKILL (9)
    u32 graceful_timeout_ms;
}

$struct: $state_container_reaped {
    $id: 6;
    $name: "REAPED";
    $desc: "Init exited and reaped; mounts, veth and cgroup removed";
    string container_id;
    i32 exit_code;
    u64 teardown_timestamp;
}

$stmac: ($name <- "container_namespace_lifecycle_fsm"; $model <- "container-lifecycle") {
    $current_state: &$state_container_configuring;

    $transition: ($from <- &$state_container_configuring, $to <- &$state_container_namespaces_unshared, $guard <- (unshare_ok == true)) {
        $current_state <- &$state_container_namespaces_unshared;
    }
    $transition: ($from <- &$state_container_namespaces_unshared, $to <- &$state_container_root_pivoted, $guard <- (rootfs_ready == true)) {
        $current_state <- &$state_container_root_pivoted;
    }
    $transition: ($from <- &$state_container_root_pivoted, $to <- &$state_container_init_running, $guard <- (exec_ok == true)) {
        $current_state <- &$state_container_init_running;
    }
    $transition: ($from <- &$state_container_init_running, $to <- &$state_container_paused, $guard <- (freeze_requested == true)) {
        $current_state <- &$state_container_paused;
    }
    $transition: ($from <- &$state_container_paused, $to <- &$state_container_init_running, $guard <- (thaw_requested == true)) {
        $current_state <- &$state_container_init_running;
    }
    $transition: ($from <- &$state_container_init_running, $to <- &$state_container_stopping, $guard <- (stop_requested == true)) {
        $current_state <- &$state_container_stopping;
    }
    $transition: ($from <- &$state_container_paused, $to <- &$state_container_stopping, $guard <- (stop_requested == true)) {
        $current_state <- &$state_container_stopping;
    }
    $transition: ($from <- &$state_container_stopping, $to <- &$state_container_reaped, $guard <- (init_exited == true)) {
        $current_state <- &$state_container_reaped;
    }
    $transition: ($from <- &$state_container_init_running, $to <- &$state_container_reaped, $guard <- (init_exited == true)) {
        $current_state <- &$state_container_reaped;
    }
    $transition: ($from <- &$state_container_namespaces_unshared, $to <- &$state_container_reaped, $guard <- (setup_failed == true)) {
        $current_state <- &$state_container_reaped;
    }
    $transition: ($from <- &$state_container_root_pivoted, $to <- &$state_container_reaped, $guard <- (setup_failed == true)) {
        $current_state <- &$state_container_reaped;
    }
}
```

Mapping to the OCI runtime-spec `status` values: `configuring`/`namespaces_unshared`/`root_pivoted` = `creating`; the interval after the runtime process has finished setup but before `start` = `created` (represented as `root_pivoted` with the init blocked on the `exec.fifo`); `init_running` = `running`; `paused` = `paused`; `stopping`/`reaped` = `stopped`. Failure edges (`setup_failed`) guarantee partial setups (a mount made, a veth created) reach `reaped`, which runs the full rollback.

---

## 4. Containerization Classes & System Interfaces

```vetra
$package: $lib::virt::container;

# Namespace Isolation & Lifecycle Supervisor
$class: "NamespaceController" {
    $field: u32 active_containers;

    $static $fn:"new"() -> NamespaceController {
        $ret NamespaceController { active_containers: 0u32 };
    }

    $fn:"unshare_namespaces"(&self, NamespaceMask mask) -> bool;                                                          # original: COMPUTE-looking wrapper; real call is unshare_checked
    $fn:"unshare_checked"(&self, NamespaceMask mask) -> Result[void, ContainerError];                                     # COMPUTE: one unshare(2) syscall, non-blocking; ERR_CONTAINER_UNSHARE_FAILED / CAPABILITY_DENIED
    $fn:"clone_into"(&self, NamespaceMask mask, string entry_fn_name) -> $handle[Result[u32, ContainerError]];             # ASYNC; clone3(CLONE_PIDFD|CLONE_INTO_CGROUP), returns host pid
    $fn:"setns"(&self, u32 target_pid, NamespaceMask which) -> Result[void, ContainerError];                              # COMPUTE: setns(2) per namespace via /proc/<pid>/ns/*; ERR_CONTAINER_SETNS_FAILED
    $fn:"configure_user_mappings"(&self, u32 target_pid, $list<UidMapping> uid_maps, $list<UidMapping> gid_maps) -> Result[void, ContainerError];   # COMPUTE; writes setgroups=deny, gid_map, uid_map (in that order); falls back to the setuid helpers newuidmap/newgidmap when the caller is unprivileged and the ranges come from /etc/subuid
}

# OverlayFS Multi-Layer Mount Manager
$class: "OverlayFsMount" {
    $field: $list<string> lower_dirs;      # topmost lower first; kernel limit: 500 layers, mount-option string <= 1 page
    $field: string upper_dir;
    $field: string work_dir;               # must be on the same filesystem as upper_dir, empty
    $field: string merged_dir;
    $field: bool is_mounted;

    $static $fn:"new"(string upper, string work, string merged) -> OverlayFsMount {
        $ret OverlayFsMount { lower_dirs: [], upper_dir: upper, work_dir: work, merged_dir: merged, is_mounted: false };
    }

    $fn:"add_lower"(&mut self, string dir) -> void;                                                                        # COMPUTE
    $fn:"mount_overlay"(&mut self) -> bool;                                                                                # original; see mount_checked
    $fn:"mount_checked"(&mut self) -> Result[void, ContainerError];                                                        # COMPUTE: mount -t overlay overlay -o lowerdir=...,upperdir=...,workdir=...[,metacopy=on,index=off,userxattr] merged; ERR_CONTAINER_OVERLAY_MOUNT_FAILED
    $fn:"unmount_overlay"(&mut self) -> bool;                                                                              # original; see unmount_async
    $fn:"unmount_async"(&mut self) -> $handle[Result[void, ContainerError]];                                               # ASYNC; umount2(MNT_DETACH) then waits for busy references to drain
    $fn:"apply_layer"(&mut self, ImageLayer layer) -> $handle[Result[u64, ContainerError]];                                # ASYNC; extract the tar into a new lower dir verifying diff_id; honours whiteouts
}

# Container Instance Lifecycle Engine
$class: "ContainerInstance" {
    $field: ContainerConfig config;
    $field: u32 host_pid;
    $field: u32 container_pid;
    $field: bool is_running;

    $static $fn:"new"(ContainerConfig cfg) -> ContainerInstance {
        $ret ContainerInstance { config: cfg, host_pid: 0u32, container_pid: 0u32, is_running: false };
    }

    $static $fn:"validate"(&ContainerConfig cfg) -> Result[void, ContainerError];                                          # COMPUTE; ERR_CONTAINER_INVALID_CONFIG (mapping overlaps, relative paths, > 340 map lines, stop_timeout == 0 ...)
    $fn:"create"(&mut self) -> $handle[Result[ContainerState, ContainerError]];                                            # ASYNC; steps 1-5 of invariant 1; stops before exec (state `created`)
    $fn:"start"(&mut self) -> $handle[Result[ContainerState, ContainerError]];                                             # ASYNC; releases the init from the exec fifo, runs poststart hooks
    $fn:"pivot_rootfs"(&self, string new_root, string put_old) -> bool;                                                    # original; see pivot_checked
    $fn:"pivot_checked"(&self, string new_root, string put_old) -> Result[void, ContainerError];                           # COMPUTE: sys_pivot_root + umount2(put_old, MNT_DETACH); runs inside the new mount namespace
    $fn:"spawn"(&mut self) -> bool;                                                                                        # original; equivalent to create + start
    $fn:"exec"(&self, string cmd, $list<string> args, $list<string> env, bool terminal) -> $handle[Result[i32, ContainerError]];   # ASYNC; setns into the running container's namespaces + cgroup (docker exec); returns exit code
    $fn:"pause"(&mut self) -> $handle[Result[void, ContainerError]];                                                       # ASYNC; cgroup.freeze = 1, resolves at `frozen 1`
    $fn:"resume"(&mut self) -> $handle[Result[void, ContainerError]];                                                      # ASYNC
    $fn:"terminate"(&mut self, u32 signal) -> bool;                                                                        # original; see stop
    $fn:"stop"(&mut self) -> $handle[Result[i32, ContainerError]];                                                         # ASYNC; config.stop_signal, then SIGKILL after stop_timeout_ms; returns exit code; ERR_CONTAINER_STOP_TIMEOUT only if even SIGKILL did not reap
    $fn:"kill"(&mut self, i32 signal) -> Result[void, ContainerError];                                                     # COMPUTE: pidfd_send_signal to init; no waiting
    $fn:"delete"(&mut self, bool force) -> $handle[Result[void, ContainerError]];                                          # ASYNC; teardown: mounts, veth, cgroup, rootfs scratch; poststop hooks
    $fn:"state"(&self) -> ContainerState;                                                                                  # COMPUTE
    $fn:"wait"(&self) -> $handle[Result[i32, ContainerError]];                                                             # ASYNC; resolves on pidfd readiness with the exit code
    $fn:"setup_network"(&mut self) -> $handle[Result[VethPair, ContainerError]];                                           # ASYNC; create veth, move one end to the netns (RTM_NEWLINK + IFLA_NET_NS_PID), assign address, add default route
}
```

Behavioural contracts:

1. **User namespace write order** (kernel rule): `/proc/<pid>/setgroups` = `deny` (required before an unprivileged `gid_map` write), then `gid_map`, then `uid_map`; each file may be written once and must be written by a process in the parent namespace (or with `CAP_SETUID/CAP_SETGID` in it). A single line `"0 <host_uid> 1"` is the minimum mapping an unprivileged user may write without helpers.
2. **Mount propagation**: before any other mount, the child runs `mount("", "/", NULL, MS_REC|MS_PRIVATE, NULL)` so nothing it mounts leaks to the host (systemd makes `/` shared).
3. **Rootfs assembly**: overlay (or the `rootfs_path` directly when `read_only_rootfs`), then `proc` (with `hidepid` option available), `sysfs` (read-only), `tmpfs` on `/dev` with the allowlisted `DeviceNode`s (`null zero full random urandom tty`), `devpts`, `shm`, `mqueue`; `masked_paths` are bind-mounted over with `/dev/null` (files) or an empty read-only `tmpfs` (directories); `readonly_paths` are remounted `MS_RDONLY|MS_BIND|MS_REC`.
4. **PID 1 duties**: the entrypoint (or the injected `vetra-init`, enabled with `config.init = true` through environment `VETRA_INIT=1`) must reap zombies and forward signals; `stop` signals PID 1 only (the kernel ignores signals sent to PID 1 from inside its own namespace unless a handler is installed, but signals from the parent namespace are delivered).
5. **Idempotent teardown**: `delete(force: true)` succeeds even after a partial `create`; each cleanup step is attempted regardless of earlier failures and the first error is reported.

---

## 5. Formal Public Export Taxonomy

```vetra
$package: $lib::virt::container;

$export: {
    $struct: {
        NamespaceMask,
        UidMapping,
        MountEntry,
        DeviceNode,
        RlimitSpec,
        VethPair,
        PortMapping,
        Hook,
        Hooks,
        ContainerConfig,
        ContainerState,
        ImageLayer,
        $state_container_configuring,
        $state_container_namespaces_unshared,
        $state_container_root_pivoted,
        $state_container_init_running,
        $state_container_paused,
        $state_container_stopping,
        $state_container_reaped
    },
    $enum: {
        Capability,
        MountPropagation,
        NetworkMode,
        ContainerStatus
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
```

---

## 6. Pipelined Container Provisioning & Runnable Examples

### 6.1 Original minimal example (namespace + overlay)
```vetra
at $env:$path::$installed <- "lib.virt.container" get {
    "NamespaceController", "OverlayFsMount", "NamespaceMask"
}

$fn:"launch_isolated_rootfs"() -> bool {
    $var: OverlayFsMount overlay <- OverlayFsMount.new("/var/lib/vetra/upper", "/var/lib/vetra/work", "/var/lib/vetra/merged");
    overlay.mount_overlay();
    $var: NamespaceController ns <- NamespaceController.new();
    $var: NamespaceMask mask <- NamespaceMask(
        new_pid: true, new_net: true, new_mount: true,
        new_user: true, new_ipc: true, new_uts: true, new_cgroup: true, new_time: false
    );
    $ret ns.unshare_namespaces(mask);
}
```

### 6.2 Rootless container from two image layers, with veth networking and a checked lifecycle (ASYNC)
```vetra
at $env:$path::$installed <- "lib.virt.container" get {
    "ContainerInstance", "ContainerConfig", "NamespaceMask", "OverlayFsMount", "ImageLayer", "UidMapping",
    "NetworkMode", "VethPair", "Hooks", "Capability", "MountPropagation"
}

$async $fn:"run_web_container"(ImageLayer base, ImageLayer app) -> Result[i32, ContainerError] {
    $var: OverlayFsMount ov <- OverlayFsMount.new("/run/vetra/c1/upper", "/run/vetra/c1/work", "/run/vetra/c1/merged");
    $await ov.apply_layer(base)?;              # lowest layer first; diff_id verified (sha256)
    $await ov.apply_layer(app)?;
    ov.mount_checked()?;

    $var: ContainerConfig cfg <- ContainerConfig(
        container_name: "web1", rootfs_path: "/run/vetra/c1/merged", hostname: "web1",
        entrypoint_cmd: "/usr/bin/httpd", entrypoint_args: ["-f", "-p", "8080"],
        environment_vars: ["PATH=/usr/bin:/bin", "LANG=C.UTF-8"],
        namespaces: NamespaceMask(new_pid: true, new_net: true, new_mount: true, new_user: true,
                                  new_ipc: true, new_uts: true, new_cgroup: true, new_time: false),
        uid_maps: [UidMapping(container_id: 0u32, host_id: 100000u32, range_length: 65536u32)],   # needs a /etc/subuid grant
        gid_maps: [UidMapping(container_id: 0u32, host_id: 100000u32, range_length: 65536u32)],
        mounts: [], devices: [], rlimits: [], capabilities_keep: [Capability::NetBindService],
        no_new_privs: true, read_only_rootfs: false, masked_paths: [], readonly_paths: [],
        cgroup_path: Some("vetra/web1"), network_mode: NetworkMode::Veth,
        veth: Some(VethPair(host_interface_name: "vweb1h", container_interface_name: "eth0",
                            container_ip_cidr: "10.88.0.2/24", gateway_ip: "10.88.0.1", peer_ifindex: 0u32,
                            bridge: Some("vetra0"), mtu: 1500u32, mac: None)),
        ports: [], hooks: Hooks(create_runtime: [], create_container: [], start_container: [], poststart: [], poststop: []),
        workdir: "/", uid: 0u32, gid: 0u32, terminal: false, stop_timeout_ms: 10000u64, stop_signal: 15);

    ContainerInstance.validate(&cfg)?;
    $var: ContainerInstance c <- ContainerInstance.new(cfg);
    $await c.create()?;
    $await c.setup_network()?;
    $await c.start()?;
    $var: i32 code <- $await c.wait()?;        # resolves on pidfd readiness
    $await c.delete(false)?;
    $await ov.unmount_async()?;
    $ret Ok(code);
}
```

---

## 7. Typed Error Model & Edge Cases (`$lib::virt::container`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `ContainerError` -> `@error_band("E10840..E10859")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E10840..E10859")
$enum: ContainerError : u16 {
    ERR_CONTAINER_UNSHARE_FAILED        = 10840,   # sys_unshare / clone3 OS errno (EPERM, EINVAL, ENOSPC: max_user_namespaces reached) (was ErrUnshareFailed(i32))
    ERR_CONTAINER_USER_MAP_DENIED       = 10841,   # /proc/<pid>/uid_map write rejected (setgroups not "deny"? range not delegated in /etc/subuid?) (was ErrUserMapDenied)
    ERR_CONTAINER_OVERLAY_MOUNT_FAILED  = 10842,   # (was ErrOverlayMountFailed)
    ERR_CONTAINER_PIVOT_ROOT_FAILED     = 10843,   # (was ErrPivotRootFailed)
    ERR_CONTAINER_ROOTFS_NOT_FOUND      = 10844,   # (was ErrRootfsNotFound)
    ERR_CONTAINER_ALREADY_RUNNING       = 10845,   # (was ErrContainerAlreadyRunning)
    ERR_CONTAINER_VETH_SETUP_FAILED     = 10846,   # netlink RTM_NEWLINK / address / route failure (was ErrVethSetupFailed)
    ERR_CONTAINER_CAPABILITY_DENIED     = 10847,   # missing $cap_* token (capability trap) for a privileged step
    ERR_CONTAINER_INVALID_CONFIG        = 10848,   # ContainerConfig failed validate()
    ERR_CONTAINER_NOT_FOUND             = 10849,   # unknown container id
    ERR_CONTAINER_INVALID_STATE         = 10850,   # operation illegal in the current lifecycle state
    ERR_CONTAINER_EXEC_FAILED           = 10851,   # execve of the entrypoint failed (ENOENT, EACCES, ENOEXEC)
    ERR_CONTAINER_MOUNT_DENIED          = 10852,   # mount target escapes rootfs (symlink), or a masked path could not be masked
    ERR_CONTAINER_SETNS_FAILED          = 10853,   # joining another container's namespace failed
    ERR_CONTAINER_IMAGE_INVALID         = 10854,   # layer diff_id mismatch, malformed tar, path traversal in an entry, bad whiteout
    ERR_CONTAINER_DEVICE_SETUP_FAILED   = 10855,   # mknod / device cgroup allow rule failed
    ERR_CONTAINER_HOOK_FAILED           = 10856,   # OCI hook exited non-zero or timed out
    ERR_CONTAINER_STOP_TIMEOUT          = 10857,   # init survived SIGKILL (uninterruptible sleep)
    ERR_CONTAINER_UNSUPPORTED           = 10858,   # non-Linux host, kernel too old (e.g. no CLONE_NEWTIME < 5.6, no cgroup2)
    ERR_CONTAINER_INTERNAL              = 10859
}

$fn:"container_error_message"(ContainerError err) -> string;
$fn:"container_error_is_retryable"(ContainerError err) -> bool;      # UNSHARE_FAILED(ENOSPC after cleanup), VETH_SETUP_FAILED (EBUSY)
```

All 20 codes of the band are used. The original `i32` errno / `$str` detail payloads move into the structured diagnostic of the returned `Err` (explicit-discriminant variants cannot carry payloads).


> **PENDING CONVENTION (R2-H1-04)**: conventions forbid mixing explicit discriminants with payloads (`oop-and-meta-programming.md` §enum rules), so the payload-carrying variants of the original draft keep their data in a structured error diagnostic attached to the returned `Err` (documented here as the "structured diagnostic"); a normative `$diag` attachment API for error values is not yet defined.

**Edge cases**:
- Rootless `CLONE_NEWUSER`: Before writing `/proc/<pid>/gid_map` as an unprivileged user, the kernel requires writing `"deny"` to `/proc/<pid>/setgroups`; `configure_user_mappings` handles this automatically. Mapping more than one id requires the setuid helpers (`newuidmap`/`newgidmap`) and `/etc/subuid` + `/etc/subgid` delegation; otherwise `ERR_CONTAINER_USER_MAP_DENIED`.
- `pivot_rootfs(new_root, put_old)` requires `new_root` to be a mount point (bind-mount onto itself if needed) and `put_old` to be a subdirectory of `new_root`, then detaches `put_old` with `umount2(..., MNT_DETACH)`. `pivot_root` fails with `EINVAL` if `/` of the namespace is on the rootfs (initramfs); in that case the library uses `MS_MOVE` + `chroot` (as `runc` does for `no_pivot_root`), documented as a degraded mode in the report diagnostic.
- Container PID 1 must reap orphaned zombie grandchildren (`waitpid(-1, WNOHANG)`) and forward `SIGTERM` to child process groups.
- **Whiteouts**: in an OCI layer, a file named `.wh.<name>` deletes `<name>` from lower layers; `.wh..wh..opq` marks the directory opaque. On overlayfs these are translated to a `0/0` character device (whiteout) and the `trusted.overlay.opaque`/`user.overlay.opaque="y"` xattr respectively; rootless mounts use `userxattr` and the `user.overlay.*` namespace.
- **Layer path traversal**: tar entries with `..` components, absolute paths or symlinks that resolve outside the layer directory are rejected (`ERR_CONTAINER_IMAGE_INVALID`) *before* extraction; hard links are checked against already-extracted entries only.
- **`/proc` visibility**: a fresh `proc` mount inside a PID namespace shows only that namespace's processes; mounting it from a non-new PID namespace would leak host PIDs, so the builder refuses to mount `proc` unless `new_pid` is set or `network_mode`/`pid` is explicitly `Host`.
- **Capability inheritance**: `capabilities_keep` is applied to bounding, permitted, effective and inheritable sets and the ambient set is cleared; `no_new_privs = true` stops `setuid` binaries from regaining dropped capabilities.
- **Mount-option limits**: the overlay `lowerdir=` string must fit in one page (4096 bytes) of mount data; deep layer stacks use the `fsconfig`/`fsmount` new mount API (kernel >= 5.2) or an intermediate `lowerdir+` form (kernel >= 6.8) and fall back to merging layers when impossible.
- **Cleanup on failure**: veth ends are deleted with the namespace; bridge attachments and `iptables`/`nftables` rules created for `PortMapping` are tracked in a rollback journal and removed by `delete`.

---

## 8. Thread-Safety, Ownership, Execution Class & Complexity Summary

| Type | Send | Sync | Ownership | Time Complexity | Exec |
| :--- | :-: | :-: | :--- | :--- | :-: |
| `NamespaceController` | yes | no | Stateless syscall wrapper | `O(1)` unshare; `O(M)` uid/gid map lines | COMPUTE; `clone_into` ASYNC |
| `OverlayFsMount` | yes | no | Owns overlay mount lifecycle (`$drop` unmounts, best effort; call `unmount_async` for a checked teardown) | `O(1)` mount/unmount; `O(L)` layers | COMPUTE mount; ASYNC extract/unmount |
| `ContainerInstance` | yes | no | Owns container PID, pidfd, cgroup path, veth ends & config | `O(1)` spawn/terminate; setup `O(M)` mounts | ASYNC lifecycle; `state`/`kill` COMPUTE |

---

## 9. Equivalent Features in Other Languages / Systems

| Capability | C / C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Linux Namespaces + `pivot_root` | `libcontainer` / `runc` / `crun` / `unshare(2)` | `os.unshare` (3.12+) | `youki` / `nix::sched` / `libcontainer` | none | `NamespaceController`, `ContainerInstance` |
| OCI runtime lifecycle (create/start/kill/delete/state) | `runc`, `crun` | `runc` subprocess | `youki` | none | `ContainerInstance.create/start/stop/delete/state` |
| OCI image layers (diff_id, whiteouts) | `containers/image`, `umoci` (Go) | `docker-py` | `oci-spec`, `oci-distribution` | `jib-core` | `ImageLayer`, `OverlayFsMount.apply_layer` |
| OverlayFS mount | `mount(2)`, `fsmount(2)` | `ctypes` | `nix::mount` | none | `OverlayFsMount` |
| User namespace mapping | `newuidmap`/`newgidmap` | `subprocess` | `nix::unistd` | none | `NamespaceController.configure_user_mappings` |
| veth / bridge / netns | `libnl`, `ip(8)` | `pyroute2` | `rtnetlink` | none | `ContainerInstance.setup_network`, `VethPair` |
| Rootless networking | `slirp4netns`, `passt` | none | `slirp4netns` bindings | none | `NetworkMode::Slirp` / `NetworkMode::Pasta` |
| Exec into a running container | `nsenter`, `runc exec` | `docker-py exec_run` | `youki exec` | none | `ContainerInstance.exec` |
| Hooks | OCI hooks (runc) | n/a | `youki` hooks | none | `Hooks` |
| Checkpoint/restore | CRIU | `criu` CLI | `rust-criu` | none | not provided (see below) |

Not provided: Windows/HCS containers, FreeBSD jails (a `jail(2)` backend is tracked as a separate backend of [`lib-virt-sandbox-library.md`](lib-virt-sandbox-library.md)), CRIU checkpoint/restore, image registry client (pull/push) and image build (these belong to a registry library on top of `$std::net`), `systemd`-style init inside the container.

---

## 10. Performance & Platform Notes

- **Linux Only**: Kernel namespaces, `pivot_root`, and `OverlayFS` require Linux; `OverlayFsMount` uses `metacopy=on,index=off` when supported for fast copy-up (`metacopy` avoids copying file data on `chmod`/`chown`; it is disabled when the layer stack must be exported to untrusted parties because of the data-integrity caveat). `redirect_dir` is off by default.
- **Rootless Networking**: Pair `VethPair` with `slirp4netns` or `passt` when `CAP_NET_ADMIN` is only available inside the user namespace. `pasta` (`passt`) forwards at `~10-20 Gb/s` vs `~1-3 Gb/s` for `slirp4netns`.
- **Startup**: `create` + `start` of an already-extracted rootfs takes `~8-15 ms` (`clone3` `~0.15 ms`, mount setup `~3-6 ms`, veth `~2 ms`); layer extraction dominates cold starts (`~200 MB/s` single-threaded gunzip, so layers should be stored uncompressed or `zstd`, `~1 GB/s`).
- **Namespace limits**: each user namespace consumes from `/proc/sys/user/max_*_namespaces` (default `~ RAM/...`); `ERR_CONTAINER_UNSHARE_FAILED` with `ENOSPC` signals exhaustion.
- **Architectures**: syscall numbers for `clone3` (435), `pidfd_open` (434), `pivot_root` (155 on x86-64 / 41 on ARM64), `unshare` (272 / 97), `setns` (308 / 268), `mount` (165 / 40) differ per arch; the library selects them at compile time from the target table, never from the host.

---

## 11. Testing & Benchmark Guidance

- Mandatory test matrix: (1) rootless `CLONE_NEWUSER` + `uid_map` + `setgroups=deny`, (2) `OverlayFsMount` copy-up & lowerdir immutability, (3) `pivot_rootfs` isolation verifying host `/` is unreachable, (4) `SIGTERM` -> `SIGKILL` reap, (5) whiteout/opaque-directory semantics across three layers, (6) tar path-traversal rejection, (7) partial-failure rollback leaves no mounts, veths or cgroups, (8) PID-1 zombie reaping, (9) `exec` into a paused container fails with `ERR_CONTAINER_INVALID_STATE`.

```vetra
$test: "rootless_user_namespace_maps_uid_zero" {
    $var: ContainerConfig cfg <- test_config_rootless_echo();          # entrypoint: /bin/id -u
    $var: ContainerInstance c <- ContainerInstance.new(cfg);
    c.create().await_blocking_in_test().unwrap();
    c.start().await_blocking_in_test().unwrap();
    assert(c.wait().await_blocking_in_test().unwrap() == 0);
    assert(c.state().status == ContainerStatus::Stopped);
}

$test: "layer_with_dotdot_entry_is_rejected" {
    $var: OverlayFsMount ov <- OverlayFsMount.new("/tmp/u", "/tmp/w", "/tmp/m");
    $var: Result[u64, ContainerError] r <- ov.apply_layer(layer_with_path_traversal()).await_blocking_in_test();
    assert(r.unwrap_err() == ContainerError::ERR_CONTAINER_IMAGE_INVALID);
}

$test: "stop_escalates_to_sigkill_after_timeout" {
    $var: ContainerInstance c <- started_container_ignoring_sigterm(stop_timeout_ms: 300u64);
    $var: i32 code <- c.stop().await_blocking_in_test().unwrap();
    assert(code == 128 + 9);                                           # killed by SIGKILL
}

$bench: "container_cold_start_to_exit"(iterations: 200, warmup: 10) {
    black_box(run_true_container().await_blocking_in_test());
}
```

> **PENDING CONVENTION (R2-C3-02)**: `h.await_blocking_in_test()` (test/bench bodies only) is the shared test-only blocking wait on a `$handle[T]`, reused from that gap. Helper fixtures (`test_config_rootless_echo`, `layer_with_path_traversal`, `started_container_ignoring_sigterm`, `run_true_container`) are test-support functions, not library API.

- Benchmark container cold-start spawn-to-exit time (ms), layer extraction throughput (MB/s) for `none`/`gzip`/`zstd` layers, and `exec` latency into a running container.

---

## 12. Addendum Export Declarations (`$export`)

> **Convention (`GAP-EXPORT-002`)**: Additive `$export: { ... }` blocks per module are normatively permitted under [`imports-and-exports.md`](../../conventions/imports-and-exports.md); duplicate symbol exports trigger `ERR_MOD_501`.

```vetra
$export: {
    $enum: { ContainerError };
    $fn: { container_error_message, container_error_is_retryable }
}
```
