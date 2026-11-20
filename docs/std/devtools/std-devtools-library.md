# STANDARD FRONTEND, UI/UX, FIRMWARE & SYSTEMS DEVELOPMENT TOOLS PACKAGE ($std::devtools / pkg: std-devtools)

- **NOTE**: This specification defines the **`std-devtools` (`$std::devtools`) Standard Library Package**, registered natively inside Vetra's **`$default`** standard library prelude (`at $env:$path::$default <- "std.devtools" get .` or `$import: $std::devtools;`).
- **NOTE**: **`std-devtools`** is structured as a modular **7-file Standard Library Package Collection** providing exhaustive end-to-end tooling for **Web UI/UX (`::webui`)**, **Terminal User Interfaces (`::tui`)**, **Command Line Interfaces (`::cli`)**, **Firmware Development (`::firmware`)**, **Daemons / Kernels / Engines / Drivers Development (`::sysdev`)**, and **Graphical User Interfaces (`::gui`)**.
- **NOTE**: It bridges and supercharges existing runtime and hardware primitives in [`$std::disp`](../graphics-flow/std-disp-library.md), [`$std::graphics`](../graphics-flow/std-graphics-library.md), [`$std::io`](../core/std-io-library.md), [`$std::firmware`](../systems/std-firmware-library.md), [`$std::daemon`](../systems/std-daemon-library.md), [`$std::kernel`](../systems/std-kernel-library.md), [`$std::engine`](../systems/std-engine-library.md), [`$std::driver`](../systems/std-driver-library.md), [`$std::bus`](../systems/std-bus-library.md), and [`$std::profiler`](../core/std-profiler-library.md), and pairs directly with server/desktop application backends in [`$std::backend`](../backend/std-backend-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.
- **NOTE (round 2, execution model)**: Host/dev-time tooling under the Hyper-Async model. `COMPUTE`: span arithmetic, diagnostic rendering (`render_ansi`, `to_sarif_json`, `to_lsp_diagnostic_json`), ignore-rule matching, frame encoding/decoding, build-graph hashing of in-memory buffers, `TelemetryStream::try_publish`. `ASYNC` (returns `$handle[Result[T, DevtoolsError]]`): `FileWatcher::poll_batch`/`add_root`, `TelemetryStream::connect`/`publish`/`subscribe` delivery, `WorkbenchBuildGraph::execute_topological_parallel`, remote-cache access, `LspDiagnosticBridge` I/O, every spawn of an external tool. The package adds **no `SYNC-GATE`**: ring publication uses ordinary release/acquire atomics (the `__pipeline__` slot commit is not involved), and the durability fence for cache writes is owned by `$std::fs`. All former `Result[T, string]` signatures are `Result[T, DevtoolsError]`; `Option[T]`/`$chan[T]` spellings are `Option[T]`/`$chan[T]`; methods take no explicit receiver (owner rule R3-1; bodies reach the instance through `$cslf`).

## Table of contents

1. Package manifest (`$pkg`), member collection & `$default` registration
2. Shared core infrastructure (`$std::devtools::core`): watcher, diagnostics (SARIF/LSP), telemetry
3. Devtools workbench state machine (`$stmac`)
4. Package-wide cross-domain worked examples
5. Incremental content-addressed build graph & LSP diagnostic bridge
6. Typed error model & edge cases
7. Thread-safety, ownership & complexity summary
8. Equivalent features in other standard libraries (migration tables)
9. Performance & platform notes
10. Testing & benchmark guidance
11. Export declarations (`$export`)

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

## 1.1 Package File Collection Layout (`std-devtools`)

| # | Member Spec File | Sub-Namespaces Exported | Primary Domain Coverage |
| :-: | :--- | :--- | :--- |
| **1** | [`std-devtools-library.md`](std-devtools-library.md) | Umbrella (`$std::devtools`), `core` | `$pkg: "std-devtools"`, `FileWatcher`, `Diagnostic`/`SourceSpan`/SARIF, `TelemetryStream`, `$stmac: devtools_workbench_fsm`, `$export`, 4 cross-domain examples |
| **2** | [`std-devtools-webui-library.md`](std-devtools-webui-library.md) | `webui` | Signals/Derived/Effect, Keyed LIS VDOM, Streaming SSR/Hydration/Islands, CSSOM/`@layer`, Design Tokens/OKLCH, Radix `Router`/ViewTransitions/`FLIP`, Web Components/`ShadowRoot`, `FormStore`/i18n/RTL, ARIA 1.2 + WCAG 2.2/APCA + Keyboard Auditor, ESM/WASM HMR Bundler, SourceMap v3, Core Web Vitals |
| **3** | [`std-devtools-tui-library.md`](std-devtools-tui-library.md) | `tui` | `TerminalSession` (`termios`/ConPTY), Alt-Screen, Sync Output (`CSI ?2026h`), Kitty Keyboard (`CSI u`), SGR `1006` Mouse, OSC 8/52, Kitty/Sixel Graphics, `wcwidth`/Grapheme `CellBuffer` Diff Engine, Braille `Canvas`, Constraint `Layout`, `KeymapTrie`, Full Widget Suite + `TextArea`/`CommandPalette`, `MockTerminalBackend` + Snapshot Tests |
| **4** | [`std-devtools-cli-library.md`](std-devtools-cli-library.md) | `cli` | `$@Cli`/`$@Command`/`$@Arg` Derive & `CommandBuilder`, POSIX/GNU Flags, `ArgGroup`, Typo Suggestions, Layered Config (`CLI>Env>Local>User>Default`), Manpage/Markdown Docs, Shell Completions (`bash`/`zsh`/`fish`/`powershell`/`nushell`/`elvish`), `NO_COLOR`/TTY, `Table`/`Tree`/`MultiProgress`/`Spinner`/`DiffPrinter`/`Pager`, Prompts & `ReplEditor` |
| **5** | [`std-devtools-firmware-library.md`](std-devtools-firmware-library.md) | `firmware` | Cross-target ISA Profiles, `LinkerScriptBuilder`, ELF `.map` Bloat & Stack Analyzer, CMSIS-SVD -> MMIO `$struct` Codegen, DeviceTree `.dts`/PLL/Pinmux Validator, BIN/HEX/SREC/UF2 & MCUboot Ed25519/ECDSA Signing + A/B OTA, SWD/JTAG/OpenOCD Flasher, `RTT`/ITM/`defmt`/Semihosting, Static Stack Depth & WCET, QEMU/Renode HIL Runner |
| **6** | [`std-devtools-sysdev-library.md`](std-devtools-sysdev-library.md) | `sysdev`, `sysdev::daemon`, `sysdev::kernel`, `sysdev::engine`, `sysdev::driver` | Daemon (`systemd`/`launchd`/SCM/`seccomp`, Control Socket Inspector, Config Linter, Watchdog Chaos), Kernel (UKI/Multiboot ISO, QEMU+GDB Test Harness, `PML4`/`PML5`/`Sv48` Auditor, Cap-Tree Verifier, Lockdep & IRQ Latency, `ftrace`/eBPF, kdump DWARF), Engine (Disasm, SSA CFG, JIT IC/OSR Trace, Record-Replay, Tick/ECS Budgeter), Driver (MMIO Trace/Diff, DMA/IOMMU Verifier, `VirtPci`/`MockNvme`/`MockUsb`, IOCTL Fuzzer, Hot-Unplug) |
| **7** | [`std-devtools-gui-library.md`](std-devtools-gui-library.md) | `gui` | Retained Scene Tree, Immediate-Mode `UiFrame`, MVU/Signal UI over `$std::disp`/`$std::graphics`, Box-Model Layout Debugger, HiDPI & `sRGB`/`Display-P3`/`Rec.2020`/HDR Token Studio, MSDF Font/BiDi & Spring/Bezier Scrubber, Native Menus/Tray/Dialogs/DnD/Clipboard/IME/App Bundler, Live Widget Inspector & Overdraw HUD, UIA/AT-SPI2/NSAccessibility Auditor, Synthetic Input + GPU SSIM Snapshot Runner |

## 1.1.1 Merged Function Modules of the Developer Tool Libraries

The former stand alone tool modules are merged by function into one module per area; each module has one facade `vpi.vtra`, one expanded specification, one status checklist per part and one small test suite (`vetra/tests/stdlib/devtools_<module>`). Names follow the function, never the reference tool (reference tools appear only in the specifications as prose and mapping tables).

| # | Member Spec File | Module | Parts (function based) |
| :-: | :--- | :--- | :--- |
| **8** | [`std-devtools-profiler-library.md`](std-devtools-profiler-library.md) | `profiler` | `allocation_profile`, `allocation_timing`, `call_count`, `call_tree`, `line_cost`, `line_resource`, `memory_line`, `stack_sampler` |
| **9** | [`std-devtools-debugger-library.md`](std-devtools-debugger-library.md) | `debugger` | `step_debug`, `step_debug_enhanced`, `console_debug`, `debug_adapter`, `line_trace`, `print_inspect` |
| **10** | [`std-devtools-type-checker-library.md`](std-devtools-type-checker-library.md) | `type_checker` | `incremental_check`, `scale_check`, `standard_check`, `strict_check`, `legacy_check` |
| **11** | [`std-devtools-code-quality-library.md`](std-devtools-code-quality-library.md) | `code_quality` | `fast_lint`, `style_lint`, `semantic_lint`, `security_lint`, `code_format`, `identifier_spell`, `word_spell`, `complexity_gate`, `complexity_metric`, `import_boundary`, `dead_prune`, `dead_remove`, `unused_find`, `dependency_check` |
| **12** | [`std-devtools-testing-library.md`](std-devtools-testing-library.md) | `testing` | `test_run`, `unit_test`, `property_test`, `coverage_plugin`, `test_mock`, `parallel_test`, `async_test`, `benchmark`, `line_coverage`, `session_run`, `environment_matrix`, `disposable_container`, `web_request_mock`, `web_response_mock`, `browser_automation` |
| **13** | [`std-devtools-source-parsing-library.md`](std-devtools-source-parsing-library.md) | `source_parsing` | `syntax_tree`, `concrete_tree`, `incremental_parse` |
| **14** | [`std-devtools-terminal-ui-library.md`](std-devtools-terminal-ui-library.md) | `terminal_ui` | `terminal_render`, `escape_color`, `escape_text`, `terminal_app`, `file_view`, `interactive_shell`, `prompt_repl`, `line_editor` |
| **15** | [`std-devtools-editor-support-library.md`](std-devtools-editor-support-library.md) | `editor_support` | `language_server`, `semantic_token`, `syntax_highlight`, `editor_widget` |

## 1.2 Declarative `$pkg` Manifest & Prelude Registration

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

## 2.1 File Watcher, Debouncer & Rich Source Diagnostics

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
    $list[SourceSpan]: replace_spans;
    $list[string]: replacements;
    bool is_safe_auto_apply;
}

