# STANDARD GRAPHICAL USER INTERFACE (GUI) DEVELOPMENT TOOLS LIBRARY ($std::devtools::gui)

- **NOTE**: This specification defines **`$std::devtools::gui`** (a member module of the [`std-devtools`](std-devtools-library.md) package, registered in **`$default`** via `at $env:$path::$default <- "std.devtools.gui" get .`).
- **NOTE**: Builds complete high-level GUI development, inspection, accessibility, native OS desktop shell, and automated pixel-regression tools on top of [`$std::disp`](../graphics-flow/std-disp-library.md) (`window`, `surface`, `canvas`, `event`, `compositor`) and [`$std::graphics`](../graphics-flow/std-graphics-library.md) (`MSDF` fonts, HDR tone mapping, `spring`/Bezier animation). For Tauri/Electron-class native IPC commands, capability ACLs, SQLCipher local DB, OS Keyring, and signed auto-updaters, see [`$std::backend::desktop`](../backend/std-backend-desktop-library.md). Covers **Retained Widget Tree**, **Immediate-Mode `ImmediateUiFrame`**, **MVU / Fine-Grained Signal UI**, **Constraint/Flex/Grid Box-Model Debugger**, **HiDPI & Color-Managed (`sRGB` / `Display-P3` / `Rec.2020` / `scRGB`) Design Token Studio**, **Font Atlas & Motion Scrubber**, **Native Menus / System Tray / OS Dialogs / Drag-and-Drop / Clipboard / IME / App Bundler (`.app`/DMG, MSIX, AppImage/Flatpak)**, **Live Detachable Widget & State Inspector**, **Overdraw & Frame-Time Overlay HUD**, **Accessibility Tree Bridge & Auditor (`Windows UIA`, `Linux AT-SPI2`, `macOS NSAccessibility`)**, and **Synthetic Input + GPU SSIM Snapshot Testing**.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

---

# 1. GUI ARCHITECTURES (`gui::retained`, `gui::immediate`, `gui::mvu`)

```vetra
$struct: GuiRect { float32 x; float32 y; float32 width; float32 height; }

$struct: GuiWidgetNode {
    u64 widget_id;
    string widget_kind;   # "VStack", "HStack", "Grid", "Button", "ScrollArea", "TextInput", "Canvas"
    Option<string> debug_label;
    GuiRect computed_bounds;
    GuiRect padding;
    bool is_focused;
    bool dirty_paint;
    $list<GuiWidgetNode> children;
}

$class: "RetainedApp" {
    $fn:"new"(string title, u32 width_px, u32 height_px) -> RetainedApp;
    $fn:"root_node"($self_ref) -> &GuiWidgetNode;
    $fn:"invalidate_widget"(&mut $self, u64 widget_id) -> void;
    $fn:"run_frame"(&mut $self) -> Result[void, string];
}

# Immediate-Mode UI ("Dear ImGui"-style per-frame zero-retained-tree builder)
$class: "ImmediateUiFrame" {
    $field: u64 hot_id;
    $field: u64 active_id;
    $field: u32 draw_call_count;

    $fn:"push_id"(&mut $self, string scope_id) -> void;
    $fn:"pop_id"(&mut $self) -> void;
    $fn:"begin_window"(&mut $self, string title, &mut GuiRect bounds) -> bool;
    $fn:"end_window"(&mut $self) -> void;
    $fn:"button"(&mut $self, string label) -> bool;
    $fn:"slider_f32"(&mut $self, string label, &mut float32 val, float32 min_v, float32 max_v) -> bool;
    $fn:"plot_sparkline"(&mut $self, string label, $list<float32> samples) -> void;
}
```

---

# 2. LAYOUT DEBUGGER, COLOR/HDR STUDIO, TYPOGRAPHY & MOTION (`gui::studio`)

