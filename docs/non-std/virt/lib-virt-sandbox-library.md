# UNIVERSAL SYSTEM CALL SANDBOXING & CAPABILITY JAILS SPECIFICATION: `$lib::virt::sandbox`

> **NOTE (round 2)**: This file was rewritten from the earlier drifted form (`$return`, `$let`, `//` comments, `$field: x: $u64`, `$variant: Name: value;`, `$package:` headers, four-backtick fences, a `compile_bpf` that ignored `default_action`/per-rule actions and hard-coded x86-64, and exports of classes that were never defined: `LandlockRuleset`, `MountJail`) into canonical Vetra. `LandlockRuleset` and `MountJail` are now specified, the BPF compiler is corrected (x32-ABI rejection, per-architecture audit constants, correct default action, binary-search emission), and the missing `Trap` / `UserNotif` seccomp actions were added.
> **NOTE (execution model)**: Vetra is Hyper-Async. Building and compiling policy (`SeccompFilterBuilder`, BPF emission, path-rule construction) is pure **`COMPUTE`**. Each enforcement step that is a single non-blocking syscall (`prctl(PR_SET_NO_NEW_PRIVS)`, `seccomp(SET_MODE_FILTER)`, `landlock_restrict_self`, `capset`) is **`COMPUTE`** and *irreversible for the calling thread and its descendants*. Operations that may wait on the kernel or a peer are **`ASYNC`** (`$handle[Result[T, VirtSandboxError]]`): namespace/mount/pivot_root setup (`MountJail::build`), spawning a confined child (`SecuritySandbox::spawn_confined`), and the seccomp user-notification supervisor loop (`SeccompNotifier::next`). The library has **no `SYNC-GATE`** of its own; `TSYNC` thread synchronisation is performed inside the kernel during the `seccomp` syscall and completes before it returns.
> **NOTE (multi-routine programs)**: Vetra programs are multi-routine and multi-threaded from the first instruction, and a seccomp filter / Landlock domain / credential change applies to the *calling thread* (plus future children) unless `TSYNC` is used. Therefore sandboxes are applied **in the child between `clone` and `exec`** (the `pre_exec` hook of [`std-process-library.md`](../../std/systems/std-process-library.md) Section 2.3, `@async_signal_safe` restrictions, `R2-G3-01`), or process-wide with `TSYNC`; `SecuritySandbox::spawn_confined` does the former and is the recommended path. `fork()` is not provided.
> **NOTE (receivers)**: `&self` / `&mut self` receivers follow the dominant sibling spelling (owner receiver decision pending, `R2-A3-09`).

## Table of contents

1. Architectural overview & defense-in-depth model
2. Core struct definitions
3. Syscall sandbox jail state machine
4. Sandboxing classes & system interfaces
5. Seccomp-BPF reference (actions, `seccomp_data`, filters, notifications)
6. Capabilities, securebits & `no_new_privs`
7. Landlock rulesets (ABI v1..v6)
8. Mount/namespace jails (`MountJail`)
9. Other operating systems (Capsicum, `pledge`/`unveil`, sandbox_init, AppContainer)
10. Formal public export taxonomy
11. Seccomp-BPF compilation & capability drop examples
12. Typed error model & edge cases
13. Thread-safety, ownership, execution class & complexity summary
14. Equivalent features in other languages / systems (migration table)
15. Performance & platform notes
16. Testing & benchmark guidance
17. Addendum: module `$export` surface

---

## 1. Architectural Overview & Defense-in-Depth Model

The `$lib::virt::sandbox` library implements a multi-tier, hardware-enforced process isolation sandbox. It combines Seccomp-BPF system call filtering (including user-notification supervision), Linux capability bounding set dropping (`libcap`) and securebits, Landlock LSM filesystem/network/IPC-scope sandboxing, namespace and mount jails (`pivot_root`), and no-new-privileges enforcement. This enables programs to construct zero-trust execution jails that prevent unauthorized system calls, directory traversal, raw socket operations, and privilege escalation.

### Multi-Tier Sandbox Execution Pipeline
```text
+--------------------------------------------------------------------------+
| 1. Landlock LSM Rules   : Restrict VFS paths (Read-only root, RW scratch) |
+--------------------------------------------------------------------------+
| 2. Capability Dropping  : Drop CAP_SYS_ADMIN, CAP_NET_ADMIN, CAP_RAWIO   |
+--------------------------------------------------------------------------+
| 3. No New Privileges    : prctl(PR_SET_NO_NEW_PRIVS, 1)                  |
+--------------------------------------------------------------------------+
| 4. Seccomp-BPF Compiler : Strict whitelist of allowed syscall numbers    |
|    - Architecture check: AUDIT_ARCH_X86_64 / AUDIT_ARCH_AARCH64          |
|    - Filter policy     : ALLOW, ERRNO(EPERM), or KILL_PROCESS            |
+--------------------------------------------------------------------------+
| 5. Process Jail Locked  : Immutable restricted execution state           |
+--------------------------------------------------------------------------+
```

- **Ordering rule** (do not reorder): namespaces/mounts (needs `CAP_SYS_ADMIN` in a user namespace) **first**; then Landlock (needs `no_new_privs` *or* `CAP_SYS_ADMIN`); then drop capabilities; then `no_new_privs` (must precede an unprivileged seccomp load, else `EACCES`); **seccomp last** because a strict filter forbids the syscalls used by the previous steps. The pipeline diagram above lists the logical tiers; `SecuritySandbox::lock_jail` applies them in the dependency order stated here.
- **PACKAGE SCOPE**: Non-standard ecosystem library (`$lib::virt::sandbox`, package `"lib.virt.sandbox"`), installed via `registrar.pkg.yml` and ingested under **`$installed`** scope (`at $env:$path::$installed <- "lib.virt.sandbox" get ...`), separate from the compiler-embedded `$default` (`$std::*`) standard libraries.
- **Cross-links**: orchestration of confined cells, quotas and process tables: [`lib-sys-proc-sandbox-library.md`](../sys/lib-sys-proc-sandbox-library.md); OS-level spawn/`pre_exec`/`no_new_privs`: [`std-process-library.md`](../../std/systems/std-process-library.md); namespaces + overlayfs container runtime: [`lib-virt-container-library.md`](lib-virt-container-library.md); resource limits for the jail: [`lib-virt-cgroup-library.md`](lib-virt-cgroup-library.md); WASM sandboxes (capability-based, no syscalls at all): [`lib-virt-wasm-library.md`](lib-virt-wasm-library.md); hardware-isolated alternatives (microVM, enclave): [`lib-virt-hypervisor-library.md`](lib-virt-hypervisor-library.md), [`lib-virt-enclave-library.md`](lib-virt-enclave-library.md); fault triage of `SandboxEscapeAttempt` events: [`lib-sys-observability-security-library.md`](../sys/lib-sys-observability-security-library.md); engine-level memory safety: [`memory-safety.md`](../../engines/memory-safety.md).

---

## 2. Core Struct Definitions