$struct: Diagnostic {
    string code;               # e.g., "A11Y-CONTRAST-001", "FW-STACK-04", "DRV-DMA-BOUNDS"
    Severity severity;
    string headline;
    $list[SourceSpan]: primary_spans;
    $list[SourceSpan]: secondary_notes;
    Option[string] help_text;
    $list[CodeFix]: fixes;
    Option[string] doc_url;                # rule documentation (SARIF `helpUri`, LSP `codeDescription.href`)
    $list[string] tags;                    # "unnecessary" | "deprecated" (LSP DiagnosticTag), "security", "a11y", ...
    Option[string] fingerprint;            # stable hash for baselining/dedup (SARIF `partialFingerprints`)

    $fn:"render_ansi"(u16 terminal_width, bool color_enabled) -> string;       # COMPUTE
    $fn:"to_sarif_json"() -> string;                                              # COMPUTE
    $fn:"to_lsp_diagnostic_json"() -> string;                                     # COMPUTE
    $fn:"batch_to_sarif"($list[Diagnostic] &diags) -> string;                          # COMPUTE: one `run` (used by the CLI example)
    $fn:"validate"(&$list[SourceFileView] files) -> Result[$void, DevtoolsError]; # COMPUTE: every span in range, on UTF-8 char boundaries, line/col consistent with byte offsets
}

$struct: SourceFileView { string path; string text; }

$enum: WatchEventKind {
    Created,
    Modified,
    Removed,
    Renamed,
    AttribChanged,                 # chmod/xattr only (reported when `watch_attributes(true)`)
    Overflow                       # kernel queue overflowed: subscriber must rescan the root
}

$struct: FileWatchEvent {
    WatchEventKind kind;
    string path;
    Option[string] previous_path;
    u64 monotonic_ns;
    bool is_dir;
}

$class: "FileWatcher" {
    $field: $list[string] watch_roots;
    $field: $list[string] include_globs;
    $field: $list[string] ignore_globs;
    $field: u64 debounce_ms;

    $fn:"new"(u64 debounce_ms) -> FileWatcher;
    $fn:"add_root"(string dir, bool recursive) -> $handle[Result[$void, DevtoolsError]];   # ASYNC: registers kernel watches (recursive roots are walked)
    $fn:"remove_root"(string dir) -> $handle[Result[$void, DevtoolsError]];
    $fn:"poll_batch"(u64 timeout_ms) -> $handle[Result[$list[FileWatchEvent], DevtoolsError]];   # ASYNC: parks until events arrive or the timeout elapses (empty list)
    $fn:"respect_gitignore"(bool on) -> $void;               # `.gitignore`/`.ignore`/`.git/info/exclude`/global excludes with gitignore precedence (later rule wins, `!` negation, trailing `/` = dirs only, `**`)
    $fn:"watch_attributes"(bool on) -> $void;
    $fn:"follow_symlinks"(bool on) -> $void;                  # default false; loops detected by (dev, inode)
    $fn:"set_backend"(WatchBackend backend) -> $void;
    $fn:"rescan"(string root) -> $handle[Result[$list[FileWatchEvent], DevtoolsError]];     # after Overflow: synthesises Created/Removed/Modified from a directory diff
}

