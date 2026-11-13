# UNIVERSAL SYSTEM CALL SANDBOXING & CAPABILITY JAILS SPECIFICATION: `$lib::virt::sandbox`

## 1. Architectural Overview & Defense-in-Depth Model
The `$lib::virt::sandbox` standard library implements a multi-tier, hardware-enforced process isolation sandbox. It combines Seccomp-BPF system call filtering, Linux capability bounding set dropping (`libcap`), Landlock LSM filesystem/network sandboxing, and no-new-privileges enforcement. This enables programs to construct zero-trust execution jails that prevent unauthorized system calls, directory traversal, raw socket operations, and privilege escalation.

### Multi-Tier Sandbox Execution Pipeline
```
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

- **PACKAGE SCOPE**: Non-standard ecosystem library (`$lib::virt::sandbox`, package `"lib.virt.sandbox"`), installed via `registrar.pkg.yml` and ingested under **`$installed`** scope (`at $env:$path::$installed <- "lib.virt.sandbox" get ...`), separate from the compiler-embedded `$default` (`$std::*`) standard libraries.
---

## 2. Core Struct Definitions

````vetra
$package: $lib::virt::sandbox;

// Classic Berkeley Packet Filter (cBPF) Instruction (sock_filter)
$struct: BpfInstruction {
    $field: code: $u16;  // BPF opcode (LD, JMP, RET, etc.)
    $field: jt: $u8;     // Jump true offset
    $field: jf: $u8;     // Jump false offset
    $field: k: $u32;     // Multi-purpose operand (syscall nr, return code)
}

// Seccomp filter action enumeration
$enum: SeccompAction {
    $variant: Allow: 0x7FFF0000;         // SECCOMP_RET_ALLOW
    $variant: ErrnoPerm: 0x00050001;     // SECCOMP_RET_ERRNO | EPERM (1)
    $variant: KillProcess: 0x80000000;   // SECCOMP_RET_KILL_PROCESS
    $variant: KillThread: 0x00000000;    // SECCOMP_RET_KILL_THREAD
    $variant: Trace: 0x7FF00000;         // SECCOMP_RET_TRACE
    $variant: Log: 0x7FFC0000;           // SECCOMP_RET_LOG
}

// System call filter rule
$struct: SyscallFilterRule {
    $field: syscall_nr: $u32;
    $field: action: SeccompAction;
}

// Linux capability bitmask
$struct: CapabilityBitmask {
    $field: raw_mask: $u64;

    $fn: has_cap(&self, cap_bit: $u8) -> $bool {
        $return (self.raw_mask & (1 << cap_bit)) != 0;
    }
}

// Landlock filesystem path rule
$struct: LandlockPathRule {
    $field: path: $str;
    $field: allowed_access: $u64; // LANDLOCK_ACCESS_FS_READ_FILE, etc.
}

// Comprehensive sandbox profile
$struct: SandboxProfile {
    $field: profile_name: $str;
    $field: default_action: SeccompAction;
    $field: allow_fork: $bool;
    $field: allow_network_bind: $bool;
    $field: allowed_syscalls: [$u32; 64];
    $field: allowed_syscalls_count: $u32;
}
````

---

## 3. Syscall Sandbox Jail State Machine

Every state in the syscall sandbox jail lifecycle is modeled strictly as an individual `$struct`.

````vetra
$package: $lib::virt::sandbox;

$struct: $state_jail_open {
    $field: profile_id: $str;
    $field: initial_pid: $u32;
}

$struct: $state_jail_bpf_compiled {
    $field: profile_id: $str;
    $field: instruction_count: $u32;
    $field: memory_bytes: $u32;
}

$struct: $state_jail_caps_dropped {
    $field: profile_id: $str;
    $field: remaining_caps_mask: $u64;
    $field: no_new_privs_enabled: $bool;
}

$struct: $state_jail_seccomp_locked {
    $field: profile_id: $str;
    $field: seccomp_filter_len: $u32;
    $field: lock_timestamp: $u64;
}

$struct: $state_jail_violation_killed {
    $field: profile_id: $str;
    $field: triggered_syscall: $u32;
    $field: caller_rip: $u64;
    $field: trap_timestamp: $u64;
}

$struct: $state_jail_landlock_enforced {
    $field: profile_id: $str;
    $field: ruleset_fd: $i32;
    $field: restricted_paths_count: $u32;
}

$stmac: syscall_sandbox_jail_fsm {
    $initial: $state_jail_open;

    $transition: $state_jail_open -> $state_jail_bpf_compiled;
    $transition: $state_jail_bpf_compiled -> $state_jail_caps_dropped;
    $transition: $state_jail_caps_dropped -> $state_jail_seccomp_locked;
    $transition: $state_jail_seccomp_locked -> $state_jail_violation_killed;
}
````

---

## 4. Sandboxing Classes & System Interfaces

````vetra
$package: $lib::virt::sandbox;

// Seccomp-BPF Filter Program Compiler
$class: SeccompFilterBuilder {
    $field: rules: [SyscallFilterRule; 64];
    $field: rule_count: $u32;
    $field: default_action: SeccompAction;

    $fn: new(default_act: SeccompAction) -> SeccompFilterBuilder {
        $return SeccompFilterBuilder {
            rules: [SyscallFilterRule { syscall_nr: 0, action: default_act }; 64],
            rule_count: 0,
            default_action: default_act
        };
    }

    $fn: allow_syscall(&mut self, syscall_nr: $u32) {
        $if self.rule_count < 64 {
            self.rules[self.rule_count as $usize] = SyscallFilterRule {
                syscall_nr: syscall_nr,
                action: SeccompAction::Allow
            };
            self.rule_count += 1;
        }
    }

    $fn: block_syscall_errno(&mut self, syscall_nr: $u32) {
        $if self.rule_count < 64 {
            self.rules[self.rule_count as $usize] = SyscallFilterRule {
                syscall_nr: syscall_nr,
                action: SeccompAction::ErrnoPerm
            };
            self.rule_count += 1;
        }
    }

    $fn: compile_bpf(&self, bytecode: &mut [BpfInstruction; 128]) -> $u32 {
        // 1. Load architecture: BPF_STMT(BPF_LD | BPF_W | BPF_ABS, 4)
        bytecode[0] = BpfInstruction { code: 0x20, jt: 0, jf: 0, k: 4 };
        // 2. Validate AUDIT_ARCH_X86_64: BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, 0xC000003E, 1, 0)
        bytecode[1] = BpfInstruction { code: 0x15, jt: 1, jf: 0, k: 0xC000003E };
        // 3. Return Kill if arch mismatch
        bytecode[2] = BpfInstruction { code: 0x06, jt: 0, jf: 0, k: 0x80000000 };
        // 4. Load syscall number: BPF_STMT(BPF_LD | BPF_W | BPF_ABS, 0)
        bytecode[3] = BpfInstruction { code: 0x20, jt: 0, jf: 0, k: 0 };

        $let mut idx: $u32 = 4;
        $for r in 0..self.rule_count {
            $let rule = self.rules[r as $usize];
            bytecode[idx as $usize] = BpfInstruction {
                code: 0x15, // BPF_JMP | BPF_JEQ | BPF_K
                jt: 0,
                jf: 1,
                k: rule.syscall_nr
            };
            idx += 1;
            bytecode[idx as $usize] = BpfInstruction {
                code: 0x06, // BPF_RET | BPF_K
                jt: 0,
                jf: 0,
                k: 0x7FFF0000 // SECCOMP_RET_ALLOW
            };
            idx += 1;
        }

        // Default action return
        bytecode[idx as $usize] = BpfInstruction {
            code: 0x06,
            jt: 0,
            jf: 0,
            k: 0x80000000 // SECCOMP_RET_KILL_PROCESS
        };
        idx += 1;
        $return idx;
    }
}

// Linux Capability Dropper Engine
$class: CapabilityDropper {
    $fn: drop_all_capabilities() -> $bool {
        // prctl(PR_CAPBSET_DROP, cap) across all 0..63
        // setresuid/setresgid to unprivileged user
        $return $true;
    }

    $fn: enforce_no_new_privs() -> $bool {
        // prctl(PR_SET_NO_NEW_PRIVS, 1, 0, 0, 0)
        $return $true;
    }
}

// Complete Security Sandbox Orchestrator
$class: SecuritySandbox {
    $field: profile: SandboxProfile;
    $field: is_enforced: $bool;

    $fn: new(p: SandboxProfile) -> SecuritySandbox {
        $return SecuritySandbox {
            profile: p,
            is_enforced: $false
        };
    }

    $fn: lock_jail(&mut self) -> $bool {
        CapabilityDropper::enforce_no_new_privs();
        CapabilityDropper::drop_all_capabilities();
        self.is_enforced = $true;
        $return $true;
    }
}
````

---

## 5. Formal Public Export Taxonomy

````vetra
$package: $lib::virt::sandbox;

$export: {
    $enum: {
        SeccompAction
    },
    $struct: {
        BpfInstruction,
        SyscallFilterRule,
        CapabilityBitmask,
        LandlockPathRule,
        SandboxProfile,
        $state_jail_open,
        $state_jail_bpf_compiled,
        $state_jail_caps_dropped,
        $state_jail_seccomp_locked,
        $state_jail_violation_killed,
        $state_jail_landlock_enforced
    },
    $stmac: {
        syscall_sandbox_jail_fsm
    },
    $class: {
        SeccompFilterBuilder,
        CapabilityDropper,
        SecuritySandbox
    }
}
````

---

## 6. Seccomp-BPF Compilation & Capability Drop Example

````vetra
at $env:$path::$installed <- "lib.virt.sandbox" get {
    "SeccompFilterBuilder", "SeccompAction", "CapabilityDropper"
}

$fn: lock_worker_syscall_jail() -> $bool {
    $let mut builder = SeccompFilterBuilder::new(SeccompAction::KillProcess);
    builder.allow_syscall(0);   // sys_read
    builder.allow_syscall(1);   // sys_write
    builder.allow_syscall(60);  // sys_exit
    CapabilityDropper::enforce_no_new_privs();
    $return CapabilityDropper::drop_all_capabilities();
}
````

---

## 7. Typed Error Model & Edge Cases

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `VirtSandboxError` -> `@error_band("E10920..E10939")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

