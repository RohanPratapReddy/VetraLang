# STANDARD DAEMONS, KERNELS, ENGINES & DRIVERS DEVTOOLS LIBRARY ($std::devtools::sysdev)

- **NOTE**: This specification defines **`$std::devtools::sysdev`** (a member module of the [`std-devtools`](std-devtools-library.md) package, registered in **`$default`** via `at $env:$path::$default <- "std.devtools.sysdev" get .`).
- **NOTE**: Provides exhaustive systems-engineering **development, inspection, verification, emulation, and fuzzing tooling** layered cleanly over the runtime abstractions in [`$std::daemon`](../systems/std-daemon-library.md), [`$std::kernel`](../systems/std-kernel-library.md), [`$std::engine`](../systems/std-engine-library.md), [`$std::driver`](../systems/std-driver-library.md), [`$std::interrupts`](../systems/std-interrupts-library.md) (**Lockdep** IRQ-off latency histogrammer + `MockNvmeQueue` MSI-X injection + `InterruptSimulator`/`IrqTelemetryStats`), and [`$std::profiler`](../core/std-profiler-library.md):
  1. **`sysdev::daemon`**: `systemd`/Windows SCM/`launchd`/`seccomp-bpf`/Landlock manifest generators, live Unix-socket/named-pipe Control Plane inspector, hot-reload `SIGHUP` config linter, watchdog & graceful-drain chaos harness.
  2. **`sysdev::kernel`**: UKI & Multiboot2/Limine ISO packer, headless QEMU/KVM/Bochs + GDB test runner, `PML4`/`PML5`/`Sv48`/AArch64 page-table `W^X`/`NX` permission auditor, capability derivation tree verifier, **Lockdep** cycle detector & IRQ-off latency histogrammer, eBPF/`ftrace` probe inspector, and kdump DWARF symbolizer.
  3. **`sysdev::engine`**: Bytecode assembler/disassembler, SSA IR & Control-Flow Graph (`CFG`) DOT/Mermaid exporter, JIT native + Inline-Cache (`IC`) / OSR / Deoptimization tracer, deterministic Record-Replay logger, and Tick/ECS frame-budget profiler.
  4. **`sysdev::driver`**: `MMIO` trace logger & register bitfield diff viewer, Scatter-Gather DMA & IOMMU (`VT-d`/`SMMU`) verifier, Virtual Bus & Mock Device emulator (`VirtPciDevice`, `MockNvmeQueue`, `MockUsbEndpoint`) with MSI-X injection, coverage-guided `IOCTL`/descriptor-ring fuzzer, and surprise hot-unplug compliance harness.