$enum: WatchBackend { Auto, Inotify, Fanotify, FsEvents, Kqueue, ReadDirectoryChanges, Poll(u64 interval_ms) }
```

**Watcher semantics (normative)**

| Topic | Rule |
| :--- | :--- |
| Backends | Linux `inotify` (per-directory watches; `IN_CLOSE_WRITE`, `IN_MOVED_FROM/TO` correlated by cookie, `IN_CREATE`, `IN_DELETE`, `IN_ATTRIB`, `IN_Q_OVERFLOW`) or `fanotify` (mount/filesystem marks, needs `CAP_SYS_ADMIN`, no per-directory watch cost); macOS `FSEvents` (stream per root, latency = `debounce_ms`, `kFSEventStreamCreateFlagFileEvents`) or `kqueue` for single files; Windows `ReadDirectoryChangesW` with `FILE_NOTIFY_CHANGE_FILE_NAME|DIR_NAME|LAST_WRITE|SIZE` and overlapped I/O; network/FUSE/WSL1 paths fall back to `Poll(interval)` stat scanning |
| Debounce | events per path are merged within `debounce_ms` (default `50`): `Created+Modified -> Created`, `Modified*N -> Modified`, `Created+Removed -> (dropped)`, `Removed+Created -> Modified` (editor atomic-replace); the batch is emitted once the path has been quiet for `debounce_ms` or `max_wait_ms` (default `1000`) has elapsed |
| Atomic-save patterns | recognised: write-temp + rename-over (Vim `4913`/`.swp`, JetBrains `___jb_tmp___`, VS Code `*.tmp`), truncate + write, backup `~` files; temp names are matched by the built-in `editor_temp_globs` and dropped, the final rename is reported as `Modified` on the target |
| Rename pairing | `Renamed { previous_path }` only when both halves are seen within `debounce_ms`; otherwise `Removed` + `Created` (never a lone half-rename) |
| Overflow | inotify `IN_Q_OVERFLOW`, `FSEvents` `MustScanSubDirs`, or a `ReadDirectoryChangesW` zero-byte return emit `Overflow`; consumers call `rescan`. `ERR_DEVTOOLS_WATCH_LIMIT_EXCEEDED` is returned by `add_root` when `max_user_watches`/`max_user_instances` are exhausted (the message includes the sysctl to raise) |
| Ordering | events from one root are delivered in kernel order after merging; across roots only `monotonic_ns` orders them |
| Resource use | `O(D)` kernel watches for `D` directories on inotify (about 1 KiB of kernel memory per watch), `O(1)` on FSEvents/fanotify-mount |

### Diagnostic model and tool-format mappings

| `Severity` | SARIF `level` | LSP `DiagnosticSeverity` | Terminal colour |
| :--- | :--- | :--- | :--- |
| `Error` | `error` | `1 Error` | red |
| `Warning` | `warning` | `2 Warning` | yellow |
| `Info` | `note` | `3 Information` | blue |
| `Hint` | `note` (+ `kind: informational`) | `4 Hint` | cyan |
| `A11yViolation` | `error` (rule property `tags: ["accessibility"]`) | `1 Error` (+ tag in `code`) | magenta |
| `SafetyHazard` | `error` (rule property `security-severity: 9.0`) | `1 Error` | bold red |

- **Spans**: `byte_start/byte_end` are UTF-8 byte offsets (half-open); `line_*`/`col_*` are 1-based lines and 1-based **Unicode scalar** columns. LSP output converts to the protocol's 0-based line and **UTF-16 code unit** character offsets (the default `positionEncoding`; `utf-8`/`utf-32` are used when negotiated), computed from the file text, so a diagnostic on `😀x` points at the correct character. SARIF output uses `region.startLine/startColumn/endLine/endColumn` (1-based, columns in UTF-16 code units by default) plus `byteOffset`/`byteLength`.
- **SARIF 2.1.0 structure** produced by `batch_to_sarif`: `$schema`, `version "2.1.0"`, one `run` per producing tool with `tool.driver { name, version, informationUri, rules[] }` (one rule per distinct `code`, with `helpUri`, `defaultConfiguration.level`), `results[]` (`ruleId`, `ruleIndex`, `level`, `message.text`, `locations[]` from `primary_spans`, `relatedLocations[]` from `secondary_notes`, `fixes[]` from `CodeFix` as `artifactChanges[].replacements[]`, `partialFingerprints.primaryLocationLineHash` from `fingerprint`), `artifacts[]` (with `hashes.sha-256` when file content is available), `invocations[]` (`executionSuccessful`, exit code). Output is deterministic (sorted by file, line, column, rule) so it can be diffed and uploaded to code-scanning services; the schema validation test is in Section 10.
- **`render_ansi` layout** (rustc/ariadne/miette style): `error[CODE]: headline`, ` --> path:line:col`, gutter with line numbers, source line, caret underline (`^^^^` primary, `----` secondary) with the span `label_message` at the end, `= help: ...`, then each fix as a diff hunk. Multi-line spans draw a left bracket; tabs expand to 4 columns; width is measured with Unicode display width; lines longer than `terminal_width` are elided around the span with `…`. With `color_enabled == false` (or `NO_COLOR`) the same layout is rendered with ASCII only (`|`, `^`, `-`, `+`/`-` for diff lines).
- **Fix safety**: `is_safe_auto_apply` fixes may be applied by `vetra fix`; others are shown only. Overlapping fixes from different diagnostics are rejected at apply time (the first by source order wins, the rest are reported as conflicts).

## 2.2 Cross-Domain Live Telemetry Bridge (`TelemetryStream`)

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

$enum: RingPolicy { DropOldest, DropNewest }                    # a producer is never blocked: ring-full resolves by dropping, counted in `dropped_frames`

$class: "TelemetryStream" {
    $field: string endpoint_uri; # "mem://ring0", "unix:///run/dev.sock", "ws://127.0.0.1:9229"

    $fn:"create_ring"(string channel_name, u64 capacity_bytes) -> Result[TelemetryStream, DevtoolsError];         # COMPUTE: shared-memory ring (`$tier2_dram`, `shm_open`/section)
    $fn:"connect"(string endpoint_uri) -> $handle[Result[TelemetryStream, DevtoolsError]];                         # ASYNC (socket/WebSocket handshake)
    $fn:"publish"(TelemetryFrame frame) -> $handle[Result[$void, DevtoolsError]];                       # ASYNC: remote endpoints; ring endpoints complete immediately
    $fn:"try_publish"(TelemetryFrame frame) -> Result[$void, DevtoolsError];                            # COMPUTE: lock-free ring push, never parks (use from ISR bottom halves / RTT readers)
    $fn:"subscribe"($list[TelemetryChannelKind] filter) -> $chan[TelemetryFrame];                       # delivered through a `$chan[T]`; `recv` is ASYNC
    $fn:"set_ring_policy"(RingPolicy p) -> $void;
    $fn:"stats"() -> TelemetryStats;                                                                          # COMPUTE
    $fn:"resume_from"(u64 last_seq) -> $handle[Result[u64, DevtoolsError]];                             # ASYNC: remote replay of frames > last_seq still in the producer ring; returns frames recovered
}

$struct: TelemetryStats { u64 published; u64 dropped_frames; u64 bytes; u64 subscribers; u64 max_lag_frames; }
```