```vetra
# Classic Berkeley Packet Filter (cBPF) Instruction (sock_filter)
$struct: BpfInstruction {
    u16 code;  # BPF opcode (LD, JMP, RET, etc.)
    u8 jt;     # Jump true offset
    u8 jf;     # Jump false offset
    u32 k;     # Multi-purpose operand (syscall nr, return code)
}

# Seccomp filter action enumeration (the high 16 bits select the action; low 16 bits carry data, e.g. errno)
$enum: SeccompAction : u32 {
    Allow = 0x7FFF0000,           # SECCOMP_RET_ALLOW
    ErrnoPerm = 0x00050001,       # SECCOMP_RET_ERRNO | EPERM (1)
    KillProcess = 0x80000000,     # SECCOMP_RET_KILL_PROCESS
    KillThread = 0x00000000,      # SECCOMP_RET_KILL_THREAD
    Trace = 0x7FF00000,           # SECCOMP_RET_TRACE
    Log = 0x7FFC0000,             # SECCOMP_RET_LOG
    Trap = 0x00030000,            # SECCOMP_RET_TRAP (delivers SIGSYS with siginfo)
    UserNotif = 0x7FC00000        # SECCOMP_RET_USER_NOTIF (supervisor decides)
}

# Syscall argument comparison (arg-level filtering)
$enum: ArgCmp : u8 { Eq, Ne, Lt, Le, Gt, Ge, MaskedEq }

$struct: ArgFilter {
    u8 arg_index;           # 0..5
    ArgCmp cmp;
    u64 value;
    u64 mask;               # MaskedEq: (arg & mask) == value; otherwise all-ones
}

# System call filter rule
$struct: SyscallFilterRule {
    u32 syscall_nr;
    SeccompAction action;
    u16 errno_value;               # used when action == ErrnoPerm style errno actions; 0 = EPERM
    $list<ArgFilter> args;         # all must match (AND); empty = unconditional
}

# Linux capability bitmask
$struct: CapabilityBitmask {
    u64 raw_mask;
}

$impl: CapabilityBitmask {
    $fn:"has_cap"(&self, u8 cap_bit) -> bool {
        $ret (self.raw_mask & (1u64 << cap_bit)) != 0;
    }
}

# Landlock filesystem path rule
$struct: LandlockPathRule {
    string path;
    u64 allowed_access; # LANDLOCK_ACCESS_FS_READ_FILE, etc.
}

# Landlock network port rule (ABI v4+)
$struct: LandlockNetRule {
    u16 port;
    u64 allowed_access;  # LANDLOCK_ACCESS_NET_BIND_TCP (1) | LANDLOCK_ACCESS_NET_CONNECT_TCP (2)
}

# Comprehensive sandbox profile
$struct: SandboxProfile {
    string profile_name;
    SeccompAction default_action;
    bool allow_fork;
    bool allow_network_bind;
    $arr[u32, 64] allowed_syscalls;
    u32 allowed_syscalls_count;
    $list<SyscallFilterRule> extra_rules;       # beyond the fixed table (profile may exceed 64 allowed syscalls)
    $list<LandlockPathRule> fs_rules;
    $list<LandlockNetRule> net_rules;
    CapabilityBitmask keep_caps;                # capabilities retained (default: none)
    bool new_pid_ns;
    bool new_net_ns;                            # empty network namespace (only loopback if configured)
    bool new_user_ns;
    bool new_mount_ns;
    bool new_ipc_ns;
    bool new_uts_ns;
    bool hide_proc_info;                        # mount a private /proc with hidepid=2 or mask sensitive entries
    bool audit_denials;                         # SECCOMP_FILTER_FLAG_LOG: log every non-ALLOW action
    bool allow_speculation_mitigation_off;      # SECCOMP_FILTER_FLAG_SPEC_ALLOW (default false)
}
```

---

## 3. Syscall Sandbox Jail State Machine

Every state in the syscall sandbox jail lifecycle is modeled strictly as an individual `$struct`.

```vetra
$struct: $state_jail_open {
    $id: 0;
    $name: "JAIL_OPEN";
    string profile_id;
    u32 initial_pid;
}

$struct: $state_jail_bpf_compiled {
    $id: 1;
    $name: "JAIL_BPF_COMPILED";
    string profile_id;
    u32 instruction_count;
    u32 memory_bytes;
}

$struct: $state_jail_caps_dropped {
    $id: 2;
    $name: "JAIL_CAPS_DROPPED";
    string profile_id;
    u64 remaining_caps_mask;
    bool no_new_privs_enabled;
}

$struct: $state_jail_seccomp_locked {
    $id: 3;
    $name: "JAIL_SECCOMP_LOCKED";
    string profile_id;
    u32 seccomp_filter_len;
    u64 lock_timestamp;
}

$struct: $state_jail_violation_killed {
    $id: 4;
    $name: "JAIL_VIOLATION_KILLED";
    string profile_id;
    u32 triggered_syscall;
    u64 caller_rip;
    u64 trap_timestamp;
}

$struct: $state_jail_landlock_enforced {
    $id: 5;
    $name: "JAIL_LANDLOCK_ENFORCED";
    string profile_id;
    i32 ruleset_fd;
    u32 restricted_paths_count;
}

$stmac: ($name <- "syscall_sandbox_jail_fsm"; $model <- "syscall-jail") {
    $current_state: &$state_jail_open;

    $transition: ($from <- &$state_jail_open, $to <- &$state_jail_bpf_compiled, $guard <- (filter_compiled == true)) {
        $current_state <- &$state_jail_bpf_compiled;
    }

    $transition: ($from <- &$state_jail_bpf_compiled, $to <- &$state_jail_landlock_enforced, $guard <- (landlock_restricted == true)) {
        $current_state <- &$state_jail_landlock_enforced;
    }

    $transition: ($from <- &$state_jail_bpf_compiled, $to <- &$state_jail_caps_dropped, $guard <- (landlock_not_requested == true && caps_dropped == true)) {
        $current_state <- &$state_jail_caps_dropped;
    }

    $transition: ($from <- &$state_jail_landlock_enforced, $to <- &$state_jail_caps_dropped, $guard <- (caps_dropped == true)) {
        $current_state <- &$state_jail_caps_dropped;
    }

    $transition: ($from <- &$state_jail_caps_dropped, $to <- &$state_jail_seccomp_locked, $guard <- (seccomp_filter_loaded == true)) {
        $current_state <- &$state_jail_seccomp_locked;
    }

    $transition: ($from <- &$state_jail_seccomp_locked, $to <- &$state_jail_violation_killed, $guard <- (forbidden_syscall_attempted == true)) {
        $current_state <- &$state_jail_violation_killed;
    }
}
```

- Round-2 fix: `$state_jail_landlock_enforced` was declared with no edges. It now sits between filter compilation and capability dropping (the ordering rule of Section 1), with a bypass edge for profiles that request no Landlock rules. The machine is **forward-only**: there is no transition back from `$state_jail_seccomp_locked` (the kernel offers no way to remove a filter), and `$state_jail_violation_killed` is terminal for the process.
- `$state_jail_violation_killed` is entered when the kernel reports the kill (`SIGSYS` death or the `Log` action's audit record, or a notification supervisor's deny); the parent observes it as the child's exit status `128 + SIGSYS(31)`.

---

## 4. Sandboxing Classes & System Interfaces