```vetra
$enum: ColorGamut { Srgb, DisplayP3, Rec2020, ScRgbHdr }

$struct: SpringCurveParams {
    float64 mass;
    float64 stiffness_k;
    float64 damping_c; # Critical damping when c = 2 * sqrt(m * k)

    $fn:"sample_displacement"($self_ref, float64 t_sec) -> float64;
    $fn:"damping_ratio_zeta"($self_ref) -> float64;
}

$class: "BoxLayoutDebugger" {
    $fn:"capture_layout_tree"(&GuiWidgetNode root) -> string; # Emits annotated JSON + bounds overlay pass
    $fn:"find_clipped_or_overlapping"(&GuiWidgetNode root) -> $list<Diagnostic>;
}

$class: "ColorAndFontStudio" {
    $fn:"validate_hidpi_assets"(string asset_dir, $list<float32> required_scales) -> $list<Diagnostic>; # e.g., [1.0, 1.5, 2.0, 3.0]
    $fn:"convert_color_gamut"(float32 r, float32 g, float32 b, ColorGamut src, ColorGamut dst) -> (float32, float32, float32);
    $fn:"inspect_msdf_font_atlas"(string ttf_or_otf_path, u32 px_range) -> string;
}
```

---

# 3. NATIVE DESKTOP SHELL & PACKAGING (`gui::shell`)

```vetra
$struct: FileDialogFilter { string label; $list<string> extensions; }

$class: "NativeShell" {
    $fn:"set_menubar"($list<string> top_menu_json) -> Result[void, string];
    $fn:"show_open_file_dialog"(string title, $list<FileDialogFilter> filters, bool allow_multi) -> Option<$list<string>>;
    $fn:"clipboard_read_text"() -> Result[string, string];
    $fn:"clipboard_write_text"(string text) -> Result[void, string];
    $fn:"register_global_hotkey"(string chord, $fn() -> void on_trigger) -> Result[u64, string];
    $fn:"attach_ime_cursor_rect"(u64 window_id, GuiRect caret_rect) -> void;
}

$class: "NativeTray" {
    $fn:"create"(string tooltip, string icon_png_path) -> Result[NativeTray, string];
    $fn:"set_context_menu"(&mut $self, $list<string> item_labels) -> void;
}

$enum: DesktopBundleTarget { MacOsAppDmg, WindowsMsix, LinuxAppImage, LinuxFlatpak }

$class: "AppBundler" {
    $fn:"package_bundle"(DesktopBundleTarget target, string binary_path, string manifest_toml, string out_dir) -> Result[string, string];
}
```

---

# 4. LIVE INSPECTOR, OVERDRAW HUD, OS A11Y BRIDGE & SSIM SNAPSHOTS (`gui::inspector`, `gui::a11y`, `gui::test`)

## 1. Live Widget Inspector & Frame-Budget Overdraw HUD

```vetra
$struct: OverlayHudMetrics {
    float32 frame_time_ms;
    float32 layout_ms;
    float32 paint_gpu_ms;
    u32 draw_calls;
    float32 avg_pixel_overdraw; # 1.0 = zero redundant fills
    u32 dirty_rects_count;
}

$class: "WidgetInspector" {
    $fn:"open_detachable_window"(RetainedApp *target_app) -> Result[WidgetInspector, string];
    $fn:"pick_widget_at_cursor"(&$self, float32 x, float32 y) -> Option<GuiWidgetNode>;
    $fn:"live_edit_property"(&mut $self, u64 widget_id, string prop_name, string new_val) -> Result[void, string];
    $fn:"toggle_overdraw_heatmap"(&mut $self, bool enabled) -> void;
    $fn:"read_hud_metrics"($self_ref) -> OverlayHudMetrics;
}
```

## 2. Accessibility Tree Bridge (`UIA` / `AT-SPI2` / `NSAccessibility`) & Golden SSIM Snapshots

