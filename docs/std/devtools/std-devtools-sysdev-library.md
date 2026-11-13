# STANDARD DAEMONS, KERNELS, ENGINES & DRIVERS DEVTOOLS LIBRARY ($std::devtools::sysdev)

- **NOTE**: This specification defines **`$std::devtools::sysdev`** (a member module of the [`std-devtools`](std-devtools-library.md) package, registered in **`$default`** via `at $env:$path::$default <- "std.devtools.sysdev" get .`).
- **NOTE**: Provides exhaustive systems-engineering **development, inspection, verification, emulation, and fuzzing tooling** layered cleanly over the runtime abstractions in [`$std::daemon`](../systems/std-daemon-library.md), [`$std::kernel`](../systems/std-kernel-library.md), [`$std::engine`](../systems/std-engine-library.md), [`$std::driver`](../systems/std-driver-library.md), [`$std::interrupts`](../systems/std-interrupts-library.md) (**Lockdep** IRQ-off latency histogrammer + `MockNvmeQueue` MSI-X injection + `InterruptSimulator`/`IrqTelemetryStats`), and [`$std::profiler`](../core/std-profiler-library.md):
  1. **`sysdev::daemon`**: `systemd`/Windows SCM/`launchd`/`seccomp-bpf` manifest generators, live Unix-socket/named-pipe Control Plane inspector, hot-reload `SIGHUP` config linter, watchdog & graceful-drain chaos harness.
  2. **`sysdev::kernel`**: UKI & Multiboot2/Limine ISO packer, headless QEMU/KVM/Bochs + GDB test runner, `PML4`/`PML5`/`Sv48` page-table `W^X`/`NX` permission auditor, capability derivation tree verifier, **Lockdep** cycle detector & IRQ-off latency histogrammer, eBPF/`ftrace` probe inspector, and kdump DWARF symbolizer.
  3. **`sysdev::engine`**: Bytecode assembler/disassembler, SSA IR & Control-Flow Graph (`CFG`) DOT/Mermaid exporter, JIT native + Inline-Cache (`IC`) / OSR / Deoptimization tracer, deterministic Record-Replay logger, and Tick/ECS frame-budget profiler.
  4. **`sysdev::driver`**: `MMIO` trace logger & register bitfield diff viewer, Scatter-Gather DMA & IOMMU (`VT-d`/`SMMU`) verifier, Virtual Bus & Mock Device emulator (`VirtPciDevice`, `MockNvmeQueue`, `MockUsbEndpoint`) with MSI-X injection, coverage-guided `IOCTL`/descriptor-ring fuzzer, and surprise hot-unplug compliance harness.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

---

# 1. DAEMON DEVELOPMENT TOOLS ($std::devtools::sysdev::daemon)

```vetra
$struct: DaemonManifestSpec {
    string service_name;
    string exec_binary;
    $list<string> args;
    string user_account;
    bool protect_system_strict;
    bool memory_deny_write_execute; # Enforces W^X under systemd/seccomp
    u32 watchdog_sec;
    $list<string> allowed_syscalls; # Emits seccomp-bpf allowlist
}

$struct: DaemonHealthSnapshot {
    u64 pid;
    u64 uptime_ms;
    u64 rss_bytes;
    u32 open_fds;
    u64 watchdog_last_ping_ms;
    bool reload_pending;
}

$class: "ServiceManifestGen" {
    $fn:"emit_systemd_unit"(DaemonManifestSpec spec) -> string;
    $fn:"emit_launchd_plist"(DaemonManifestSpec spec) -> string;
    $fn:"emit_windows_scm_xml"(DaemonManifestSpec spec) -> string;
    $fn:"emit_seccomp_bpf_filter"(DaemonManifestSpec spec) -> $list<u8>;
}

$class: "DaemonControlInspector" {
    $fn:"connect_control_socket"(string socket_path) -> Result[DaemonControlInspector, string];
    $fn:"dry_run_config_reload"(&mut $self, string new_config_path) -> Result[void, $list<Diagnostic>];
    $fn:"query_health"(&mut $self) -> Result[DaemonHealthSnapshot, string];
    $fn:"chaos_test_graceful_drain"(&mut $self, u32 inflight_requests, u64 max_drain_ms) -> Result[float64, string];
}
```

---

# 2. KERNEL DEVELOPMENT TOOLS ($std::devtools::sysdev::kernel)

## 1. Bootable UKI/ISO Packer, QEMU Test Runner & Page-Table Auditor