```vetra
# Seccomp-BPF Filter Program Compiler
$class: "SeccompFilterBuilder" {
    $field: $list<SyscallFilterRule> rules;
    $field: u32 rule_count;
    $field: SeccompAction default_action;

    $fn:"new"(SeccompAction default_act) -> SeccompFilterBuilder;                                            # COMPUTE: default action applies to every syscall without a matching rule
    $fn:"for_arch"(&mut self, string arch) -> Result[void, VirtSandboxError];                                 # COMPUTE: "x86_64" | "aarch64" | "riscv64" (adds to the arch whitelist; at least one required)
    $fn:"allow_syscall"(&mut self, u32 syscall_nr) -> Result[void, VirtSandboxError];                         # COMPUTE: ERR_VIRT_SANDBOX_INVALID_SYSCALL_NUMBER for nr > 0x3FFFFFFF or the x32 bit
    $fn:"allow_syscall_if"(&mut self, u32 syscall_nr, $list<ArgFilter> args) -> Result[void, VirtSandboxError]; # COMPUTE: conditional allow (e.g. socket() only for AF_UNIX)
    $fn:"block_syscall_errno"(&mut self, u32 syscall_nr) -> Result[void, VirtSandboxError];                   # COMPUTE: action = ERRNO(EPERM)
    $fn:"block_syscall_with"(&mut self, u32 syscall_nr, u16 errno_value) -> Result[void, VirtSandboxError];   # COMPUTE: ERRNO(errno_value), e.g. ENOSYS(38) for graceful fallback
    $fn:"notify_syscall"(&mut self, u32 syscall_nr) -> Result[void, VirtSandboxError];                        # COMPUTE: USER_NOTIF (supervised)
    $fn:"trap_syscall"(&mut self, u32 syscall_nr) -> Result[void, VirtSandboxError];                          # COMPUTE: SIGSYS with siginfo (si_syscall, si_call_addr)
    $fn:"rule_count"(&self) -> u32;                                                                           # COMPUTE
    $fn:"compile_bpf"(&self, bytecode: &mut [BpfInstruction; 128]) -> Result[u32, VirtSandboxError];          # COMPUTE: legacy fixed-buffer form; ERR_VIRT_SANDBOX_FILTER_TOO_LARGE when > 128 instructions
    $fn:"compile"(&self) -> Result[$list<BpfInstruction>, VirtSandboxError];                                  # COMPUTE: unbounded builder form, sorted + binary-search emission, <= 4096 instructions
    $fn:"export_pfc"(&self) -> string;                                                                        # COMPUTE: human-readable pseudo-filter-code (like seccomp_export_pfc) for review/diff
    $fn:"load"(&self, bool tsync) -> Result[void, VirtSandboxError];                                          # COMPUTE: one seccomp(SET_MODE_FILTER) syscall; irreversible; tsync=true applies to every thread of the process
}

# Linux Capability Dropper Engine
$class: "CapabilityDropper" {
    $fn:"drop_all_capabilities"() -> Result[bool, VirtSandboxError];                                          # COMPUTE: PR_CAPBSET_DROP for 0..=CAP_LAST_CAP, clear effective/permitted/inheritable/ambient; optional setresuid/setresgid
    $fn:"drop_except"(CapabilityBitmask keep) -> Result[bool, VirtSandboxError];                              # COMPUTE: retain exactly `keep` (e.g. CAP_NET_BIND_SERVICE)
    $fn:"lock_securebits"() -> Result[void, VirtSandboxError];                                                # COMPUTE: SECBIT_NOROOT|NO_SETUID_FIXUP|KEEP_CAPS_LOCKED|NO_CAP_AMBIENT_RAISE (+ _LOCKED), irreversible
    $fn:"enforce_no_new_privs"() -> Result[bool, VirtSandboxError];                                           # COMPUTE: prctl(PR_SET_NO_NEW_PRIVS, 1, 0, 0, 0)
    $fn:"current_caps"() -> CapabilityBitmask;                                                                # COMPUTE: effective set via capget
}

# Complete Security Sandbox Orchestrator
$class: "SecuritySandbox" {
    $field: SandboxProfile profile;
    $field: bool is_enforced;

    $fn:"new"(SandboxProfile p) -> SecuritySandbox;                                                           # COMPUTE: validates the profile (ERR_VIRT_SANDBOX_PROFILE_INVALID)
    $fn:"lock_jail"(&mut self) -> Result[bool, VirtSandboxError];                                             # COMPUTE: applies Landlock -> caps -> no_new_privs -> seccomp to the *calling thread* (Section 1 ordering); ERR_VIRT_SANDBOX_ALREADY_ENFORCED on a second call
    $fn:"spawn_confined"(&mut self, &$std::process::Command cmd) -> $handle[Result[$std::process::Child, VirtSandboxError]]; # ASYNC: clone3 + MountJail.build in the child, then lock_jail in the pre_exec hook, then exec; the parent stays unconfined
    $fn:"notifier"(&self) -> Result[SeccompNotifier, VirtSandboxError];                                       # COMPUTE: listener fd from SECCOMP_FILTER_FLAG_NEW_LISTENER (requires notify_syscall rules)
}

$class: "SeccompNotifier" {
    $fn:"next"(&mut self) -> $handle[Result[SeccompNotification, VirtSandboxError]];                          # ASYNC: SECCOMP_IOCTL_NOTIF_RECV via the reactor
    $fn:"allow"(&mut self, u64 notif_id) -> Result[void, VirtSandboxError];                                   # COMPUTE: SECCOMP_IOCTL_NOTIF_SEND with FLAG_CONTINUE after SECCOMP_IOCTL_NOTIF_ID_VALID (TOCTOU guard)
    $fn:"deny"(&mut self, u64 notif_id, i32 errno_value) -> Result[void, VirtSandboxError];                   # COMPUTE
    $fn:"respond"(&mut self, u64 notif_id, i64 val) -> Result[void, VirtSandboxError];                        # COMPUTE: emulate the syscall with a return value (supervisor performed the work)
    $fn:"add_fd"(&mut self, u64 notif_id, i32 local_fd) -> Result[i32, VirtSandboxError];                     # COMPUTE: SECCOMP_IOCTL_NOTIF_ADDFD, installs an fd into the target (e.g. a vetted open())
    $fn:"read_target_memory"(&self, u64 notif_id, u64 addr, u32 len) -> Result[$buf[u8], VirtSandboxError];   # COMPUTE: process_vm_readv/ /proc/pid/mem, re-validated with NOTIF_ID_VALID
}

$struct: SeccompNotification {
    u64 id;
    u32 pid;
    u32 syscall_nr;
    u32 arch;
    u64 instruction_pointer;
    $arr[u64, 6] args;
}
```

- `allow_syscall` / `block_syscall_*` / `notify_syscall` / `trap_syscall` take the **first** matching action for a syscall number; adding a second rule for the same number with different action returns `ERR_VIRT_SANDBOX_PROFILE_INVALID` (ambiguity is rejected rather than silently ordering).
- The legacy fixed 64-rule array limit is lifted: `rules` is a `$list` (the old 64-element cap silently dropped later rules; `FilterTooLarge` now reports the true instruction count).
- `lock_jail` is **thread-affine** and one-shot; after success `is_enforced == true`. It never undoes a partial application on failure: a failure *after* `no_new_privs`/Landlock but before the seccomp load leaves the thread partially confined, and the call returns the error so that the caller terminates the thread (**fail closed**; documented policy `abort_on_partial = true`, default).

---

## 5. Seccomp-BPF Reference

### 5.1 `seccomp_data` and architecture constants

| Offset | Size | Field | Notes |
| :-: | :-: | :--- | :--- |
| 0 | 4 | `nr` | syscall number (for x86-64 with the x32 ABI the bit `0x40000000` is set) |
| 4 | 4 | `arch` | `AUDIT_ARCH_*` (must be checked *first*) |
| 8 | 8 | `instruction_pointer` | caller's `rip`/`pc` |
| 16 | 48 | `args[6]` | 64-bit arguments, loaded as low/high 32-bit halves |

| Architecture | `AUDIT_ARCH_*` value | Syscall numbers (read / write / exit / exit_group / openat) |
| :--- | :--- | :--- |
| x86-64 | `0xC000003E` | `0` / `1` / `60` / `231` / `257` |
| AArch64 | `0xC00000B7` | `63` / `64` / `93` / `94` / `56` |
| RISC-V 64 | `0xC00000F3` | `63` / `64` / `93` / `94` / `56` |

- A minimal useful allow-list for a pure-compute worker is `read, write, exit_group, rt_sigreturn, futex, clock_gettime, mmap, munmap, brk, madvise` (**`exit_group`, not just `exit`** — the runtime exits the whole process with `exit_group`; the old example allowed only `exit` (60) and would be killed at process teardown).
- Return-action precedence when several stacked filters disagree: `KILL_PROCESS > KILL_THREAD > TRAP > ERRNO > USER_NOTIF > TRACE > LOG > ALLOW` (the kernel compares actions as signed 32-bit values, so `KILL_PROCESS` = `0x80000000` is the smallest and wins).