```vetra
$struct: A11yIssue {
    u64 widget_id;
    string os_backend; # "UIA", "AT-SPI2", "NSAccessibility"
    string rule_id;    # "MISSING_LABEL", "ZERO_FOCUS_RING", "CONTRAST_BELOW_AA"
    string description;
}

$class: "A11yTreeBridge" {
    $fn:"sync_to_os_tree"(&GuiWidgetNode root) -> Result[void, string];
    $fn:"audit_tree"(&GuiWidgetNode root) -> $list<A11yIssue>;
}

$struct: $state_gui_snap_idle      { string suite_name; }
$struct: $state_gui_snap_replaying { u32 input_events_done; u32 total_events; }
$struct: $state_gui_snap_capturing { float32 scale_factor; }
$struct: $state_gui_snap_comparing { float64 ssim_score; u32 diff_pixels; }
$struct: $state_gui_snap_passed    { string baseline_png; }
$struct: $state_gui_snap_mismatch  { string diff_heatmap_png; float64 ssim_score; }

$stmac: ($name <- "gui_snapshot_harness_fsm"; $model <- deterministic-finite-automaton) {
    $states: [
        $struct:$state_gui_snap_idle, $struct:$state_gui_snap_replaying,
        $struct:$state_gui_snap_capturing, $struct:$state_gui_snap_comparing,
        $struct:$state_gui_snap_passed, $struct:$state_gui_snap_mismatch
    ];
    $init: $struct:$state_gui_snap_idle;
    $transition: (from: $state_gui_snap_idle,      to: $state_gui_snap_replaying, on: start_replay);
    $transition: (from: $state_gui_snap_replaying, to: $state_gui_snap_capturing, on: script_finished);
    $transition: (from: $state_gui_snap_capturing, to: $state_gui_snap_comparing, on: gpu_readback_ready);
    $transition: (from: $state_gui_snap_comparing, to: $state_gui_snap_passed,    on: evaluated, if: $state_gui_snap_comparing.ssim_score >= 0.995);
    $transition: (from: $state_gui_snap_comparing, to: $state_gui_snap_mismatch,  on: evaluated, if: $state_gui_snap_comparing.ssim_score < 0.995);
}

$class: "SnapshotHarness" {
    $fn:"replay_pointer_and_keys"(RetainedApp *app, $list<string> event_script) -> void;
    $fn:"assert_gui_snapshot"(RetainedApp *app, string baseline_png, float32 scale_factor, float64 min_ssim) -> void;
}
```

---

# 5. GPU FRAME-GRAPH OVERDRAW AUDITOR PIPELINE & UNIFIED `$export` MANIFEST

```vetra
$@Hod: "vmem_tier"($tier1_vram)
$fn: "audit_gui_frame_pipeline"(RetainedApp *app, string golden_png) -> Result[OverlayHudMetrics, string] {
    $pl: (serial, SIME) {
        $stage: "sync_accessibility_and_layout_boxes" {
            # Verify zero overlapping bounds and sync OS UIA/AT-SPI2 tree
        }
        $stage: "gpu_raster_and_ssim_compare" {
            SnapshotHarness::assert_gui_snapshot(app, golden_png, 2.0f32, 0.995);
        }
    }
    $var: WidgetInspector insp <- WidgetInspector::open_detachable_window(app)?;
    $ret Ok(insp.read_hud_metrics());
}

$export: {
    GuiRect, GuiWidgetNode, RetainedApp, ImmediateUiFrame,
    ColorGamut, SpringCurveParams, BoxLayoutDebugger, ColorAndFontStudio,
    FileDialogFilter, NativeShell, NativeTray, DesktopBundleTarget,
    AppBundler, OverlayHudMetrics, WidgetInspector, A11yIssue,
    A11yTreeBridge, SnapshotHarness, gui_snapshot_harness_fsm,
    $state_gui_snap_idle, $state_gui_snap_replaying,
    $state_gui_snap_capturing, $state_gui_snap_comparing,
    $state_gui_snap_passed, $state_gui_snap_mismatch,
    audit_gui_frame_pipeline
};
```

---

# 6. TYPED ERROR MODEL & EDGE CASES (`$std::devtools::gui`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `DevtoolsGuiError` -> `@error_band("E10600..E10619")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E10600..E10619")
$enum: DevtoolsGuiError {
    ErrWindowCreateFailed(string),
    ErrInspectorAttachFailed,
    ErrA11yBridgeUnavailable,   # AT-SPI2 D-Bus or UIA provider not running
    ErrSnapshotMismatch(float64, string), # (actual_ssim, diff_heatmap_png)
    ErrBundlePackagingFailed(string),
    ErrHotkeyConflict(string)
}