**Wire format** (`unix://`, `ws://` binary messages, and the ring slot header; little-endian):

| Offset | Size | Field | Notes |
| :-: | :-: | :--- | :--- |
| 0 | 4 | `magic` | `0x56545631` (`VTV1`) |
| 4 | 2 | `version` | `1`; readers reject higher majors (`ERR_DEVTOOLS_TELEMETRY_PROTOCOL`) |
| 6 | 2 | `channel` | `TelemetryChannelKind` ordinal |
| 8 | 8 | `seq_id` | per-stream monotonically increasing; gaps = drops |
| 16 | 8 | `timestamp_ns` | `CLOCK_MONOTONIC_RAW` of the producer |
| 24 | 2 | `tag_len` | `source_tag` UTF-8 length (<= 255) |
| 26 | 2 | `flags` | bit0 payload zstd-compressed, bit1 reserved |
| 28 | 4 | `payload_len` | <= `max_frame_bytes` (default 1 MiB) |
| 32 | `tag_len` + `payload_len` | tag, payload | |
| end | 4 | `crc32c` | over header+tag+payload (hardware CRC32C) |

- **Ring semantics**: single-producer-per-channel or multi-producer slots with Vyukov-style sequence numbers; consumers keep their own read cursor (a slow consumer never blocks producers; it observes `seq_id` gaps and `max_lag_frames`). `DropOldest` overwrites the oldest unread slot, `DropNewest` discards the incoming frame; both increment `dropped_frames` and emit a synthetic `DaemonHealth` frame `{"dropped": n}` at most once per second.
- **Security**: `unix://` sockets are `0600` and verified with `SO_PEERCRED` (same uid unless `allow_uids`); `ws://` endpoints bind to loopback only and require a one-time token (`?token=`, constant-time compare) and a matching `Origin` (blocks DNS-rebinding/browser CSRF); remote binding requires `wss://` + mutual TLS and is `ERR_DEVTOOLS_TELEMETRY_AUTH_DENIED` otherwise.
- **Export bridges**: `OtlpExporter` maps frames to OpenTelemetry OTLP/gRPC/HTTP spans and metrics (`GuiFrameMetrics` -> histogram `gui.frame.duration`, `WebCoreWebVitals` -> `web.vitals.*`), `ChromeTraceWriter` writes the Chrome Trace Event JSON (`ph: "X"/"B"/"E"/"C"`, microsecond timestamps) loadable in Perfetto/`chrome://tracing`, and `PprofWriter` writes profile.proto for sampled channels.

---

# 3. DEVTOOLS WORKBENCH STATE MACHINE (`$stmac`)

- **CRITICAL INVARIANT**: Every individual state inside `$stmac` MUST strictly be declared as an individual `$struct: $state_*`.

```vetra
$struct: $state_idle           { $id: 0; string active_profile; bool clean_workspace; }
$struct: $state_watching       { $id: 1; u32 watched_files; u64 last_event_ns; }
$struct: $state_building       { $id: 2; string target_triple; u32 dirty_modules; }
$struct: $state_hot_reloading  { $id: 3; u32 hmr_modules_patched; f64 patch_ms; }
$struct: $state_flashing_target{ $id: 4; string probe_serial; f64 progress_pct; }
$struct: $state_inspecting     { $id: 5; u32 attached_sessions; u64 frames_captured; }
$struct: $state_verifying      { $id: 6; u32 tests_passed; u32 a11y_or_safety_warnings; }
$struct: $state_faulted        { $id: 7; string error_code; string diagnostic_summary; }

$stmac: ($name <- "devtools_workbench_fsm"; $model <- "deterministic-finite-automaton") {
    $current_state: &$state_idle;

    $transition: ($from <- &$state_idle, $to <- &$state_watching, $guard <- (start_watch == true)) {
        $current_state <- &$state_watching;
    }
    $transition: ($from <- &$state_watching, $to <- &$state_building, $guard <- (fs_change == true && watched_files > 0u)) {
        $current_state <- &$state_building;
    }
    $transition: ($from <- &$state_building, $to <- &$state_hot_reloading, $guard <- (web_or_ui_delta == true)) {
        $current_state <- &$state_hot_reloading;
    }
    $transition: ($from <- &$state_building, $to <- &$state_flashing_target, $guard <- (fw_image_ready == true)) {
        $current_state <- &$state_flashing_target;
    }
    $transition: ($from <- &$state_building, $to <- &$state_inspecting, $guard <- (sys_or_gui_ready == true)) {
        $current_state <- &$state_inspecting;
    }
    $transition: ($from <- &$state_hot_reloading, $to <- &$state_verifying, $guard <- (patch_applied == true)) {
        $current_state <- &$state_verifying;
    }
    $transition: ($from <- &$state_flashing_target, $to <- &$state_inspecting, $guard <- (flash_ok == true && progress_pct >= 100.0)) {
        $current_state <- &$state_inspecting;
    }
    $transition: ($from <- &$state_inspecting, $to <- &$state_verifying, $guard <- (run_checks == true)) {
        $current_state <- &$state_verifying;
    }
    $transition: ($from <- &$state_verifying, $to <- &$state_watching, $guard <- (checks_ok == true && a11y_or_safety_warnings == 0u)) {
        $current_state <- &$state_watching;
    }
    # `fault` from every non-terminal state (explicit edges replace the former wildcard `from: *`)
    $transition: ($from <- &$state_watching, $to <- &$state_faulted, $guard <- (fault == true)) {
        $current_state <- &$state_faulted;
    }
    $transition: ($from <- &$state_building, $to <- &$state_faulted, $guard <- (fault == true)) {
        $current_state <- &$state_faulted;
    }
    $transition: ($from <- &$state_hot_reloading, $to <- &$state_faulted, $guard <- (fault == true)) {
        $current_state <- &$state_faulted;
    }
    $transition: ($from <- &$state_flashing_target, $to <- &$state_faulted, $guard <- (fault == true)) {
        $current_state <- &$state_faulted;
    }
    $transition: ($from <- &$state_inspecting, $to <- &$state_faulted, $guard <- (fault == true)) {
        $current_state <- &$state_faulted;
    }
    $transition: ($from <- &$state_verifying, $to <- &$state_faulted, $guard <- (fault == true)) {
        $current_state <- &$state_faulted;
    }
    $transition: ($from <- &$state_faulted, $to <- &$state_watching, $guard <- (reset == true)) {
        $current_state <- &$state_watching;
    }
    $transition: ($from <- &$state_verifying, $to <- &$state_building, $guard <- (checks_failed == true && fs_change == true)) {
        $current_state <- &$state_building;       # a failing check plus a new edit goes straight back to build
    }
}
```