```vetra
$struct: KernelUkiImage { string uki_path; string cmdline; u64 image_bytes; }

$class: "KernelImagePacker" {
    $fn:"build_uki"(string kernel_elf, string initrd_cpio, string cmdline) -> KernelUkiImage;
    $fn:"build_multiboot2_iso"(string kernel_elf, string limine_cfg, string out_iso_path) -> Result[string, string];
}

$struct: PageTableAuditIssue {
    u64 virtual_addr;
    u64 physical_addr;
    string issue_kind; # "WRITABLE_AND_EXECUTABLE_WX", "USER_KERNEL_LEAK", "HUGE_PAGE_MISALIGNED"
}

$class: "PageTableAuditor" {
    # Walks x86_64 PML4/PML5 or RISC-V Sv48 root table verifying W^X, NX, and supervisor boundaries
    $fn:"audit_root_table"(u64 cr3_or_satp, string phys_mem_dump_path) -> $list<PageTableAuditIssue>;
}

$class: "CapTreeVerifier" {
    # Audits $std::kernel::cap derivation trees for ambient-authority leaks or Grant escalations
    $fn:"verify_no_privilege_escalation"(string cap_graph_snapshot) -> $list<Diagnostic>;
}
```

## 2. Lockdep Deadlock Cycle Detector, IRQ Latency, `ftrace`/eBPF & kdump Symbolizer

```vetra
$struct: LockCycleEdge { string held_lock; string acquired_lock; string source_location; }

$struct: LockdepReport {
    u32 lock_classes_observed;
    u32 cycle_count;
    $list<LockCycleEdge> cycles;
    u64 max_irq_off_ns;
    $list<u64> irq_latency_histogram_us;
}

$class: "KernelTestHarness" {
    $fn:"spawn_qemu_x86_64"(KernelUkiImage img, u32 memory_mb) -> Result[KernelTestHarness, string];
    $fn:"spawn_qemu_aarch64"(string kernel_elf, u32 memory_mb) -> Result[KernelTestHarness, string];
    $fn:"run_until_marker"(&mut $self, string serial_pass_marker, u64 timeout_ms) -> Result[LockdepReport, string];
    $fn:"attach_ebpf_probe"(&mut $self, string kprobe_symbol) -> Result[void, string];
    $fn:"symbolize_kdump_backtrace"(string kernel_elf_with_dwarf, $list<u64> return_addrs) -> $list<SourceSpan>;
}
```

---

# 3. ENGINE DEVELOPMENT TOOLS ($std::devtools::sysdev::engine)

## 1. Bytecode Disassembler, SSA IR / CFG Exporter & JIT / Deopt Tracer

```vetra
$struct: JitTraceEvent {
    u64 timestamp_ns;
    string fn_name;
    u32 tier;            # 0=Interpreter, 1=BaselineJIT, 2=OptimizingSSA
    string event_kind;   # "CompileDone", "IcMonomorphicHit", "IcMegamorphic", "OsrEnter", "DeoptBailout"
    Option<string> bailout_reason;
}

$class: "EngineDevInspector" {
    $fn:"disassemble_bytecode"($list<u8> chunk, bool annotate_stack_depth) -> string;
    $fn:"export_ssa_cfg_mermaid"(string fn_symbol) -> string;
    $fn:"capture_jit_trace"(u64 duration_ms) -> $list<JitTraceEvent>;
    $fn:"audit_frame_tick_budget"(float64 target_hz, $list<string> system_names) -> $list<Diagnostic>;
}

$class: "DeterministicRecordReplay" {
    $fn:"begin_recording"(string trace_out_path) -> Result[DeterministicRecordReplay, string];
    $fn:"replay_and_verify_identical"(string trace_in_path) -> Result[bool, string];
}
```

---

# 4. DRIVER DEVELOPMENT TOOLS ($std::devtools::sysdev::driver)

## 1. MMIO Register Diff Tracer, DMA/IOMMU Verifier & Virtual Device Emulator