### 5.2 Emitted program shape (`compile`)

1. `ld [4]` (arch); for each whitelisted arch: `jeq AUDIT_ARCH_x, ok, next`; mismatch -> `ret KILL_PROCESS` (never `ALLOW`, never `ERRNO`: compat/x32 bypass).
2. `ld [0]` (nr). On x86-64: `jset 0x40000000, kill` — reject the **x32** ABI bit (otherwise `nr | 0x40000000` aliases to a different table and bypasses number-based lists).
3. **Sorted binary search** over the rule numbers (`jge`/`jeq` tree, depth `ceil(log2 R)`) instead of a linear chain, so evaluation costs `O(log R)` instructions (`<= 12` for 4096 rules) rather than `O(R)`.
4. Leaf for a rule with `args`: `ld [16 + 8*i]` (low half; high half at `+4` on little-endian, `+0` on big-endian) compare, then `ret <action>`; 64-bit equality compares both halves; `MaskedEq` uses `and` then `jeq`.
5. Fallthrough: `ret <default_action>`.

- Maximum program size is 4096 instructions (`BPF_MAXINSNS`); each stacked filter counts separately (and adds per-syscall cost). `compile` returns `ERR_VIRT_SANDBOX_FILTER_TOO_LARGE(count)` above the limit.
- Pointer arguments cannot be inspected (user memory is not dereferenced by BPF): path-based policy requires Landlock or `USER_NOTIF` with `read_target_memory` + `NOTIF_ID_VALID` re-check; an `openat` allow-list in BPF only restricts the *flags* or `dirfd`.

### 5.3 Flags (`SECCOMP_FILTER_FLAG_*`) used by `load`

| Flag | Used when | Effect |
| :--- | :--- | :--- |
| `TSYNC` | `tsync == true` | apply to all threads atomically; fails (`ERR_VIRT_SANDBOX_SECCOMP_LOAD_REJECTED`) if a thread has an incompatible filter |
| `LOG` | profile `audit_denials` | log all non-ALLOW actions to the audit subsystem |
| `SPEC_ALLOW` | profile `allow_speculation_mitigation_off = true` only | disables the default Spectre v4 mitigation for the filter's tasks (performance, weaker isolation: **off by default**) |
| `NEW_LISTENER` | any `notify_syscall` rule | returns the notification fd |
| `WAIT_KILLABLE_RECV` | notifier use (Linux 5.19+) | killable waits in the notified task while the supervisor handles it |

---

## 6. Capabilities, Securebits & `no_new_privs`

- `drop_all_capabilities` performs, in order: `prctl(PR_SET_KEEPCAPS, 0)`; `PR_CAPBSET_DROP` for every capability `0..=CAP_LAST_CAP` (read from `/proc/sys/kernel/cap_last_cap`, not hard-coded — currently `40`, `CAP_CHECKPOINT_RESTORE`); `capset` clearing effective, permitted, inheritable; `PR_CAP_AMBIENT_CLEAR_ALL`; optionally `setresuid/setresgid` to an unprivileged id **before** clearing (credential change needs `CAP_SETUID`); then verifies with `capget` and `PR_CAPBSET_READ` that nothing remains (`ERR_VIRT_SANDBOX_CAPABILITY_DROP_FAILED` otherwise).
- `lock_securebits` sets `SECBIT_NOROOT | SECBIT_NO_SETUID_FIXUP | SECBIT_KEEP_CAPS_LOCKED | SECBIT_NO_CAP_AMBIENT_RAISE` and their `_LOCKED` counterparts, so a later `exec` of a setuid-root or file-capability binary cannot regain privilege even without `no_new_privs`.
- `PR_SET_NO_NEW_PRIVS` is inherited across `fork`/`clone`/`execve` and **cannot be cleared**; it makes `execve` ignore setuid/setgid bits and file capabilities, and is a prerequisite for unprivileged seccomp and Landlock.
- Dangerous capabilities to drop first (documented defaults of `SandboxProfile.keep_caps = 0`): `CAP_SYS_ADMIN` (mount, namespaces, `bpf`, `perf_event` on old kernels), `CAP_SYS_PTRACE`, `CAP_SYS_MODULE`, `CAP_NET_ADMIN`/`CAP_NET_RAW`, `CAP_DAC_OVERRIDE`/`CAP_DAC_READ_SEARCH`, `CAP_SETUID`/`CAP_SETGID`, `CAP_SYS_RAWIO`, `CAP_MKNOD`, `CAP_BPF`, `CAP_SYS_TIME`.

---

## 7. Landlock Rulesets (ABI v1..v6)

> **PENDING CONVENTION (R2-H2-02)**: no typed bit-flag set exists in the conventions; access rights are plain `$const: u64` masks combined with `|`. A `$flags:` set type is proposed in the gap log. Likewise `restrict_self(self)` below uses a by-value receiver (`R2-H2-03`; receiver notation pending `R2-A3-09`).

```vetra
$const: u64 LL_FS_EXECUTE     <- 0x1;      # LANDLOCK_ACCESS_FS_EXECUTE
$const: u64 LL_FS_WRITE_FILE  <- 0x2;
$const: u64 LL_FS_READ_FILE   <- 0x4;
$const: u64 LL_FS_READ_DIR    <- 0x8;
$const: u64 LL_FS_REMOVE_DIR  <- 0x10;
$const: u64 LL_FS_REMOVE_FILE <- 0x20;
$const: u64 LL_FS_MAKE_CHAR   <- 0x40;
$const: u64 LL_FS_MAKE_DIR    <- 0x80;
$const: u64 LL_FS_MAKE_REG    <- 0x100;
$const: u64 LL_FS_MAKE_SOCK   <- 0x200;
$const: u64 LL_FS_MAKE_FIFO   <- 0x400;
$const: u64 LL_FS_MAKE_BLOCK  <- 0x800;
$const: u64 LL_FS_MAKE_SYM    <- 0x1000;
$const: u64 LL_FS_REFER       <- 0x2000;   # ABI v2 (Linux 5.19): link/rename across directories
$const: u64 LL_FS_TRUNCATE    <- 0x4000;   # ABI v3 (6.2)
$const: u64 LL_FS_IOCTL_DEV   <- 0x8000;   # ABI v5 (6.10): ioctl on device files
$const: u64 LL_NET_BIND_TCP   <- 0x1;      # ABI v4 (6.7)
$const: u64 LL_NET_CONNECT_TCP <- 0x2;

$enum: LandlockCompat : u8 {
    HardRequirement,     # fail (ERR_VIRT_SANDBOX_LANDLOCK_UNSUPPORTED_KERNEL) if any requested right is unsupported
    BestEffort,          # mask unsupported rights down to what the kernel knows (ABI negotiation), report the effective ABI
    Disabled             # no Landlock
}

$class: "LandlockRuleset" {
    $fn:"new"(u64 handled_fs, u64 handled_net, LandlockCompat compat) -> Result[LandlockRuleset, VirtSandboxError]; # COMPUTE: landlock_create_ruleset; negotiates ABI via LANDLOCK_CREATE_RULESET_VERSION
    $fn:"abi_version"() -> Result[u32, VirtSandboxError];                                                          # COMPUTE: 1..6 (ERR_VIRT_SANDBOX_LANDLOCK_UNSUPPORTED_KERNEL when 0/ENOSYS/EOPNOTSUPP)
    $fn:"allow_path"(&mut self, LandlockPathRule rule) -> Result[void, VirtSandboxError];                          # COMPUTE: opens O_PATH|O_CLOEXEC, landlock_add_rule(PATH_BENEATH); ERR_VIRT_SANDBOX_LANDLOCK_PATH_OPEN_FAILED(errno)
    $fn:"allow_port"(&mut self, LandlockNetRule rule) -> Result[void, VirtSandboxError];                           # COMPUTE: NET_PORT rule (ABI >= 4)
    $fn:"scope_abstract_unix"(&mut self) -> Result[void, VirtSandboxError];                                        # COMPUTE: ABI >= 6 scope: no connect to abstract unix sockets outside the domain
    $fn:"scope_signals"(&mut self) -> Result[void, VirtSandboxError];                                              # COMPUTE: ABI >= 6 scope: no signals to processes outside the domain
    $fn:"restrict_self"(self) -> Result[LandlockStatus, VirtSandboxError];                                         # COMPUTE: requires no_new_privs; landlock_restrict_self (irreversible, stackable, inherited); consumes the ruleset fd
}

$enum: LandlockStatus { FullyEnforced, PartiallyEnforced, NotEnforced }
```