- `verifying -> watching` requires zero accessibility/safety warnings; with warnings the machine stays in `verifying` until an edit arrives (`checks_failed && fs_change`) or `fault`/`reset` is raised, so a regression is never silently accepted. `fs_change` events arriving while `building` are coalesced into the next build (the dirty set is merged by the build graph).

The authoritative `$export` block of the package umbrella is in Section 11.

---

# 4. PACKAGE-WIDE CROSS-DOMAIN WORKED EXAMPLES

## 4.1 Example 1 — Firmware SWD Flash + Live RTT Telemetry Rendered in a Split-Pane TUI Dashboard
```vetra
at $env:$path::$default <- "std.devtools" get .

$async $fn:"firmware_monitor_tui"(string elf_path, string svd_path) -> Result[$void, AnyError] {
    $var: firmware.ElfReport elf_rep <- firmware.ElfAnalyzer::analyze(elf_path)?;
    $var: firmware.SwdProbe probe <- firmware.SwdProbe::open_first("STM32H743VI")?;
    probe.flash_elf(elf_path, verify <- true)?;

    $var: tui.TerminalSession term <- tui.TerminalSession::enter_raw(alt_screen <- true, mouse <- true)?;
    $var: tui.CellBuffer front <- tui.CellBuffer::new(term.size());
    $var: tui.CellBuffer back <- tui.CellBuffer::new(term.size());
    $var: $list[string] rtt_lines <- [];

    $loop {
        $var: $list[u8] chunk <- probe.rtt_read_channel(0u);
        $if (chunk.len() > 0u) { rtt_lines.push(string::from_utf8_lossy(&chunk)); }

        $var: $list[tui.Rect] panes <- tui.Layout::horizontal([
            tui.Constraint::Percentage(35), tui.Constraint::Fill(1)
        ]).split(back.area());

        tui.Paragraph::new(elf_rep.format_memory_bars()).block(tui.Block::bordered().title("Flash/SRAM")).render(panes[0], &mut back);
        tui.List::new(&rtt_lines).block(tui.Block::bordered().title("RTT Live")).render(panes[1], &mut back);
        term.flush_diff(&front, &back)?;
        front.swap_from(&back);
        $if (term.poll_key_timeout(16u) === Some(tui.KeyCode::Char('q'))) { $break; }
    }
    $ret Ok(());
}
```

## 4.2 Example 2 — CLI Command (`$@Cli`) Auditing Web UI Design Tokens & WCAG Contrast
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

$fn:"main"() -> ExitCode {
    $var: UxAuditCli args <- UxAuditCli::parse_env();
    $var: $list[Diagnostic] diags <- DesignTokenCompiler::from_file(args.tokens_json)
        .validate_contrast(ContrastLevel::from_str(args.wcag_level));

    $if (args.json_output) {
        println("{}", Diagnostic::batch_to_sarif(&diags));
    } $else {
        for (d in diags) { eprintln("{}", d.render_ansi(100u, true)); }
    }
    $if (diags.is_empty()) { $ret ExitCode::OK; }
    $ret ExitCode::DATAERR;
}
```

## 4.3 Example 3 — Kernel QEMU Test Harness + Lockdep Cycle Detection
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

## 4.4 Example 4 — Native GUI Live Widget Inspector + GPU SSIM Snapshot Assertion
```vetra
at $env:$path::$default <- "std.devtools.gui" get .

$test: "checkout_dialog_visual_and_a11y_regression" {
    $var: gui.RetainedApp app <- build_checkout_app();
    $var: $list[gui.A11yIssue] a11y_issues <- gui.A11yTreeBridge::audit_tree(&app.root_node());
    assert_eq(a11y_issues.len(), 0u);

    gui.SnapshotHarness::assert_gui_snapshot(
        app <- &app,
        baseline_png <- "tests/golden/checkout_dark_2x.png",
        scale_factor <- 2.0,
        min_ssim <- 0.998
    ).await_blocking_in_test().unwrap();
}
```

## 4.5 Example 5 — Edit loop: watcher -> incremental build -> SARIF + LSP, with remote cache
```vetra
at $env:$path::$default <- "std.devtools" get { "FileWatcher", "WorkbenchBuildGraph", "LspDiagnosticBridge", "SarifReportAggregator", "TelemetryStream", "DevtoolsError", "WatchEventKind" }

$async $fn:"dev_loop"(string root) -> Result[$void, DevtoolsError] {
    $var: FileWatcher w <- FileWatcher::new(50u64);
    w.respect_gitignore(true);
    await w.add_root(root, true)?;
    $var: WorkbenchBuildGraph g <- WorkbenchBuildGraph::new("target/.devcache");
    g.set_remote_cache(Some("grpcs://cache.internal:443"), CacheMode::ReadWrite);
    $var: TelemetryStream tele <- TelemetryStream::create_ring("workbench", 4194304u64)?;

    $loop {
        $var: $list[FileWatchEvent] evs <- await w.poll_batch(1000u64)?;
        $if (evs.is_empty()) { $continue; }
        $if (evs.iter().any($lambda(&FileWatchEvent e): e.kind == WatchEventKind::Overflow)) {
            evs = await w.rescan(root)?;
        }
        g.mark_dirty(evs.iter().map($lambda(&FileWatchEvent e): e.path.clone()).collect());
        $match (await g.execute_topological_parallel(16u16)) {
            Ok(n)    => { tele.try_publish(status_frame("built", n))?; },
            Err(DevtoolsError::ERR_DEVTOOLS_BUILD_STEP_FAILED(failed)) => {
                $var: $list[Diagnostic] diags <- g.collect_diagnostics();
                $std::io::println("{}", LspDiagnosticBridge::publish_diagnostics_jsonrpc("file:///ws/main.vt", &diags));
                tele.try_publish(status_frame("failed", failed))?;
            },
            Err(e) => { $ret Err(e); }
        }
    }
}
```

---

# 5. INCREMENTAL CONTENT-ADDRESSED BUILD GRAPH & LSP DIAGNOSTIC BRIDGE (`$std::devtools::core`)

```vetra
$enum: CacheMode { Disabled, ReadOnly, ReadWrite }
$enum: FailurePolicy { StopAtFirst, KeepGoing }
$enum: SandboxMode { None, TempDirOnly, Namespaced }          # Namespaced = Linux user/mount/net namespaces (Bazel linux-sandbox style)

$struct: BuildTask {
    string id;
    $list[string] command;                 # argv, no shell
    $list[string] inputs;                  # files and globs (hashed by content)
    $list[string] outputs;
    $list[string] depends_on;              # task ids
    $map[string, string] env;              # only these variables enter the action key
    string tool_version;                   # compiler/linter version string (part of the key)
    bool cacheable <- true;
}