$fn:"devtools_gui_error_message"(DevtoolsGuiError err) -> string;
```

**Edge cases**:
- `BoxLayoutDebugger.find_clipped_or_overlapping` flags zero-size interactive targets (`width < 24.0 || height < 24.0` at `1.0x` logical px) and siblings whose `computed_bounds` overlap without an explicit overlay/modal layer.
- `ColorAndFontStudio.convert_color_gamut` clamps or perceptually tone-maps out-of-gamut `DisplayP3` / `Rec2020` coordinates when targeting `Srgb` and emits a gamut-clipping diagnostic.
- `SnapshotHarness.assert_gui_snapshot` forces software/deterministic rasterization or fixed GPU driver flags in CI and writes `diff_heatmap_png` whenever `ssim_score < min_ssim`.

---

# 7. THREAD-SAFETY, OWNERSHIP & COMPLEXITY SUMMARY

| Type | Send | Sync | Ownership | Time Complexity |
| :--- | :-: | :-: | :--- | :--- |
| `RetainedApp` | no | no (UI thread bound) | Owns widget tree & OS window | `O(N)` layout/paint (`N` dirty nodes) |
| `ImmediateUiFrame` | no | no | Owns per-frame command buffer | `O(W)` widgets emitted per frame |
| `WidgetInspector` | yes | no | Attaches to `RetainedApp` telemetry | `O(N)` hit-test / tree diff |
| `A11yTreeBridge` | no | no (OS UIA/AT-SPI2 thread) | Bridges `GuiWidgetNode` -> OS tree | `O(N)` tree sync/audit |
| `SnapshotHarness` | no | no | Drives synthetic events + GPU readback | `O(W * H)` SSIM pixel compare |

---

# 8. EQUIVALENT FEATURES IN OTHER STANDARD LIBRARIES

| Capability | C / C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Immediate / Retained UI | Dear ImGui / Qt | PySide6 / DearPyGui | `egui` / `iced` / `slint` | JavaFX / Swing | `ImmediateUiFrame`, `RetainedApp` |
| Native Tray / Dialogs | `NFD` / Qt | `pystray` / tkinter | `tray-icon` / `rfd` | `java.awt.SystemTray` | `NativeShell`, `NativeTray` |
| OS A11y Bridge | UIA / AT-SPI2 C | `pyatspi` | `accesskit` | Java Access Bridge | `A11yTreeBridge` |
| Visual SSIM Snapshot | custom | `scikit-image` SSIM | `image-compare` | custom | `SnapshotHarness`, `gui_snapshot_harness_fsm` |

---

# 9. PERFORMANCE & PLATFORM NOTES

- **HiDPI & Subpixel**: `GuiRect` coordinates are always in **logical points**; `RetainedApp` scales by the monitor's `scale_factor` (`1.0x..4.0x`) at rasterization time so layouts remain resolution-independent.
- **Overdraw Target**: Aim for `OverlayHudMetrics.avg_pixel_overdraw <= 1.5` and `frame_time_ms <= 8.33 ms` (120 Hz) / `16.67 ms` (60 Hz) by culling occluded widgets in `ScrollArea`.

---

# 10. TESTING & BENCHMARK GUIDANCE

- Run `A11yTreeBridge.audit_tree` on every dialog/screen in unit tests to catch `MISSING_LABEL`, `ZERO_FOCUS_RING`, and `CONTRAST_BELOW_AA` before visual snapshot tests.
- Benchmark `ImmediateUiFrame` command-buffer build time (µs) at `1_000` and `10_000` widgets per frame.

---

# 11. PRACTICAL EXAMPLE: IMMEDIATE-MODE OVERLAY + LIVE A11Y AUDIT

```vetra
at $env:$path::$default <- "std.devtools.gui" get {
    "ImmediateUiFrame", "GuiRect", "A11yTreeBridge", "RetainedApp"
}

$fn:"draw_perf_overlay"(&mut ImmediateUiFrame ui, $list<float32> frame_times) -> void {
    $var: GuiRect rect <- GuiRect(x: 16.0f32, y: 16.0f32, width: 280.0f32, height: 140.0f32);
    $if (ui.begin_window("Frame Telemetry", &mut rect)) {
        ui.plot_sparkline("Frame ms", frame_times);
        $if (ui.button("Reset Stats")) {
            # Trigger stats reset
        }
    }
    ui.end_window();
}
```

---

# 12. ADDENDUM EXPORT DECLARATIONS ($export)

> **Convention (`GAP-EXPORT-002`)**: Additive `$export: { ... }` blocks per module are normatively permitted under [`imports-and-exports.md`](../../conventions/imports-and-exports.md); duplicate symbol exports trigger `ERR_MOD_501`.

```vetra
$export: {
    $enum: { DevtoolsGuiError };
    $fn: { devtools_gui_error_message }
}
```