- **Semantics**: a Landlock domain is a *deny-by-default* set for exactly the rights listed in `handled_*`; unlisted-but-handled rights are denied everywhere except beneath the allowed paths; rights *not handled* remain unrestricted. Rules are **additive** and domains **stack** (each restrict can only narrow). Rights are checked **at each path component with the hierarchy of the open directory fd**, and rule paths are opened `O_PATH` so a later `rename` of the path does not shift the rule.
- **ABI negotiation** (BestEffort): v1 (5.13) FS basics; v2 (5.19) `REFER`; v3 (6.2) `TRUNCATE`; v4 (6.7) TCP `BIND`/`CONNECT` ports; v5 (6.10) `IOCTL_DEV`; v6 (6.12) scopes (abstract UNIX sockets, signals). `restrict_self` returns `PartiallyEnforced` when rights were masked down — the **caller must decide** (a security-relevant profile must not continue on `PartiallyEnforced` unless `compat == BestEffort` was explicitly chosen). On kernels without Landlock, `BestEffort` yields `NotEnforced`, `HardRequirement` fails closed.
- Landlock **does not restrict**: already-open fds (pre-open what you need), `chdir`/`stat`/`getdents` metadata-only operations on some paths in older ABIs, network protocols other than TCP bind/connect (UDP, raw), mounts (use seccomp/namespaces), and `/proc/<pid>/mem`-style cross-process access (use `ptrace_scope`/YAMA).

---

## 8. Mount/Namespace Jails (`MountJail`)

```vetra
$struct: BindMount {
    string source;
    string target;                # relative to the new root
    bool read_only;
    bool nosuid;                  # default true
    bool nodev;                   # default true
    bool noexec;                  # default true
}

$struct: JailRootSpec {
    string new_root;              # directory prepared by the caller (e.g. an overlayfs merged dir)
    $list<BindMount> binds;
    bool private_tmp;             # fresh tmpfs on /tmp (mode 1777, size limit)
    u64 tmp_size_bytes;
    bool mount_proc;              # pid-namespace aware /proc (mounted after CLONE_NEWPID)
    $list<string> masked_paths;   # e.g. /proc/kcore, /proc/sysrq-trigger, /sys/firmware -> bind /dev/null or empty tmpfs
    $list<string> readonly_paths; # remount ro: /proc/sys, /proc/irq, /proc/bus
    bool minimal_dev;             # /dev/null,zero,full,random,urandom,tty only (no host /dev)
    string hostname;
}

$class: "MountJail" {
    $fn:"new"(JailRootSpec spec) -> Result[MountJail, VirtSandboxError];                       # COMPUTE: validates paths (no "..", target inside new_root)
    $fn:"build"(&mut self) -> $handle[Result[void, VirtSandboxError]];                         # ASYNC: runs in the child after unshare: make mount tree private (MS_REC|MS_PRIVATE), bind mounts (two-step ro remount), pivot_root, unmount old root (MNT_DETACH), chdir("/")
    $fn:"enter_namespaces"(&mut self, SandboxProfile profile) -> Result[void, VirtSandboxError]; # COMPUTE: unshare/clone flags for the profile's new_*_ns booleans; uid/gid maps for user ns
    $fn:"write_id_maps"(&self, u32 child_pid, u32 host_uid, u32 host_gid, u32 count) -> $handle[Result[void, VirtSandboxError]]; # ASYNC: /proc/<pid>/uid_map, gid_map (setgroups=deny first); parent side
}
```

- **Ordering inside `build`**: (1) `unshare(CLONE_NEWNS)` then `mount("", "/", MS_REC|MS_PRIVATE)` so nothing propagates to the host; (2) bind-mount `new_root` onto itself (`pivot_root` requires a mount point); (3) bind mounts: first `MS_BIND|MS_REC`, **then** a separate `MS_REMOUNT|MS_BIND|MS_RDONLY|MS_NOSUID|MS_NODEV|MS_NOEXEC` (flags cannot be applied in the first call); (4) `pivot_root(new_root, new_root/.oldroot)`, `chdir("/")`, `umount2("/.oldroot", MNT_DETACH)`, `rmdir`; (5) mount `/proc` after `CLONE_NEWPID`; (6) mask/readonly paths. `chroot` alone is **not** a jail (escapable with `CAP_SYS_CHROOT` and a retained directory fd); `MountJail` always uses `pivot_root`.
- **User namespaces** let an unprivileged process obtain a *namespaced* `CAP_SYS_ADMIN` for the mount operations; uid/gid maps are written by the parent (`setgroups=deny` before `gid_map`); single-id maps need no helper, multi-id maps need `newuidmap`/`newgidmap` (setuid helpers) or a privileged parent. Some distributions restrict unprivileged user namespaces (`kernel.unprivileged_userns_clone`, AppArmor userns profile): then `ERR_VIRT_SANDBOX_NAMESPACE_SETUP_FAILED(EPERM)`.
- **Network namespace**: `new_net_ns = true` yields no interfaces except a down `lo`; bringing `lo` up needs `CAP_NET_ADMIN` in the new ns (available via the user ns); connectivity through a veth pair is the container library's responsibility.
- **Path hygiene**: all path operations inside the jail use `openat2` with `RESOLVE_BENEATH | RESOLVE_NO_MAGICLINKS | RESOLVE_NO_SYMLINKS` where available, avoiding symlink-race escapes during setup.

---

## 9. Other Operating Systems

| OS | Primitive | Library mapping | Status |
| :--- | :--- | :--- | :--- |
| FreeBSD | Capsicum: `cap_enter()`, `cap_rights_limit(fd, rights)`, casper services | `SecuritySandbox::lock_jail` = open needed fds, limit rights, `cap_enter`; filesystem/network access beyond held fds impossible | supported (capability mode) |
| OpenBSD | `pledge(promises, execpromises)`, `unveil(path, perms)` | `SandboxProfile` -> promises string (`stdio rpath wpath ...`) + unveil list from `fs_rules` | supported |
| macOS | `sandbox_init` / SBPL profiles (deprecated, unavoidable), App Sandbox entitlements, `posix_spawn` attributes | generates an SBPL `(version 1)(deny default)(allow ...)` profile from the policy | best effort; `ERR_VIRT_SANDBOX_NOT_SUPPORTED` for seccomp/Landlock/capability APIs |
| Windows | AppContainer (capability SIDs), restricted tokens (`CreateRestrictedToken`), Job Objects (`JOB_OBJECT_LIMIT_*`, UI limits), integrity levels (Low IL), process mitigation policies (`ProcessSystemCallFilterPolicy`) | `profile` -> AppContainer SID + capabilities + job limits | best effort; syscall filtering via mitigation policy only for Win32k |
| Linux (other LSMs) | SELinux/AppArmor/Smack/TOMOYO profiles | out of scope for in-process policy; profile *names* may be set via `aa_change_onexec` / `setexeccon` as `SandboxProfile` extension fields | not provided |

---

## 10. Formal Public Export Taxonomy