$class: "WorkbenchBuildGraph" {
    $fn:"new"(string cache_dir) -> WorkbenchBuildGraph;
    $fn:"add_task"(BuildTask task) -> Result[$void, DevtoolsError];                    # COMPUTE: duplicate id -> ERR_DEVTOOLS_BUILD_GRAPH_CYCLE("invalid graph: duplicate task id ...") (the variant covers all graph-structure errors)
    $fn:"validate"() -> Result[$void, DevtoolsError];                                          # COMPUTE: unknown dependency or cycle -> ERR_DEVTOOLS_BUILD_GRAPH_CYCLE with the offending path; also run implicitly by execute_topological_parallel
    $fn:"compute_blake3_input_digest"($list[string] source_files) -> $handle[Result[string, DevtoolsError]];     # ASYNC (reads files); hex digest
    $fn:"execute_topological_parallel"(u16 max_workers) -> $handle[Result[u32, DevtoolsError]];             # ASYNC: returns the number of tasks executed (cache hits excluded); first failure carries the failed-task count
    $fn:"mark_dirty"($list[string] changed_paths) -> $void;                            # COMPUTE: invalidates tasks whose inputs changed (reverse-dependency walk)
    $fn:"set_remote_cache"(Option[string] endpoint, CacheMode mode) -> $void;          # Bazel Remote Execution API v2 compatible CAS + ActionCache
    $fn:"set_failure_policy"(FailurePolicy p) -> $void;
    $fn:"set_sandbox"(SandboxMode m) -> $void;
    $fn:"explain"(string task_id) -> string;                                               # COMPUTE: which input/env/tool change invalidated the task (first differing component of the action key)
    $fn:"collect_diagnostics"() -> $list[Diagnostic];                                        # COMPUTE: parsed from tool output (rustc/clang/gcc JSON or SARIF) of failed tasks
    $fn:"critical_path"() -> $list[string];                                                  # COMPUTE: longest dependency chain by recorded durations
    $fn:"prune_cache"(u64 max_bytes) -> $handle[Result[u64, DevtoolsError]];           # ASYNC: LRU eviction; returns bytes freed
}

$class: "LspDiagnosticBridge" {
    $fn:"publish_diagnostics_jsonrpc"(string file_uri, &$list[Diagnostic] diags) -> string;     # COMPUTE: `textDocument/publishDiagnostics` notification (with `Content-Length` framing via `frame_message`)
    $fn:"frame_message"(string json) -> string;                                                  # `Content-Length: N\r\n\r\n<json>` (N in bytes)
    $fn:"code_actions"(string file_uri, &SourceSpan range, &$list[Diagnostic] diags) -> string;  # COMPUTE: `textDocument/codeAction` response from CodeFix (quickfix kind, `isPreferred` for safe fixes)
    $fn:"serve_stdio"(&DiagnosticSource src) -> $handle[Result[$void, DevtoolsError]]; # ASYNC: minimal LSP server (initialize, didOpen/didChange/didSave, publishDiagnostics pull+push, shutdown/exit)
}

$class: "SarifReportAggregator" {
    $fn:"merge_runs"(&$list[$list[Diagnostic]] tool_runs) -> string;
    $fn:"baseline"(string sarif_json, string baseline_sarif_json) -> string;                     # sets `baselineState: new|unchanged|absent|updated` using fingerprints
}
```

- **Action key** of a task: `BLAKE3(len-prefixed: tool_version, argv, sorted env subset, [(path, BLAKE3(file bytes))] for inputs, output paths)`; outputs are stored in a local content-addressed store `<cache_dir>/cas/<hash[0:2]>/<hash>` and the action result (`outputs -> hashes`, exit code, stdout/stderr) in `<cache_dir>/ac/<key>`; a hit restores outputs by hardlink/reflink (copy fallback). Writes use temp + atomic rename; a hash mismatch on read -> `ERR_DEVTOOLS_CACHE_CORRUPT` and the entry is evicted and rebuilt. Remote cache follows REAPI v2 (`FindMissingBlobs`, `BatchUpdateBlobs`, `GetActionResult`); failures degrade to local-only with `ERR_DEVTOOLS_CACHE_REMOTE_FAILED` logged once.
- **Scheduling**: Kahn topological order with ready tasks ordered by *critical-path length* (longest remaining chain) to minimise makespan; `max_workers` bounds concurrent spawns; each running task is one `$routine` awaiting its child process. Cycle detection runs in `validate()` / at the start of execution (DFS colouring, `O(V + E)`), and the error message lists the cycle path (`a -> b -> c -> a`).
- **Hermeticity**: `SandboxMode::TempDirOnly` runs the task in a scratch directory containing only declared inputs (symlinks), so an undeclared input read fails the action instead of poisoning the cache (`ERR_DEVTOOLS_SANDBOX_VIOLATION`); `Namespaced` additionally removes network and hides the rest of the file system.
- **See also**: the producers of diagnostics, fixes and dead-code tags that feed this bridge (rule engine, autofix, baselines, `Unnecessary` tags, code-action and formatting hooks) are specified in [`../core/std-lint-and-analysis-library.md`](../core/std-lint-and-analysis-library.md) Sections 3, 5, 12 and 13; semantic tokens in [`../core/std-syntax-highlighting-library.md`](../core/std-syntax-highlighting-library.md) Section 7.
- **LSP details**: the bridge speaks LSP 3.17: positions are 0-based line + UTF-16 offsets (or the negotiated `positionEncoding`), `Diagnostic.code`/`codeDescription.href`/`source`/`tags` (`Unnecessary=1`, `Deprecated=2`) and `relatedInformation` (from `secondary_notes`) are populated; diagnostics are replaced per document version (`version` field) so stale results are never shown after an edit; `fixes` become `CodeAction` with `edit.changes[uri][]` text edits.

---

# 6. TYPED ERROR MODEL & EDGE CASES (`$std::devtools::core`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `DevtoolsError` -> `@error_band("E10520..E10539")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E10520..E10539")
$enum: DevtoolsError : uint16 {
    ERR_DEVTOOLS_WATCH_ROOT_MISSING(string), # 10520: root directory does not exist or permission denied (legacy ErrWatchRootMissing)
    ERR_DEVTOOLS_WATCH_LIMIT_EXCEEDED = 10521, # Linux inotify max_user_watches exhausted (legacy ErrWatchLimitExceeded)
    ERR_DEVTOOLS_TELEMETRY_RING_FULL = 10522,  # TelemetryStream non-blocking publish dropped frame (legacy ErrTelemetryRingFull)
    ERR_DEVTOOLS_TELEMETRY_ENDPOINT_CLOSED = 10523, # remote unix/ws TelemetryStream disconnected (legacy ErrTelemetryEndpointClosed)
    ERR_DEVTOOLS_BUILD_GRAPH_CYCLE(string),  # 10524: cyclic dependency detected in WorkbenchBuildGraph (legacy ErrBuildGraphCycle)
    ERR_DEVTOOLS_BUILD_STEP_FAILED(u32),     # 10525: N tasks failed during execute_topological_parallel (legacy ErrBuildStepFailed)
    ERR_DEVTOOLS_SARIF_SERIALIZE_FAILED = 10526, # (legacy ErrSarifSerializeFailed)
    ERR_DEVTOOLS_WATCH_OVERFLOW = 10527,     # kernel event queue overflowed (consumer must `rescan`)
    ERR_DEVTOOLS_TELEMETRY_PROTOCOL(string), # 10528: bad magic/version/CRC/oversize frame
    ERR_DEVTOOLS_TELEMETRY_AUTH_DENIED = 10529, # token/peer credential/Origin check failed
    ERR_DEVTOOLS_CACHE_CORRUPT(string),      # 10530: CAS entry hash mismatch (entry evicted)
    ERR_DEVTOOLS_CACHE_REMOTE_FAILED(string), # 10531: remote cache unreachable/unauthorised (degraded to local)
    ERR_DEVTOOLS_SANDBOX_VIOLATION(string),  # 10532: task touched an undeclared input/output or the network
    ERR_DEVTOOLS_INVALID_GLOB(string),       # 10533: malformed include/ignore/input glob
    ERR_DEVTOOLS_LSP_PROTOCOL(string),       # 10534: malformed JSON-RPC / unsupported LSP method or encoding
    ERR_DEVTOOLS_SPAN_INVALID(string),       # 10535: span out of range, not on a char boundary or inconsistent line/col
    ERR_DEVTOOLS_NOT_SUPPORTED = 10536,      # watch backend/feature absent on this platform
    ERR_DEVTOOLS_CANCELLED = 10537,          # handle dropped / CancelToken fired
    ERR_DEVTOOLS_TOOL_NOT_FOUND(string),     # 10538: external tool (probe, qemu, linker) missing from PATH
    ERR_DEVTOOLS_IO_ERRNO(i32)               # 10539: any other errno (payload)
}

