# STANDARD GRAPHICAL USER INTERFACE (GUI) DEVELOPMENT TOOLS LIBRARY ($std::devtools::gui)

- **NOTE**: This specification defines **`$std::devtools::gui`** (a member module of the [`std-devtools`](std-devtools-library.md) package, registered in **`$default`** via `at $env:$path::$default <- "std.devtools.gui" get .`).
- **NOTE**: Builds complete high-level GUI development, inspection, accessibility, native OS desktop shell, and automated pixel-regression tools on top of [`$std::disp`](../graphics-flow/std-disp-library.md) (`window`, `surface`, `canvas`, `event`, `compositor`) and [`$std::graphics`](../graphics-flow/std-graphics-library.md) (`MSDF` fonts, HDR tone mapping, `spring`/Bezier animation). For Tauri/Electron-class native IPC commands, capability ACLs, SQLCipher local DB, OS Keyring, and signed auto-updaters, see [`$std::backend::desktop`](../backend/std-backend-desktop-library.md). Covers **Retained Widget Tree**, **Immediate-Mode `ImmediateUiFrame`**, **MVU / Fine-Grained Signal UI**, **Constraint/Flex/Grid Box-Model Debugger**, **HiDPI & Color-Managed (`sRGB` / `Display-P3` / `Rec.2020` / `scRGB`) Design Token Studio**, **Font Atlas & Motion Scrubber**, **Native Menus / System Tray / OS Dialogs / Drag-and-Drop / Clipboard / IME / App Bundler (`.app`/DMG, MSIX, AppImage/Flatpak)**, **Live Detachable Widget & State Inspector**, **Overdraw & Frame-Time Overlay HUD**, **Accessibility Tree Bridge & Auditor (`Windows UIA`, `Linux AT-SPI2`, `macOS NSAccessibility`)**, and **Synthetic Input + GPU SSIM Snapshot Testing**.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.
- **NOTE (round 2, execution model)**: UI-thread work is `COMPUTE`: widget-tree mutation, layout, immediate-mode widget calls (`button`, `slider_f32`, ...), hit-testing, `GuiRect` math, colour conversion, tree auditing. Anything that waits for the GPU, the display, the OS shell or a child process is `ASYNC` and returns `$handle[Result[T, GuiError]]`: `RetainedApp::run_frame` (completes at present/vsync), file/message dialogs, clipboard, `NativeShell`/`NativeTray` operations that cross to the OS, `A11yTreeBridge::sync_to_os_tree`, `SnapshotHarness::*` (GPU readback), `AppBundler::package_bundle` (spawns packagers and signers), `ColorAndFontStudio::validate_hidpi_assets` (reads files). The library adds **no `SYNC-GATE`**: frame submission uses the `$std::disp` present path and the `$vmem` page-table commit used by texture upload; both are owned by those libraries. All former `Result[T, string]` signatures are `Result[T, DevtoolsGuiError]`; `Option<T>` spellings are `Option[T]`; pointer-style parameters (`RetainedApp *app`) are references (`&RetainedApp app`); receivers use the dominant `&self`/`&mut self` form (gap `R2-A5-02`).

## Table of contents

1. GUI architectures (`gui::retained`, `gui::immediate`, `gui::mvu`)
2. Layout engine & debugger, colour/HDR studio, typography & motion (`gui::studio`)
3. Native desktop shell & packaging (`gui::shell`)
4. Input, focus, gestures, drag-and-drop & IME (`gui::input`)
5. Live inspector, overdraw HUD, OS a11y bridge & SSIM snapshots (`gui::inspector`, `gui::a11y`, `gui::test`)
6. GPU frame-graph overdraw auditor pipeline
7. Typed error model & edge cases
8. Thread-safety, ownership & complexity summary
9. Equivalent features in other libraries (migration tables)
10. Performance & platform notes
11. Testing & benchmark guidance
12. Practical examples
13. Export declarations (`$export`)

---

# 1. GUI ARCHITECTURES (`gui::retained`, `gui::immediate`, `gui::mvu`)

```vetra
$struct: GuiRect { float32 x; float32 y; float32 width; float32 height; }

$struct: GuiWidgetNode {
    u64 widget_id;
    string widget_kind;   # "VStack", "HStack", "Grid", "Button", "ScrollArea", "TextInput", "Canvas"
    Option[string] debug_label;
    GuiRect computed_bounds;
    GuiRect padding;
    bool is_focused;
    bool dirty_paint;
    $list<GuiWidgetNode> children;
    Option[string] a11y_label;            # accessible name (UIA Name / AT-SPI name / AXTitle)
    Option[A11yRole] a11y_role;           # semantic role; derived from widget_kind when None
    bool interactive;                     # focusable / actionable (drives target-size and focus-ring audits)
}

$class: "RetainedApp" {
    $fn:"new"(string title, u32 width_px, u32 height_px) -> RetainedApp;
    $fn:"root_node"(&self) -> &GuiWidgetNode;                                       # COMPUTE
    $fn:"invalidate_widget"(&mut self, u64 widget_id) -> $void;                     # COMPUTE: marks dirty (layout and/or paint)
    $fn:"run_frame"(&mut self) -> $handle[Result[FrameStats, DevtoolsGuiError]];    # ASYNC: input -> update -> layout -> paint -> GPU submit; completes at present
    $fn:"set_scale_factor"(&mut self, float32 scale) -> $void;                      # COMPUTE: 1.0..4.0 logical->physical
    $fn:"request_redraw"(&self) -> $void;                                           # COMPUTE: thread-safe, coalesced (wakes the loop)
    $fn:"find_widget"(&self, u64 widget_id) -> Option[&GuiWidgetNode];              # COMPUTE: O(1) through the id index
}

$struct: FrameStats { float32 frame_time_ms; float32 layout_ms; float32 paint_cpu_ms; u32 widgets_laid_out; u32 widgets_painted; u32 dirty_rects; }

# Immediate-Mode UI ("Dear ImGui"-style per-frame zero-retained-tree builder)
$class: "ImmediateUiFrame" {
    $field: u64 hot_id;
    $field: u64 active_id;
    $field: u32 draw_call_count;

    $fn:"push_id"(&mut self, string scope_id) -> $void;
    $fn:"pop_id"(&mut self) -> $void;
    $fn:"begin_window"(&mut self, string title, &mut GuiRect bounds) -> bool;
    $fn:"end_window"(&mut self) -> $void;
    $fn:"button"(&mut self, string label) -> bool;
    $fn:"slider_f32"(&mut self, string label, &mut float32 val, float32 min_v, float32 max_v) -> bool;
    $fn:"plot_sparkline"(&mut self, string label, $list<float32> samples) -> $void;
    $fn:"checkbox"(&mut self, string label, &mut bool value) -> bool;
    $fn:"text_input"(&mut self, string label, &mut string value) -> bool;
    $fn:"combo"(&mut self, string label, &mut u32 selected, $list<string> items) -> bool;
    $fn:"label"(&mut self, string text) -> $void;
    $fn:"same_line"(&mut self) -> $void;
    $fn:"separator"(&mut self) -> $void;
    $fn:"begin_table"(&mut self, string id, u32 columns) -> bool;
    $fn:"end_table"(&mut self) -> $void;
    $fn:"tooltip"(&mut self, string text) -> $void;
    $fn:"is_item_hovered"(&self) -> bool;
    $fn:"is_item_active"(&self) -> bool;
}
```