```vetra
$struct: MmioTraceRecord {
    u64 seq;
    u64 phys_addr;
    bool is_write;
    u8 width_bytes; # 1, 2, 4, 8
    u64 value_before;
    u64 value_after;
}

$class: "MmioTraceLogger" {
    $fn:"attach_bar"(u32 bar_index, u64 bar_base, u64 size_bytes) -> MmioTraceLogger;
    $fn:"snapshot_diff"(&$self) -> $list<MmioTraceRecord>;
    $fn:"format_bitfield_changes"($list<MmioTraceRecord> records, string svd_or_regmap_json) -> string;
}

$class: "DmaIommuVerifier" {
    $fn:"verify_sg_ring"(u64 descriptor_ring_phys, u32 entries, u64 iova_window_base, u64 iova_window_len) -> $list<Diagnostic>;
}

$class: "VirtPciEmulator" {
    $fn:"new"(u16 vendor_id, u16 device_id, u32 bar0_size) -> VirtPciEmulator;
    $fn:"simulate_bar_write"(&mut $self, u64 offset, u32 val) -> void;
    $fn:"inject_msix_interrupt"(&mut $self, u16 vector_idx) -> void;
    $fn:"run_surprise_hot_unplug_suite"(&mut $self) -> Result[bool, $list<Diagnostic>];
    $fn:"fuzz_ioctl_and_rings"(&mut $self, u64 iterations, u64 seed) -> Result[u64, Diagnostic];
}

# Hardware/Driver Compliance Verification FSM
$struct: $state_drv_verify_bind       { u16 vendor_id; u16 device_id; }
$struct: $state_drv_verify_dma_iommu  { u32 sg_entries_checked; u32 out_of_bounds_hits; }
$struct: $state_drv_verify_fuzz_ioctl { u64 corpus_cases_run; u32 panics_triggered; }
$struct: $state_drv_verify_hot_unplug { bool surprise_removal_clean; }
$struct: $state_drv_verify_passed     { float64 coverage_pct; }

$stmac: ($name <- "sysdev_driver_compliance_fsm"; $model <- deterministic-finite-automaton) {
    $states: [
        $struct:$state_drv_verify_bind, $struct:$state_drv_verify_dma_iommu,
        $struct:$state_drv_verify_fuzz_ioctl, $struct:$state_drv_verify_hot_unplug,
        $struct:$state_drv_verify_passed
    ];
    $init: $struct:$state_drv_verify_bind;
    $transition: (from: $state_drv_verify_bind,       to: $state_drv_verify_dma_iommu,  on: bar_mapped);
    $transition: (from: $state_drv_verify_dma_iommu,  to: $state_drv_verify_fuzz_ioctl, on: dma_clean,  if: $state_drv_verify_dma_iommu.out_of_bounds_hits === 0u);
    $transition: (from: $state_drv_verify_fuzz_ioctl, to: $state_drv_verify_hot_unplug, on: fuzz_clean, if: $state_drv_verify_fuzz_ioctl.panics_triggered === 0u);
    $transition: (from: $state_drv_verify_hot_unplug, to: $state_drv_verify_passed,     on: unplug_ok,  if: $state_drv_verify_hot_unplug.surprise_removal_clean === true);
}

$test: "sysdev_driver_virt_pci_and_systemd_gen" {
    $var: string unit <- ServiceManifestGen::emit_systemd_unit(DaemonManifestSpec {
        service_name: "telemetryd", exec_binary: "/usr/bin/telemetryd", args: [],
        user_account: "telemetry", protect_system_strict: true, memory_deny_write_execute: true,
        watchdog_sec: 10u, allowed_syscalls: ["read", "write", "epoll_wait", "futex"]
    });
    assert_true(unit.contains("MemoryDenyWriteExecute=yes"));

    $var: VirtPciEmulator nvme_sim <- VirtPciEmulator::new(0x1B36u16, 0x0010u16, 16384u);
    assert_eq(nvme_sim.fuzz_ioctl_and_rings(500u64, 42u64).unwrap(), 500u64);
}
```

---

# 5. IOMMU / DMA FAULT ISOLATION STATE & UNIFIED `$export` MANIFEST

```vetra
$struct: $state_drv_verify_iommu_fault {
    u64 offending_iova_addr;
    u16 pcie_requester_bdf;
    string fault_reason;
}

$export: {
    DaemonManifestSpec, DaemonHealthSnapshot, ServiceManifestGen,
    DaemonControlInspector, KernelUkiImage, KernelImagePacker,
    PageTableAuditIssue, PageTableAuditor, CapTreeVerifier,
    LockCycleEdge, LockdepReport, KernelTestHarness, JitTraceEvent,
    EngineDevInspector, DeterministicRecordReplay, MmioTraceRecord,
    MmioTraceLogger, DmaIommuVerifier, VirtPciEmulator,
    sysdev_driver_compliance_fsm,
    $state_drv_verify_bind, $state_drv_verify_dma_iommu,
    $state_drv_verify_fuzz_ioctl, $state_drv_verify_hot_unplug,
    $state_drv_verify_passed, $state_drv_verify_iommu_fault
};
```