$fn:"devtools_error_message"(DevtoolsError err) -> string;
```

Legacy `ErrXxx` spellings remain accepted aliases for one migration cycle.

**Edge cases**:
- `FileWatcher::poll_batch` coalesces rapid editor save-rename-truncate bursts within `debounce_ms` so downstream rebuilds trigger once per logical save.
- `TelemetryStream::publish`/`try_publish` never block real-time producers (`FirmwareRtt`, `DriverMmioTrace`); when the shared-memory ring is full, it drops the oldest/newest frame according to ring policy and increments a dropped-frame counter (`try_publish` additionally returns `ERR_DEVTOOLS_TELEMETRY_RING_FULL` so callers that care can count).
- `Diagnostic::render_ansi` degrades gracefully when `color_enabled == false` (or `NO_COLOR` is set) using ASCII box-drawing (`|`, `^`, `-`) instead of ANSI escape sequences.
- A span whose `byte_start` is inside a multi-byte character is rejected by `Diagnostic::validate` (`ERR_DEVTOOLS_SPAN_INVALID`) and rendered as a whole-line span rather than panicking.
- Symlink loops under a recursive root are detected by `(dev, inode)` and the loop edge is skipped with a `Hint` diagnostic; deleting a watched root emits `Removed` for the root and the watcher keeps running (the root is re-armed when it reappears).
- `execute_topological_parallel` with `FailurePolicy::StopAtFirst` cancels running tasks (SIGTERM, then SIGKILL after `2 s`) and returns `ERR_DEVTOOLS_BUILD_STEP_FAILED(1)`; `KeepGoing` finishes independent tasks and returns the total failed count.

---

# 7. THREAD-SAFETY, OWNERSHIP & COMPLEXITY SUMMARY

| Type | Send | Sync | Ownership | Time Complexity |
| :--- | :-: | :-: | :--- | :--- |
| `FileWatcher` | yes | no | Owns OS `inotify`/`kqueue`/`ReadDirectoryChangesW` handle | `O(E)` per `poll_batch` (`E` events) |
| `Diagnostic` / `SourceSpan` | yes | yes (value data) | Owns spans & fix strings | `O(S)` render (`S` spans) |
| `TelemetryStream` | yes | yes (lock-free SPSC/MPMC ring) | Owns ring mapping or socket | `O(1)` publish/subscribe |
| `WorkbenchBuildGraph` | yes | yes (atomic DAG scheduler) | Owns task DAG & BLAKE3 cache | `O(V + E)` topological exec; `O(V + E)` `mark_dirty` |
| `LspDiagnosticBridge` | yes | no (one client per instance) | Owns stdio framing state | `O(D)` per publish |
| `SarifReportAggregator` | yes | yes (stateless) | none | `O(R)` merge (`R` results) |

---

# 8. EQUIVALENT FEATURES IN OTHER STANDARD LIBRARIES (MIGRATION TABLES)

| Capability | C / C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Cross-OS FileWatcher | `libuv` (`uv_fs_event`), `inotify`, `efsw`, watchman | `watchdog` | `notify` crate (+ `notify-debouncer-full`) | `java.nio.file.WatchService` | `FileWatcher` |
| Ignore rules | `libgit2` ignore | `pathspec` | `ignore` crate (ripgrep) | JGit `IgnoreNode` | `respect_gitignore` |
| Annotated Diagnostics | Clang `DiagnosticsEngine`, GCC `-fdiagnostics-*` | `rich.traceback` | `miette` / `ariadne` / `codespan-reporting` | `javac` Diagnostic | `Diagnostic`, `SourceSpan` |
| SARIF v2.1.0 / LSP | `sarif` SDKs, `clang-tidy --export-fixes` | `sarif-om`, `pygls`, `lsprotocol` | `serde-sarif`, `tower-lsp`, `lsp-types` | `sarif4j`, `lsp4j` | `to_sarif_json`, `LspDiagnosticBridge` |
| Incremental build / action cache | Bazel/Buck2/Ninja/ccache/sccache | `pants`, `doit` | `cargo` fingerprints, `sccache`, `turbo` | Gradle build cache, Maven incremental | `WorkbenchBuildGraph` (BLAKE3 + REAPI) |
| Remote cache | Bazel REAPI, `bazel-remote` | none | `sccache` (S3/GCS/Redis) | Gradle remote cache | `set_remote_cache` |
| Telemetry export | OpenTelemetry C++, `perfetto` SDK | `opentelemetry-sdk`, `pyinstrument` | `tracing` + `tracing-opentelemetry`, `tracing-chrome` | OpenTelemetry Java, JFR | `TelemetryStream`, OTLP/Chrome/pprof bridges |
| Debug/IDE protocols | `lldb-dap`, `gdb --interpreter=dap` | `debugpy` (DAP) | `codelldb` | `java-debug` (DAP) | DAP/LSP bridges in `$std::devtools::sysdev` and this module |

---

# 9. PERFORMANCE & PLATFORM NOTES

- **OS Watchers**: Linux uses `inotify` (watch recursive subtrees; watch out for `/proc/sys/fs/inotify/max_user_watches`); macOS uses `FSEvents` (kernel-coalesced per directory); Windows uses `ReadDirectoryChangesW` with `FILE_NOTIFY_CHANGE_*` overlap buffers (buffer 64 KiB; overflow -> `Overflow` event).
- **Content-Addressed Caching**: `WorkbenchBuildGraph` hashes inputs with BLAKE3 (`~3–6 GiB/s` SIMD) to skip unchanged build/lint/audit stages; file hashes are memoised by `(path, mtime_ns, size, inode)` so unchanged files are not re-read on every build.
- **Telemetry throughput**: ring publish `~25 ns` per frame (`try_publish`, 64 B payload, one release store + one CRC32C); `unix://` sustained `> 2 M frames/s` at 64 B, `> 3 GiB/s` at 64 KiB; `ws://` is bounded by framing and masking (`~600 k frames/s`).
- **Diagnostics cost**: `render_ansi` is `O(source bytes touched)`; sources are read once per batch and cached by `(path, mtime)`; SARIF/LSP conversion is a pure function (no I/O) except the UTF-16 offset table, which is built lazily per file (`O(file size)`, `~1 GiB/s`).
- **Memory tiers**: telemetry rings and the file-hash cache in `$tier2_dram`; CAS blobs on `$tier5_storage`; no `$tier1_vram` use (GPU frames are captured by [`std-devtools-gui-library.md`](std-devtools-gui-library.md) and shipped as `GuiFrameMetrics`).
- **Platform notes**: Windows paths are normalised to `\\?\` long form internally and reported with forward slashes in SARIF (RFC 8089 `file:` URIs with a leading `/C:/` path); macOS paths are Unicode-normalised (NFC) before hashing so HFS+/APFS normalisation differences do not split cache keys; WSL2 `/mnt/c` mounts do not deliver inotify events -> `Poll` fallback.

---

# 10. TESTING & BENCHMARK GUIDANCE

- Test `FileWatcher` debounce coalescing by writing 10 rapid modifications within `< debounce_ms` and asserting `poll_batch` emits a single `Modified` event.
- Validate `Diagnostic::to_sarif_json()` against the OASIS SARIF v2.1.0 schema in CI.
- Benchmark `TelemetryStream` throughput (frames/s) at 64-byte and 4 KiB payloads over `mem://ring0` vs. `unix://` sockets.
- Mandatory test matrix: (1) atomic-save patterns (Vim, JetBrains, VS Code) emit exactly one `Modified`, (2) rename pairing within/outside `debounce_ms`, (3) inotify overflow -> `Overflow` + `rescan` equivalence with a directory diff, (4) gitignore semantics corpus (negation, `**`, dir-only, nested ignore files), (5) UTF-16 column conversion for astral characters in LSP output, (6) SARIF schema validation + determinism (byte-identical on re-run), (7) telemetry frame CRC corruption rejected, seq-gap accounting, auth rejection, (8) action-key stability and invalidation (`explain` names the changed component), (9) cycle detection message, (10) sandbox violation on undeclared input, (11) remote-cache outage degrades to local, (12) `KeepGoing` vs `StopAtFirst` counts.