- **NOTE (execution model)**: These are **host/dev-time** tools that obey the Hyper-Async model. Everything that touches a socket, child process (QEMU, Bochs), file, or a live daemon is `ASYNC` and returns `$handle[Result[T, SysdevError]]` (completion via `$intr`/`$intr_cycle`; cancel = drop the handle, which kills the child process / closes the control channel). Pure analysis over data already in memory (manifest rendering, page-table walks over a loaded dump, capability-graph checks, lock-graph cycle search, bytecode disassembly, CFG export, MMIO diffing, IOMMU range checks) is `COMPUTE`. The only `SYNC-GATE`s are (a) the strict durability fence that makes a generated unit/ISO/trace file durable before its path is returned, and (b) the atomic `__pipeline__`-style slot commit used by the lock-free trace rings when the *traced* code runs in this process (record/replay, MMIO logger). No tool blocks an OS thread. Section 1.1 tabulates every group. The first-round `Result[T, string]` signatures are replaced by the typed [`SysdevError`](#7-typed-error-model-sysdeverror).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

## Table of contents
1. Architecture, memory tiers & execution classes
2. Daemon development tools
3. Kernel development tools
4. Engine development tools
5. Driver development tools
6. Unified `$export` manifest
7. Typed error model (`SysdevError`)
8. Ownership, thread-safety & complexity
9. Cross-language mapping & migration tables
10. Performance & platform notes
11. Testing & benchmark guidance
12. Worked examples
13. Addendum `$export`

---

# 1. ARCHITECTURE, MEMORY TIERS & EXECUTION CLASSES

| Module | Responsibility | Host memory tier |
| :--- | :--- | :--- |
| `sysdev::daemon` | manifests, control-plane client, reload linter, chaos drain | rendered text `$tier2_dram`; sockets via `$std::net` |
| `sysdev::kernel` | UKI/ISO packer, QEMU harness, page-table audit, cap graph, Lockdep, symbolizer | physical-memory dumps mmap-ed from `$tier5_storage`; lock graph `$tier2_dram` |
| `sysdev::engine` | disassembler, CFG exporter, JIT/IC tracer, record-replay, tick profiler | trace ring buffers `$tier0_cache`-aligned in `$tier2_dram`, spilled to `$tier5_storage` |
| `sysdev::driver` | MMIO tracer, DMA/IOMMU verifier, virtual devices, fuzzers | emulated BAR backing `$tier2_dram`; corpus on `$tier5_storage` |

Guest memories (VM RAM, emulated BARs) are **not** host `$vmem` tiers; they are ordinary `$tier2_dram` allocations owned by the emulator and zero-filled at creation. The `$vmem` tiers of the *traced* program (`$tier0_cache` .. `$tier5_storage`) are recorded as an attribute on trace records where the engine exposes them (Section 4.1).

## 1.1 Execution class of every API group

| API group | Class | Notes |
| :--- | :--- | :--- |
| `ServiceManifestGen::emit_*`, `PageTableAuditor::audit_root_table` (dump already loaded), `CapTreeVerifier`, `LockdepAnalyzer::analyze`, `EngineDevInspector::disassemble_bytecode/export_*`, `format_bitfield_changes`, `DmaIommuVerifier::verify_sg_ring` | `COMPUTE` | pure over supplied buffers |
| `DaemonControlInspector::connect/query/reload/chaos`, `KernelImagePacker::build_*` (file I/O), `KernelTestHarness::*`, `symbolize_kdump_backtrace`, `DeterministicRecordReplay::*`, `capture_jit_trace` | `ASYNC` | sockets, child processes, files |
| `VirtPciEmulator::new/simulate_bar_write/inject_msix_interrupt` | `COMPUTE` | in-process model, deterministic |
| `VirtPciEmulator::run_surprise_hot_unplug_suite/fuzz_ioctl_and_rings` | `ASYNC` | drive the driver under test |
| `MmioTraceLogger::attach_bar/snapshot_diff` | `COMPUTE` (record path lock-free) | trace write is the SYNC-GATE slot commit |
| durable file writes of generated artefacts | `SYNC-GATE` (strict durability fence) | the only gates in this library |

---

# 2. DAEMON DEVELOPMENT TOOLS ($std::devtools::sysdev::daemon)

```vetra
$enum: ServiceType { Simple, Exec, Forking, Oneshot, Notify, Idle }
$enum: RestartPolicy { No, OnFailure, OnAbnormal, OnWatchdog, Always }

$struct: DaemonManifestSpec {
    string service_name;
    string exec_binary;
    $list<string> args;
    string user_account;
    bool protect_system_strict;
    bool memory_deny_write_execute; # Enforces W^X under systemd/seccomp
    u32 watchdog_sec;
    $list<string> allowed_syscalls; # Emits seccomp-bpf allowlist
    ServiceType service_type <- ServiceType::Notify;      # Notify: daemon calls sd_notify(READY=1) via $std::daemon
    RestartPolicy restart <- RestartPolicy::OnFailure;
    u32 restart_sec <- 2u32;
    $list<string> capabilities;                           # CAP_NET_BIND_SERVICE ... emitted as Ambient + Bounding set
    $list<string> read_write_paths;                       # ReadWritePaths= / landlock RW rules
    $list<string> read_only_paths;
    bool private_tmp <- true;
    bool no_new_privileges <- true;
    $list<string> address_families;                       # RestrictAddressFamilies: AF_UNIX AF_INET AF_INET6
    Option[u64] memory_max_bytes;                         # MemoryMax=
    Option[u32] tasks_max;                                # TasksMax=
    Option[u32] cpu_quota_percent;                        # CPUQuota=
    Option[string] socket_activation;                     # emits .socket unit: "0.0.0.0:8080"
    $map<string, string> environment;
}

$struct: DaemonHealthSnapshot {
    u64 pid;
    u64 uptime_ms;
    u64 rss_bytes;
    u32 open_fds;
    u64 watchdog_last_ping_ms;
    bool reload_pending;
    u32 threads;
    u64 routines_live;                  # live $routine count from the runtime
    u64 pending_handles;                # outstanding $handle (leak indicator)
    $map<string, u64> custom_counters;
}

$class: "ServiceManifestGen" {
    $fn:"emit_systemd_unit"(DaemonManifestSpec spec) -> string;
    $fn:"emit_systemd_socket"(DaemonManifestSpec spec) -> Option[string];
    $fn:"emit_launchd_plist"(DaemonManifestSpec spec) -> string;
    $fn:"emit_windows_scm_xml"(DaemonManifestSpec spec) -> string;
    $fn:"emit_seccomp_bpf_filter"(DaemonManifestSpec spec) -> $list<u8>;
    $fn:"emit_landlock_ruleset"(&DaemonManifestSpec spec) -> $list<LandlockRule>;
    $fn:"lint"(&DaemonManifestSpec spec) -> $list<Diagnostic>;               # security-posture linter (see below)
}

$struct: LandlockRule { string path; $list<string> access; }              # "read_file" | "write_file" | "read_dir" | "make_reg" | "execute" ...

$class: "DaemonControlInspector" {
    $fn:"connect_control_socket"(string socket_path) -> $handle[Result[DaemonControlInspector, SysdevError]];
    $fn:"dry_run_config_reload"(&mut self, string new_config_path) -> $handle[Result[void, $list<Diagnostic>]];
    $fn:"query_health"(&mut self) -> $handle[Result[DaemonHealthSnapshot, SysdevError]];
    $fn:"send_signal_equivalent"(&mut self, string name) -> $handle[Result[void, SysdevError]];     # "reload" | "rotate-logs" | "dump-state"
    $fn:"chaos_test_graceful_drain"(&mut self, u32 inflight_requests, u64 max_drain_ms) -> $handle[Result[float64, SysdevError]];
    $fn:"chaos_test_watchdog"(&mut self, u64 stall_ms) -> $handle[Result[bool, SysdevError]];       # starves the watchdog; asserts the supervisor restarts the daemon
}
```

**Generation rules (normative)**: `emit_systemd_unit` always emits `NoNewPrivileges=yes`, `ProtectSystem=strict` (when `protect_system_strict`), `ProtectHome=yes`, `PrivateDevices=yes`, `PrivateTmp=yes`, `ProtectKernelTunables/Modules/ControlGroups=yes`, `LockPersonality=yes`, `RestrictNamespaces=yes`, `RestrictRealtime=yes`, `SystemCallArchitectures=native`, `MemoryDenyWriteExecute=yes` (when `memory_deny_write_execute` - **incompatible with a JIT**: `lint` warns `W_SYSDEV_MDWE_JIT` if the binary links `$std::engine::jit`), `CapabilityBoundingSet=`/`AmbientCapabilities=` from `capabilities`, `SystemCallFilter=@system-service` plus the explicit allow-list, `Type=notify` + `NotifyAccess=main` + `WatchdogSec=` (the runtime pings at `WatchdogSec/2`), `Restart=`, and `RuntimeDirectory=<service>` for the control socket. The seccomp BPF output (`sock_fprog`) is architecture-checked first (`seccomp_data.arch` must equal `AUDIT_ARCH_X86_64`/`AUDIT_ARCH_AARCH64`), then the syscall allow-list ordered by call frequency so `read`, `write`, `epoll_wait`, `futex` match within the first 4 instructions; default action `SECCOMP_RET_ERRNO(EPERM)` (or `KILL_PROCESS` when `strict`). `launchd` output maps `watchdog_sec` to `ExitTimeOut`/`KeepAlive`, `windows_scm_xml` emits a service definition with `failure actions` for restart policy and `SERVICE_SID_TYPE_UNRESTRICTED`. `lint` flags: running as root, empty `allowed_syscalls` with seccomp requested, writable paths outside `read_write_paths`, `memory_deny_write_execute == false`, missing watchdog for `Type=Notify`, `AF_NETLINK` without a capability, and `ExecStart` pointing to a world-writable path.

**Control plane contract**: the inspector speaks the `$std::daemon` control protocol (length-prefixed `$std::serde` frames over a Unix socket / named pipe, peer credentials checked via `SO_PEERCRED`; only the daemon's own uid or root may connect). `dry_run_config_reload` sends `Reload(dry_run=true)`: the daemon parses and validates the new config, returns diagnostics, and **does not swap** the live configuration. `chaos_test_graceful_drain` opens `inflight_requests` synthetic requests, requests drain, and returns the observed drain time in ms (equal to `max_drain_ms` when the drain did not finish in time, which the test must treat as failure); dropped requests are reported in `DaemonHealthSnapshot.custom_counters["dropped_requests"]`.

---

# 3. KERNEL DEVELOPMENT TOOLS ($std::devtools::sysdev::kernel)

## 3.1 Bootable UKI/ISO Packer, QEMU Test Runner & Page-Table Auditor

```vetra
$struct: KernelUkiImage { string uki_path; string cmdline; u64 image_bytes; $list<string> sections; Option[string] signature_algo; }

$enum: BootFirmware { Bios, Uefi, Both }

$class: "KernelImagePacker" {
    $fn:"build_uki"(string kernel_elf, string initrd_cpio, string cmdline) -> $handle[Result[KernelUkiImage, SysdevError]];
    $fn:"build_uki_signed"(string kernel_elf, string initrd_cpio, string cmdline, string secure_boot_key_pem, string cert_pem) -> $handle[Result[KernelUkiImage, SysdevError]];
    $fn:"build_multiboot2_iso"(string kernel_elf, string limine_cfg, string out_iso_path) -> $handle[Result[string, SysdevError]];
    $fn:"build_disk_image"(string kernel_elf, BootFirmware fw, u64 size_bytes, string out_img_path) -> $handle[Result[string, SysdevError]];   # GPT + ESP FAT32
    $fn:"validate_multiboot2_header"(string kernel_elf) -> Result[(), SysdevError];                              # COMPUTE: magic 0xE85250D6, checksum, tag alignment
}
```

A **UKI** (Unified Kernel Image) is a PE/COFF binary with the `systemd-stub` and the sections `.osrel`, `.cmdline`, `.linux`, `.initrd`, optional `.uname`, `.splash`, `.dtb`, `.pcrsig`; `build_uki` lays them out 4 KiB-aligned and, for `build_uki_signed`, signs the PE with an Authenticode signature (SHA-256, RSA-2048+) for UEFI Secure Boot. `build_multiboot2_iso` requires the Multiboot2 header (`magic 0xE85250D6`, architecture `0` = i386 / `4` = MIPS, header length, `checksum = -(magic + arch + length)`, tag list ending with the end tag) within the first 32 KiB and 8-byte aligned; the image is mastered as a hybrid BIOS/UEFI Limine ISO (`xorriso` semantics, El Torito + GPT). Invalid headers return `ERR_SYSDEV_KERNEL_IMAGE_INVALID(reason)`.

```vetra
$struct: PageTableAuditIssue {
    u64 virtual_addr;
    u64 physical_addr;
    string issue_kind; # "WRITABLE_AND_EXECUTABLE_WX", "USER_KERNEL_LEAK", "HUGE_PAGE_MISALIGNED"
    u32 level;                  # table level at which the offence was found (4 = PML4 ... 1 = PTE)
    u64 raw_entry;              # the offending descriptor
}

$enum: PageTableFormat { X86_64_Pml4, X86_64_Pml5, RiscV_Sv39, RiscV_Sv48, RiscV_Sv57, AArch64_4K_48bit, AArch64_16K_48bit }

$class: "PageTableAuditor" {
    # Walks x86_64 PML4/PML5, RISC-V Sv39/Sv48/Sv57 or AArch64 stage-1 root tables verifying W^X, NX, and supervisor boundaries
    $fn:"audit_root_table"(u64 cr3_or_satp, string phys_mem_dump_path) -> $list<PageTableAuditIssue>;
    $fn:"audit_with"(PageTableFormat fmt, u64 root, &$buf[u8] phys_dump, u64 dump_base, &AuditPolicy policy) -> Result[$list<PageTableAuditIssue>, SysdevError];
    $fn:"dump_mappings"(PageTableFormat fmt, u64 root, &$buf[u8] phys_dump, u64 dump_base) -> Result[$list<MappingRecord>, SysdevError];
}

$struct: AuditPolicy { bool forbid_wx <- true; bool forbid_user_in_kernel_half <- true; bool require_nx_on_data <- true; bool check_smap_smep_bits <- true; bool require_guard_pages <- true; }
$struct: MappingRecord { u64 vaddr; u64 paddr; u64 size; bool r; bool w; bool x; bool user; bool global; u8 mem_type; }
```

Audit rules per format: **x86-64** leaf PTE with `W=1` and `NX=0` -> `WX`; `U/S=1` entries at or above `0xFFFF_8000_0000_0000` (and at intermediate levels, since an intermediate U/S=0 hides a leaf's U/S=1 but an intermediate U/S=1 does not make the leaf supervisor) -> `USER_KERNEL_LEAK`; PS=1 entries whose physical address is not 2 MiB/1 GiB aligned -> `HUGE_PAGE_MISALIGNED`; reserved bits set in any entry (above `MAXPHYADDR`) -> `RESERVED_BITS`; missing guard (non-present) page below each kernel stack -> `NO_GUARD_PAGE`. **RISC-V** `Sv48`: `R=W=X=0` marks a pointer, leaf with `W=1, R=0` is reserved (illegal), `W&X` -> `WX`, `U=1` mappings executable by supervisor with `SUM`/`SUM+MXR` policies noted, `A`/`D` bits must be preset when the hardware does not manage them (Svadu absent). **AArch64**: `UXN=0 && PXN=0 && AP[2]=0` -> `WX`; `AP[1]=1` (EL0 accessible) in a TTBR1 (kernel) tree -> `USER_KERNEL_LEAK`; `Contiguous` hint with non-aligned run -> `HUGE_PAGE_MISALIGNED`; BTI/GP bit mismatches reported under `check_smap_smep_bits`. A leaf failure surfaces as `ERR_SYSDEV_PAGE_TABLE_WX_VIOLATION(vaddr)` when used as a CI gate (`assert_clean`).

```vetra
$class: "CapTreeVerifier" {
    # Audits $std::kernel::cap derivation trees for ambient-authority leaks or Grant escalations
    $fn:"verify_no_privilege_escalation"(string cap_graph_snapshot) -> $list<Diagnostic>;
    $fn:"verify_attenuation_only"(&CapGraph g) -> Result[void, SysdevError];            # every child rights subset-of parent rights
    $fn:"find_ambient_authority"(&CapGraph g) -> $list<string>;                         # objects reachable without a capability path
    $fn:"revocation_closure"(&CapGraph g, u64 root_cap_id) -> $list<u64>;               # what revoke(root) must invalidate
}
$struct: CapGraph { $list<CapNode> nodes; $list<(u64, u64)> derive_edges; }
$struct: CapNode { u64 id; u64 object; u32 rights; u32 badge; u32 depth; bool revoked; }
```

## 3.2 Lockdep Deadlock Cycle Detector, IRQ Latency, `ftrace`/eBPF & kdump Symbolizer

```vetra
$struct: LockCycleEdge { string held_lock; string acquired_lock; string source_location; }

$struct: LockdepReport {
    u32 lock_classes_observed;
    u32 cycle_count;
    $list<LockCycleEdge> cycles;
    u64 max_irq_off_ns;
    $list<u64> irq_latency_histogram_us;
    $list<LockUsageViolation> usage_violations;
}

$enum: LockUsageKind { IrqSafe, IrqUnsafe, SoftirqSafe, SoftirqUnsafe, ReadRecursion }
$struct: LockUsageViolation { string lock_class; LockUsageKind kind; string detail; }

$class: "LockdepAnalyzer" {
    $fn:"analyze"(&$list<LockEvent> events) -> LockdepReport;                          # COMPUTE: class graph, cycle search (Tarjan SCC), IRQ-context rules
}
$struct: LockEvent { u64 ts_ns; u32 cpu; string lock_class; bool acquire; bool irq_enabled; bool in_irq; string loc; }

$class: "KernelTestHarness" {
    $fn:"spawn_qemu_x86_64"(KernelUkiImage img, u32 memory_mb) -> $handle[Result[KernelTestHarness, SysdevError]];
    $fn:"spawn_qemu_aarch64"(string kernel_elf, u32 memory_mb) -> $handle[Result[KernelTestHarness, SysdevError]];
    $fn:"spawn_qemu_riscv64"(string kernel_elf, u32 memory_mb) -> $handle[Result[KernelTestHarness, SysdevError]];
    $fn:"spawn_with"(&QemuConfig cfg) -> $handle[Result[KernelTestHarness, SysdevError]];
    $fn:"run_until_marker"(&mut self, string serial_pass_marker, u64 timeout_ms) -> $handle[Result[LockdepReport, SysdevError]];
    $fn:"attach_ebpf_probe"(&mut self, string kprobe_symbol) -> $handle[Result[void, SysdevError]];
    $fn:"attach_gdb"(&mut self, u16 port) -> $handle[Result[void, SysdevError]];
    $fn:"read_phys_mem"(&mut self, u64 paddr, u64 len) -> $handle[Result[$buf[u8], SysdevError]];         # QMP pmemsave / gdb stub; feeds PageTableAuditor
    $fn:"snapshot"(&mut self, string name) -> $handle[Result[void, SysdevError]];                          # savevm / loadvm for fast repeated runs
    $fn:"restore"(&mut self, string name) -> $handle[Result[void, SysdevError]];
    $fn:"inject_nmi"(&mut self) -> $handle[Result[void, SysdevError]];
    $fn:"shutdown"(self) -> $handle[Result[i32, SysdevError]];                                             # decodes isa-debug-exit (exit = (code << 1) | 1)
    $fn:"symbolize_kdump_backtrace"(string kernel_elf_with_dwarf, $list<u64> return_addrs) -> $handle[Result[$list<SourceSpan>, SysdevError]];
}

$struct: QemuConfig {
    string arch;                 # "x86_64" | "aarch64" | "riscv64"
    string machine;              # "q35" | "virt" | "microvm"
    u32 memory_mb; u32 cpus <- 1u32;
    string kernel_elf_or_uki;
    Option[string] initrd;
    bool kvm <- true;            # falls back to TCG when /dev/kvm is unavailable
    bool gdb_stub <- false;
    bool deterministic <- false; # -icount shift=auto,sleep=off -rtc clock=vm: reproducible timing
    $list<string> extra_args;
    bool isa_debug_exit <- true; # port 0xf4 / semihosting exit code
}
```

`run_until_marker` reads the guest serial (`-serial stdio`/pty), returns when `serial_pass_marker` is seen (`ERR_SYSDEV_QEMU_MARKER_TIMEOUT(ms)` after the timeout, `ERR_SYSDEV_QEMU_SPAWN_FAILED(reason)` if the child never starts). Lockdep events are emitted by the instrumented kernel over a dedicated virtio-console channel (so serial noise cannot corrupt them). **Lockdep rules** (mirroring Linux `lockdep`): locks are grouped into *classes* by acquisition site; every acquire adds edges `held -> acquired`; a cycle in the class graph (SCC with > 1 node or self-loop for non-recursive locks) is a potential deadlock even if it never fired (`ERR_SYSDEV_LOCKDEP_CYCLE_DETECTED(n)`); a class taken with IRQs enabled and also from IRQ context is an IRQ-inversion deadlock candidate; `ReadRecursion` flags a recursive read lock behind a pending writer. `max_irq_off_ns` and the log2 `irq_latency_histogram_us` (buckets 1,2,4,...,1024 us) come from `cli/sti`-edge tracing. eBPF: `attach_ebpf_probe` loads a verified kprobe program that counts hits and returns stack IDs; ftrace function/graph tracing is read from `trace_pipe`. The symbolizer maps return addresses through DWARF `.debug_line`/`.debug_info` (inlined frames expanded innermost first, KASLR slide applied from the supplied `kernel_base`).

---

# 4. ENGINE DEVELOPMENT TOOLS ($std::devtools::sysdev::engine)

## 4.1 Bytecode Disassembler, SSA IR / CFG Exporter & JIT / Deopt Tracer

```vetra
$struct: JitTraceEvent {
    u64 timestamp_ns;
    string fn_name;
    u32 tier;            # 0=Interpreter, 1=BaselineJIT, 2=OptimizingSSA
    string event_kind;   # "CompileDone", "IcMonomorphicHit", "IcMegamorphic", "OsrEnter", "DeoptBailout"
    Option[string] bailout_reason;
    Option[u64] code_size_bytes;
    Option[u64] compile_time_us;
}

$enum: CfgFormat { Dot, Mermaid, Json }
$enum: IrStage { Bytecode, SsaBuild, SsaOptimized, Lir, MachineCode }

$class: "EngineDevInspector" {
    $fn:"disassemble_bytecode"($list<u8> chunk, bool annotate_stack_depth) -> string;
    $fn:"assemble"(&string text) -> Result[$list<u8>, SysdevError];                      # COMPUTE: ERR_SYSDEV_BYTECODE_INVALID(line)
    $fn:"export_ssa_cfg_mermaid"(string fn_symbol) -> string;
    $fn:"export_cfg"(string fn_symbol, IrStage stage, CfgFormat fmt) -> string;
    $fn:"dump_ir"(string fn_symbol, IrStage stage) -> string;
    $fn:"capture_jit_trace"(u64 duration_ms) -> $handle[Result[$list<JitTraceEvent>, SysdevError]];
    $fn:"explain_deopt"(&JitTraceEvent ev) -> string;                                    # maps bailout_reason to guard + source span
    $fn:"audit_frame_tick_budget"(float64 target_hz, $list<string> system_names) -> $list<Diagnostic>;
    $fn:"profile_ecs_systems"(u64 frames) -> $handle[Result[$list<SystemTiming>, SysdevError]];
}

$struct: SystemTiming { string system; float64 mean_us; float64 p99_us; float64 budget_us; bool over_budget; }
```

Tier semantics match [`std-engine-library.md`](../systems/std-engine-library.md) (`Tier0Interpreter`, `Tier1BaselineJit`, `Tier2OptimizingJit`). `IcMegamorphic` is emitted when an inline-cache site exceeds 4 distinct shapes; `DeoptBailout.bailout_reason` is one of `type_guard`, `shape_guard`, `bounds_check`, `overflow`, `unreachable`, `osr_exit`, `invalidated_dependency`. `export_cfg` numbers basic blocks in reverse post-order, emits phi nodes inline, and labels edges (`T`/`F`/`exc`) so the output is stable across runs and diff-able. `audit_frame_tick_budget(60.0, systems)` computes the frame budget `1e6 / hz` us and reports each system whose p99 exceeds its share.

```vetra
$class: "DeterministicRecordReplay" {
    $fn:"begin_recording"(string trace_out_path) -> $handle[Result[DeterministicRecordReplay, SysdevError]];
    $fn:"stop_recording"(&mut self) -> $handle[Result[TraceSummary, SysdevError]];
    $fn:"replay_and_verify_identical"(string trace_in_path) -> $handle[Result[bool, SysdevError]];
    $fn:"replay_until"(string trace_in_path, u64 seq) -> $handle[Result[ReplayState, SysdevError]];   # time-travel: stop at event #seq
    $fn:"minimize"(string trace_in_path, string out_path) -> $handle[Result[u64, SysdevError]];       # delta-debug a failing recording
}
$struct: TraceSummary { u64 events; u64 bytes; u64 syscalls; u64 nondeterministic_reads; float64 compression_ratio; }
$struct: ReplayState { u64 seq; u64 pc; $map<string, u64> registers; }
```

The recorder captures every source of non-determinism: `RDTSC`/`CNTVCT`, `CPUID` results, PRNG seeds, syscall results and the bytes written into user memory by the kernel, signal delivery points (as retired-instruction counts), thread scheduling decisions (the recorder serialises to one logical core, like `rr`), and `$intr`/`$intr_cycle` completions. Traces are delta+LZ4 compressed (typical 8-20x).

---

# 5. DRIVER DEVELOPMENT TOOLS ($std::devtools::sysdev::driver)

## 5.1 MMIO Register Diff Tracer, DMA/IOMMU Verifier & Virtual Device Emulator

```vetra
$struct: MmioTraceRecord {
    u64 seq;
    u64 phys_addr;
    bool is_write;
    u8 width_bytes; # 1, 2, 4, 8
    u64 value_before;
    u64 value_after;
    u64 timestamp_ns;
    u32 cpu;
    Option[u64] caller_pc;
}

$class: "MmioTraceLogger" {
    $fn:"attach_bar"(u32 bar_index, u64 bar_base, u64 size_bytes) -> MmioTraceLogger;
    $fn:"snapshot_diff"(&self) -> $list<MmioTraceRecord>;
    $fn:"format_bitfield_changes"($list<MmioTraceRecord> records, string svd_or_regmap_json) -> string;
    $fn:"set_filter"(&mut self, u64 lo, u64 hi, bool reads, bool writes) -> void;
    $fn:"export_chrome_trace"(&self) -> string;                                          # JSON for Perfetto/chrome://tracing
    $fn:"overflowed"(&self) -> u64;                                                      # dropped records (ring full)
}

$class: "DmaIommuVerifier" {
    $fn:"verify_sg_ring"(u64 descriptor_ring_phys, u32 entries, u64 iova_window_base, u64 iova_window_len) -> $list<Diagnostic>;
    $fn:"verify_descriptor_alignment"(&$list<DmaDescriptor> ring, u32 required_align) -> $list<Diagnostic>;
    $fn:"check_stale_mappings"(&$list<IovaMapping> live, &$list<DmaDescriptor> in_flight) -> $list<Diagnostic>;     # use-after-unmap
}
$struct: DmaDescriptor { u64 addr; u32 len; u32 flags; bool owned_by_device; }
$struct: IovaMapping { u64 iova; u64 phys; u64 len; bool read; bool write; }
```

`verify_sg_ring` checks that each descriptor's `[addr, addr+len)` lies inside the IOVA window, does not wrap `u64`, respects the device's DMA mask (32/40/48 bits), is aligned per the descriptor ring rules (e.g. 64 B for NVMe PRP lists, 16 B for virtio descriptors), does not cross a 4 GiB boundary when the device cannot, and that no descriptor writes to a read-only mapping; violations are `ERR_SYSDEV_IOMMU_BOUNDS_VIOLATION(iova)` (also raised by the compliance FSM). The `MmioTraceLogger` records writes in a lock-free per-CPU ring; drops are counted, never silent (`MMIO_TRACE_OVERFLOW(n)` when `overflowed() > 0` is promoted to an error by the test harness).

```vetra
$struct: VirtPciConfig {
    u16 vendor_id; u16 device_id; u8 class_code; u8 subclass; u8 prog_if; u8 revision;
    $list<u32> bar_sizes;               # power-of-two; bit 0 of the BAR encodes IO vs MEM
    u16 msix_table_size <- 0u16;        # 0 = no MSI-X capability
    bool pcie_cap <- true;
    bool aer_cap <- false;              # advanced error reporting capability
}

$class: "VirtPciEmulator" {
    $fn:"new"(u16 vendor_id, u16 device_id, u32 bar0_size) -> VirtPciEmulator;
    $fn:"with_config"(VirtPciConfig cfg) -> VirtPciEmulator;
    $fn:"simulate_bar_write"(&mut self, u64 offset, u32 val) -> void;
    $fn:"simulate_bar_read"(&mut self, u64 offset) -> u32;
    $fn:"config_read"(&self, u16 offset, u8 width) -> u32;
    $fn:"config_write"(&mut self, u16 offset, u32 val, u8 width) -> void;
    $fn:"inject_msix_interrupt"(&mut self, u16 vector_idx) -> void;
    $fn:"inject_aer_error"(&mut self, string kind) -> void;                              # "correctable" | "uncorrectable_nonfatal" | "fatal"
    $fn:"run_surprise_hot_unplug_suite"(&mut self) -> $handle[Result[bool, $list<Diagnostic>]];
    $fn:"fuzz_ioctl_and_rings"(&mut self, u64 iterations, u64 seed) -> $handle[Result[u64, Diagnostic]];
    $fn:"fuzz_with"(&mut self, &FuzzConfig cfg) -> $handle[Result[FuzzReport, SysdevError]];
}

$struct: FuzzConfig { u64 iterations; u64 seed; string corpus_dir; bool coverage_guided <- true; u32 max_input_bytes <- 4096u32; $list<string> mutators; u64 timeout_per_case_ms <- 1000u64; }
$struct: FuzzReport { u64 cases_run; u64 new_coverage_edges; u64 crashes; $list<(u64, string)> crash_seeds; }

$class: "MockNvmeQueue" {
    $fn:"new"(u16 qid, u16 depth) -> MockNvmeQueue;
    $fn:"submit"(&mut self, &$buf[u8] sqe_64b) -> Result[u16, SysdevError];              # returns CID
    $fn:"complete"(&mut self, u16 cid, u16 status) -> void;                              # writes CQE, flips phase tag, raises MSI-X
    $fn:"doorbell_writes"(&self) -> $list<(u64, u32)>;
}

$class: "MockUsbEndpoint" {
    $fn:"new"(u8 address, string kind, u16 max_packet) -> MockUsbEndpoint;               # kind: "bulk" | "interrupt" | "isoch" | "control"
    $fn:"queue_in"(&mut self, &$buf[u8] data) -> void;
    $fn:"take_out"(&mut self) -> Option[$buf[u8]];
    $fn:"inject_stall"(&mut self) -> void;
}
```

Emulator contract: config space follows PCIe 4.0 (256-byte header + capabilities list: PM, MSI, MSI-X, PCIe; extended capabilities from `0x100` incl. AER); BAR sizing works via the all-ones write protocol; MSI-X table entries (`addr`, `data`, `vector control` mask bit) are honoured, a masked vector sets the PBA pending bit; `run_surprise_hot_unplug_suite` switches all BAR reads to `0xFFFF_FFFF` mid-DMA and asserts the driver detects it (`PCI_POSSIBLE_ERROR` idiom), stops submitting descriptors, releases DMA mappings and exits without a kernel panic. `fuzz_*` is deterministic given `seed` (xoshiro256++ stream; the exact `seed` is in the crash report so `ERR_SYSDEV_FUZZER_CRASH_FOUND(seed)` reproduces bit-identically). Coverage feedback uses the compiler's edge counters (the driver under test is built with the edge-coverage instrumentation profile of `vetra test`, see [`testing-and-benchmarking.md`](../../engines/testing-and-benchmarking.md)); the corpus is minimised with greedy set cover on edges.

## 5.2 Hardware/Driver Compliance Verification FSM

```vetra
$struct: $state_drv_verify_bind       { u16 vendor_id; u16 device_id; }
$struct: $state_drv_verify_dma_iommu  { u32 sg_entries_checked; u32 out_of_bounds_hits; }
$struct: $state_drv_verify_fuzz_ioctl { u64 corpus_cases_run; u32 panics_triggered; }
$struct: $state_drv_verify_hot_unplug { bool surprise_removal_clean; }
$struct: $state_drv_verify_passed     { float64 coverage_pct; }
$struct: $state_drv_verify_iommu_fault {
    u64 offending_iova_addr;
    u16 pcie_requester_bdf;
    string fault_reason;
}

$stmac: ($name <- "sysdev_driver_compliance_fsm"; $model <- finite-state-machines) {
    $states: [
        $struct:$state_drv_verify_bind, $struct:$state_drv_verify_dma_iommu,
        $struct:$state_drv_verify_fuzz_ioctl, $struct:$state_drv_verify_hot_unplug,
        $struct:$state_drv_verify_passed, $struct:$state_drv_verify_iommu_fault
    ];
    $init: $struct:$state_drv_verify_bind;
    $transition: (from: $state_drv_verify_bind,       to: $state_drv_verify_dma_iommu,   on: bar_mapped);
    $transition: (from: $state_drv_verify_dma_iommu,  to: $state_drv_verify_fuzz_ioctl,  on: dma_clean,  if: $state_drv_verify_dma_iommu.out_of_bounds_hits === 0u);
    $transition: (from: $state_drv_verify_dma_iommu,  to: $state_drv_verify_iommu_fault, on: iommu_fault_seen, if: $state_drv_verify_dma_iommu.out_of_bounds_hits > 0u);
    $transition: (from: $state_drv_verify_fuzz_ioctl, to: $state_drv_verify_hot_unplug,  on: fuzz_clean, if: $state_drv_verify_fuzz_ioctl.panics_triggered === 0u);
    $transition: (from: $state_drv_verify_hot_unplug, to: $state_drv_verify_passed,      on: unplug_ok,  if: $state_drv_verify_hot_unplug.surprise_removal_clean === true);
    $transition: (from: $state_drv_verify_iommu_fault, to: $state_drv_verify_bind,       on: retry_after_fix);
}
```

`$state_drv_verify_iommu_fault` is a recoverable parking state (the test report keeps `fault_reason` and the requester BDF - bus/device/function - decoded from the IOMMU fault record: Intel VT-d fault reason codes 1..0x2F, ARM SMMU `FSR`/`STE`/`CD` faults); fixing the driver and re-running takes `retry_after_fix` back to `bind`. All guards read the fields of the *current* state struct only.

---

# 6. UNIFIED `$export` MANIFEST

```vetra
$export: {
    ServiceType, RestartPolicy, DaemonManifestSpec, DaemonHealthSnapshot, ServiceManifestGen, LandlockRule,
    DaemonControlInspector, BootFirmware, KernelUkiImage, KernelImagePacker,
    PageTableFormat, AuditPolicy, MappingRecord, PageTableAuditIssue, PageTableAuditor,
    CapGraph, CapNode, CapTreeVerifier,
    LockEvent, LockUsageKind, LockUsageViolation, LockCycleEdge, LockdepReport, LockdepAnalyzer,
    QemuConfig, KernelTestHarness,
    CfgFormat, IrStage, JitTraceEvent, SystemTiming, EngineDevInspector,
    TraceSummary, ReplayState, DeterministicRecordReplay,
    MmioTraceRecord, MmioTraceLogger, DmaDescriptor, IovaMapping, DmaIommuVerifier,
    VirtPciConfig, FuzzConfig, FuzzReport, VirtPciEmulator, MockNvmeQueue, MockUsbEndpoint,
    sysdev_driver_compliance_fsm,
    $state_drv_verify_bind, $state_drv_verify_dma_iommu,
    $state_drv_verify_fuzz_ioctl, $state_drv_verify_hot_unplug,
    $state_drv_verify_passed, $state_drv_verify_iommu_fault
};
```

---

# 7. TYPED ERROR MODEL (`SysdevError`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `SysdevError` -> `@error_band("E10560..E10579")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E10560..E10579")
$enum: SysdevError : u16 {
    ERR_SYSDEV_CONTROL_SOCKET_UNREACHABLE(string),   # 10560
    ERR_SYSDEV_CONFIG_DRY_RUN_FAILED(u32),           # 10561: Diagnostic count
    ERR_SYSDEV_QEMU_SPAWN_FAILED(string),            # 10562
    ERR_SYSDEV_QEMU_MARKER_TIMEOUT(u64),             # 10563: ms waited
    ERR_SYSDEV_LOCKDEP_CYCLE_DETECTED(u32),          # 10564: cycle count
    ERR_SYSDEV_PAGE_TABLE_WX_VIOLATION(u64),         # 10565: virtual address
    ERR_SYSDEV_IOMMU_BOUNDS_VIOLATION(u64),          # 10566: offending IOVA
    ERR_SYSDEV_RECORD_REPLAY_DIVERGED(u64),          # 10567: sequence number of divergence
    ERR_SYSDEV_FUZZER_CRASH_FOUND(u64),              # 10568: seed / iteration that triggered the crash
    ERR_SYSDEV_MANIFEST_INVALID(string),             # 10569: field + reason
    ERR_SYSDEV_CAP_ESCALATION_DETECTED(string),      # 10570: capability path
    ERR_SYSDEV_KERNEL_IMAGE_INVALID(string),         # 10571
    ERR_SYSDEV_SYMBOLIZE_FAILED(string),             # 10572
    ERR_SYSDEV_BYTECODE_INVALID(u32),                # 10573: line or byte offset
    ERR_SYSDEV_JIT_TRACE_UNAVAILABLE = 10574,        # runtime built without tracing support
    ERR_SYSDEV_FRAME_BUDGET_EXCEEDED(string),        # 10575: system name
    ERR_SYSDEV_MMIO_TRACE_OVERFLOW(u64),             # 10576: dropped records
    ERR_SYSDEV_EMULATOR_UNSUPPORTED(string),         # 10577: capability the emulator lacks
    ERR_SYSDEV_HOTPLUG_NOT_CLEAN(string),            # 10578
    ERR_SYSDEV_BACKEND_UNAVAILABLE(string)           # 10579: qemu/bochs/dtc/xorriso not found (band is now fully allocated)
}

$fn:"sysdev_error_message"(SysdevError err) -> string;
$fn:"sysdev_error_is_retryable"(SysdevError err) -> bool;      # QEMU_MARKER_TIMEOUT, CONTROL_SOCKET_UNREACHABLE
```

Rename table from round one: `ErrControlSocketUnreachable` -> `ERR_SYSDEV_CONTROL_SOCKET_UNREACHABLE`, `ErrConfigDryRunFailed` -> `ERR_SYSDEV_CONFIG_DRY_RUN_FAILED`, `ErrQemuSpawnFailed` -> `ERR_SYSDEV_QEMU_SPAWN_FAILED`, `ErrQemuMarkerTimeout` -> `ERR_SYSDEV_QEMU_MARKER_TIMEOUT`, `ErrLockdepCycleDetected` -> `ERR_SYSDEV_LOCKDEP_CYCLE_DETECTED`, `ErrPageTableWxViolation` -> `ERR_SYSDEV_PAGE_TABLE_WX_VIOLATION`, `ErrIommuBoundsViolation` -> `ERR_SYSDEV_IOMMU_BOUNDS_VIOLATION`, `ErrRecordReplayDiverged` -> `ERR_SYSDEV_RECORD_REPLAY_DIVERGED`, `ErrFuzzerCrashFound` -> `ERR_SYSDEV_FUZZER_CRASH_FOUND` (deprecated aliases for one release). Registry (§8.12) count: 20 of 20 slots.

**Edge cases**
- `PageTableAuditor.audit_root_table` flags any leaf PTE with both `Writable` and `Execute` (`!NX`) bits set, or any `UserAccessible` mapping in kernel half (`>= 0xFFFF_8000_0000_0000` on x86_64), even on intermediate directory entries.
- `DeterministicRecordReplay.replay_and_verify_identical` intercepts `RDTSC`, PRNG, and syscall results; any non-deterministic branch or divergent memory write halts immediately with `ERR_SYSDEV_RECORD_REPLAY_DIVERGED(seq)`.
- `VirtPciEmulator.run_surprise_hot_unplug_suite` switches all BAR reads to `0xFFFF_FFFF` mid-DMA and asserts the driver stops submitting descriptors and exits cleanly without kernel panic.
- `KernelTestHarness.spawn_qemu_x86_64` on a host without `/dev/kvm` silently uses TCG and records `accel = "tcg"` in the harness metadata; tests that assert on timing must check it (TCG timing is not representative; use `deterministic <- true` for reproducibility instead).
- `ServiceManifestGen.emit_systemd_unit` with `memory_deny_write_execute == true` for a binary that uses the JIT yields a unit that would crash at first compile; the linter blocks it rather than emitting a broken unit.
- Panics inside a generated fuzz target are caught at the `$routine` boundary, minimised, and reported as `FUZZER_CRASH_FOUND(seed)`; the fuzzer itself never aborts the host.

---

# 8. OWNERSHIP, THREAD-SAFETY & COMPLEXITY

| Type | Send | Sync | Ownership | Time Complexity | Class |
| :--- | :-: | :-: | :--- | :--- | :-: |
| `ServiceManifestGen` | yes | yes (stateless generator) | Returns owned unit/plist/BPF bytes | `O(S)` (`S` syscalls) | COMPUTE |
| `DaemonControlInspector` | yes | no | Owns control-socket handle | RTT-bound | ASYNC |
| `KernelTestHarness` | yes | no | Owns QEMU child process + serial/GDB/QMP pipes (killed on drop) | Boot-time + timeout bound | ASYNC |
| `PageTableAuditor` | yes | yes | Borrows physical memory dump | `O(P)` mapped pages (skips non-present subtrees) | COMPUTE |
| `LockdepAnalyzer` | yes | yes | Borrows event slice | `O(E + C^2)` worst case, `O(E + C)` typical (`C` classes) | COMPUTE |
| `EngineDevInspector` | yes | yes | Borrows bytecode/trace buffers | `O(N)` disasm / CFG | COMPUTE / ASYNC capture |
| `DeterministicRecordReplay` | yes | no | Owns trace file writer | `O(1)` per event record; 2-10x slowdown while recording | ASYNC |
| `MmioTraceLogger` | yes | yes (per-CPU rings) | Owns ring buffers | `O(1)` record | COMPUTE |
| `VirtPciEmulator` | yes | no | Owns emulated BARs & MSI-X state | `O(1)` BAR R/W; `O(I)` fuzz | COMPUTE / ASYNC |

Memory: the page-table walk reads the dump through a sparse mmap (only touched frames are paged in); a 64 GiB guest dump with 2 MiB mappings audits in `O(mapped entries)` and < 100 MiB RSS. Trace rings default to 64 MiB per CPU in `$tier2_dram` and spill sequentially to `$tier5_storage`.

---

# 9. CROSS-LANGUAGE MAPPING & MIGRATION TABLES

| Capability | C / C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Unit/seccomp generation | `systemd-analyze security`, `libseccomp` | `pyseccomp` / Jinja templates | `systemd-unit` crates, `seccompiler` | none | `ServiceManifestGen` |
| Lockdep & ftrace | Linux `lockdep` / `trace-cmd` | `bcc` / `bpftrace` | `loom` (userspace) / `shuttle` | none | `LockdepAnalyzer`, `KernelTestHarness` |
| QEMU kernel harness | custom scripts / `kunit` | `avocado` / `qemu.qmp` | `bootimage` / `cargo-xtask` / `qemu-exit` | none | `KernelTestHarness` |
| Page-table audit | `ptdump` / `debugfs page_tables` | `volatility` | `x86_64::structures::paging` walkers | none | `PageTableAuditor` |
| Record-Replay | `rr` / `UndoDB` | none | `rr` / `shuttle` replay | Chronon (ext) | `DeterministicRecordReplay` |
| Bytecode/IR viewers | `objdump`, LLVM `opt -dot-cfg` | `dis` / `bytecode` | `cargo asm` / MIR dumps | `javap -c` / JITWatch | `EngineDevInspector` |
| Virtual PCIe / NVMe | QEMU `ivshmem` / `vfio-user` / `libvfio-user` | none | `vm-virtio` | none | `VirtPciEmulator`, `MockNvmeQueue` |
| Driver fuzzing | `syzkaller` / `libFuzzer` | `atheris` | `cargo-fuzz` / `afl.rs` | Jazzer | `FuzzConfig`, `VirtPciEmulator::fuzz_with` |

**Not provided (consciously)**: a full-system emulator of its own (QEMU/Bochs/Renode are driven, not reimplemented); kernel module signing infrastructure beyond Authenticode for UKIs (use the platform's `sbsign`/`sign-file` flows); live kernel patching tools; hardware-trace (Intel PT, ARM CoreSight ETM) decoders are an extension point only.

| Linux/OS-dev idiom | Vetra |
| :--- | :--- |
| `systemd-analyze security svc.service` | `ServiceManifestGen::lint` |
| `qemu-system-x86_64 -kernel k -serial stdio -device isa-debug-exit` | `KernelTestHarness::spawn_with(QemuConfig)` + `run_until_marker` |
| `rr record ./prog` / `rr replay` | `DeterministicRecordReplay::begin_recording` / `replay_until` |
| `echo 1 > /sys/.../remove` (hot unplug) | `VirtPciEmulator::run_surprise_hot_unplug_suite` |
| `addr2line -e vmlinux -i 0x...` | `symbolize_kdump_backtrace` |

---

# 10. PERFORMANCE & PLATFORM NOTES

- **`seccomp-bpf`**: `ServiceManifestGen.emit_seccomp_bpf_filter` compiles a compact classic BPF (`sock_fprog`) allowlist ordered by syscall frequency so hot-path syscalls (`read`, `write`, `epoll_wait`, `futex`) match in the first 4 BPF instructions; very large allow-lists (> 256 syscalls) use a binary-search tree layout (`O(log n)` instructions) like libseccomp's `SCMP_FLTATR_CTL_OPTIMIZE`.
- **KVM Acceleration**: `KernelTestHarness.spawn_qemu_x86_64` auto-enables `-enable-kvm` on Linux `/dev/kvm` and falls back to TCG in nested CI containers; on this class of VPS hosts (itself a KVM guest) nested KVM may be absent, so CI must treat missing `/dev/kvm` as `TCG` not as failure; macOS uses HVF, Windows uses WHPX.
- **Trace overhead**: `MmioTraceLogger` record cost ~20-40 ns/record (per-CPU ring, one atomic slot commit); record-replay slows the target ~2-10x; Lockdep instrumentation ~1.5x on lock-heavy kernels.
- **Page-table audit**: linear in mapped pages; a 4-level walk touches at most `512^3` entries only for fully populated trees - non-present subtrees are skipped, so real kernels audit in ms.
- **Platforms**: control-plane inspector supports Unix sockets (Linux/macOS/BSD) and named pipes (Windows); QEMU harness works on all hosts; `landlock` requires Linux >= 5.13 (rules degrade to `lint` warnings elsewhere).

---

# 11. TESTING & BENCHMARK GUIDANCE

- Run `sysdev_driver_compliance_fsm` in CI on every driver PR using `VirtPciEmulator` + `DmaIommuVerifier`.
- Benchmark `MmioTraceLogger` overhead and `DeterministicRecordReplay` trace-compression ratio across 1M-instruction engine runs.
- Mandatory test matrix: (1) unit manifest golden files for systemd/launchd/SCM, (2) seccomp filter accepts the allow-list and denies `ptrace`/`mount`, (3) page-table auditor finds a planted `W+X` and a planted user-in-kernel-half mapping on x86-64, Sv48 and AArch64 fixtures, (4) capability graph with a planted rights escalation, (5) Lockdep detects an AB-BA inversion and an IRQ-unsafe lock, (6) QEMU marker timeout path, (7) record/replay divergence injected by flipping one syscall result, (8) IOMMU out-of-window descriptor, (9) hot-unplug suite against a deliberately buggy driver, (10) fuzz crash reproduces from the reported seed, (11) CFG export is byte-stable across runs.
- Determinism: all text emitters sort keys and avoid timestamps, so golden files are identical on x86-64 and ARM64 hosts.

```vetra
$test: "sysdev_driver_virt_pci_and_systemd_gen" {
    $var: string unit <- ServiceManifestGen::emit_systemd_unit(DaemonManifestSpec {
        service_name: "telemetryd", exec_binary: "/usr/bin/telemetryd", args: [],
        user_account: "telemetry", protect_system_strict: true, memory_deny_write_execute: true,
        watchdog_sec: 10u, allowed_syscalls: ["read", "write", "epoll_wait", "futex"],
        service_type: ServiceType::Notify, restart: RestartPolicy::OnFailure, restart_sec: 2u32,
        capabilities: [], read_write_paths: [], read_only_paths: [], private_tmp: true, no_new_privileges: true,
        address_families: ["AF_UNIX"], memory_max_bytes: None, tasks_max: None, cpu_quota_percent: None,
        socket_activation: None, environment: {}
    });
    assert_true(unit.contains("MemoryDenyWriteExecute=yes"));
    assert_true(unit.contains("NoNewPrivileges=yes"));

    $var: VirtPciEmulator nvme_sim <- VirtPciEmulator::new(0x1B36u16, 0x0010u16, 16384u);
    assert_eq($await nvme_sim.fuzz_ioctl_and_rings(500u64, 42u64)?, 500u64);
}

$test: "lockdep_detects_ab_ba" {
    $var: $list<LockEvent> ev <- [
        LockEvent { ts_ns: 1u64, cpu: 0u32, lock_class: "A", acquire: true,  irq_enabled: true, in_irq: false, loc: "a.vtra:10" },
        LockEvent { ts_ns: 2u64, cpu: 0u32, lock_class: "B", acquire: true,  irq_enabled: true, in_irq: false, loc: "a.vtra:11" },
        LockEvent { ts_ns: 3u64, cpu: 1u32, lock_class: "B", acquire: true,  irq_enabled: true, in_irq: false, loc: "b.vtra:20" },
        LockEvent { ts_ns: 4u64, cpu: 1u32, lock_class: "A", acquire: true,  irq_enabled: true, in_irq: false, loc: "b.vtra:21" }
    ];
    assert_eq(LockdepAnalyzer::analyze(&ev).cycle_count, 1u32);
}

$bench: "mmio_trace_record_throughput" {
    $var: MmioTraceLogger log <- MmioTraceLogger::attach_bar(0u32, 0xFEBF0000u64, 16384u64);
    black_box(&log);
}
```

---

# 12. WORKED EXAMPLES

## 12.1 Boot a kernel under QEMU, audit its page tables, gate CI

```vetra
at $env:$path::$default <- "std.devtools.sysdev" get {
    "KernelImagePacker", "KernelTestHarness", "PageTableAuditor", "PageTableFormat", "AuditPolicy", "SysdevError"
}

$async $fn:"ci_kernel_gate"(string kernel_elf, string initrd) -> Result[(), SysdevError] {
    $var: KernelUkiImage uki <- $await KernelImagePacker::build_uki(kernel_elf, initrd, "console=ttyS0 panic=-1")?;
    $var: KernelTestHarness h <- $await KernelTestHarness::spawn_qemu_x86_64(uki, 512u32)?;
    $var: LockdepReport rep <- $await h.run_until_marker("VTRA-BOOT-OK", 20000u64)?;
    $if (rep.cycle_count > 0u32) { $ret Err(SysdevError::ERR_SYSDEV_LOCKDEP_CYCLE_DETECTED(rep.cycle_count)); }

    $var: $buf[u8] dump <- $await h.read_phys_mem(0u64, 256u64 * 1024u64 * 1024u64)?;
    $var: AuditPolicy pol <- AuditPolicy(forbid_wx: true, forbid_user_in_kernel_half: true, require_nx_on_data: true,
                                         check_smap_smep_bits: true, require_guard_pages: true);
    $var: $list<PageTableAuditIssue> issues <- PageTableAuditor::audit_with(PageTableFormat::X86_64_Pml4, 0x1000u64, &dump, 0u64, &pol)?;
    $if (issues.len() > 0usize) { $ret Err(SysdevError::ERR_SYSDEV_PAGE_TABLE_WX_VIOLATION(issues[0].virtual_addr)); }
    $await h.shutdown()?;
    $ret Ok(());
}
```

## 12.2 Chaos-test a daemon's graceful drain

```vetra
$async $fn:"drain_under_load"(string sock) -> Result[float64, SysdevError] {
    $var: DaemonControlInspector ins <- $await DaemonControlInspector::connect_control_socket(sock)?;
    $var: DaemonHealthSnapshot before <- $await ins.query_health()?;
    $var: float64 drain_ms <- $await ins.chaos_test_graceful_drain(500u32, 5000u64)?;
    assert_true(before.pending_handles < 10000u64);          # leak guard before the drill
    $ret Ok(drain_ms);
}
```

## 12.3 Export a JIT function's optimised CFG and explain a deopt

```vetra
$async $fn:"inspect_hot_fn"(string sym) -> Result[string, SysdevError] {
    $var: $list<JitTraceEvent> evs <- $await EngineDevInspector::capture_jit_trace(2000u64)?;
    for ev in evs {
        $if (ev.event_kind === "DeoptBailout" && ev.fn_name === sym) {
            $std::io::println(EngineDevInspector::explain_deopt(&ev));
        }
    }
    $ret Ok(EngineDevInspector::export_cfg(sym, IrStage::SsaOptimized, CfgFormat::Mermaid));
}
```

---

# 13. ADDENDUM EXPORT DECLARATIONS ($export)

> **Convention (`GAP-EXPORT-002`)**: Additive `$export: { ... }` blocks per module are normatively permitted under [`imports-and-exports.md`](../../conventions/imports-and-exports.md); duplicate symbol exports trigger `ERR_MOD_501`.

```vetra
$export: {
    $enum: { SysdevError };
    $fn: { sysdev_error_message, sysdev_error_is_retryable }
}
```