- **Immediate-mode ID stack**: a widget id is `hash(parent_ids..., label)` (FNV-1a 64); labels with the `##suffix` form hash fully but display only the prefix, `###key` replaces the hash input after it (Dear ImGui convention), so list items with identical labels use `push_id(index)`. `hot_id` = widget under the pointer, `active_id` = widget capturing the pointer (drag in progress); both are resolved one frame late (the standard ImGui one-frame-lag rule) except for `button` return values, which reflect the *current* frame's click.
- **Draw model**: the frame builds a `DrawList` (vertex/index buffers + clip rect + texture per command, merged when state matches, `draw_call_count` counts commands after merging); the buffers are uploaded to a ring in `$tier1_vram` and submitted by `run_frame`'s retained-mode counterpart `ImmediateUiFrame::submit() -> $handle[Result[$void, DevtoolsGuiError]]` (ASYNC).

## 1.1 Model–View–Update and fine-grained signals (`gui::mvu`)

```vetra
$trait: UiProgram[M] {
    $fn:"init"() -> (Self, Cmd[M]);
    $fn:"update"(&mut self, M msg) -> Cmd[M];            # pure state transition; side effects are returned as `Cmd`, never performed inline
    $fn:"view"(&self) -> View[M];                                # pure function of state; diffed against the previous tree
    $fn:"subscriptions"(&self) -> $list<Sub[M]>;                 # timers, window events, async streams, keyboard shortcuts
}

$class: "Cmd"[M] {
    $fn:"none"() -> Cmd[M];
    $fn:"perform"($handle[M] task) -> Cmd[M];                            # run an async task, deliver its result as a message (iced `Task::perform`, Elm `Cmd`)
    $fn:"batch"($list<Cmd[M]> cmds) -> Cmd[M];
}

$class: "Signal"[T] {                                                    # fine-grained reactive cell (Solid/Leptos/Slint property)
    $fn:"new"(T initial) -> Signal[T];
    $fn:"get"(&self) -> T;                                               # COMPUTE: tracks the current effect/derived value
    $fn:"set"(&self, T v) -> $void;                                      # COMPUTE: marks dependents dirty; propagation is glitch-free (topological order)
    $fn:"derived"($fn() -> T f) -> Signal[T];                            # memoised computed value
    $fn:"effect"($fn() -> $void f) -> EffectHandle;                      # re-runs when any read signal changes
}
```

- `update` and `view` must be deterministic and free of I/O; the runtime diffs `view()` output by `(key, kind)` identity and patches the retained tree (`O(changed nodes)`); `Cmd::perform` completions arrive as ordinary messages through the UI event queue, so there is no re-entrancy.
- Signals and MVU can be mixed: a `view` may read `Signal`s, and the runtime re-runs only the dependent subtree. Cycles in `derived` are rejected at construction (`ERR_GUI_PROPERTY_INVALID("derived cycle")`).

---

# 2. LAYOUT ENGINE & DEBUGGER, COLOR/HDR STUDIO, TYPOGRAPHY & MOTION (`gui::studio`)

```vetra
$enum: ColorGamut { Srgb, DisplayP3, Rec2020, ScRgbHdr }

$struct: SpringCurveParams {
    float64 mass;
    float64 stiffness_k;
    float64 damping_c; # Critical damping when c = 2 * sqrt(m * k)

    $fn:"sample_displacement"(&self, float64 t_sec) -> float64;
    $fn:"damping_ratio_zeta"(&self) -> float64;
    $fn:"settle_time"(&self, float64 epsilon) -> float64;                 # time until |x| <= epsilon * x0 (underdamped: ln(1/epsilon) / (zeta * omega_n))
    $fn:"is_overdamped"(&self) -> bool;                                   # zeta > 1
}

$class: "BoxLayoutDebugger" {
    $fn:"capture_layout_tree"(&GuiWidgetNode root) -> string; # Emits annotated JSON + bounds overlay pass
    $fn:"find_clipped_or_overlapping"(&GuiWidgetNode root) -> $list<Diagnostic>;
    $fn:"explain_constraints"(&GuiWidgetNode root, u64 widget_id) -> string;     # which parent constraints/flex factors produced this size (Flutter inspector "constraints" tab)
    $fn:"find_unbounded_axes"(&GuiWidgetNode root) -> $list<Diagnostic>;         # infinite-extent child inside a scroll/flex parent (Flutter "unbounded height" class of bug)
}

$class: "ColorAndFontStudio" {
    $fn:"validate_hidpi_assets"(string asset_dir, $list<float32> required_scales) -> $handle[Result[$list<Diagnostic>, DevtoolsGuiError]]; # e.g., [1.0, 1.5, 2.0, 3.0]; ASYNC (reads files)
    $fn:"convert_color_gamut"(float32 r, float32 g, float32 b, ColorGamut src, ColorGamut dst) -> (float32, float32, float32);
    $fn:"inspect_msdf_font_atlas"(string ttf_or_otf_path, u32 px_range) -> $handle[Result[string, DevtoolsGuiError]];
    $fn:"contrast_ratio"(u32 fg_rgba, u32 bg_rgba) -> float64;                   # WCAG 2.x relative-luminance ratio; alpha composited over bg
    $fn:"apca_lightness_contrast"(u32 fg_rgba, u32 bg_rgba) -> float64;           # APCA Lc (informative, WCAG 3 draft)
    $fn:"audit_tokens"(&DesignTokens tokens, &ContrastPolicy policy) -> $list<Diagnostic>;   # every text/background token pair against the policy
}

$struct: ContrastPolicy { float64 normal_text_min <- 4.5; float64 large_text_min <- 3.0; float64 non_text_min <- 3.0; }       # WCAG 2.2 AA (1.4.3, 1.4.11)
```

## 2.1 Layout model (reference semantics used by the debugger)