```vetra
$export: {
    $enum: {
        SeccompAction,
        ArgCmp,
        LandlockCompat,
        LandlockStatus
    };
    $struct: {
        BpfInstruction,
        ArgFilter,
        SyscallFilterRule,
        CapabilityBitmask,
        LandlockPathRule,
        LandlockNetRule,
        SandboxProfile,
        SeccompNotification,
        BindMount,
        JailRootSpec,
        $state_jail_open,
        $state_jail_bpf_compiled,
        $state_jail_caps_dropped,
        $state_jail_seccomp_locked,
        $state_jail_violation_killed,
        $state_jail_landlock_enforced
    };
    $const: {
        LL_FS_EXECUTE, LL_FS_WRITE_FILE, LL_FS_READ_FILE, LL_FS_READ_DIR, LL_FS_REMOVE_DIR, LL_FS_REMOVE_FILE,
        LL_FS_MAKE_CHAR, LL_FS_MAKE_DIR, LL_FS_MAKE_REG, LL_FS_MAKE_SOCK, LL_FS_MAKE_FIFO, LL_FS_MAKE_BLOCK,
        LL_FS_MAKE_SYM, LL_FS_REFER, LL_FS_TRUNCATE, LL_FS_IOCTL_DEV, LL_NET_BIND_TCP, LL_NET_CONNECT_TCP
    };
    $stmac: {
        syscall_sandbox_jail_fsm
    };
    $class: {
        SeccompFilterBuilder,
        CapabilityDropper,
        SecuritySandbox,
        SeccompNotifier,
        LandlockRuleset,
        MountJail
    }
}
```

---

## 11. Seccomp-BPF Compilation & Capability Drop Example

### 11.1 Minimal worker jail (legacy form)
```vetra
at $env:$path::$installed <- "lib.virt.sandbox" get {
    "SeccompFilterBuilder", "SeccompAction", "CapabilityDropper", "VirtSandboxError"
}

$fn:"lock_worker_syscall_jail"() -> Result[bool, VirtSandboxError] {
    $var: SeccompFilterBuilder builder <- SeccompFilterBuilder.new(SeccompAction.KillProcess);
    builder.for_arch("x86_64")?;
    builder.allow_syscall(0)?;     # sys_read
    builder.allow_syscall(1)?;     # sys_write
    builder.allow_syscall(231)?;   # sys_exit_group (process teardown); sys_exit (60) alone is not enough
    CapabilityDropper.enforce_no_new_privs()?;
    CapabilityDropper.drop_all_capabilities()?;
    builder.load(false)?;          # seccomp last: irreversible
    $ret Ok(true);
}
```

### 11.2 Full confined child: Landlock + namespaces + seccomp, spawned asynchronously
```vetra
at $env:$path::$installed <- "lib.virt.sandbox" get {
    "SecuritySandbox", "SandboxProfile", "SeccompAction", "SyscallFilterRule", "LandlockPathRule", "LandlockNetRule",
    "CapabilityBitmask", "LL_FS_READ_FILE", "LL_FS_READ_DIR", "LL_FS_EXECUTE", "LL_FS_WRITE_FILE", "VirtSandboxError"
}

$async $fn:"run_untrusted_tool"(string tool_path, string scratch_dir) -> Result[i32, VirtSandboxError] {
    $var: SandboxProfile profile <- SandboxProfile(
        profile_name: "tool-jail", default_action: SeccompAction.KillProcess, allow_fork: false, allow_network_bind: false,
        allowed_syscalls: [0, 1, 3, 8, 9, 10, 11, 12, 13, 14, 16, 202, 228, 231, 257, 262, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
                           0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
        allowed_syscalls_count: 16,
        extra_rules: [],
        fs_rules: [
            LandlockPathRule(path: "/usr", allowed_access: LL_FS_READ_FILE | LL_FS_READ_DIR | LL_FS_EXECUTE),
            LandlockPathRule(path: scratch_dir, allowed_access: LL_FS_READ_FILE | LL_FS_WRITE_FILE | LL_FS_READ_DIR)
        ],
        net_rules: [],
        keep_caps: CapabilityBitmask(raw_mask: 0),
        new_pid_ns: true, new_net_ns: true, new_user_ns: true, new_mount_ns: true, new_ipc_ns: true, new_uts_ns: true,
        hide_proc_info: true, audit_denials: true, allow_speculation_mitigation_off: false
    );
    $var: SecuritySandbox sb <- SecuritySandbox.new(profile)?;
    $var: $std::process::Command cmd <- $std::process::Command.new(tool_path);
    $var: $std::process::Child child <- await sb.spawn_confined(&cmd)?;      # ASYNC; parent stays unconfined
    $var: $std::process::ExitStatus st <- await child.wait()?;               # ASYNC (pidfd)
    $ret Ok(st.code().unwrap_or(-1));
}
```

### 11.3 Supervised `connect()` via user notification
```vetra
$async $fn:"supervise_connects"(SeccompNotifier n, $list<string> allowed_hosts) -> Result[$void, VirtSandboxError] {
    while (true) {
        $var: SeccompNotification note <- await n.next()?;                            # ASYNC
        $var: $buf[u8] sockaddr <- n.read_target_memory(note.id, note.args[1], 128)?;   # re-validated below
        if (host_allowed(&sockaddr, &allowed_hosts)) {
            n.allow(note.id)?;                                                         # ID_VALID checked inside: TOCTOU-safe
        } else {
            n.deny(note.id, 13)?;                                                      # EACCES
        }
    }
    $ret Ok($void);
}
```

---

## 12. Typed Error Model & Edge Cases

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `VirtSandboxError` -> `@error_band("E10920..E10939")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8. The band is full (20 of 20). Payload types are errno-like `i32` where the cause is a failed syscall, otherwise `u32`/`string`.

```vetra
@error_band("E10920..E10939")
$enum: VirtSandboxError : uint16 {
    ERR_VIRT_SANDBOX_NO_NEW_PRIVS_FAILED(i32),       # 10920: prctl(PR_SET_NO_NEW_PRIVS) errno (legacy NoNewPrivsFailed)
    ERR_VIRT_SANDBOX_SECCOMP_COMPILE_FAILED(i32),    # 10921: builder/BPF generation failure (legacy SeccompCompileFailed)
    ERR_VIRT_SANDBOX_SECCOMP_LOAD_REJECTED(i32),     # 10922: seccomp(2) errno (EACCES = missing no_new_privs, EINVAL, ENOMEM, ...) (legacy SeccompLoadRejected)
    ERR_VIRT_SANDBOX_CAPABILITY_DROP_FAILED(i32),    # 10923: capset/PR_CAPBSET_DROP/verification failed (legacy CapabilityDropFailed)
    ERR_VIRT_SANDBOX_LANDLOCK_UNSUPPORTED_KERNEL(i32), # 10924: ENOSYS/EOPNOTSUPP or ABI too low for HardRequirement (legacy LandlockUnsupportedKernel)
    ERR_VIRT_SANDBOX_LANDLOCK_PATH_OPEN_FAILED(i32), # 10925: open(O_PATH) of a rule path failed (legacy LandlockPathOpenFailed)
    ERR_VIRT_SANDBOX_PIVOT_ROOT_FAILED(i32),         # 10926: pivot_root errno (legacy PivotRootFailed)
    ERR_VIRT_SANDBOX_MOUNT_NAMESPACE_DENIED(i32),    # 10927: unshare(CLONE_NEWNS)/mount errno (legacy MountNamespaceDenied)
    ERR_VIRT_SANDBOX_FILTER_TOO_LARGE(u32),          # 10928: instruction count > 4096 (or > 128 for the fixed buffer) (legacy FilterTooLarge)
    ERR_VIRT_SANDBOX_INVALID_SYSCALL_NUMBER(u32),    # 10929: nr out of range / x32 bit (legacy InvalidSyscallNumber)
    ERR_VIRT_SANDBOX_SECCOMP_NOTIFY_FAILED(i32),     # 10930: notification ioctl errno (ENOENT = target died, EINPROGRESS = id stale)
    ERR_VIRT_SANDBOX_LANDLOCK_RULE_REJECTED(i32),    # 10931: landlock_add_rule errno (EINVAL: right not handled, EBADFD: not a directory for dir-only rights)
    ERR_VIRT_SANDBOX_NAMESPACE_SETUP_FAILED(i32),    # 10932: unshare/clone/id-map errno (EPERM: userns disabled)
    ERR_VIRT_SANDBOX_MOUNT_FAILED(i32),              # 10933: bind/remount/proc/tmpfs mount errno
    ERR_VIRT_SANDBOX_PROFILE_INVALID(string),        # 10934: ambiguous rules, empty arch set, contradictory flags
    ERR_VIRT_SANDBOX_UNSUPPORTED_ARCH(string),       # 10935: architecture without audit constant/syscall table
    ERR_VIRT_SANDBOX_ALREADY_ENFORCED,               # 10936: lock_jail called twice
    ERR_VIRT_SANDBOX_NOT_SUPPORTED,                  # 10937: primitive absent on this OS (macOS/Windows/BSD paths)
    ERR_VIRT_SANDBOX_TIMEOUT,                        # 10938: spawn_confined / jail build exceeded its deadline
    ERR_VIRT_SANDBOX_CANCELLED                       # 10939: handle dropped (child killed)
}