````vetra
@error_band("E10920..E10939")
$enum: VirtSandboxError {
    NoNewPrivsFailed($u64),
    SeccompCompileFailed($u64),
    SeccompLoadRejected($u64),
    CapabilityDropFailed($u64),
    LandlockUnsupportedKernel($u64),
    LandlockPathOpenFailed($u64),
    PivotRootFailed($u64),
    MountNamespaceDenied($u64),
    FilterTooLarge($u64),
    InvalidSyscallNumber($u64),
}
````

### Key Edge Cases
- **Architecture Syscall Number Mismatch**: Seccomp BPF filters validate `seccomp_data.arch` (`AUDIT_ARCH_X86_64` vs `AUDIT_ARCH_AARCH64`) before matching syscall numbers; omitting the arch check allows x32 or compat-mode (`int 0x80`) syscalls to bypass number-based allowlists.
- **No-New-Privs Ordering**: `PR_SET_NO_NEW_PRIVS` must be committed before `seccomp(SECCOMP_SET_MODE_FILTER)` in unprivileged processes; otherwise the kernel returns `EACCES`.
- **Landlock ABI Fallback**: Older kernels (< 5.13) lack Landlock ABI v1–v4; callers must inspect the negotiated ABI bitmask and degrade gracefully or fail closed depending on policy.
- **Pointer Dereference Caveat (TOCTOU)**: Classic seccomp-BPF cannot dereference user-space pointer arguments (e.g., pathname strings in `openat`); combine seccomp with Landlock or `seccomp_unotify` / `openat2(RESOLVE_BENEATH)` for path-level enforcement.

