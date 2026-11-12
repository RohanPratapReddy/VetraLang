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
    $fn:"run_frame"(&mut $self) -> Result<void, string>;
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
    $fn:"set_menubar"($list<string> top_menu_json) -> Result<void, string>;
    $fn:"show_open_file_dialog"(string title, $list<FileDialogFilter> filters, bool allow_multi) -> Option<$list<string>>;
    $fn:"clipboard_read_text"() -> Result<string, string>;
    $fn:"clipboard_write_text"(string text) -> Result<void, string>;
    $fn:"register_global_hotkey"(string chord, $fn() -> void on_trigger) -> Result<u64, string>;
    $fn:"attach_ime_cursor_rect"(u64 window_id, GuiRect caret_rect) -> void;
}

$class: "NativeTray" {
    $fn:"create"(string tooltip, string icon_png_path) -> Result<NativeTray, string>;
    $fn:"set_context_menu"(&mut $self, $list<string> item_labels) -> void;
}

$enum: DesktopBundleTarget { MacOsAppDmg, WindowsMsix, LinuxAppImage, LinuxFlatpak }

$class: "AppBundler" {
    $fn:"package_bundle"(DesktopBundleTarget target, string binary_path, string manifest_toml, string out_dir) -> Result<string, string>;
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
    $fn:"open_detachable_window"(RetainedApp *target_app) -> Result<WidgetInspector, string>;
    $fn:"pick_widget_at_cursor"(&$self, float32 x, float32 y) -> Option<GuiWidgetNode>;
    $fn:"live_edit_property"(&mut $self, u64 widget_id, string prop_name, string new_val) -> Result<void, string>;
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
    $fn:"sync_to_os_tree"(&GuiWidgetNode root) -> Result<void, string>;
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
$fn: "audit_gui_frame_pipeline"(RetainedApp *app, string golden_png) -> Result<OverlayHudMetrics, string> {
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