```vetra
$test: "watcher_debounces_atomic_save" {
    $var: TempDir d <- TempDir::create(None, None).await_blocking_in_test().unwrap();
    $var: FileWatcher w <- FileWatcher::new(50u64);
    w.add_root(d.path().as_str(), true).await_blocking_in_test().unwrap();
    # Vim-style: write temp, rename over target
    write_file(d.path().join("a.vt.swp"), "x");
    write_file(d.path().join("a.vt.tmp"), "new");
    rename(d.path().join("a.vt.tmp"), d.path().join("a.vt"));
    $var: $list[FileWatchEvent] evs <- w.poll_batch(500u64).await_blocking_in_test().unwrap();
    assert_eq(evs.len(), 1u64);
    assert_eq(evs[0].kind, WatchEventKind::Modified);
    assert(evs[0].path.ends_with("a.vt"));
}

$test: "lsp_positions_use_utf16_units" {
    $var: string text <- "let s = \"😀x\";";                # 😀 is 2 UTF-16 units, 4 UTF-8 bytes, 1 scalar
    $var: SourceSpan sp <- span_of(text, "x");              # byte_start 13 (9 ASCII + 4 bytes of the emoji)
    $var: string json <- Diagnostic { code: "T-1", severity: Severity::Warning, headline: "h", primary_spans: [sp],
                                       secondary_notes: [], help_text: None, fixes: [], doc_url: None, tags: [], fingerprint: None }.to_lsp_diagnostic_json();
    assert(json.contains("\"character\":11") && json.contains("\"character\":12"));   # range start = 9 + 2 (emoji) = 11, end = 12
}

$test: "build_graph_cycle_reported" {
    $var: WorkbenchBuildGraph g <- WorkbenchBuildGraph::new("/tmp/vt-cache");
    g.add_task(task("a", ["b"])).unwrap();
    g.add_task(task("b", ["a"])).unwrap();                 # structure is validated at execution / validate()
    assert_eq(g.execute_topological_parallel(4u16).await_blocking_in_test().err(),
              Some(DevtoolsError::ERR_DEVTOOLS_BUILD_GRAPH_CYCLE("a -> b -> a")));
}

$bench: "telemetry_try_publish_64b"(iterations: 100, warmup: 10) {
    $var: TelemetryStream s <- TelemetryStream::create_ring("bench", 8388608u64).unwrap();
    $var: TelemetryFrame f <- frame_64b();
    for (i in 0..1000000) { black_box(s.try_publish(f.clone())); }
}
```

---

# 11. EXPORT DECLARATIONS ($export)

This is the single authoritative `$export` block of the package umbrella (it merges the former Section 3 manifest and the addendum block):

```vetra
$export: {
    $enum: {
        Severity, WatchEventKind, WatchBackend, TelemetryChannelKind, RingPolicy, CacheMode, FailurePolicy,
        SandboxMode, DevtoolsError
    };
    $struct: {
        SourceSpan, CodeFix, Diagnostic, SourceFileView, FileWatchEvent, TelemetryFrame, TelemetryStats, BuildTask,
        $state_idle, $state_watching, $state_building, $state_hot_reloading, $state_flashing_target,
        $state_inspecting, $state_verifying, $state_faulted
    };
    $obj: {
        FileWatcher, TelemetryStream, WorkbenchBuildGraph, LspDiagnosticBridge, SarifReportAggregator,
        $std::devtools::webui, $std::devtools::tui, $std::devtools::cli, $std::devtools::firmware,
        $std::devtools::sysdev, $std::devtools::gui      # re-exported member namespaces
    };
    $fn: { devtools_error_message };
    $stmac: { devtools_workbench_fsm }
}
```