$fn:"virt_sandbox_error_message"(VirtSandboxError err) -> string;
$fn:"virt_sandbox_error_is_security_event"(VirtSandboxError err) -> bool;   # true: NOTIFY_FAILED with stale id replay, SECCOMP kill observed; route to FaultTriageGatekeeper as SandboxEscapeAttempt
```

### Key Edge Cases
- **Architecture Syscall Number Mismatch**: Seccomp BPF filters validate `seccomp_data.arch` (`AUDIT_ARCH_X86_64` vs `AUDIT_ARCH_AARCH64`) before matching syscall numbers; omitting the arch check allows x32 or compat-mode (`int 0x80`) syscalls to bypass number-based allowlists. The compiler therefore *always* emits the arch check and rejects the x32 bit, and a profile with no architecture is `ERR_VIRT_SANDBOX_PROFILE_INVALID`.
- **No-New-Privs Ordering**: `PR_SET_NO_NEW_PRIVS` must be committed before `seccomp(SECCOMP_SET_MODE_FILTER)` in unprivileged processes; otherwise the kernel returns `EACCES` (surfaced as `SECCOMP_LOAD_REJECTED(13)`).
- **Landlock ABI Fallback**: Older kernels (< 5.13) lack Landlock ABI v1–v4; callers must inspect the negotiated ABI bitmask and degrade gracefully or fail closed depending on policy (`LandlockCompat`).
- **Pointer Dereference Caveat (TOCTOU)**: Classic seccomp-BPF cannot dereference user-space pointer arguments (e.g., pathname strings in `openat`); combine seccomp with Landlock or `seccomp_unotify` / `openat2(RESOLVE_BENEATH)` for path-level enforcement. With `USER_NOTIF` a *multi-threaded target* can change the memory between the supervisor's read and the kernel's use after `NOTIF_SEND(CONTINUE)`: therefore an allow-by-`CONTINUE` is only safe for decisions that do not depend on user-memory contents, otherwise the supervisor must perform the syscall itself (`respond`/`add_fd`).
- **Inheritance**: filters, Landlock domains and `no_new_privs` are inherited by children and preserved across `execve`; they stack and can only become stricter. A child can therefore never escape by `exec`ing a different binary, but a **thread** spawned *before* `lock_jail` stays unconfined unless `TSYNC` is used — the library refuses a non-`TSYNC` `lock_jail` when it detects more than one thread in the process (`ERR_VIRT_SANDBOX_PROFILE_INVALID("multi-threaded caller: use spawn_confined or tsync")`).
- **vDSO and `clock_gettime`**: vDSO calls do not enter the kernel, so they need no allow-rule; the fallback syscall (`clock_gettime`) does if the vDSO is unavailable.
- **`ptrace` hand-off**: `SECCOMP_RET_TRACE` hands control to a tracer, which may rewrite the syscall number/arguments after the filter ran (and, with no tracer attached, the syscall fails with `ENOSYS`) — do not use `Trace` as a security boundary.
- **Kill vs trap**: `KillProcess` terminates the process without running handlers or destructors; `Trap` delivers a catchable `SIGSYS` (useful for emulation/diagnostics). With `Trap` the denied syscall is still not executed, but the process keeps running and can catch/ignore the signal, so `Trap` is **not** a fail-closed policy: use `KillProcess` or `ErrnoPerm` for security boundaries.
- **Time-of-check on ruleset paths**: Landlock rules reference the directory *object* opened at rule-add time (not the path string), so replacing the directory afterwards does not grant access to the new one.

---

## 13. Thread-Safety, Ownership, Execution Class & Complexity Summary

| Component | Thread-Safety | Exec class | Ownership / Lifetime | Time Complexity |
| :--- | :--- | :-: | :--- | :--- |
| `SeccompFilterBuilder` | Single-threaded builder; immutable BPF program after `compile()`/`load()` | COMPUTE | Owns rule list and emitted instruction vector | $O(R \log R)$ to sort + emit $R$ rules; filter eval $O(\log R)$ instructions (or $O(1)$ with the kernel's constant-time bitmap cache for arg-free allow/deny) |
| `CapabilityDropper` | Per-thread / per-process credential mutation (`prctl` / `capset`) | COMPUTE | Stateless utility | $O(1)$ (fixed 64-bit capability sets, ~ 41 bounding-set drops) |
| `LandlockRuleset` | Thread-safe after `restrict_self()` (inherited by new threads); the builder itself is single-threaded | COMPUTE | Owns ruleset FD until closed or applied (`restrict_self` consumes it) | $O(D)$ path depth during `open` |
| `MountJail` | Must execute single-threaded before spawning worker threads (child between clone and exec) | ASYNC (build) / COMPUTE | Owns chroot/pivot_root FD state | $O(M)$ for $M$ bind mounts |
| `SecuritySandbox` | `lock_jail` thread-affine, one-shot | COMPUTE / ASYNC spawn | Owns profile; `spawn_confined` hands ownership of the policy to the child | $O(R + M + P)$ (rules, mounts, Landlock paths) |
| `SeccompNotifier` | One consumer routine per listener fd (the kernel serialises notifications); `allow`/`deny` may come from any routine | ASYNC `next` / COMPUTE replies | Owns the listener fd | $O(1)$ per notification |

---

## 14. Equivalent Features in Other Languages / Systems (Migration Table)

| Concept | Vetra (`lib::virt::sandbox`) | C / Linux | C++ | Python | Rust | Java |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Syscall filtering | `SeccompFilterBuilder` | `libseccomp` (`seccomp_rule_add`) | `sandbox2` (Google) | `pyseccomp` / `prctl` | `seccompiler` / `libseccomp-rs` | JNI + `libseccomp` |
| Seccomp user notification | `SeccompNotifier` | `seccomp_notify_*` | `sandbox2` monitor | `pyseccomp` | `libseccomp` crate | none |
| Capability dropping | `CapabilityDropper` | `libcap` (`cap_set_proc`) | `libcap` wrappers | `python-prctl` | `caps` crate | `prctl` via FFM |
| Path confinement | `LandlockRuleset` | `landlock_create_ruleset` | `landlock_hpp` | `landlock` PyPI | `landlock` crate | FFM `syscall` |
| Rootfs pivot | `MountJail` | `pivot_root(2)` | `nsjail` | `os.chroot` / `ctypes` | `nix::unistd::pivot_root` | External wrapper (`bwrap`) |
| User/PID/net namespaces | `MountJail.enter_namespaces` | `unshare(2)`, `clone3(2)` | `nsjail`, `minijail` | `os.unshare` (3.12) | `nix::sched::unshare` | none (JNI) |
| One-call sandbox helpers | `SecuritySandbox` | `bubblewrap`, `firejail`, Chromium `sandbox`, `minijail` | `nsjail`, `sandbox2` | `bwrap` subprocess | `birdcage`, `extrasafe`, `hakoniwa` | none |
| Default container policy | `SandboxProfile` | Docker/Podman default seccomp profile, systemd `SystemCallFilter=@system-service` | same | same | same | same |
| FreeBSD capability mode | Section 9 | `cap_enter`, `cap_rights_limit` | same | `capsicum` bindings | `capsicum` crate | none |
| OpenBSD `pledge`/`unveil` | Section 9 | `pledge(2)`, `unveil(2)` | same | `pledge` module | `pledge`/`unveil` crates | none |
| macOS sandbox | Section 9 | `sandbox_init(3)` (deprecated) | same | `pyobjc` | `birdcage` | none |
| Windows AppContainer / restricted token | Section 9 | `CreateAppContainerProfile`, `CreateRestrictedToken` | `AppContainer` helpers | `pywin32` | `windows` crate | none |
| gVisor / Firecracker style isolation | **Not provided** here | gVisor `runsc`, Firecracker | same | same | same | same |

Not provided: LSM policy authoring (SELinux/AppArmor), user-space kernels (gVisor Sentry), eBPF LSM programs, and syscall *emulation* tables beyond `SeccompNotifier::respond`. For hardware-level isolation use [`lib-virt-hypervisor-library.md`](lib-virt-hypervisor-library.md) (microVM) or [`lib-virt-enclave-library.md`](lib-virt-enclave-library.md).

---

## 15. Performance & Platform Notes
- **Seccomp Kernel Cache & JIT**: Linux 5.11+ maintains a constant-time syscall bitmap cache for simple allow/deny filters without argument inspection; keeping `SeccompFilterBuilder` rules argument-free where possible reduces syscall overhead from ~35 ns to <5 ns. The cBPF program is also JIT-compiled on x86-64/arm64 (`net.core.bpf_jit_enable`), so per-instruction cost is ~ 1 ns.
- **BPF Instruction Limit**: Classic cBPF programs loaded via `SECCOMP_SET_MODE_FILTER` are capped at 4,096 instructions (`BPF_MAXINSNS`); large allowlists should sort syscall numbers and emit binary-search trees rather than linear chains — `compile` does this automatically (a 400-syscall allow-list is ~ 9 comparisons per call, versus ~ 200 average for a linear chain).
- **Stacked filters** run newest first and each costs a full program evaluation; combining policies into one program is faster than stacking, and the *TSYNC* load of N filters costs `O(threads)` kernel work once.
- **Cross-Platform Behavior**: Seccomp-BPF and Landlock are Linux-only (`x86_64`, `aarch64`, `riscv64`); on macOS (`sandbox_init`) and FreeBSD (`cap_enter` / Capsicum), `lib::virt::sandbox` maps to the closest OS capability-mode primitive or returns `ERR_VIRT_SANDBOX_NOT_SUPPORTED` / `ERR_VIRT_SANDBOX_LANDLOCK_UNSUPPORTED_KERNEL`.
- **Setup cost**: `spawn_confined` with user+mount+pid+net namespaces and ~ 10 bind mounts costs ~ 0.6-1.5 ms (dominated by `clone3`, `pivot_root` and the mounts); Landlock restrict ~ 20-60 us for 10 rules; seccomp load ~ 15-40 us per 100 instructions (verifier + JIT).
- **Speculation**: seccomp by default enables the Spectre v4 (SSBD) mitigation for filtered tasks (`SPEC_ALLOW` flag opts out); measurable on compute-bound workloads (~ 1-3%) — the library keeps the mitigation on.

---

## 16. Testing & Benchmark Guidance

- Mandatory test matrix: (1) kill-on-forbidden-syscall observed as `128 + SIGSYS` from a child, (2) arch/x32-bit rejection (hand-assembled `nr | 0x40000000` call is killed), (3) default action honoured (`ErrnoPerm` default returns `EPERM`, not kill), (4) arg-filter conditional allow (`socket(AF_UNIX)` allowed, `socket(AF_INET)` denied), (5) Landlock path allow/deny incl. rename-escape attempt, (6) `PartiallyEnforced` reported on an old-ABI emulation, (7) `no_new_privs` ordering failure maps to `SECCOMP_LOAD_REJECTED(13)`, (8) `pivot_root` jail cannot `open("/.oldroot")` and cannot see host `/proc` entries, (9) user-notification TOCTOU test with a racing thread, (10) capability verification after `drop_all_capabilities`.
- Run enforcement tests **only in a spawned child** (policy is irreversible for the test process), via `SecuritySandbox::spawn_confined` (the `run_isolated_child` helper used in the examples below is a thin wrapper over it); general test/bench conventions are in [`testing-and-benchmarking.md`](../../engines/testing-and-benchmarking.md).

```vetra
$test: "seccomp_builder_accepts_basic_io" {
    $var: SeccompFilterBuilder builder <- SeccompFilterBuilder.new(SeccompAction.KillProcess);
    builder.for_arch("x86_64").unwrap();
    builder.allow_syscall(0).unwrap();
    builder.allow_syscall(1).unwrap();
    builder.allow_syscall(231).unwrap();
    assert_eq(builder.rule_count(), 3u32);
    $var: $list<BpfInstruction> prog <- builder.compile().unwrap();
    assert(prog.len() <= 4096);
    assert_eq(prog[0].k, 4u32);                       # first instruction loads seccomp_data.arch
}

