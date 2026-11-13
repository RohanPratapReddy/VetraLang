# STANDARD FRONTEND, UI/UX, FIRMWARE & SYSTEMS DEVELOPMENT TOOLS PACKAGE ($std::devtools / pkg: std-devtools)

- **NOTE**: This specification defines the **`std-devtools` (`$std::devtools`) Standard Library Package**, registered natively inside Vetra's **`$default`** standard library prelude (`at $env:$path::$default <- "std.devtools" get .` or `$import: $std::devtools;`).
- **NOTE**: **`std-devtools`** is structured as a modular **7-file Standard Library Package Collection** providing exhaustive end-to-end tooling for **Web UI/UX (`::webui`)**, **Terminal User Interfaces (`::tui`)**, **Command Line Interfaces (`::cli`)**, **Firmware Development (`::firmware`)**, **Daemons / Kernels / Engines / Drivers Development (`::sysdev`)**, and **Graphical User Interfaces (`::gui`)**.
- **NOTE**: It bridges and supercharges existing runtime and hardware primitives in [`$std::disp`](../graphics-flow/std-disp-library.md), [`$std::graphics`](../graphics-flow/std-graphics-library.md), [`$std::io`](../core/std-io-library.md), [`$std::firmware`](../systems/std-firmware-library.md), [`$std::daemon`](../systems/std-daemon-library.md), [`$std::kernel`](../systems/std-kernel-library.md), [`$std::engine`](../systems/std-engine-library.md), [`$std::driver`](../systems/std-driver-library.md), [`$std::bus`](../systems/std-bus-library.md), and [`$std::profiler`](../core/std-profiler-library.md), and pairs directly with server/desktop application backends in [`$std::backend`](../backend/std-backend-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

---

# 1. PACKAGE MANIFEST (`$pkg`), MEMBER COLLECTION & `$default` REGISTRATION

```text
+-------------------------------------------------------------------------------------------------------------+
|  std-devtools Package ($default Scope -> Umbrella Workbench + 6 Specialized Development Tooling Specs)      |
|                                                                                                             |
|  [std-devtools-library.md]                    Umbrella $pkg: "std-devtools", FileWatcher, SourceSpan/Diag,  |
|   │                                           TelemetryStream, $stmac: devtools_workbench_fsm, $export      |
|   ├── std-devtools-webui-library.md           ::webui    (Signals/VDOM/SSR, CSSOM/Tokens, ARIA/WCAG, HMR)   |
|   ├── std-devtools-tui-library.md             ::tui      (Raw Term/ConPTY, Diff Grid, Cassowary, Widgets)   |
|   ├── std-devtools-cli-library.md             ::cli      ($@Cli Derive, Completions, Tables/Progress, REPL) |
|   ├── std-devtools-firmware-library.md        ::firmware (LD/ELF Bloat, SVD Codegen, UF2/OTA, SWD/RTT/WCET)|
|   ├── std-devtools-sysdev-library.md          ::sysdev   (::daemon, ::kernel, ::engine, ::driver DevTools)  |
|   └── std-devtools-gui-library.md             ::gui      (Retained/IMGUI/MVU, Inspector, UIA/AT-SPI2, SSIM) |
+-------------------------------------------------------------------------------------------------------------+
```

## 1. Package File Collection Layout (`std-devtools`)

| # | Member Spec File | Sub-Namespaces Exported | Primary Domain Coverage |
| :-: | :--- | :--- | :--- |
| **1** | [`std-devtools-library.md`](std-devtools-library.md) | Umbrella (`$std::devtools`), `core` | `$pkg: "std-devtools"`, `FileWatcher`, `Diagnostic`/`SourceSpan`/SARIF, `TelemetryStream`, `$stmac: devtools_workbench_fsm`, `$export`, 4 cross-domain examples |
| **2** | [`std-devtools-webui-library.md`](std-devtools-webui-library.md) | `webui` | Signals/Derived/Effect, Keyed LIS VDOM, Streaming SSR/Hydration/Islands, CSSOM/`@layer`, Design Tokens/OKLCH, Radix `Router`/ViewTransitions/`FLIP`, Web Components/`ShadowRoot`, `FormStore`/i18n/RTL, ARIA 1.2 + WCAG 2.2/APCA + Keyboard Auditor, ESM/WASM HMR Bundler, SourceMap v3, Core Web Vitals |
| **3** | [`std-devtools-tui-library.md`](std-devtools-tui-library.md) | `tui` | `TerminalSession` (`termios`/ConPTY), Alt-Screen, Sync Output (`CSI ?2026h`), Kitty Keyboard (`CSI u`), SGR `1006` Mouse, OSC 8/52, Kitty/Sixel Graphics, `wcwidth`/Grapheme `CellBuffer` Diff Engine, Braille `Canvas`, Constraint `Layout`, `KeymapTrie`, Full Widget Suite + `TextArea`/`CommandPalette`, `MockTerminalBackend` + Snapshot Tests |
| **4** | [`std-devtools-cli-library.md`](std-devtools-cli-library.md) | `cli` | `$@Cli`/`$@Command`/`$@Arg` Derive & `CommandBuilder`, POSIX/GNU Flags, `ArgGroup`, Typo Suggestions, Layered Config (`CLI>Env>Local>User>Default`), Manpage/Markdown Docs, Shell Completions (`bash`/`zsh`/`fish`/`powershell`/`nushell`/`elvish`), `NO_COLOR`/TTY, `Table`/`Tree`/`MultiProgress`/`Spinner`/`DiffPrinter`/`Pager`, Prompts & `ReplEditor` |
| **5** | [`std-devtools-firmware-library.md`](std-devtools-firmware-library.md) | `firmware` | Cross-target ISA Profiles, `LinkerScriptBuilder`, ELF `.map` Bloat & Stack Analyzer, CMSIS-SVD -> MMIO `$struct` Codegen, DeviceTree `.dts`/PLL/Pinmux Validator, BIN/HEX/SREC/UF2 & MCUboot Ed25519/ECDSA Signing + A/B OTA, SWD/JTAG/OpenOCD Flasher, `RTT`/ITM/`defmt`/Semihosting, Static Stack Depth & WCET, QEMU/Renode HIL Runner |
| **6** | [`std-devtools-sysdev-library.md`](std-devtools-sysdev-library.md) | `sysdev`, `sysdev::daemon`, `sysdev::kernel`, `sysdev::engine`, `sysdev::driver` | Daemon (`systemd`/`launchd`/SCM/`seccomp`, Control Socket Inspector, Config Linter, Watchdog Chaos), Kernel (UKI/Multiboot ISO, QEMU+GDB Test Harness, `PML4`/`PML5`/`Sv48` Auditor, Cap-Tree Verifier, Lockdep & IRQ Latency, `ftrace`/eBPF, kdump DWARF), Engine (Disasm, SSA CFG, JIT IC/OSR Trace, Record-Replay, Tick/ECS Budgeter), Driver (MMIO Trace/Diff, DMA/IOMMU Verifier, `VirtPci`/`MockNvme`/`MockUsb`, IOCTL Fuzzer, Hot-Unplug) |
| **7** | [`std-devtools-gui-library.md`](std-devtools-gui-library.md) | `gui` | Retained Scene Tree, Immediate-Mode `UiFrame`, MVU/Signal UI over `$std::disp`/`$std::graphics`, Box-Model Layout Debugger, HiDPI & `sRGB`/`Display-P3`/`Rec.2020`/HDR Token Studio, MSDF Font/BiDi & Spring/Bezier Scrubber, Native Menus/Tray/Dialogs/DnD/Clipboard/IME/App Bundler, Live Widget Inspector & Overdraw HUD, UIA/AT-SPI2/NSAccessibility Auditor, Synthetic Input + GPU SSIM Snapshot Runner |

## 2. Declarative `$pkg` Manifest & Prelude Registration

```vetra
$pkg: {
    $name: "std-devtools",
    $version: "1.0.0",
    $edition: "2026",
    $scope: "$default",
    $authors: ["Core Language, UI/UX, Firmware & Systems Tooling Group"],
    $license: "Apache-2.0",

    $workspace: {
        $members: [
            "std-devtools-webui-library.md",
            "std-devtools-tui-library.md",
            "std-devtools-cli-library.md",
            "std-devtools-firmware-library.md",
            "std-devtools-sysdev-library.md",
            "std-devtools-gui-library.md"
        ]
    },

    $dependencies: {
        "std-io":            "$default",
        "std-fs":            "$default",
        "std-net":           "$default",
        "std-process":       "$default",
        "std-disp":          "$default",
        "std-graphics":      "$default",
        "std-profiler":      "$default",
        "std-firmware":      "$default",
        "std-daemon":        "$default",
        "std-kernel":        "$default",
        "std-engine":        "$default",
        "std-driver":        "$default",
        "std-bus":           "$default",
        "std-crypto":        "$default",
        "std-routines":      "$default",
        "std-flowchart":     "$default",
        "std-file-json":     "$default",
        "std-file-config":   "$default",
        "std-file-markup":   "$default"
    },

    $features: {
        "default":      ["core", "webui", "tui", "cli", "firmware", "sysdev", "gui"],
        "headless_ci":  ["cli", "mock_tui", "headless_webui", "mock_probe", "qemu_hil", "gpu_ssim"],
        "live_inspect": ["hmr_ws", "rtt_probe", "ebpf_tap", "gui_overlay_hud"]
    }
}

at $env:$path::$default <- "std.devtools" get .
at $env:$path::$default <- "std.devtools.core" get { "FileWatcher", "Diagnostic", "SourceSpan", "TelemetryStream" }
at $env:$path::$default <- "std.devtools.webui" get { "Signal", "Component", "DesignTokenCompiler", "A11yAuditor", "HmrServer" }
at $env:$path::$default <- "std.devtools.tui" get { "TerminalSession", "CellBuffer", "LayoutConstraint", "TextArea", "MockTerminalBackend" }
at $env:$path::$default <- "std.devtools.cli" get { "CommandBuilder", "MultiProgress", "ReplEditor", "ShellCompletion" }
at $env:$path::$default <- "std.devtools.firmware" get { "SvdCodegen", "LinkerScriptBuilder", "McubootSigner", "SwdProbe", "WcetAnalyzer" }
at $env:$path::$default <- "std.devtools.sysdev" get { "ServiceManifestGen", "KernelTestHarness", "LockdepChecker", "JitTraceInspector", "VirtPciEmulator" }
at $env:$path::$default <- "std.devtools.gui" get { "ImmediateUiFrame", "WidgetInspector", "NativeTray", "A11yTreeBridge", "SnapshotHarness" }
```

---

# 2. SHARED CORE INFRASTRUCTURE ($std::devtools::core)

All 6 domain toolkits share deterministic filesystem watching, Ariadne/Miette-style diagnostics, SARIF v2.1.0 export, and a zero-copy live telemetry bridge (`TelemetryStream`).

## 1. File Watcher, Debouncer & Rich Source Diagnostics

```vetra
$enum: Severity {
    Error,
    Warning,
    Info,
    Hint,
    A11yViolation,
    SafetyHazard
}

$struct: SourceSpan {
    string file_path;
    u32 byte_start;
    u32 byte_end;
    u32 line_start;
    u32 col_start;
    u32 line_end;
    u32 col_end;
    string label_message;
}

$struct: CodeFix {
    string title;
    $list<SourceSpan>: replace_spans;
    $list<string>: replacements;
    bool is_safe_auto_apply;
}

$struct: Diagnostic {
    string code;               # e.g., "A11Y-CONTRAST-001", "FW-STACK-04", "DRV-DMA-BOUNDS"
    Severity severity;
    string headline;
    $list<SourceSpan>: primary_spans;
    $list<SourceSpan>: secondary_notes;
    Option<string> help_text;
    $list<CodeFix>: fixes;

    $fn:"render_ansi"($self_ref, u16 terminal_width, bool color_enabled) -> string;
    $fn:"to_sarif_json"($self_ref) -> string;
    $fn:"to_lsp_diagnostic_json"($self_ref) -> string;
}

$enum: WatchEventKind {
    Created,
    Modified,
    Removed,
    Renamed
}

$struct: FileWatchEvent {
    WatchEventKind kind;
    string path;
    Option<string> previous_path;
    u64 monotonic_ns;
}

$class: "FileWatcher" {
    $field: $list<string> watch_roots;
    $field: $list<string> include_globs;
    $field: $list<string> ignore_globs;
    $field: u64 debounce_ms;

    $fn:"new"(u64 debounce_ms) -> FileWatcher;
    $fn:"add_root"(&mut $self, string dir, bool recursive) -> Result[void, string];
    $fn:"poll_batch"(&mut $self, u64 timeout_ms) -> $list<FileWatchEvent>;
}
```

## 2. Cross-Domain Live Telemetry Bridge (`TelemetryStream`)

Allows low-level producers (`RTT` firmware logs, `Lockdep` kernel cycles, `MMIO` driver writes, `JIT` OSR traces, `Daemon` control-socket metrics) to publish typed binary frames that any frontend (`cli`, `tui`, `gui`, `webui`) renders without custom glue:

```vetra
$enum: TelemetryChannelKind {
    FirmwareRtt,
    FirmwareDefmt,
    KernelLockdep,
    KernelFtrace,
    DriverMmioTrace,
    DriverDmaAudit,
    EngineJitDeopt,
    EngineEcsBudget,
    DaemonHealth,
    WebCoreWebVitals,
    GuiFrameMetrics
}

$struct: TelemetryFrame {
    u64 seq_id;
    u64 timestamp_ns;
    TelemetryChannelKind channel;
    string source_tag;
    $buf[u8]: payload;
}

$class: "TelemetryStream" {
    $field: string endpoint_uri; # "mem://ring0", "unix:///run/dev.sock", "ws://127.0.0.1:9229"

    $fn:"create_ring"(string channel_name, u64 capacity_bytes) -> Result[TelemetryStream, string];
    $fn:"connect"(string endpoint_uri) -> Result[TelemetryStream, string];
    $fn:"publish"(&mut $self, TelemetryFrame frame) -> Result[void, string];
    $fn:"subscribe"(&mut $self, $list<TelemetryChannelKind> filter) -> $chan<TelemetryFrame>;
}
```

---

# 3. DEVTOOLS WORKBENCH STATE MACHINE (`$stmac`) & UNIFIED `$export`

- **CRITICAL INVARIANT**: Every individual state inside `$stmac` MUST strictly be declared as an individual `$struct: $state_*`.

```vetra
$struct: $state_idle           { string active_profile; bool clean_workspace; }
$struct: $state_watching       { u32 watched_files; u64 last_event_ns; }
$struct: $state_building       { string target_triple; u32 dirty_modules; }
$struct: $state_hot_reloading  { u32 hmr_modules_patched; float64 patch_ms; }
$struct: $state_flashing_target{ string probe_serial; float64 progress_pct; }
$struct: $state_inspecting     { u32 attached_sessions; u64 frames_captured; }
$struct: $state_verifying      { u32 tests_passed; u32 a11y_or_safety_warnings; }
$struct: $state_faulted        { string error_code; string diagnostic_summary; }

$stmac: ($name <- "devtools_workbench_fsm"; $model <- deterministic-finite-automaton) {
    $states: [
        $struct:$state_idle, $struct:$state_watching,
        $struct:$state_building, $struct:$state_hot_reloading,
        $struct:$state_flashing_target, $struct:$state_inspecting,
        $struct:$state_verifying, $struct:$state_faulted
    ];
    $init: $struct:$state_idle;

    $transition: (from: $state_idle,            to: $state_watching,       on: start_watch);
    $transition: (from: $state_watching,        to: $state_building,       on: fs_change, if: $state_watching.watched_files > 0u);
    $transition: (from: $state_building,        to: $state_hot_reloading,  on: web_or_ui_delta);
    $transition: (from: $state_building,        to: $state_flashing_target,on: fw_image_ready);
    $transition: (from: $state_building,        to: $state_inspecting,     on: sys_or_gui_ready);
    $transition: (from: $state_hot_reloading,   to: $state_verifying,      on: patch_applied);
    $transition: (from: $state_flashing_target, to: $state_inspecting,     on: flash_ok,  if: $state_flashing_target.progress_pct >= 100.0);
    $transition: (from: $state_inspecting,      to: $state_verifying,      on: run_checks);
    $transition: (from: $state_verifying,       to: $state_watching,       on: checks_ok, if: $state_verifying.a11y_or_safety_warnings === 0u);
    $transition: (from: *,                      to: $state_faulted,        on: fault);
    $transition: (from: $state_faulted,         to: $state_watching,       on: reset);
}

$export: {
    Severity, SourceSpan, CodeFix, Diagnostic,
    WatchEventKind, FileWatchEvent, FileWatcher, TelemetryChannelKind,
    TelemetryFrame, TelemetryStream, devtools_workbench_fsm, $std::devtools::webui,
    $std::devtools::tui, $std::devtools::cli, $std::devtools::firmware, $std::devtools::sysdev,
    $std::devtools::gui, LspDiagnosticBridge, SarifReportAggregator, WorkbenchBuildGraph
};
```

---

# 4. PACKAGE-WIDE CROSS-DOMAIN WORKED EXAMPLES

## 1. Example 1 — Firmware SWD Flash + Live RTT Telemetry Rendered in a Split-Pane TUI Dashboard
```vetra
at $env:$path::$default <- "std.devtools" get .

$fn:"firmware_monitor_tui"(string elf_path, string svd_path) -> Result[void, string] {
    $var: firmware.ElfReport elf_rep <- firmware.ElfAnalyzer::analyze(elf_path)?;
    $var: firmware.SwdProbe probe <- firmware.SwdProbe::open_first("STM32H743VI")?;
    probe.flash_elf(elf_path, verify <- true)?;

    $var: tui.TerminalSession term <- tui.TerminalSession::enter_raw(alt_screen <- true, mouse <- true)?;
    $var: tui.CellBuffer front <- tui.CellBuffer::new(term.size());
    $var: tui.CellBuffer back <- tui.CellBuffer::new(term.size());
    $var: $list<string> rtt_lines <- [];

    $loop {
        $var: $list<u8> chunk <- probe.rtt_read_channel(0u);
        $if (chunk.len() > 0u) { rtt_lines.push(string::from_utf8_lossy(&chunk)); }

        $var: $list<tui.Rect> panes <- tui.Layout::horizontal([
            tui.Constraint::Percentage(35), tui.Constraint::Fill(1)
        ]).split(back.area());

        tui.Paragraph::new(elf_rep.format_memory_bars()).block(tui.Block::bordered().title("Flash/SRAM")).render(panes[0], &mut back);
        tui.List::new(&rtt_lines).block(tui.Block::bordered().title("RTT Live")).render(panes[1], &mut back);
        term.flush_diff(&front, &back)?;
        front.swap_from(&back);
        $if (term.poll_key_timeout(16u) === Some(tui.KeyCode::Char('q'))) { break; }
    }
    $ret Ok(());
}
```

## 2. Example 2 — CLI Command (`$@Cli`) Auditing Web UI Design Tokens & WCAG Contrast
```vetra
at $env:$path::$default <- "std.devtools.cli" get .
at $env:$path::$default <- "std.devtools.webui" get { "DesignTokenCompiler", "A11yAuditor", "ContrastLevel" }

$@Cli(name <- "ux-audit", version <- "1.0.0", about <- "Compile tokens and audit WCAG 2.2 AA/AAA contrast")
$struct: UxAuditCli {
    $@Arg(short <- 't', long <- "tokens", required <- true)
    string tokens_json;

    $@Arg(long <- "level", default <- "AA")
    string wcag_level;

    $@Arg(long <- "json")
    bool json_output;
}

$fn:"main"() -> i32 {
    $var: UxAuditCli args <- UxAuditCli::parse_env();
    $var: $list<Diagnostic> diags <- DesignTokenCompiler::from_file(args.tokens_json)
        .validate_contrast(ContrastLevel::from_str(args.wcag_level));

    $if (args.json_output) {
        println("{}", Diagnostic::batch_to_sarif(&diags));
    } $else {
        $for d $in diags { eprintln("{}", d.render_ansi(100u, true)); }
    }
    $ret $if (diags.is_empty()) { ExitCode::OK } $else { ExitCode::DATAERR };
}
```

## 3. Example 3 — Kernel QEMU Test Harness + Lockdep Cycle Detection
```vetra
at $env:$path::$default <- "std.devtools.sysdev" get .

$test: "kernel_boot_zero_lockdep_cycles" {
    $var: sysdev.KernelUkiImage uki <- sysdev.KernelImagePacker::build_uki(
        kernel_elf <- "build/microkernel.elf",
        initrd_cpio <- "build/initrd.cpio",
        cmdline <- "console=ttyS0 lockdep=strict"
    );
    $var: sysdev.KernelTestHarness qemu <- sysdev.KernelTestHarness::spawn_qemu_x86_64(&uki, memory_mb <- 512u)?;
    $var: sysdev.LockdepReport report <- qemu.run_until_marker("KERNEL_SELFTEST_PASS", timeout_ms <- 15000u)?;
    assert_eq(report.cycle_count, 0u);
    assert_true(report.max_irq_off_ns < 50_000u);
}
```

## 4. Example 4 — Native GUI Live Widget Inspector + GPU SSIM Snapshot Assertion
```vetra
at $env:$path::$default <- "std.devtools.gui" get .

$test: "checkout_dialog_visual_and_a11y_regression" {
    $var: gui.RetainedApp app <- build_checkout_app();
    $var: $list<gui.A11yIssue> a11y_issues <- gui.A11yTreeBridge::audit_tree(&app.root_node());
    assert_eq(a11y_issues.len(), 0u);

    gui.SnapshotHarness::assert_gui_snapshot(
        app <- &mut app,
        baseline_png <- "tests/golden/checkout_dark_2x.png",
        scale_factor <- 2.0,
        min_ssim <- 0.998
    );
}
```

---

# 5. INCREMENTAL CONTENT-ADDRESSED BUILD GRAPH & LSP DIAGNOSTIC BRIDGE (`$std::devtools::core`)

```vetra
$class: "WorkbenchBuildGraph" {
    $fn:"new"(string cache_dir) -> WorkbenchBuildGraph;
    $fn:"compute_blake3_input_digest"(&$self, $list<string> source_files) -> string;
    $fn:"execute_topological_parallel"(&mut $self, u16 max_workers) -> Result[u32, $list<Diagnostic>];
}

$class: "LspDiagnosticBridge" {
    $fn:"publish_diagnostics_jsonrpc"(string file_uri, &$list<Diagnostic> diags) -> string;
}

$class: "SarifReportAggregator" {
    $fn:"merge_runs"(&$list<$list<Diagnostic>> tool_runs) -> string;
}
```

---

# 6. TYPED ERROR MODEL & EDGE CASES (`$std::devtools::core`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `DevtoolsError` -> `@error_band("E10520..E10539")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E10520..E10539")
$enum: DevtoolsError {
    ErrWatchRootMissing(string),    # Root directory does not exist or permission denied
    ErrWatchLimitExceeded,          # Linux inotify max_user_watches exhausted
    ErrTelemetryRingFull,           # TelemetryStream non-blocking publish dropped frame
    ErrTelemetryEndpointClosed,     # Remote unix/ws TelemetryStream disconnected
    ErrBuildGraphCycle(string),     # Cyclic dependency detected in WorkbenchBuildGraph
    ErrBuildStepFailed(u32),        # N tasks failed during execute_topological_parallel
    ErrSarifSerializeFailed
}

$fn:"devtools_error_message"(DevtoolsError err) -> string;
```

**Edge cases**:
- `FileWatcher.poll_batch` coalesces rapid editor save-rename-truncate bursts within `debounce_ms` so downstream rebuilds trigger once per logical save.
- `TelemetryStream.publish` never blocks real-time producers (`FirmwareRtt`, `DriverMmioTrace`); when the shared-memory ring is full, it drops the oldest/newest frame according to ring policy and increments a dropped-frame counter.
- `Diagnostic.render_ansi` degrades gracefully when `color_enabled == false` (or `NO_COLOR` is set) using ASCII box-drawing (`|`, `^`, `-`) instead of ANSI escape sequences.

---

# 7. THREAD-SAFETY, OWNERSHIP & COMPLEXITY SUMMARY

| Type | Send | Sync | Ownership | Time Complexity |
| :--- | :-: | :-: | :--- | :--- |
| `FileWatcher` | yes | no | Owns OS `inotify`/`kqueue`/`ReadDirectoryChangesW` handle | `O(E)` per `poll_batch` (`E` events) |
| `Diagnostic` / `SourceSpan` | yes | yes (value data) | Owns spans & fix strings | `O(S)` render (`S` spans) |
| `TelemetryStream` | yes | yes (lock-free SPSC/MPMC ring) | Owns ring mapping or socket | `O(1)` publish/subscribe |
| `WorkbenchBuildGraph` | yes | yes (atomic DAG scheduler) | Owns task DAG & BLAKE3 cache | `O(V + E)` topological exec |

---

# 8. EQUIVALENT FEATURES IN OTHER STANDARD LIBRARIES

| Capability | C / C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Cross-OS FileWatcher | `libuv` (`uv_fs_event`) | `watchdog` | `notify` crate | `java.nio.file.WatchService` | `FileWatcher` |
| Annotated Diagnostics | Clang `DiagnosticsEngine` | `rich.traceback` | `miette` / `ariadne` | `javac` Diagnostic | `Diagnostic`, `SourceSpan` |
| SARIF v2.1.0 / LSP | custom | `sarif-om` | `serde-sarif` | `sarif4j` | `to_sarif_json`, `LspDiagnosticBridge` |

---

# 9. PERFORMANCE & PLATFORM NOTES

- **OS Watchers**: Linux uses `inotify` (watch recursive subtrees; watch out for `/proc/sys/fs/inotify/max_user_watches`); macOS uses `FSEvents` (kernel-coalesced per directory); Windows uses `ReadDirectoryChangesW` with `FILE_NOTIFY_CHANGE_*` overlap buffers.
- **Content-Addressed Caching**: `WorkbenchBuildGraph` hashes inputs with BLAKE3 (`~3–6 GiB/s` SIMD) to skip unchanged build/lint/audit stages.

---

# 10. TESTING & BENCHMARK GUIDANCE

- Test `FileWatcher` debounce coalescing by writing 10 rapid modifications within `< debounce_ms` and asserting `poll_batch` emits a single `Modified` event.
- Validate `Diagnostic.to_sarif_json()` against the OASIS SARIF v2.1.0 schema in CI.
- Benchmark `TelemetryStream` throughput (frames/s) at 64-byte and 4 KiB payloads over `mem://ring0` vs. `unix://` sockets.

---

# 11. ADDENDUM EXPORT DECLARATIONS ($export)

> **Convention (`GAP-EXPORT-002`)**: Additive `$export: { ... }` blocks per module are normatively permitted under [`imports-and-exports.md`](../../conventions/imports-and-exports.md); duplicate symbol exports trigger `ERR_MOD_501`.

```vetra
$export: {
    $enum: { DevtoolsError };
    $fn: { devtools_error_message }
}
```