---

## 8. Thread-Safety, Ownership & Complexity Summary

| Component | Thread-Safety | Ownership / Lifetime | Time Complexity |
| :--- | :--- | :--- | :--- |
| `SeccompFilterBuilder` | Single-threaded builder; immutable BPF program after `build()` | Owns BPF instruction vector | $O(R)$ to compile $R$ rules; $O(R)$ worst-case filter eval (or $O(1)$ with BPF bitmap) |
| `CapabilityDropper` | Per-thread / per-process credential mutation (`prctl` / `capset`) | Stateless utility | $O(1)$ (fixed 64-bit capability sets) |
| `LandlockRuleset` | Thread-safe after `restrict_self()` (inherited by new threads) | Owns ruleset FD until closed or applied | $O(D)$ path depth during `open` |
| `MountJail` | Must execute single-threaded before spawning worker threads | Owns chroot/pivot_root FD state | $O(M)$ for $M$ bind mounts |

---

## 9. Equivalent Features in Other Languages

| Concept | Vetra (`lib::virt::sandbox`) | C / Linux | C++ | Python | Rust | Java |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Syscall filtering | `SeccompFilterBuilder` | `libseccomp` (`seccomp_rule_add`) | `sandbox2` (Google) | `pyseccomp` / `prctl` | `seccompiler` / `libseccomp-rs` | JNI + `libseccomp` |
| Capability dropping | `CapabilityDropper` | `libcap` (`cap_set_proc`) | `libcap` wrappers | `python-prctl` | `caps` crate | `prctl` via FFM |
| Path confinement | `LandlockRuleset` | `landlock_create_ruleset` | `landlock_hpp` | `landlock` PyPI | `landlock` crate | FFM `syscall` |
| Rootfs pivot | `MountJail` | `pivot_root(2)` | `nsjail` | `os.chroot` / `ctypes` | `nix::unistd::pivot_root` | External wrapper (`bwrap`) |