$test: "builder_rejects_x32_bit_and_duplicate_rules" {
    $var: SeccompFilterBuilder b <- SeccompFilterBuilder.new(SeccompAction.KillProcess);
    assert_eq(b.allow_syscall(0x40000000 | 1), Err(VirtSandboxError::ERR_VIRT_SANDBOX_INVALID_SYSCALL_NUMBER(0x40000001)));
    b.allow_syscall(1).unwrap();
    $match (b.block_syscall_errno(1)) {
        Err(VirtSandboxError::ERR_VIRT_SANDBOX_PROFILE_INVALID(msg)) -> { assert(msg.contains("ambiguous")); },
        other -> { $panic("duplicate rule must be rejected, got {other}"); }
    }
}

$test: "forbidden_syscall_kills_confined_child" {
    $var: i32 status <- run_isolated_child(sandbox_profile_read_write_only(), ($fn() -> void { c_getpid(); }));
    assert_eq(status, 128 + 31);                      # SIGSYS
}

$bench: "seccomp_filter_build_500_rules"(iterations: 500, warmup: 50) {
    $var: SeccompFilterBuilder builder <- SeccompFilterBuilder.new(SeccompAction.ErrnoPerm);
    builder.for_arch("x86_64").unwrap();
    for (nr in 0..500) { builder.allow_syscall(nr as u32).unwrap(); }
    black_box(builder.compile());
}
```

---

## 17. Addendum: Module `$export` Surface

> **Convention (`GAP-EXPORT-002`)**: Additive `$export: { ... }` blocks per module are normatively permitted under [`imports-and-exports.md`](../../conventions/imports-and-exports.md); duplicate symbol exports trigger `ERR_MOD_501`.

```vetra
$export: {
    $enum: { VirtSandboxError };
    $fn: { lock_worker_syscall_jail, virt_sandbox_error_message, virt_sandbox_error_is_security_event }
}
```