---

# 6. TYPED ERROR MODEL & EDGE CASES (`$std::devtools::sysdev`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `SysdevError` -> `@error_band("E10560..E10579")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E10560..E10579")
$enum: SysdevError {
    ErrControlSocketUnreachable(string),
    ErrConfigDryRunFailed(u32), # Diagnostic count
    ErrQemuSpawnFailed(string),
    ErrQemuMarkerTimeout(u64),
    ErrLockdepCycleDetected(u32),
    ErrPageTableWxViolation(u64),
    ErrIommuBoundsViolation(u64),
    ErrRecordReplayDiverged(u64), # Sequence number of divergence
    ErrFuzzerCrashFound(u64)      # Seed / iteration that triggered panic
}

$fn:"sysdev_error_message"(SysdevError err) -> string;
```

**Edge cases**:
- `PageTableAuditor.audit_root_table` flags any leaf PTE with both `Writable` and `Execute` (`!NX`) bits set, or any `UserAccessible` mapping in kernel half (`>= 0xFFFF_8000_0000_0000` on x86_64), even on intermediate directory entries.
- `DeterministicRecordReplay.replay_and_verify_identical` intercepts `RDTSC`, PRNG, and syscall results; any non-deterministic branch or divergent memory write halts immediately with `ErrRecordReplayDiverged(seq)`.
- `VirtPciEmulator.run_surprise_hot_unplug_suite` switches all BAR reads to `0xFFFF_FFFF` mid-DMA and asserts the driver stops submitting descriptors and exits cleanly without kernel panic.

---

# 7. THREAD-SAFETY, OWNERSHIP & COMPLEXITY SUMMARY

| Type | Send | Sync | Ownership | Time Complexity |
| :--- | :-: | :-: | :--- | :--- |
| `ServiceManifestGen` | yes | yes (stateless generator) | Returns owned unit/plist/BPF bytes | `O(S)` (`S` syscalls) |
| `KernelTestHarness` | yes | no | Owns QEMU child process + serial/GDB pipes | Boot-time + timeout bound |
| `PageTableAuditor` | yes | yes | Borrows physical memory dump | `O(P)` mapped pages |
| `EngineDevInspector` | yes | yes | Borrows bytecode/trace buffers | `O(N)` disasm / CFG |
| `VirtPciEmulator` | yes | no | Owns emulated BARs & MSI-X state | `O(1)` BAR R/W; `O(I)` fuzz |

---

# 8. EQUIVALENT FEATURES IN OTHER STANDARD LIBRARIES

| Capability | C / C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Lockdep & ftrace | Linux `lockdep` / `trace-cmd` | `bcc` / `bpftrace` | `loom` (userspace) | none | `LockdepReport`, `KernelTestHarness` |
| QEMU kernel harness | custom scripts | `avocado` / `qemu.qmp` | `bootimage` / `cargo-xtask` | none | `KernelTestHarness` |
| Record-Replay | `rr` | `rr` | `rr` | Chronon (ext) | `DeterministicRecordReplay` |
| Virtual PCIe / NVMe | QEMU `ivshmem` / `vfio-user` | none | `vm-virtio` | none | `VirtPciEmulator` |

---

# 9. PERFORMANCE & PLATFORM NOTES

- **`seccomp-bpf`**: `ServiceManifestGen.emit_seccomp_bpf_filter` compiles a compact classic BPF (`sock_fprog`) allowlist ordered by syscall frequency so hot-path syscalls (`read`, `write`, `epoll_wait`, `futex`) match in the first 4 BPF instructions.
- **KVM Acceleration**: `KernelTestHarness.spawn_qemu_x86_64` auto-enables `-enable-kvm` on Linux `/dev/kvm` and falls back to TCG in nested CI containers.

---

# 10. TESTING & BENCHMARK GUIDANCE

- Run `sysdev_driver_compliance_fsm` in CI on every driver PR using `VirtPciEmulator` + `DmaIommuVerifier`.
- Benchmark `MmioTraceLogger` overhead and `DeterministicRecordReplay` trace-compression ratio across 1M-instruction engine runs.

---

# 11. ADDENDUM EXPORT DECLARATIONS ($export)

> **Convention (`GAP-EXPORT-002`)**: Additive `$export: { ... }` blocks per module are normatively permitted under [`imports-and-exports.md`](../../conventions/imports-and-exports.md); duplicate symbol exports trigger `ERR_MOD_501`.

```vetra
$export: {
    $enum: { SysdevError };
    $fn: { sysdev_error_message }
}
```