| Container | Algorithm | Notes |
| :--- | :--- | :--- |
| `VStack`/`HStack` (flex) | CSS-flexbox subset: `flex_grow`, `flex_shrink`, `flex_basis`, `align_items`, `justify_content`, `gap`, `wrap` | main-axis distribution in two passes (hypothetical sizes, then free-space distribution with min/max clamping); `O(children)` |
| `Grid` | track list (`fr`, `px`, `auto`, `minmax`), auto-placement, spans, `gap` | CSS-grid track sizing with intrinsic contributions; `O(items * tracks)` |
| `ScrollArea` | child laid out with unbounded main-axis extent; viewport clips; virtualised lists lay out only visible rows plus overscan | detects unbounded-axis misuse (Section 2) |
| `Stack` (overlay) | children share the parent box; z-order by declaration | modal/overlay layers are explicit so the overlap audit can distinguish them |
| Constraint layout | Cassowary-style linear constraints (required/strong/medium/weak), incremental simplex re-solve | `O(1)` amortised per changed constraint; infeasible set -> `ERR_GUI_LAYOUT_CONSTRAINT_UNSATISFIABLE` listing the minimal conflicting subset |
| Text | shaped runs (HarfBuzz-class), bidi (UAX #9), line breaking (UAX #14), font fallback chain, ellipsis; metrics at logical points | measured via the `$std::graphics` text API before flex distribution (intrinsic size) |

- Sizes flow as in Flutter/SwiftUI: constraints go down (min/max width/height), sizes go up, the parent positions the child. Rounding to physical pixels happens once at paint (`round(x * scale) / scale`) so borders stay crisp and layouts are resolution-independent.
- **RTL**: `LayoutDirection::Rtl` mirrors row order, padding start/end, scroll origin and icon flips marked `mirror_in_rtl`; the debugger flags physical-side properties (`left`/`right`) used where logical (`start`/`end`) are expected.

## 2.2 Design tokens, colour management and typography

```vetra
$struct: DesignTokens {
    $map<string, u32> colors_rgba;                    # semantic names: "text.primary", "surface.raised", "accent"
    $map<string, float32> spacing;                    # 4-pt grid: "space.1" = 4
    $map<string, FontSpec> typography;
    $map<string, float32> radii;
    $map<string, MotionSpec> motion;                  # duration/easing/spring per semantic action
}

$struct: FontSpec { string family; float32 size_pt; u16 weight; float32 line_height; float32 letter_spacing_em; $list<string> fallbacks; $list<(string, i32)> features; }   # OpenType features: ("liga",1) ("tnum",1)
$struct: MotionSpec { u32 duration_ms; Easing easing; Option[SpringCurveParams] spring; bool respect_reduced_motion <- true; }
$enum: Easing { Linear, EaseIn, EaseOut, EaseInOut, CubicBezier(float32, float32, float32, float32), Spring }
```

- **Gamut conversion** (`convert_color_gamut`): decode transfer function to linear (sRGB piecewise EOTF; Display-P3 same TRC; Rec.2020 BT.1886-like `gamma 2.4` or PQ/HLG when `ScRgbHdr` is the target), apply the 3x3 primaries matrices via XYZ D65 (`Rec2020 -> sRGB` matrix `[[1.6605,-0.5876,-0.0728],[-0.1246,1.1329,-0.0083],[-0.0182,-0.1006,1.1187]]` inverse direction), then re-encode. Out-of-range results are clipped, or mapped by `GamutMap::{Clip, ChromaReduceOklch, Compress}` (default `ChromaReduceOklch`, which reduces chroma at constant lightness/hue in OKLCH until in gamut). `scRGB` is linear, extended-range float (1.0 = 80 nits); HDR white is tone-mapped by the display path per `$std::graphics`.
- **Reduced motion / high contrast**: `MotionSpec.respect_reduced_motion` collapses durations to `0..100 ms` cross-fades when the OS setting (`prefers-reduced-motion`, `SPI_GETCLIENTAREAANIMATION`, `NSWorkspace.accessibilityDisplayShouldReduceMotion`) is on; forced-colors mode replaces token colours with the system palette and the contrast audit is skipped for those tokens.
- **Spring physics**: critically damped `c = 2*sqrt(m*k)`; underdamped (`zeta < 1`) `x(t) = e^(-zeta*w*t) (cos(wd t) + (zeta*w/wd) sin(wd t))`, `w = sqrt(k/m)`, `wd = w*sqrt(1-zeta^2)`; overdamped uses the two-exponential closed form; integration is analytic (no per-frame drift), so scrubbing a motion timeline is exact.

---

# 3. NATIVE DESKTOP SHELL & PACKAGING (`gui::shell`)

```vetra
$struct: FileDialogFilter { string label; $list<string> extensions; }

$class: "NativeShell" {
    $fn:"set_menubar"($list<string> top_menu_json) -> $handle[Result[$void, DevtoolsGuiError]];
    $fn:"show_open_file_dialog"(string title, $list<FileDialogFilter> filters, bool allow_multi) -> $handle[Result[Option[$list<string>], DevtoolsGuiError]];   # None = cancelled
    $fn:"show_save_file_dialog"(string title, $list<FileDialogFilter> filters, Option[string] default_name) -> $handle[Result[Option[string], DevtoolsGuiError]];
    $fn:"show_message"(string title, string body, MessageLevel level, $list<string> buttons) -> $handle[Result[u32, DevtoolsGuiError]];
    $fn:"clipboard_read_text"() -> $handle[Result[string, DevtoolsGuiError]];
    $fn:"clipboard_write_text"(string text) -> $handle[Result[$void, DevtoolsGuiError]];
    $fn:"clipboard_read_formats"() -> $handle[Result[$list<ClipboardFormat>, DevtoolsGuiError]];    # text/plain, text/html, image/png, text/uri-list, application/x-vetra-*
    $fn:"register_global_hotkey"(string chord, $fn() -> $void on_trigger) -> $handle[Result[u64, DevtoolsGuiError]];
    $fn:"attach_ime_cursor_rect"(u64 window_id, GuiRect caret_rect) -> $void;
    $fn:"set_window_icon"(u64 window_id, &$buf[u8] png) -> $handle[Result[$void, DevtoolsGuiError]];
    $fn:"request_attention"(u64 window_id, bool critical) -> $void;                  # taskbar flash / dock bounce / urgency hint
    $fn:"set_cursor"(CursorIcon icon) -> $void;
    $fn:"monitors"() -> $list<MonitorInfo>;                                          # COMPUTE: cached; hot-plug events arrive as input events
}

$struct: MonitorInfo { u32 id; GuiRect bounds; float32 scale_factor; u32 refresh_millihz; bool primary; ColorGamut gamut; bool hdr; }
$enum: MessageLevel { Info, Warning, Error }
$enum: ClipboardFormat { PlainText, Html, Png, UriList, Custom(string) }
$enum: CursorIcon { Default, Pointer, Text, Crosshair, ResizeNs, ResizeEw, ResizeNwse, Grab, Grabbing, NotAllowed, Wait, Progress, Hidden }

$class: "NativeTray" {
    $fn:"create"(string tooltip, string icon_png_path) -> $handle[Result[NativeTray, DevtoolsGuiError]];
    $fn:"set_context_menu"(&mut self, $list<string> item_labels) -> $void;
    $fn:"set_icon"(&mut self, string icon_png_path) -> $void;
    $fn:"on_activate"(&mut self, $fn(TrayEvent) -> $void handler) -> $void;
}

$enum: TrayEvent { LeftClick, RightClick, DoubleClick, MenuItem(u32) }

$enum: DesktopBundleTarget { MacOsAppDmg, WindowsMsix, LinuxAppImage, LinuxFlatpak, LinuxDeb, LinuxRpm, WindowsMsi, WindowsPortableZip, LinuxSnap }

$struct: BundleSigning {
    Option[string] macos_identity;          # "Developer ID Application: ..." (codesign), notarytool profile for notarisation + stapling
    Option[string] windows_cert_thumbprint; # signtool / Azure Trusted Signing; RFC 3161 timestamp URL
    Option[string] gpg_key;                 # AppImage / deb / rpm signatures
    bool hardened_runtime <- true;          # macOS --options runtime
}

$class: "AppBundler" {
    $fn:"package_bundle"(DesktopBundleTarget target, string binary_path, string manifest_toml, string out_dir) -> $handle[Result[string, DevtoolsGuiError]];   # ASYNC: returns the artefact path
    $fn:"package_signed"(DesktopBundleTarget target, string binary_path, string manifest_toml, string out_dir, BundleSigning signing) -> $handle[Result[string, DevtoolsGuiError]];
    $fn:"validate_manifest"(string manifest_toml, DesktopBundleTarget target) -> $list<Diagnostic>;     # COMPUTE: required keys per target (bundle id, version, icons, entitlements, capabilities)
    $fn:"audit_bundle"(string artefact_path) -> $handle[Result[$list<Diagnostic>, DevtoolsGuiError]];  # ASYNC: unsigned binaries, missing hardened runtime, world-writable files, bundled debug symbols, undeclared libraries
}
```

- **Bundle layouts**: macOS `.app` (`Contents/{MacOS,Resources,Frameworks,Info.plist}`, ad-hoc or Developer-ID codesign, `notarytool submit --wait`, `stapler staple`, DMG via `hdiutil`/`create-dmg` with background and `/Applications` symlink); Windows MSIX (`AppxManifest.xml`, `makeappx pack`, `signtool sign /fd SHA256 /tr <url> /td SHA256`) and MSI/ZIP; Linux AppImage (`AppDir` + `AppRun`, `appimagetool`, zsync update info), Flatpak (`org.freedesktop.Platform` runtime manifest, finish-args least privilege: `--socket=wayland --socket=fallback-x11 --device=dri` and portals instead of `--filesystem=host`), Snap (`snapcraft.yaml`, strict confinement), `.deb`/`.rpm` with desktop entry (`.desktop` file with `Exec`, `Icon`, `MimeType`, `StartupWMClass`), AppStream metainfo (`metainfo.xml`).
- Reproducibility: bundles honour `SOURCE_DATE_EPOCH` and sorted file lists; `audit_bundle` fails on embedded absolute build paths.

---

# 4. INPUT, FOCUS, GESTURES, DRAG-AND-DROP & IME (`gui::input`)

```vetra
$enum: InputEvent {
    PointerMoved(float32, float32, PointerKind),                         # x, y, device kind
    PointerButton(u8, bool, float32, float32, u32, u8),                  # button, pressed, x, y, modifiers, click_count
    Scroll(float32, float32, bool),                                      # dx, dy, precise (trackpad pixels vs wheel notches)
    Key(u32, u32, bool, bool, u32),                                      # key_code, scancode, pressed, repeat, modifiers
    Text(string),                                                        # composed UTF-8 text after IME; never derive text from Key
    ImePreedit(string, Option[(u32, u32)]),                              # (text, cursor range): composition in progress (not committed)
    ImeCommit(string),
    Touch(u64, TouchPhase, float32, float32, float32),                   # id, phase, x, y, force
    Gesture(GestureKind, float32, float32),                              # kind, value_a, value_b
    FocusChanged(bool),
    DropHover($list<string>, float32, float32),                          # mime_types, x, y
    Drop($list<DropItem>, float32, float32),                             # items, x, y
    ScaleChanged(float32),
    ThemeChanged(bool)                                        # true = dark
}

$enum: PointerKind { Mouse, Pen, Touch }
$enum: TouchPhase { Began, Moved, Ended, Cancelled }
$enum: GestureKind { Pinch, Rotate, PanScroll, SmartMagnify, LongPress, Swipe }
$struct: DropItem { string mime_type; Option[string] path; Option[$buf[u8]] bytes; }

$class: "FocusManager" {
    $fn:"focus"(&mut self, u64 widget_id) -> bool;                                   # COMPUTE
    $fn:"focus_next"(&mut self, bool reverse) -> Option[u64];                        # Tab order: explicit `tab_index` then document order; skips non-interactive and disabled; wraps within the modal scope
    $fn:"push_focus_scope"(&mut self, u64 container_id) -> $void;                    # modal dialogs trap focus; `pop_focus_scope` restores the previous owner
    $fn:"focused"(&self) -> Option[u64];
}
```

- **Event ordering** within a frame: platform events are queued with a monotonic timestamp; `Key` precedes `Text`; IME composition is `ImePreedit* -> ImeCommit`; pointer capture (`set_pointer_capture(widget)`) routes moves/up to the capturing widget even outside its bounds; `Scroll.precise` distinguishes trackpad pixels from wheel notches (a wheel notch = 3 lines or `120` units per `WHEEL_DELTA`).
- **Hit-testing** walks the tree back-to-front respecting clips and `pointer_events: none`; `pick_widget_at_cursor` in the inspector uses the same routine. Touch targets below 24x24 logical px are flagged by the audit; 44x44 pt (Apple HIG) / 48x48 dp (Material) are recommended.
- **IME**: `attach_ime_cursor_rect` positions the candidate window (TSF `ITfContextOwner::GetTextExt`, IBus/Fcitx `set_cursor_location`, `NSTextInputClient firstRectForCharacterRange`); text widgets must handle `ImePreedit` by rendering the underlined composition string without committing it to the model.
- **Drag-and-drop**: `DropHover` reports available MIME types before the drop; acceptance is signalled by `set_drop_effect(Copy|Move|Link|None)`; file paths are provided for `text/uri-list` (sandboxed apps receive security-scoped bookmarks/portals), in-memory payloads are limited to `max_drop_bytes` (default 64 MiB) and larger ones stay on disk.
- **Keyboard accessibility**: every interactive widget must be reachable and operable with the keyboard alone (WCAG 2.1.1): Tab/Shift+Tab, arrow keys inside composite widgets (roving `tabindex`), Space/Enter activation, Esc to dismiss; the audit flags `interactive` nodes without a focus order position.

---

# 5. LIVE INSPECTOR, OVERDRAW HUD, OS A11Y BRIDGE & SSIM SNAPSHOTS (`gui::inspector`, `gui::a11y`, `gui::test`)

## 5.1 Live Widget Inspector & Frame-Budget Overdraw HUD

```vetra
$struct: OverlayHudMetrics {
    float32 frame_time_ms;
    float32 layout_ms;
    float32 paint_gpu_ms;
    u32 draw_calls;
    float32 avg_pixel_overdraw; # 1.0 = zero redundant fills
    u32 dirty_rects_count;
    u64 gpu_memory_bytes;           # textures + buffers resident in $tier1_vram
    u32 texture_uploads_this_frame;
    u32 widget_count;
    float32 p99_frame_time_ms;      # over the last 600 frames
}

$class: "WidgetInspector" {
    $fn:"open_detachable_window"(&RetainedApp target_app) -> $handle[Result[WidgetInspector, DevtoolsGuiError]];
    $fn:"pick_widget_at_cursor"(&self, float32 x, float32 y) -> Option[GuiWidgetNode];
    $fn:"live_edit_property"(&mut self, u64 widget_id, string prop_name, string new_val) -> Result[$void, DevtoolsGuiError];
    $fn:"toggle_overdraw_heatmap"(&mut self, bool enabled) -> $void;
    $fn:"read_hud_metrics"(&self) -> OverlayHudMetrics;
    $fn:"toggle_repaint_rainbow"(&mut self, bool enabled) -> $void;                  # tint each repainted layer with a cycling colour (Flutter "repaint rainbow")
    $fn:"toggle_layout_bounds"(&mut self, bool enabled) -> $void;                    # draw padding/margin/baseline overlays
    $fn:"toggle_slow_animations"(&mut self, float32 factor) -> $void;                # time dilation 1x..10x for motion review
    $fn:"dump_widget_tree"(&self, DumpFormat fmt) -> string;                         # Json | Text (Flutter `debugDumpApp`)
    $fn:"record_frames"(&mut self, u32 n) -> $handle[Result[$list<FrameStats>, DevtoolsGuiError]];   # ASYNC: captures n frames of timing
    $fn:"subscribe_events"(&mut self, $fn(InspectorEvent) -> $void h) -> u64;        # widget created/removed/rebuilt, property changed
}

$enum: DumpFormat { Json, Text }
$enum: InspectorEvent { WidgetAdded(u64), WidgetRemoved(u64), PropertyChanged(u64, string), FrameDropped(u32) }
```

- `live_edit_property` accepts the property grammar of the widget kind (`"padding" = "8 12"`, `"color" = "#3366FF"`, `"visible" = "false"`); unknown property or type mismatch -> `ERR_GUI_PROPERTY_INVALID(name)`; unknown id -> `ERR_GUI_WIDGET_NOT_FOUND(id)`. Edits are *ephemeral* (not persisted to source); `export_edits()` produces a patch of property changes for the developer to apply.
- The inspector attaches over the `TelemetryStream` of the umbrella library (`GuiFrameMetrics` channel, see [`std-devtools-library.md`](std-devtools-library.md) Section 2.2), so it can run in another process; the overdraw heatmap is rendered by a debug pass that counts fragment writes per pixel in a `$tier1_vram` storage image.

## 5.2 Accessibility Tree Bridge (`UIA` / `AT-SPI2` / `NSAccessibility`) & Golden SSIM Snapshots

```vetra
$enum: A11yRole { Window, Dialog, Button, CheckBox, RadioButton, Slider, TextInput, Label, Image, Link, List, ListItem, Menu, MenuItem, Tab, TabPanel, Table, Row, Cell, ProgressBar, ScrollBar, Tree, TreeItem, ComboBox, Group, Alert, Status, Separator, Tooltip, Toolbar }

$struct: A11yIssue {
    u64 widget_id;
    string os_backend; # "UIA", "AT-SPI2", "NSAccessibility"
    string rule_id;    # "MISSING_LABEL", "ZERO_FOCUS_RING", "CONTRAST_BELOW_AA"
    string description;
    Option[string] wcag_criterion;     # "1.4.3", "2.5.8", "4.1.2", ...
    Severity severity;
}

$class: "A11yTreeBridge" {
    $fn:"sync_to_os_tree"(&GuiWidgetNode root) -> $handle[Result[$void, DevtoolsGuiError]];
    $fn:"audit_tree"(&GuiWidgetNode root) -> $list<A11yIssue>;                        # COMPUTE
    $fn:"announce"(string message, AnnouncePriority prio) -> $void;                   # live-region notification (UIA `RaiseNotificationEvent`, AT-SPI `announcement`, NSAccessibility `AnnouncementRequested`)
    $fn:"set_focus_follows"(bool on) -> $void;
}

$enum: AnnouncePriority { Polite, Assertive }
```

### A11y audit rules (normative)

| `rule_id` | WCAG 2.2 | Check |
| :--- | :-: | :--- |
| `MISSING_LABEL` | 4.1.2 | interactive node without `a11y_label` (or label derivable from visible text) |
| `INVALID_ROLE` | 4.1.2 | role contradicts widget kind (e.g. `Button` role on a non-focusable node) |
| `ZERO_FOCUS_RING` | 2.4.7 / 2.4.13 | focusable node with no visible focus indicator (>= 2 CSS px / 2 px outline with 3:1 change contrast) |
| `CONTRAST_BELOW_AA` | 1.4.3 / 1.4.11 | text < 4.5:1 (large text < 3:1) or UI-component/graphic boundary < 3:1 against its background |
| `TARGET_TOO_SMALL` | 2.5.8 | interactive target < 24x24 logical px without a 24-px spacing circle |
| `NO_KEYBOARD_PATH` | 2.1.1 | interactive node unreachable by Tab/arrow navigation |
| `FOCUS_TRAP` | 2.1.2 | focus scope without an exit (modal missing Esc/close) |
| `DUPLICATE_NAME` | 2.4.6 | sibling controls sharing role+name that do different things |
| `STATE_NOT_EXPOSED` | 4.1.2 | checked/expanded/selected/disabled state absent from the accessible tree |
| `REFLOW_CLIP` | 1.4.10 | content clipped or needs two-axis scrolling at 320 CSS px width / 400 % zoom |
| `MOTION_NO_REDUCE` | 2.3.3 | animation > 5 s or flashing >3/s without a reduced-motion path |

- Backends: Windows exposes UIA providers (`IRawElementProviderSimple`/`Fragment` with patterns `Invoke`, `Toggle`, `Value`, `RangeValue`, `Selection`, `ExpandCollapse`, `Scroll`, `Text`); Linux publishes `org.a11y.atspi.Accessible/Action/Component/Text/Value` on the accessibility bus (queried lazily: the tree is only serialised once an AT is attached, `org.a11y.Status.IsEnabled`); macOS implements `NSAccessibility` protocol methods (`accessibilityRole`, `accessibilityLabel`, `accessibilityChildren`, `accessibilityPerformPress`). The bridge is pull-based and incremental: only changed subtrees are re-sent (`O(changed)`).

```vetra
$struct: $state_gui_snap_idle      { $id: 0; string suite_name; }
$struct: $state_gui_snap_replaying { $id: 1; u32 input_events_done; u32 total_events; }
$struct: $state_gui_snap_capturing { $id: 2; float32 scale_factor; }
$struct: $state_gui_snap_comparing { $id: 3; float64 ssim_score; u32 diff_pixels; }
$struct: $state_gui_snap_passed    { $id: 4; string baseline_png; }
$struct: $state_gui_snap_mismatch  { $id: 5; string diff_heatmap_png; float64 ssim_score; }

$stmac: ($name <- "gui_snapshot_harness_fsm"; $model <- "deterministic-finite-automaton") {
    $current_state: &$state_gui_snap_idle;

    $transition: ($from <- &$state_gui_snap_idle, $to <- &$state_gui_snap_replaying, $guard <- (start_replay == true)) {
        $current_state <- &$state_gui_snap_replaying;
    }
    $transition: ($from <- &$state_gui_snap_replaying, $to <- &$state_gui_snap_capturing, $guard <- (script_finished == true)) {
        $current_state <- &$state_gui_snap_capturing;
    }
    $transition: ($from <- &$state_gui_snap_capturing, $to <- &$state_gui_snap_comparing, $guard <- (gpu_readback_ready == true)) {
        $current_state <- &$state_gui_snap_comparing;
    }
    $transition: ($from <- &$state_gui_snap_comparing, $to <- &$state_gui_snap_passed, $guard <- (ssim_score >= min_ssim)) {
        $current_state <- &$state_gui_snap_passed;
    }
    $transition: ($from <- &$state_gui_snap_comparing, $to <- &$state_gui_snap_mismatch, $guard <- (ssim_score < min_ssim)) {
        $current_state <- &$state_gui_snap_mismatch;
    }
    $transition: ($from <- &$state_gui_snap_passed, $to <- &$state_gui_snap_idle, $guard <- (next_case == true)) {
        $current_state <- &$state_gui_snap_idle;
    }
    $transition: ($from <- &$state_gui_snap_mismatch, $to <- &$state_gui_snap_idle, $guard <- (next_case == true)) {
        $current_state <- &$state_gui_snap_idle;
    }
}

$struct: SnapshotOptions {
    float32 scale_factor <- 2.0;
    float64 min_ssim <- 0.995;              # default threshold (previously hard-coded in the FSM guards)
    u32 max_diff_pixels <- 0;               # absolute allowance in addition to SSIM
    Option[GuiRect] region;                 # compare only a sub-rectangle
    $list<GuiRect> ignore_regions;          # clocks, carets, animated content
    bool update_baseline <- false;          # `VETRA_UPDATE_SNAPSHOTS=1` also enables
    bool freeze_time <- true;               # fixed `now()`, caret blink off, animations stepped by a fake clock
    string font_dir;                        # bundled fonts only: no system font fallback in CI
}

$class: "SnapshotHarness" {
    $fn:"replay_pointer_and_keys"(&RetainedApp app, $list<string> event_script) -> $handle[Result[$void, DevtoolsGuiError]];
    $fn:"assert_gui_snapshot"(&RetainedApp app, string baseline_png, float32 scale_factor, float64 min_ssim) -> $handle[Result[$void, DevtoolsGuiError]];
    $fn:"assert_gui_snapshot_with"(&RetainedApp app, string baseline_png, SnapshotOptions opts) -> $handle[Result[$void, DevtoolsGuiError]];
    $fn:"ssim"(&$buf[u8] a_rgba, &$buf[u8] b_rgba, u32 w, u32 h) -> float64;           # COMPUTE: Wang et al. SSIM, 11x11 Gaussian window (sigma 1.5), K1=0.01, K2=0.03, on luma
}
```

- **Event script grammar** (`event_script`): one event per string: `move 120 80`, `down left`, `up left`, `click "Reset Stats"` (by accessible name), `key Ctrl+S`, `type "hello"`, `scroll 0 -120`, `wait_frames 2`, `drag 10 10 200 80`, `ime_commit "日本"`. Unknown verbs -> `ERR_GUI_PROPERTY_INVALID(verb)`.
- **Determinism**: baselines are named `<suite>/<case>@<scale>x.png`; deterministic rasterisation (software rasteriser or pinned driver flags, bundled fonts, no LCD subpixel AA, fixed locale/time zone); the diff heatmap highlights `|a-b|` per channel scaled 4x.

---

# 6. GPU FRAME-GRAPH OVERDRAW AUDITOR PIPELINE

```vetra
$async $fn: "audit_gui_frame_pipeline"(&RetainedApp app, string golden_png) -> $handle[Result[OverlayHudMetrics, DevtoolsGuiError]] {
    # Readback buffers and the overdraw storage image are allocated from $tier1_vram for the duration of the audit.
    $pl: ($name <- "gui_frame_audit_pipeline"; $pipelining <- "serial"; $parallelism <- "SIME") {
        $stage: "sync_accessibility_and_layout_boxes" {
            # Verify zero overlapping bounds and sync OS UIA/AT-SPI2 tree
        }
        $stage: "gpu_raster_and_ssim_compare" {
            SnapshotHarness::assert_gui_snapshot(app, golden_png, 2.0f32, 0.995);
        }
    }
    $var: WidgetInspector insp <- (await WidgetInspector::open_detachable_window(app))?;
    $ret Ok(insp.read_hud_metrics());
}
```

The authoritative `$export` block of the module is in Section 13.

---

# 7. TYPED ERROR MODEL & EDGE CASES (`$std::devtools::gui`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `DevtoolsGuiError` -> `@error_band("E10600..E10619")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
$struct: SnapshotDiff { float64 ssim; string diff_heatmap_png; u32 diff_pixels; }      # payload of ERR_GUI_SNAPSHOT_MISMATCH

@error_band("E10600..E10619")
$enum: DevtoolsGuiError : uint16 {
    ERR_GUI_WINDOW_CREATE_FAILED(string),    # 10600: (legacy ErrWindowCreateFailed)
    ERR_GUI_INSPECTOR_ATTACH_FAILED = 10601, # (legacy ErrInspectorAttachFailed)
    ERR_GUI_A11Y_BRIDGE_UNAVAILABLE = 10602, # AT-SPI2 D-Bus or UIA provider not running (legacy ErrA11yBridgeUnavailable)
    ERR_GUI_SNAPSHOT_MISMATCH(SnapshotDiff), # 10603: (actual_ssim, diff_heatmap_png, diff_pixels) (legacy ErrSnapshotMismatch)
    ERR_GUI_BUNDLE_PACKAGING_FAILED(string), # 10604: (legacy ErrBundlePackagingFailed)
    ERR_GUI_HOTKEY_CONFLICT(string),         # 10605: (legacy ErrHotkeyConflict)
    ERR_GUI_WIDGET_NOT_FOUND(u64),           # 10606: unknown widget id
    ERR_GUI_PROPERTY_INVALID(string),        # 10607: unknown/ill-typed property, bad event-script verb, derived-signal cycle
    ERR_GUI_LAYOUT_CONSTRAINT_UNSATISFIABLE(string), # 10608: carries the minimal conflicting constraint subset
    ERR_GUI_FONT_LOAD_FAILED(string),        # 10609: font file missing/corrupt/unsupported table
    ERR_GUI_ASSET_SCALE_MISSING(string),     # 10610: required @2x/@3x asset absent
    ERR_GUI_BUNDLE_SIGNING_FAILED(string),   # 10611: codesign/notarytool/signtool/gpg failure
    ERR_GUI_SNAPSHOT_BASELINE_MISSING(string), # 10612: baseline PNG absent (run with update_baseline to create)
    ERR_GUI_CLIPBOARD_UNAVAILABLE = 10613,   # clipboard owner busy / no display server
    ERR_GUI_DIALOG_FAILED(string),           # 10614: portal/native dialog failed (not a user cancel)
    ERR_GUI_IME_UNAVAILABLE = 10615,         # no input-method framework reachable
    ERR_GUI_NOT_SUPPORTED = 10616,           # feature absent on this platform/backend
    ERR_GUI_CANCELLED = 10617,               # handle dropped / CancelToken fired
    ERR_GUI_GPU_READBACK_FAILED(string),     # 10618: GPU readback or device lost during capture
    ERR_GUI_IO_ERRNO(i32)                    # 10619: any other errno (payload)
}

$fn:"devtools_gui_error_message"(DevtoolsGuiError err) -> string;
```

Legacy `ErrXxx` spellings remain accepted aliases for one migration cycle.

**Edge cases**:
- `BoxLayoutDebugger::find_clipped_or_overlapping` flags zero-size interactive targets (`width < 24.0 || height < 24.0` at `1.0x` logical px) and siblings whose `computed_bounds` overlap without an explicit overlay/modal layer.
- `ColorAndFontStudio::convert_color_gamut` clamps or perceptually tone-maps out-of-gamut `DisplayP3` / `Rec2020` coordinates when targeting `Srgb` and emits a gamut-clipping diagnostic.
- `SnapshotHarness::assert_gui_snapshot` forces software/deterministic rasterization or fixed GPU driver flags in CI and writes `diff_heatmap_png` whenever `ssim_score < min_ssim`; a missing baseline is `ERR_GUI_SNAPSHOT_BASELINE_MISSING` (never silently created unless `update_baseline`). Images of different dimensions fail with `ERR_GUI_SNAPSHOT_MISMATCH` (`ssim = 0`).
- `RetainedApp::run_frame` called off the UI thread returns `ERR_GUI_NOT_SUPPORTED("ui-thread-bound")` (the type is `!Send`); `request_redraw` is the thread-safe wake-up.
- `A11yTreeBridge::sync_to_os_tree` with no attached assistive technology is a cheap no-op (the tree is serialised lazily on attach); `ERR_GUI_A11Y_BRIDGE_UNAVAILABLE` is returned only when the platform service itself is absent (e.g. no AT-SPI bus in a minimal container).
- `ImmediateUiFrame::begin_window` returns `false` when the window is collapsed or clipped: callers must still call `end_window` (the id stack is unbalanced otherwise; debug builds assert `push_id/pop_id` balance at frame end).
- `NativeShell::register_global_hotkey` on Wayland requires the GlobalShortcuts portal; otherwise `ERR_GUI_NOT_SUPPORTED`; on macOS it needs the Accessibility permission for event taps (not for `RegisterEventHotKey`).

---

# 8. THREAD-SAFETY, OWNERSHIP & COMPLEXITY SUMMARY

| Type | Send | Sync | Ownership | Time Complexity |
| :--- | :-: | :-: | :--- | :--- |
| `RetainedApp` | no | no (UI thread bound) | Owns widget tree & OS window | `O(N)` layout/paint (`N` dirty nodes) |
| `ImmediateUiFrame` | no | no | Owns per-frame command buffer | `O(W)` widgets emitted per frame |
| `Signal[T]` / `Cmd[M]` | yes (`T: Send`) | yes (atomic version + lock-free subscriber list) | Shared | `O(D)` propagation (`D` dependents) |
| `FocusManager` | no | no | Owns focus scopes | `O(1)` focus; `O(N)` worst-case Tab search |
| `WidgetInspector` | yes | no | Attaches to `RetainedApp` telemetry | `O(N)` hit-test / tree diff |
| `A11yTreeBridge` | no | no (OS UIA/AT-SPI2 thread) | Bridges `GuiWidgetNode` -> OS tree | `O(N)` tree sync/audit |
| `SnapshotHarness` | no | no | Drives synthetic events + GPU readback | `O(W * H)` SSIM pixel compare |
| `AppBundler` | yes | no | Owns temp staging dir | packager-bound |

---

# 9. EQUIVALENT FEATURES IN OTHER LIBRARIES (MIGRATION TABLES)

| Capability | C / C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Immediate / Retained UI | Dear ImGui / Qt Widgets / QML | PySide6 / DearPyGui | `egui` / `iced` / `slint` | JavaFX / Swing | `ImmediateUiFrame`, `RetainedApp` |
| MVU / reactive | none | `flet`, `textual` (reactive) | `iced` (Elm), `leptos`/`dioxus` signals | none | `UiProgram`, `Cmd`, `Signal` |
| Layout (flex/grid/constraints) | Yoga, `QLayout`, Cassowary (`kiwi`) | `kivy` layouts | `taffy`, `morphorm` | JavaFX `Pane` types, `GridBagLayout` | Section 2.1 |
| Widget / layout inspector | GTK Inspector, Qt `GammaRay`, Dear ImGui metrics | none | `egui` inspection, `bevy-inspector-egui` | JavaFX ScenicView, `jdk.jconsole` | `WidgetInspector`, `BoxLayoutDebugger` |
| Native Tray / Dialogs | `NFD` / Qt `QSystemTrayIcon`, `QFileDialog` | `pystray` / tkinter | `tray-icon` / `rfd` | `java.awt.SystemTray`, `JFileChooser` | `NativeShell`, `NativeTray` |
| Drag-and-drop / IME / clipboard | SDL/GLFW/Qt, TSF/IBus | tkinter, Qt | `winit` (`DroppedFile`, `Ime`), `arboard` | AWT `DropTarget`, `InputMethodRequests` | Section 4 |
| OS A11y Bridge | UIA / AT-SPI2 C / `QAccessible` | `pyatspi` | `accesskit` | Java Access Bridge | `A11yTreeBridge` |
| A11y audit | axe-core (web), Accessibility Insights | `axe-selenium` | `accesskit` tests | `AccessibilityChecks` (Espresso) | `A11yTreeBridge::audit_tree` |
| Visual SSIM / golden tests | custom, `QTest::grab` + compare | `scikit-image` SSIM, `pytest-regressions` | `image-compare`, `insta` | TestFX + custom, `Roborazzi` (Android) | `SnapshotHarness`, `gui_snapshot_harness_fsm` |
| Synthetic input | `QTest::mouseClick/keyClick`, `QSignalSpy` | `pytest-qt` `qtbot` | `egui_kittest` | TestFX `FxRobot` | event script (`replay_pointer_and_keys`) |
| Packaging | `cpack`, `linuxdeploy`, `macdeployqt`, `windeployqt` | PyInstaller / `briefcase` | `cargo-bundle`, `cargo-packager`, `tauri-bundler` | `jpackage`, `jlink` | `AppBundler` |
| Colour management | `lcms2`, Qt color spaces | `colour-science`, `Pillow.ImageCms` | `palette`, `lcms2` crate | `ICC_ColorSpace` | `convert_color_gamut`, `ColorGamut` |
| Animation / springs | Qt `QPropertyAnimation`, `QEasingCurve` | `kivy.animation` | `iced` animation, `keyframe` | JavaFX `Timeline` | `SpringCurveParams`, `MotionSpec` |

---

# 10. PERFORMANCE & PLATFORM NOTES

- **HiDPI & Subpixel**: `GuiRect` coordinates are always in **logical points**; `RetainedApp` scales by the monitor's `scale_factor` (`1.0x..4.0x`) at rasterization time so layouts remain resolution-independent. Fractional scales (1.25x, 1.5x) snap borders to the physical pixel grid; per-monitor DPI changes arrive as `ScaleChanged` and relayout once.
- **Overdraw Target**: Aim for `OverlayHudMetrics.avg_pixel_overdraw <= 1.5` and `frame_time_ms <= 8.33 ms` (120 Hz) / `16.67 ms` (60 Hz) by culling occluded widgets in `ScrollArea`.
- **Frame pacing**: `run_frame` is driven by the display's present callback (`CVDisplayLink` / DXGI waitable swap chain / Wayland `wl_surface.frame`); idle apps render nothing (damage-driven: `dirty_rects` only). Retained mode re-layouts only dirty subtrees (relayout boundaries: fixed-size containers and scroll areas stop propagation).
- **Memory tiers**: widget tree and command buffers in `$tier2_dram`; glyph/MSDF atlases, render targets, readback and overdraw images in `$tier1_vram` (budget reported in `gpu_memory_bytes`); icon/image decoding on the `$tc` blocking pool, uploads batched per frame with one staging ring.
- **Immediate mode cost**: building 10 000 widgets/frame costs `~2 ms` CPU (`~0.2 µs` per widget, one hash + one rect test); retained mode costs `O(1)` per unchanged widget. Prefer retained or virtualised lists above `~5 000` visible items.
- **Text**: shaping results are cached by `(font, size, text hash)`; glyph rasterisation is lazy into the atlas; MSDF fonts scale freely (`px_range` >= 4 recommended) at the cost of corner rounding below `~10 px`.
- **Platform notes**: macOS requires UI work on the main thread; Windows uses per-monitor-v2 DPI awareness and `WM_DPICHANGED`; Wayland has no global window positioning (`position` is a hint) and client-side decorations unless `xdg-decoration` is granted; X11 uses `XInput2` for smooth scrolling.

---

# 11. TESTING & BENCHMARK GUIDANCE

- Run `A11yTreeBridge::audit_tree` on every dialog/screen in unit tests to catch `MISSING_LABEL`, `ZERO_FOCUS_RING`, and `CONTRAST_BELOW_AA` before visual snapshot tests.
- Benchmark `ImmediateUiFrame` command-buffer build time (µs) at `1_000` and `10_000` widgets per frame.
- Mandatory test matrix: (1) flex distribution with min/max clamping and `gap`, (2) Grid `fr`/`minmax` track sizing, (3) constraint infeasibility reporting, (4) RTL mirroring, (5) immediate-mode ID stack uniqueness (`##`/`###`), (6) IME preedit/commit sequence, (7) focus trap in modals and Tab wrap-around, (8) every a11y rule of Section 5.2 has a positive and a negative fixture, (9) gamut conversion round trips (sRGB -> P3 -> sRGB within `1e-4`), (10) SSIM implementation against reference vectors, (11) snapshot determinism (two runs byte-identical), (12) bundle audit on unsigned/hardened-runtime-less binaries.

```vetra
$test: "a11y_audit_flags_unlabelled_small_button" {
    $var: GuiWidgetNode root <- GuiWidgetNode {
        widget_id: 1u64, widget_kind: "VStack", debug_label: None,
        computed_bounds: GuiRect { x: 0.0f32, y: 0.0f32, width: 200.0f32, height: 200.0f32 }, padding: GuiRect { x: 0.0f32, y: 0.0f32, width: 0.0f32, height: 0.0f32 },
        is_focused: false, dirty_paint: false, a11y_label: None, a11y_role: None, interactive: false,
        children: [GuiWidgetNode {
            widget_id: 2u64, widget_kind: "Button", debug_label: None,
            computed_bounds: GuiRect { x: 8.0f32, y: 8.0f32, width: 16.0f32, height: 16.0f32 }, padding: GuiRect { x: 0.0f32, y: 0.0f32, width: 0.0f32, height: 0.0f32 },
            is_focused: false, dirty_paint: false, a11y_label: None, a11y_role: Some(A11yRole::Button), interactive: true, children: [] }] };
    $var: $list<A11yIssue> issues <- A11yTreeBridge::audit_tree(&root);
    assert(issues.iter().any(($fn(&A11yIssue i) -> bool { $ret i.rule_id == "MISSING_LABEL" && i.widget_id == 2u64; })));
    assert(issues.iter().any(($fn(&A11yIssue i) -> bool { $ret i.rule_id == "TARGET_TOO_SMALL"; })));
}

$test: "gamut_roundtrip_srgb_p3" {
    $var: (float32, float32, float32) p3 <- ColorAndFontStudio::convert_color_gamut(0.8f32, 0.2f32, 0.4f32, ColorGamut::Srgb, ColorGamut::DisplayP3);
    $var: (float32, float32, float32) back <- ColorAndFontStudio::convert_color_gamut(p3.0, p3.1, p3.2, ColorGamut::DisplayP3, ColorGamut::Srgb);
    assert((back.0 - 0.8f32).abs() < 1e-4f32 && (back.1 - 0.2f32).abs() < 1e-4f32 && (back.2 - 0.4f32).abs() < 1e-4f32);
}

$test: "ssim_identical_is_one_and_shift_is_lower" {
    $var: $buf[u8] a <- checker_rgba(64u32, 64u32);
    assert((SnapshotHarness::ssim(&a, &a, 64u32, 64u32) - 1.0).abs() < 1e-9);
    $var: $buf[u8] b <- shift_right_one_pixel(&a, 64u32, 64u32);
    assert(SnapshotHarness::ssim(&a, &b, 64u32, 64u32) < 0.995);
}

$bench: "immediate_frame_10k_widgets"(iterations: 50, warmup: 5) {
    $var: ImmediateUiFrame ui <- ImmediateUiFrame::test_frame();
    $var: GuiRect r <- GuiRect { x: 0.0f32, y: 0.0f32, width: 800.0f32, height: 600.0f32 };
    for (i in 0..100) {
        ui.begin_window("bench", &mut r);
        for (w in 0..10000) { ui.push_id("row"); black_box(ui.button("ok")); ui.pop_id(); }
        ui.end_window();
    }
}
```

---

# 12. PRACTICAL EXAMPLES

## 12.1 Immediate-mode overlay + live a11y audit
```vetra
at $env:$path::$default <- "std.devtools.gui" get {
    "ImmediateUiFrame", "GuiRect", "A11yTreeBridge", "RetainedApp"
}

$fn:"draw_perf_overlay"(&mut ImmediateUiFrame ui, $list<float32> frame_times) -> $void {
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

## 12.2 Golden snapshot test with deterministic fonts, ignored regions and CI baseline update
```vetra
at $env:$path::$default <- "std.devtools.gui" get { "RetainedApp", "SnapshotHarness", "SnapshotOptions", "GuiRect", "DevtoolsGuiError" }

$async $fn:"snapshot_settings_dialog"() -> Result[$void, DevtoolsGuiError] {
    $var: RetainedApp app <- build_settings_app();               # fixed-size 640x480 window, bundled fonts
    await SnapshotHarness::replay_pointer_and_keys(&app, ["click \"Appearance\"", "wait_frames 2", "key Tab", "key Space"])?;
    $var: SnapshotOptions opts <- SnapshotOptions {
        scale_factor: 2.0f32, min_ssim: 0.998, max_diff_pixels: 0u32, region: None,
        ignore_regions: [GuiRect { x: 520.0f32, y: 8.0f32, width: 112.0f32, height: 20.0f32 }],   # clock label
        update_baseline: false, freeze_time: true, font_dir: "tests/fonts" };
    await SnapshotHarness::assert_gui_snapshot_with(&app, "snapshots/settings/appearance@2x.png", opts)?;
    $ret Ok(());
}
```

## 12.3 MVU counter with an async command
```vetra
$struct: Counter { i64 value; bool loading; }
$enum: CounterMsg { Inc, Dec, LoadSaved, Loaded(i64) }

$impl: UiProgram[CounterMsg] for Counter {
    $fn:"init"() -> (Counter, Cmd[CounterMsg]) { $ret (Counter { value: 0i64, loading: false }, Cmd::perform(load_saved_async().map(CounterMsg::Loaded))); }
    $fn:"update"(&mut self, CounterMsg msg) -> Cmd[CounterMsg] {
        $match (msg) {
            CounterMsg::Inc       -> { self.value += 1i64; },
            CounterMsg::Dec       -> { self.value -= 1i64; },
            CounterMsg::LoadSaved -> { self.loading = true; $ret Cmd::perform(load_saved_async().map(CounterMsg::Loaded)); },
            CounterMsg::Loaded(v) -> { self.value = v; self.loading = false; }
        }
        $ret Cmd::none();
    }
    $fn:"view"(&self) -> View[CounterMsg] {
        $ret column([button("-", CounterMsg::Dec), text(format("{}", self.value)), button("+", CounterMsg::Inc)]);
    }
    $fn:"subscriptions"(&self) -> $list<Sub[CounterMsg]> { $ret []; }
}
```

---

# 13. EXPORT DECLARATIONS ($export)

This is the single authoritative `$export` block of the module (merging the former Section 5 manifest and the addendum):

```vetra
$export: {
    $struct: {
        GuiRect, GuiWidgetNode, FrameStats, SpringCurveParams, ContrastPolicy, DesignTokens, FontSpec,
        MotionSpec, FileDialogFilter, MonitorInfo, BundleSigning, DropItem, OverlayHudMetrics,
        A11yIssue, SnapshotOptions, SnapshotDiff,
        $state_gui_snap_idle, $state_gui_snap_replaying, $state_gui_snap_capturing,
        $state_gui_snap_comparing, $state_gui_snap_passed, $state_gui_snap_mismatch
    };
    $enum: {
        ColorGamut, Easing, MessageLevel, ClipboardFormat, CursorIcon, TrayEvent, DesktopBundleTarget,
        InputEvent, PointerKind, TouchPhase, GestureKind, DumpFormat, InspectorEvent, A11yRole,
        AnnouncePriority, DevtoolsGuiError
    };
    $obj: {
        RetainedApp, ImmediateUiFrame, UiProgram, Cmd, Signal, BoxLayoutDebugger, ColorAndFontStudio,
        NativeShell, NativeTray, AppBundler, FocusManager, WidgetInspector, A11yTreeBridge, SnapshotHarness
    };
    $fn: { audit_gui_frame_pipeline, devtools_gui_error_message };
    $stmac: { gui_snapshot_harness_fsm };
    $pl: { gui_frame_audit_pipeline }
}
```