---

## 10. Performance & Platform Notes
- **Seccomp Kernel Cache & JIT**: Linux 5.11+ maintains a constant-time syscall bitmap cache for simple allow/deny filters without argument inspection; keeping `SeccompFilterBuilder` rules argument-free where possible reduces syscall overhead from ~35 ns to <5 ns.
- **BPF Instruction Limit**: Classic cBPF programs loaded via `SECCOMP_SET_MODE_FILTER` are capped at 4,096 instructions (`BPF_MAXINSNS`); large allowlists should sort syscall numbers and emit binary-search trees rather than linear chains.
- **Cross-Platform Behavior**: Seccomp-BPF and Landlock are Linux-only (`x86_64`, `aarch64`, `riscv64`); on macOS (`sandbox_init`) and FreeBSD (`cap_enter` / Capsicum), `lib::virt::sandbox` maps to the closest OS capability-mode primitive or returns `LandlockUnsupportedKernel`.

---

## 11. Testing & Benchmark Guidance

````vetra
$@test
$fn: test_seccomp_builder_accepts_basic_io() -> $bool {
    $let mut builder = SeccompFilterBuilder::new(SeccompAction::KillProcess);
    builder.allow_syscall(0);
    builder.allow_syscall(1);
    builder.allow_syscall(60);
    $return builder.rule_count() == 3;
}

$@bench
$fn: bench_seccomp_filter_build() -> $u64 {
    $let mut i: $u64 = 0;
    $while i < 500 {
        $let mut builder = SeccompFilterBuilder::new(SeccompAction::Errno(1));
        builder.allow_syscall(0);
        builder.allow_syscall(1);
        builder.allow_syscall(60);
        i = i + 1;
    }
    $return i;
}
````

---

## 12. Addendum: Module `$export` Surface

> **Convention (`GAP-EXPORT-002`)**: Additive `$export: { ... }` blocks per module are normatively permitted under [`imports-and-exports.md`](../../conventions/imports-and-exports.md); duplicate symbol exports trigger `ERR_MOD_501`.

````vetra
$export {
    SeccompAction,
    SeccompFilterBuilder,
    CapabilityDropper,
    LandlockRuleset,
    MountJail,
    VirtSandboxError,
    lock_worker_syscall_jail,
}
````
