# GUI & DISPLAY STANDARD LIBRARY SPECIFICATION ($std::disp / $std:$disp)

- **NOTE**: This specification defines the complete architecture, types, functions, windowing abstractions, swapchain presentation pipelines, 2D vector canvas rendering, event dispatch loops, and GPU hardware presentation bindings for the Standard Display & GUI Library (`$std::disp`, aliased as `$std:$disp`). For algorithmic 2D/3D rendering engines (Bézier/NURBS curves, Pineda/MSDF rasterization, Marching Squares/Cubes & Dual Contouring, BVH ray tracing, Monte Carlo path tracing, SVGF denoising, and skeletal/IK/spring animation), see **`$std::graphics`** ([`std-graphics-library.md`](std-graphics-library.md)). For high-level GUI/Web/TUI development tools (Retained/Immediate/MVU widgets, live Widget Inspector, Overdraw HUD, OS Accessibility UIA/AT-SPI2 bridge, Native Shell & GPU SSIM snapshots), see **`$std::devtools::gui`** ([`std-devtools-gui-library.md`](../devtools/base/std-devtools-gui-library.md)).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.
- **NOTE (execution model, Hyper-Async)**: every call that can wait on the window system, the display engine or the GPU is class `ASYNC` and returns `$handle[Result[T, DispError]]` completing via `$intr` / `$intr_cycle`: `create_window`, `create_swapchain`, `Swapchain::acquire_next_frame`, `present_frame`, `present_frame_paced`, `resize_buffers`, `EventDispatcher::wait_for_event`, clipboard access, `GpuQueue::submit`, `Fence::wait`. The synchronous-looking names printed in Sections 2-6 are sugar for `x_async(...).await` on the calling routine. Everything else (`poll_events`, `poll_next_event`, `Canvas2D::*` recording calls, `Path2D::*`, `UiNode::compute_layout`, `CompositorEngine::composite_frame`) is `COMPUTE`: it runs on the calling routine and never parks it. **No API of `$std::disp` is a `SYNC-GATE`**; the engine-owned gates touched indirectly are the atomic `__pipeline__` slot commit when a frame is scheduled on the `$pl` of Section 10 and the TLB/page-table commit when `$tier1_vram` is mapped for scanout. Section 8.2 tabulates every call.
- **NOTE (error band)**: this document owns `DispError` (`@error_band("E9510..E9539")`, prefix `ERR_DISP_`, claimed in `band-claims.txt`; the display/GPU presentation surface borders the accelerator band `E9500..E9599` (`E9501` stays the legacy NEFF code, so this slice starts at `E9510`)). All earlier `Result[..., string]` signatures are now `Result[..., DispError]`. See Section 8.1.
- **NOTE (tiers and syntax)**: memory bindings use the canonical six `$vmem` tiers (`$tier0_cache`, `$tier1_vram`, `$tier2_dram`, ...); the former `$tier3_gpuram` / `$tier1_gpucache` spellings are replaced (`$tier3_gpuram` is a deprecated alias of `$tier1_vram`, see [`containers-and-constants.md`](../../conventions/containers-and-constants.md)). Angle forms `Option<T>` / `Result<T, E>` of the earlier text are now `Option[T]` / `Result[T, E]`. Method receivers are implicit in the compact class declarations (gap `R2-A5-02`).

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

The `$std::disp` library establishes the native graphical user interface (GUI) and hardware display presentation subsystem for Vetra. It bridges native OS windowing environments, bare-metal display controllers, high-performance swapchains, and GPU command processors.

| Sub-Namespace | Description | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$std::disp::window`** | Native OS windowing abstractions, display monitor topology, DPI scaling, fullscreen/borderless modes | `$vmem.$tier2_dram` |
| **`$std::disp::surface`** | Swapchains, double/triple framebuffers, presentation modes (FIFO, Mailbox, Immediate), V-Sync sync | `$vmem.$tier1_vram` |
| **`$std::disp::gpu`** | Low-level GPU command buffers, pipeline state objects (PSO), render passes, compute/raster shaders (Section 7) | `$vmem.$tier0_cache` (on-chip caches) / `$tier1_vram` (resources) |
| **`$std::disp::canvas`** | Immediate & retained 2D vector drawing, cubic Bézier curves, glyph rasterization, gradients, blend modes | `$vmem.$tier1_vram` |
| **`$std::disp::event`** | High-frequency input event dispatch (mouse, keyboard, multi-touch, stylus, window lifecycle events) | `$vmem.$tier2_dram` |
| **`$std::disp::compositor`**| Retained scene graph, dirty rectangle damage tracking, layout engine (Flexbox/Grid/Constraints) | `$vmem.$tier2_dram` |

---

# 2. WINDOWING & MULTI-MONITOR TOPOLOGY ($std::disp::window)

The windowing engine provides cross-platform abstractions across modern display servers:
- **Linux**: Wayland (`wl_surface` / `xdg_shell`) and X11 (`xcb`).
- **Windows**: Desktop Window Manager (`Win32` / `HWND` / DXGI).
- **macOS**: Quartz / Cocoa (`NSWindow` / `CAMetalLayer`).
- **Headless / Embedded**: Bare-metal Direct Rendering Manager / Kernel Mode Setting (`DRM/KMS`).

## 2.1 Monitor Descriptor & Display Modes
```vetra
$struct: DisplayResolution {
    u32 width_pixels;
    u32 height_pixels;
    f32 refresh_rate_hz;
}

$struct: MonitorDescriptor {
    u32 monitor_id;
    string monitor_name;
    DisplayResolution native_resolution;
    f32 dpi_scale_factor;
    bool is_primary;
    $list[DisplayResolution] supported_modes;
}

$fn:"enumerate_monitors"() -> $list[MonitorDescriptor];
$fn:"get_primary_monitor"() -> MonitorDescriptor;
```

## 2.2 Window Configuration & Lifecycle
```vetra
$enum: WindowStyle {
    DecoratedResizable,
    BorderlessFullscreen,
    ExclusiveFullscreen,
    TransparentPopup,
    UtilityToolWindow
}

$struct: WindowConfig {
    string title;
    u32 width;
    u32 height;
    WindowStyle style;
    bool vsync_enabled;
    bool high_dpi_aware;
}

$cls: "WindowHandle" {
    $field: u64 raw_platform_handle;
    $field: WindowConfig config;
    $field: bool is_minimized;
    $field: bool is_focused;

    $fn:"set_title"(string new_title) -> void;
    $fn:"set_size"(u32 width, u32 height) -> void;
    $fn:"set_fullscreen"(bool fullscreen) -> void;
    $fn:"poll_events"() -> $list[Event];
    $fn:"close"() -> void;
}

$fn:"create_window"(WindowConfig config) -> Result[WindowHandle, DispError];
```


## 2.3 Window properties, cursors, clipboard, drag-and-drop, IME and hotplug

```vetra
$struct: WindowPlacement { i32 x; i32 y; u32 width; u32 height; u32 monitor_id; }

$enum: CursorIcon { Default, Pointer, Text, Crosshair, Wait, Progress, NotAllowed, Grab, Grabbing, ResizeNS, ResizeEW, ResizeNESW, ResizeNWSE, Move, Hidden }
$enum: CursorGrab { None, Confined, Locked }            # Locked == relative mouse mode (raw deltas, pointer hidden)

$struct: ImeState { bool enabled; Rect cursor_area; String preedit; Option[(usize, usize)] preedit_cursor; }   # text-input-v3 / TSF / NSTextInputClient

$enum: ThemeVariant { Light, Dark, Unknown }

$struct: ClipboardData { String mime_type; $buf[u8] bytes; }

$cls: "WindowHandleExt" {
    $fn:"set_position"(i32 x, i32 y) -> Result[void, DispError];             # advisory on Wayland (returns Ok, compositor decides); see platform notes
    $fn:"placement"() -> WindowPlacement;
    $fn:"set_min_size"(Option[(u32, u32)] size) -> void;
    $fn:"set_max_size"(Option[(u32, u32)] size) -> void;
    $fn:"set_resizable"(bool resizable) -> void;
    $fn:"set_always_on_top"(bool on_top) -> void;
    $fn:"set_visible"(bool visible) -> void;
    $fn:"request_attention"(bool critical <- false) -> void;                 # taskbar flash / urgency hint
    $fn:"set_cursor_icon"(CursorIcon icon) -> void;
    $fn:"set_cursor_grab"(CursorGrab mode) -> Result[void, DispError];
    $fn:"set_cursor_image"(&Image2D image, u32 hot_x, u32 hot_y) -> Result[void, DispError];
    $fn:"set_ime"(&ImeState state) -> void;
    $fn:"theme"() -> ThemeVariant;
    $fn:"scale_factor"() -> f64;                                             # per-window; changes on monitor move
    $fn:"clipboard_read_async"(str mime_type <- "text/plain;charset=utf-8") -> $handle[Result[ClipboardData, DispError]];   # ASYNC (selection owner round trip)
    $fn:"clipboard_write_async"(ClipboardData data) -> $handle[Result[void, DispError]];
    $fn:"begin_drag_move"() -> Result[void, DispError];                       # compositor-driven window move (client-side decorations)
}
```

Platform notes: Wayland forbids client window positioning and global cursor warps (`set_position` is advisory, `Locked` grab uses `zwp_pointer_constraints_v1` + `zwp_relative_pointer_v1`); X11 uses `_NET_WM_*` hints and `XInput2` raw motion; Win32 uses `SetWindowPos`, `ClipCursor` and `RawInput`; Cocoa uses `NSWindow` frame/`CGAssociateMouseAndMouseCursorPosition`. Clipboard reads are class `ASYNC` because the selection owner (another client) must reply.

**Hotplug**: `EventType::MonitorConnected` / `MonitorDisconnected` / `MonitorModeChanged` carry the `monitor_id`; `enumerate_monitors()` is a snapshot, so call it again after any of these. A window whose monitor disappears is moved to the primary monitor and receives `WindowScaleFactorChanged` + `WindowResize` (Windows/macOS behaviour; compositors do this on Wayland).

---

# 3. SWAPCHAINS, FRAMEBUFFERS & GPU PRESENTATION ($std::disp::surface)

Provides zero-copy frame allocation and synchronization between CPU composition passes and GPU display presentation.

## 3.1 Color Formats & Presentation Modes
```vetra
$enum: ColorFormat {
    Rgba8Unorm,         # Standard SDR 32-bit color
    Bgra8Unorm,         # Native Windows/Wayland optimized SDR
    Rgb10A2Unorm,       # 10-bit deep color HDR10
    Rgba16Float         # Half-precision FP16 scRGB for professional color grading
}

$enum: PresentMode {
    Immediate,          # Uncapped presentation; tears if frame completes during raster scan
    Mailbox,            # Lowest latency tearing-free mode; newest frame overwrites waiting frame
    Fifo,               # Traditional vertical sync (V-Sync); waits for v-blank period
    FifoRelaxed,        # V-Sync if framerate >= refresh; immediate if framerate drops
    VrrAdaptive         # Variable Refresh Rate (G-SYNC / FreeSync) timed for $std::graphics Variable Frame Generation
}
```

## 3.2 Swapchain Allocation, VRR Pacing & Frame Acquisition
Framebuffers reside in **`$vmem.$tier1_vram`**, allowing direct GPU scanout:

```vetra
$struct: Framebuffer {
    u32 width;
    u32 height;
    ColorFormat format;
    $buf[u8] gpu_memory_buffer;  # Mapped directly to GPU VRAM ($tier1_vram)
    u64 fence_value;
}

$cls: "Swapchain" {
    $field: WindowHandle window;
    $field: PresentMode present_mode;
    $field: ColorFormat color_format;
    $field: u32 buffer_count; # 2 for double buffering, 3 for triple buffering

    $fn:"acquire_next_frame"(u64 timeout_ns) -> Result[Framebuffer, DispError];
    $fn:"present_frame"(&Framebuffer frame) -> Result[void, DispError];
    $fn:"present_frame_paced"(&Framebuffer frame, u64 target_present_ns) -> Result[void, DispError];   # Used by $std::graphics VFG / Flip Metering
    $fn:"query_vrr_bounds"() -> (u32, u32);   # Returns (min_vrr_hz, max_vrr_hz) for G-SYNC / FreeSync
    $fn:"resize_buffers"(u32 new_width, u32 new_height) -> Result[void, DispError];
}

$fn:"create_swapchain"(WindowHandle window, PresentMode mode, ColorFormat format, u32 buffer_count) -> Result[Swapchain, DispError];
```


## 3.3 Color spaces, HDR metadata, frame pacing and multi-buffering control

```vetra
$enum: ColorSpace { SrgbNonlinear, SrgbLinearExt, Bt2020Pq, Bt2020Hlg, DisplayP3Nonlinear, Bt709Nonlinear }

$struct: HdrMetadata {
    f32 max_luminance_nits;
    f32 min_luminance_nits;
    f32 max_content_light_level_nits;
    f32 max_frame_average_light_level_nits;
    (f32, f32) red_primary; (f32, f32) green_primary; (f32, f32) blue_primary; (f32, f32) white_point;   # CIE xy
}

$struct: PresentStats {
    u64 frames_presented;
    u64 frames_dropped;                  # Mailbox replacements + late frames
    u64 last_present_ns;
    u64 last_vblank_ns;
    f32 avg_frame_time_ms;
    f32 p99_frame_time_ms;               # rolling 240-frame window
}

$cls: "SwapchainExt" {
    $fn:"set_present_mode"(PresentMode mode) -> $handle[Result[void, DispError]];            # may recreate underlying images -> ASYNC
    $fn:"set_color_space"(ColorSpace cs, Option[HdrMetadata] hdr <- None) -> $handle[Result[void, DispError]];   # ERR_DISP_HDR_UNSUPPORTED when the monitor lacks the EOTF
    $fn:"supported_present_modes"() -> $list[PresentMode];
    $fn:"supported_formats"() -> $list[(ColorFormat, ColorSpace)];
    $fn:"stats"() -> PresentStats;
    $fn:"frame_latency_waitable"() -> $handle[void];                                          # completes when the swapchain can accept a new frame (DXGI waitable object / VK_EXT_present_wait)
    $fn:"set_max_frame_latency"(u32 frames) -> Result[void, DispError];                       # 1..=3; 1 minimises input latency
    $fn:"image_count"() -> u32;
}
```

`PresentMode` support per platform: `Fifo` is mandatory everywhere; `Mailbox` needs `VK_PRESENT_MODE_MAILBOX_KHR` (Linux/Windows), triple-buffered flip model (DXGI `FLIP_DISCARD` + `ALLOW_TEARING` off), `CAMetalLayer.displaySyncEnabled` on macOS (Mailbox is emulated by dropping the stale queued drawable); `Immediate` needs `wp_tearing_control_v1`, DXGI `ALLOW_TEARING`, or `displaySyncEnabled = false`. Unsupported requests return `ERR_DISP_UNSUPPORTED_PRESENT_MODE` (never silently downgraded); `supported_present_modes()` is the capability probe.

HDR10 (`Rgb10A2Unorm` + `Bt2020Pq`) and scRGB (`Rgba16Float` + `SrgbLinearExt`): the application composes in linear light; `$std::graphics` tone-mapping applies the EOTF. SDR content on an HDR monitor is composed at `sdr_white_nits` (reported by `MonitorDescriptorExt::sdr_white_level_nits`).

```vetra
$struct: MonitorDescriptorExt {
    Option[HdrMetadata] hdr;                      # EDID/DisplayID static metadata, None when SDR only
    f32 sdr_white_level_nits;                     # Windows "SDR content brightness"; 80.0 where unknown
    bool vrr_capable;
    (u32, u32) vrr_range_hz;                      # (0, 0) when not VRR
    (i32, i32) position_px;                       # virtual desktop origin
    u8 rotation_degrees;                          # 0/90/180/270
    String connector;                             # "eDP-1", "HDMI-A-2", "DP-3", "\\.\DISPLAY1"
    Option[$buf[u8]] edid;
}
$fn:"monitor_ext"(u32 monitor_id) -> Result[MonitorDescriptorExt, DispError];
$fn:"set_monitor_mode"(u32 monitor_id, DisplayResolution mode) -> $handle[Result[void, DispError]];   # exclusive fullscreen / DRM modeset
```

---

# 4. 2D VECTOR CANVAS & HIGH-SPEED TYPOGRAPHY ($std::disp::canvas)

High-performance 2D drawing pipeline supporting anti-aliased geometry, curves, subpixel text, and shader brush fills.

## 4.1 Color, Paint & Vector Paths
```vetra
$struct: Color {
    f32 r;
    f32 g;
    f32 b;
    f32 a;

    $fn:"rgba"(f32 r, f32 g, f32 b, f32 a) -> Color;
    $fn:"hex"(u32 hex_code) -> Color;
}

$enum: PaintStyle {
    Fill,
    Stroke
}

$struct: Paint {
    Color color;
    PaintStyle style;
    f32 stroke_width;
    bool anti_alias;
}

$cls: "Path2D" {
    $fn:"move_to"(f32 x, f32 y) -> void;
    $fn:"line_to"(f32 x, f32 y) -> void;
    $fn:"quadratic_curve_to"(f32 cx, f32 cy, f32 x, f32 y) -> void;
    $fn:"cubic_bezier_to"(f32 cx1, f32 cy1, f32 cx2, f32 cy2, f32 x, f32 y) -> void;
    $fn:"arc"(f32 center_x, f32 center_y, f32 radius, f32 start_angle, f32 end_angle) -> void;
    $fn:"close_path"() -> void;
}
```

## 4.2 Canvas Context & Text Rasterization
```vetra
$struct: FontDescriptor {
    string family;
    f32 size_points;
    u32 weight;
    bool italic;
}

$cls: "Canvas2D" {
    $field: Framebuffer target_framebuffer;

    $fn:"clear"(Color color) -> void;
    $fn:"draw_rect"(f32 x, f32 y, f32 width, f32 height, Paint paint) -> void;
    $fn:"draw_rounded_rect"(f32 x, f32 y, f32 width, f32 height, f32 corner_radius, Paint paint) -> void;
    $fn:"draw_circle"(f32 cx, f32 cy, f32 radius, Paint paint) -> void;
    $fn:"draw_path"(Path2D path, Paint paint) -> void;
    $fn:"draw_text"(string text, f32 x, f32 y, FontDescriptor font, Paint paint) -> void;
    $fn:"push_clip_rect"(f32 x, f32 y, f32 width, f32 height) -> void;
    $fn:"pop_clip"() -> void;
}
```


## 4.3 Transforms, gradients, images, strokes, layers, filters and text layout

```vetra
$struct: Transform2D { f32 a; f32 b; f32 c; f32 d; f32 e; f32 f; }       # [a c e; b d f; 0 0 1], column-vector convention

$enum: BlendMode { SrcOver, Src, Dst, DstOver, SrcIn, DstIn, SrcOut, DstOut, SrcAtop, DstAtop, Xor, Plus, Multiply, Screen, Overlay, Darken, Lighten, ColorDodge, ColorBurn, HardLight, SoftLight, Difference, Exclusion, Hue, Saturation, Color, Luminosity }   # Porter-Duff + PDF/CSS separable & non-separable
$enum: LineCap { Butt, Round, Square }
$enum: LineJoin { Miter, Round, Bevel }
$enum: FillRule { NonZero, EvenOdd }
$enum: TileMode { Clamp, Repeat, Mirror, Decal }
$enum: FilterQuality { Nearest, Linear, Mipmap, Cubic }

$struct: StrokeStyle { f32 width; LineCap cap; LineJoin join; f32 miter_limit; Option[$list[f32]] dash_array; f32 dash_offset; }
$struct: GradientStop { f32 offset; Color color; }

$enum: Shader {
    Solid(Color),
    LinearGradient(((f32, f32), (f32, f32), $list[GradientStop], TileMode)),
    RadialGradient(((f32, f32), f32, $list[GradientStop], TileMode)),
    ConicGradient(((f32, f32), f32, $list[GradientStop])),
    ImageShader((Image2D, TileMode, TileMode, FilterQuality, Transform2D))
}

$enum: ImageFilter { Blur(f32, f32), DropShadow(f32, f32, f32, f32, Color), ColorMatrix($arr[f32]), Morphology(bool, f32, f32) }   # sigma-x/y; dx,dy,sigma_x,sigma_y,color; 4x5 matrix; (dilate?, rx, ry)

$cls: "Image2D" {                                            # immutable GPU texture in $tier1_vram, CPU decode staging in $tier2_dram
    $fn:"from_rgba8_async"(u32 width, u32 height, &$buf[u8] pixels, ColorFormat fmt <- ColorFormat::Rgba8Unorm) -> $handle[Result[Image2D, DispError]];
    $fn:"decode_async"(&$buf[u8] encoded_png_jpeg_webp_avif) -> $handle[Result[Image2D, DispError]];   # codecs from std::file media
    $fn:"width"() -> u32;
    $fn:"height"() -> u32;
}

$struct: GlyphRun { $list[u16] glyph_ids; $list[(f32, f32)] positions; u32 font_id; f32 size_px; }
$struct: TextLayout { $list[GlyphRun] runs; f32 width; f32 height; f32 baseline; $list[(usize, usize)] line_ranges; }
$struct: TextStyle { FontDescriptor font; f32 line_height; f32 letter_spacing; str align; str direction; Option[f32] max_width; }   # align: "start"|"center"|"end"|"justify"; direction: "ltr"|"rtl"|"auto"

$cls: "TextShaper" {                                        # HarfBuzz-class shaping + UAX #9 bidi + UAX #14 line breaking + font fallback
    $fn:"layout"(str text, &TextStyle style) -> Result[TextLayout, DispError];       # COMPUTE; ERR_DISP_FONT_NOT_FOUND if no fallback covers a codepoint
    $fn:"measure"(str text, &TextStyle style) -> Result[(f32, f32), DispError];
    $fn:"hit_test"(&TextLayout layout, f32 x, f32 y) -> usize;                       # byte offset of caret
    $fn:"register_font_async"(&$buf[u8] ttf_otf_woff2) -> $handle[Result[u32, DispError]];
}

$cls: "Canvas2DExt" {
    $fn:"save"() -> void;                                    # pushes transform, clip stack, paint defaults
    $fn:"restore"() -> Result[void, DispError];              # ERR_DISP_CLIP_STACK_UNDERFLOW when unbalanced
    $fn:"save_layer"(Option[Rect] bounds, f32 alpha <- 1.0, BlendMode blend <- BlendMode::SrcOver, Option[ImageFilter] filter <- None) -> void;   # off-screen group composited at restore
    $fn:"translate"(f32 dx, f32 dy) -> void;
    $fn:"scale"(f32 sx, f32 sy) -> void;
    $fn:"rotate"(f32 radians) -> void;
    $fn:"concat"(&Transform2D m) -> void;
    $fn:"set_transform"(&Transform2D m) -> void;
    $fn:"push_clip_path"(&Path2D path, FillRule rule <- FillRule::NonZero, bool anti_alias <- true) -> void;
    $fn:"set_shader"(Shader shader) -> void;
    $fn:"set_blend_mode"(BlendMode mode) -> void;
    $fn:"stroke_path"(&Path2D path, &StrokeStyle style, &Paint paint) -> void;
    $fn:"fill_path"(&Path2D path, FillRule rule, &Paint paint) -> void;
    $fn:"draw_image"(&Image2D image, Rect src, Rect dst, FilterQuality quality <- FilterQuality::Linear) -> void;
    $fn:"draw_image_nine_patch"(&Image2D image, Rect center, Rect dst) -> void;
    $fn:"draw_text_layout"(&TextLayout layout, f32 x, f32 y, &Paint paint) -> void;
    $fn:"draw_shadow"(&Path2D path, Color color, f32 blur_sigma, f32 dx, f32 dy) -> void;
    $fn:"flush"() -> $handle[Result[void, DispError]];       # submits recorded commands to the GPU queue -> ASYNC
    $fn:"read_pixels_async"(Rect region) -> $handle[Result[$buf[u8], DispError]];   # GPU->CPU readback, ASYNC
}
```

Additional `Path2D` methods: `rect(x, y, w, h)`, `rounded_rect(x, y, w, h, radii: [f32; 4])`, `ellipse(cx, cy, rx, ry, rotation, start, end)`, `arc_to(x1, y1, x2, y2, radius)`, `add_path(&Path2D, &Transform2D)`, `bounds() -> Rect` (tight, curve-extrema aware), `contains(x, y, FillRule) -> bool`, `from_svg_path_data(str d) -> Result[Path2D, DispError]` (SVG 1.1 `M L H V C S Q T A Z` grammar, relative commands, arc-flag compaction), `to_svg_path_data() -> str`, `simplify(tolerance)`, `dash(&$list[f32], phase) -> Path2D`, `stroke_to_path(&StrokeStyle) -> Path2D`. Invalid input (`NaN` coordinate, `line_to` before `move_to`) returns `ERR_DISP_PATH_INVALID` at `draw_path` time; recording never fails.

Rasterisation contract: anti-aliasing is analytic coverage (16 sub-scanlines x exact horizontal coverage) on the CPU/compute path, or 4x/8x MSAA on the raster path; `anti_alias: false` is pixel-centre sampling with the top-left fill rule (pixel centre inside or on a top/left edge). Gradients interpolate in premultiplied linear-light only when `Canvas2D::set_blend_in_linear(true)`; default is premultiplied sRGB-encoded (matches Skia/Cairo/CSS). Stroke joins use Skia's miter-limit semantic (`miter_limit` is the ratio of miter length to half stroke width; exceed -> bevel).

---

# 5. ASYNCHRONOUS INPUT EVENT DISPATCH ($std::disp::event)

Processes raw input device events in a lock-free, zero-allocation dispatch loop:

```vetra
$enum: EventType {
    WindowResize,
    WindowCloseRequested,
    WindowFocusGained,
    WindowFocusLost,
    MouseMove,
    MouseDown,
    MouseUp,
    MouseScroll,
    KeyDown,
    KeyUp,
    TextInput,
    TouchGesture
}

$struct: MouseEvent {
    f32 x;
    f32 y;
    u8 button; # 0 = Left, 1 = Middle, 2 = Right
    f32 scroll_dx;
    f32 scroll_dy;
}

$struct: KeyEvent {
    u32 key_code;
    u32 scan_code;
    bool is_repeat;
    bool shift_held;
    bool ctrl_held;
    bool alt_held;
}

$struct: Event {
    EventType type;
    u64 timestamp_ns;
    MouseEvent mouse;
    KeyEvent key;
}

$cls: "EventDispatcher" {
    $fn:"poll_next_event"() -> Option[Event];
    $fn:"wait_for_event"(u64 timeout_ns) -> Option[Event];
}
```


## 5.1 Complete event catalog, key codes and modifiers

`EventType` above lists the minimal set; the full set is:

```vetra
$enum: EventTypeExt {
    WindowMoved, WindowScaleFactorChanged, WindowMinimized, WindowRestored, WindowOccluded, WindowThemeChanged,
    MonitorConnected, MonitorDisconnected, MonitorModeChanged,
    MouseEnter, MouseLeave, MouseRawDelta,
    ImePreedit, ImeCommit, ImeEnabled, ImeDisabled,
    FileHovered, FileDropped, FileHoverCancelled,
    TouchBegin, TouchMove, TouchEnd, TouchCancel, PinchGesture, PanGesture, RotateGesture,
    StylusDown, StylusMove, StylusUp, StylusProximity,
    GamepadConnected, GamepadDisconnected, GamepadButton, GamepadAxis,
    Suspended, Resumed, FrameTick, ClipboardChanged, LowMemory
}

$struct: Modifiers { bool shift; bool ctrl; bool alt; bool meta; bool caps_lock; bool num_lock; bool altgr; }   # replaces the three bools of KeyEvent for new code
$struct: TouchEvent { u64 touch_id; f32 x; f32 y; f32 force; f32 radius_x; f32 radius_y; }
$struct: StylusEvent { f32 x; f32 y; f32 pressure; f32 tilt_x; f32 tilt_y; f32 azimuth; f32 twist; bool eraser; bool barrel_button; }
$struct: GamepadEvent { u32 pad_id; u8 control; f32 value; }                 # control uses the SDL_GameController layout (A,B,X,Y,...,LeftStickX,...)
$struct: DropEvent { $list[String] paths; Option[String] text; f32 x; f32 y; }
$struct: ImeEvent { String text; Option[(usize, usize)] cursor; }
```

`KeyEvent::key_code` is a layout-dependent Unicode/keysym-derived value (`u32`, letter keys are lowercase code points, specials in the `0x1000_0000` range: `Escape = 0x1000_0000`, `Enter`, `Tab`, `Backspace`, `Delete`, arrows, `F1..F24`, ...), `scan_code` is the physical key (USB HID usage `0x0007_xxxx`) used for game bindings independent of layout. The Escape key is `key_code == 0x1000_0000` (the example in Section 12 uses the named constant `KEY_ESCAPE`).

Dispatch invariants: events are totally ordered per window by `timestamp_ns` (monotonic clock from the display server, not wall time); the SPSC ring holds 4096 events - a full ring drops the **oldest `MouseMove`/`MouseRawDelta`/`TouchMove`/`StylusMove`** events (coalescing) before any discrete event, and sets `Event::coalesced_count`; a lost discrete event is `ERR_DISP_EVENT_OVERFLOW` returned by the next `poll_events`. `FrameTick` (class `ASYNC` source) fires once per vblank/`wl_surface.frame` callback and is the intended pacing source for animation loops.

---

# 6. RETAINED COMPOSITOR & DAMAGE TRACKING ($std::disp::compositor)

For high-density user interfaces and data visualization dashboards, the compositor manages layer trees and dirty-rectangle damage culling:

```vetra
$struct: Rect {
    f32 x;
    f32 y;
    f32 width;
    f32 height;
}

$cls: "UiNode" {
    $field: Rect layout_bounds;
    $field: bool is_dirty;
    $field: $list[UiNode] children;

    $fn:"mark_dirty"() -> void;
    $fn:"compute_layout"(f32 available_width, f32 available_height) -> void;
    $fn:"render_damage"(&Canvas2D canvas, Rect clip_damage) -> void;
}

$cls: "CompositorEngine" {
    $field: UiNode root_node;
    $field: $list[Rect] dirty_rectangles;

    $fn:"invalidate_rect"(Rect damage) -> void;
    $fn:"composite_frame"(&Canvas2D canvas) -> u32; # Returns count of damaged layers redrawn
}
```

---


## 6.1 Layout engine, scrolling, hit testing and layers

```vetra
$enum: Display { Flex, Grid, Block, None }
$enum: FlexDirection { Row, RowReverse, Column, ColumnReverse }
$enum: JustifyContent { Start, End, Center, SpaceBetween, SpaceAround, SpaceEvenly }
$enum: AlignItems { Start, End, Center, Stretch, Baseline }
$enum: Position { Relative, Absolute }

$enum: Dimension { Auto, Points(f32), Percent(f32), Fr(f32) }       # Fr only for Grid tracks

$struct: LayoutStyle {
    Display display <- Display::Flex;
    FlexDirection direction <- FlexDirection::Row;
    bool wrap <- false;
    JustifyContent justify <- JustifyContent::Start;
    AlignItems align_items <- AlignItems::Stretch;
    f32 flex_grow <- 0.0; f32 flex_shrink <- 1.0; Dimension flex_basis <- Dimension::Auto;
    Dimension width <- Dimension::Auto; Dimension height <- Dimension::Auto;
    Dimension min_width <- Dimension::Auto; Dimension max_width <- Dimension::Auto;
    Dimension min_height <- Dimension::Auto; Dimension max_height <- Dimension::Auto;
    (f32, f32, f32, f32) margin <- (0.0, 0.0, 0.0, 0.0);               # top, right, bottom, left (DIPs)
    (f32, f32, f32, f32) padding <- (0.0, 0.0, 0.0, 0.0);
    (f32, f32) gap <- (0.0, 0.0);
    Position position <- Position::Relative;
    $list[Dimension] grid_template_columns <- [];
    $list[Dimension] grid_template_rows <- [];
    Option[f32] aspect_ratio <- None;
}

$struct: HitResult { Option[u64] node_id; f32 local_x; f32 local_y; }

$cls: "UiNodeExt" {
    $fn:"set_style"(&LayoutStyle style) -> void;                       # marks dirty (layout) -> invalidates subtree bounds
    $fn:"set_scroll_offset"(f32 dx, f32 dy) -> void;                   # damages only the scrolled viewport, content layers keep their GPU textures
    $fn:"hit_test"(f32 x, f32 y) -> HitResult;                         # reverse z-order DFS, clip-aware, O(depth * overlapping siblings)
    $fn:"set_layer"(bool promote) -> void;                             # promote to its own $tier1_vram texture (opacity/transform animations without repaint)
    $fn:"set_opacity"(f32 alpha) -> void;
    $fn:"set_transform"(&Transform2D m) -> void;                       # compositor-only change, no re-layout, no repaint of the layer content
    $fn:"measure"(f32 avail_w, f32 avail_h) -> (f32, f32);
}
```

Layout follows the CSS Flexbox Level 1 and Grid Level 1 algorithms (the `taffy` / Yoga model): `compute_layout(avail_w, avail_h)` is `O(n)` in node count for Flex/Block and `O(n + tracks)` for Grid; results are `layout_bounds` in DIPs rounded to physical pixels only at paint (`round(x * scale) / scale`) to avoid cumulative drift. A cycle through `Dimension::Percent` of an `Auto` ancestor resolves as `Auto`; a node tree that is not a tree (`children` containing an ancestor) is `ERR_DISP_LAYOUT_CYCLE`. **Damage model**: `mark_dirty` propagates paint damage to the union of old and new `layout_bounds`; `CompositorEngine::composite_frame` coalesces `dirty_rectangles` (merge when `union_area <= 1.3 * sum_area`, cap 16 rects then collapse to the bounding box) and passes `VK_KHR_incremental_present` / `wp_presentation` / `IDXGISwapChain1::Present1` dirty rects to the presentation engine.

---

# 7. GPU COMMAND LAYER (`$std::disp::gpu`)

The table of Section 1 reserves `$std::disp::gpu` for command-buffer level access. It is deliberately thin: the portable abstraction over Vulkan 1.3 / Direct3D 12 / Metal 3 / WebGPU-class devices that `Canvas2D`, the compositor and `$std::graphics` render through. Shader languages and ray-tracing pipelines are specified in [`std-graphics-library.md`](std-graphics-library.md); this section defines only devices, queues, resources, passes and synchronisation. Resources live in `$vmem.$tier1_vram` (device-local), `$tier2_dram` (host-visible staging) or `$tier3_cxl` (coherent shared memory on platforms exposing it); on-chip caches/shared memory are `$tier0_cache`.

```vetra
$enum: QueueKind { Graphics, Compute, Transfer, Present }
$enum: BufferUsage { Vertex, Index, Uniform, Storage, CopySrc, CopyDst, Indirect }
$enum: TextureFormat { R8Unorm, Rg8Unorm, Rgba8Unorm, Rgba8Srgb, Bgra8Unorm, Rgb10A2Unorm, Rgba16Float, Rgba32Float, R32Float, Depth32Float, Depth24Stencil8, Bc1, Bc3, Bc7, Astc4x4 }
$enum: LoadOp { Load, Clear, DontCare }
$enum: StoreOp { Store, Discard }
$enum: PrimitiveTopology { PointList, LineList, LineStrip, TriangleList, TriangleStrip }
$enum: CompareFn { Never, Less, Equal, LessEqual, Greater, NotEqual, GreaterEqual, Always }
$enum: GpuBackend { Vulkan, D3D12, Metal, WebGpu, SoftwareRaster }

$struct: GpuDeviceInfo { String name; u32 vendor_id; u32 device_id; u64 vram_bytes; GpuBackend backend; bool discrete; bool unified_memory; u32 max_texture_2d; u32 max_bind_groups; $list[QueueKind] queues; }

$struct: BufferDesc { u64 size_bytes; $list[BufferUsage] usage; bool host_visible; Option[String] label; }
$struct: TextureDesc { u32 width; u32 height; u32 depth_or_layers; u32 mip_levels; u32 samples; TextureFormat format; bool render_target; bool sampled; bool storage; Option[String] label; }
$struct: ColorAttachment { u64 texture_id; LoadOp load; StoreOp store; Color clear_color; Option[u64] resolve_target; }
$struct: RenderPassDesc { $list[ColorAttachment] colors; Option[u64] depth_texture; f32 clear_depth; Rect viewport; Rect scissor; }
$struct: PipelineDesc { u64 vertex_module; u64 fragment_module; PrimitiveTopology topology; BlendMode blend; Option[CompareFn] depth_test; bool cull_back_faces; $list[TextureFormat] color_formats; u32 samples; }   # modules are SPIR-V/DXIL/MSL/WGSL blobs produced by $std::graphics shader compile

$cls: "GpuDevice" {
    $fn:"open_async"(Option[u32] adapter_index <- None, bool prefer_discrete <- true) -> $handle[Result[GpuDevice, DispError]];
    $fn:"info"() -> GpuDeviceInfo;
    $fn:"create_buffer"(&BufferDesc desc) -> Result[u64, DispError];                  # ERR_DISP_OUT_OF_VRAM
    $fn:"create_texture"(&TextureDesc desc) -> Result[u64, DispError];
    $fn:"create_pipeline"(&PipelineDesc desc) -> $handle[Result[u64, DispError]];      # driver compile -> ASYNC; cached in a pipeline cache keyed by hash(desc, module digests)
    $fn:"create_fence"(bool signalled <- false) -> u64;
    $fn:"queue"(QueueKind kind) -> Result[GpuQueue, DispError];
    $fn:"destroy_async"(u64 resource_id) -> $handle[void];                              # deferred until the last in-flight frame referencing it retires
    $fn:"memory_stats"() -> (u64, u64);                                                # (used_bytes, budget_bytes) of $tier1_vram
}

$cls: "CommandBuffer" {
    $fn:"begin_render_pass"(&RenderPassDesc desc) -> Result[void, DispError];
    $fn:"set_pipeline"(u64 pipeline_id) -> void;
    $fn:"set_vertex_buffer"(u32 slot, u64 buffer_id, u64 offset <- 0u) -> void;
    $fn:"set_index_buffer"(u64 buffer_id, bool wide_u32 <- true) -> void;
    $fn:"bind_group"(u32 index, &$list[(u32, u64)] bindings) -> void;                  # (binding, resource_id)
    $fn:"draw"(u32 vertex_count, u32 instance_count <- 1u, u32 first_vertex <- 0u, u32 first_instance <- 0u) -> void;
    $fn:"draw_indexed"(u32 index_count, u32 instance_count <- 1u, u32 first_index <- 0u, i32 base_vertex <- 0, u32 first_instance <- 0u) -> void;
    $fn:"dispatch"(u32 x, u32 y, u32 z) -> void;
    $fn:"copy_buffer_to_texture"(u64 buffer_id, u64 texture_id, Rect region) -> void;
    $fn:"copy_texture_to_buffer"(u64 texture_id, u64 buffer_id, Rect region) -> void;
    $fn:"end_render_pass"() -> Result[void, DispError];                                 # ERR_DISP_INVALID_STATE if unbalanced
    $fn:"finish"() -> Result[CommandBuffer, DispError];                                 # freezes the recording
}

$cls: "GpuQueue" {
    $fn:"submit"(&$list[CommandBuffer] buffers, Option[u64] signal_fence <- None, &$list[u64] wait_fences <- []) -> $handle[Result[u64, DispError]];   # returns fence value; ASYNC completion via $intr when the GPU reaches the signal
    $fn:"write_buffer_async"(u64 buffer_id, u64 offset, &$buf[u8] data) -> $handle[Result[void, DispError]];     # staging ring in $tier2_dram + transfer queue
    $fn:"wait_idle"() -> $handle[Result[void, DispError]];                                                       # ASYNC (never blocks the routine)
}

$cls: "Fence" {
    $fn:"wait"(u64 value, u64 timeout_ns <- 0xFFFF_FFFF_FFFF_FFFFu64) -> $handle[Result[void, DispError]];       # ERR_DISP_FENCE_TIMEOUT
    $fn:"current_value"() -> u64;
}
```

Frames in flight: a `Swapchain` of `buffer_count = N` allows `N - 1` frames of GPU work in flight (`set_max_frame_latency`); per-frame resources (uniform rings, command pools) are an `N`-slot ring indexed by `frame_number % N` and recycled only when the slot's fence value has been reached. Device loss (`VK_ERROR_DEVICE_LOST`, `DXGI_ERROR_DEVICE_REMOVED`, Metal command-buffer error) surfaces as `ERR_DISP_DEVICE_LOST` from the next `submit`/`present`; all `u64` resource ids from that device become invalid (`ERR_DISP_INVALID_STATE`) and the application re-opens a device and re-uploads (the FSM of Section 9 models this with the `device_lost -> surface_configured` recovery transition).

Backend mapping: `Vulkan` (Linux, Windows, Android; `VK_KHR_swapchain`, `VK_KHR_dynamic_rendering`, synchronization2 timeline semaphores as `Fence`), `D3D12` (Windows; `ID3D12Fence`, flip-model DXGI), `Metal` (macOS/iOS; `MTLSharedEvent`, `CAMetalLayer`), `WebGpu` (browser/WASM target), `SoftwareRaster` (headless/CI fallback using the CPU path of Canvas2D; no `$std::disp::gpu` compute pipelines).

# 8. ERRORS, EXECUTION CLASSES & PLATFORM MATRIX

## 8.1 Error enum (`DispError`, `E9510..E9539`)

```vetra
@error_band("E9510..E9539")
$enum: DispError : uint16 {
    ERR_DISP_NO_DISPLAY = 9510,               # no display server / DRM device (headless without offscreen target)
    ERR_DISP_WINDOW_CREATE_FAILED = 9511,     # OS refused window creation (details in the wrapped OS error code)
    ERR_DISP_MONITOR_NOT_FOUND = 9512,        # unknown monitor_id (stale after hotplug)
    ERR_DISP_INVALID_WINDOW_CONFIG = 9513,    # zero width/height, style unsupported on platform, min > max size
    ERR_DISP_UNSUPPORTED_PRESENT_MODE = 9514, # PresentMode not in supported_present_modes()
    ERR_DISP_UNSUPPORTED_COLOR_FORMAT = 9515, # ColorFormat/ColorSpace pair not supported by surface
    ERR_DISP_SWAPCHAIN_OUT_OF_DATE = 9516,    # surface changed (resize/DPI/mode); call resize_buffers and retry
    ERR_DISP_SWAPCHAIN_TIMEOUT = 9517,        # acquire_next_frame exceeded timeout_ns (occluded/sleeping display)
    ERR_DISP_DEVICE_LOST = 9518,              # GPU reset/removal; recreate device and swapchain
    ERR_DISP_SURFACE_LOST = 9519,             # window destroyed while a swapchain existed
    ERR_DISP_OUT_OF_VRAM = 9520,              # $tier1_vram budget exhausted by create_buffer/create_texture/resize_buffers
    ERR_DISP_FRAME_NOT_ACQUIRED = 9521,       # draw/present without a successful acquire
    ERR_DISP_FRAME_ALREADY_PRESENTED = 9522,  # present of a Framebuffer whose fence_value already retired
    ERR_DISP_FENCE_TIMEOUT = 9523,            # Fence::wait timed out
    ERR_DISP_INVALID_STATE = 9524,            # illegal FSM transition / stale resource id / unbalanced pass
    ERR_DISP_CANVAS_NO_TARGET = 9525,         # Canvas2D without a bound framebuffer
    ERR_DISP_CLIP_STACK_UNDERFLOW = 9526,     # pop_clip / restore without a matching push / save
    ERR_DISP_PATH_INVALID = 9527,             # NaN/Inf coordinate, drawing before move_to, malformed SVG path data
    ERR_DISP_FONT_NOT_FOUND = 9528,           # no font (and no fallback) covers a requested codepoint / family
    ERR_DISP_GLYPH_ATLAS_FULL = 9529,         # glyph cache exhausted at max atlas size (after eviction)
    ERR_DISP_EVENT_OVERFLOW = 9530,           # discrete event lost because the 4096-entry ring was full
    ERR_DISP_HDR_UNSUPPORTED = 9531,          # set_color_space requested an EOTF the monitor lacks
    ERR_DISP_VRR_UNSUPPORTED = 9532,          # VrrAdaptive on a monitor without VRR / driver support
    ERR_DISP_DAMAGE_RECT_INVALID = 9533,      # negative size or NaN in a damage rectangle
    ERR_DISP_LAYOUT_CYCLE = 9534,             # UiNode graph is not a tree
    ERR_DISP_WRONG_THREAD = 9535,             # window-system call from a routine not bound to the UI thread (Cocoa/Win32)
    ERR_DISP_HEADLESS_ONLY = 9536,            # operation needs a real display (set_monitor_mode, exclusive fullscreen) but backend is headless
    ERR_DISP_DRM_MASTER_DENIED = 9537,        # DRM/KMS atomic commit without DRM master / seat access
    ERR_DISP_ATOMIC_COMMIT_FAILED = 9538,     # KMS atomic test/commit rejected (bandwidth, plane constraints)
    ERR_DISP_CANCELLED = 9539                 # *_async handle dropped
}
```

Window-system callbacks never throw: platform errors are mapped to the nearest variant and the raw OS code (`errno`, `HRESULT`, `VkResult`, `NSError.code`) travels in the diagnostic payload.

## 8.2 Execution class of every call

| Call | Class | Notes |
| :--- | :--- | :--- |
| `enumerate_monitors`, `get_primary_monitor`, `monitor_ext` | `COMPUTE` | snapshot of cached topology (`O(monitors)`) |
| `create_window`, `create_swapchain`, `GpuDevice::open_async`, `create_pipeline` | `ASYNC` | OS/driver round trips; `create_window_async` etc. are the primary names |
| `WindowHandle::set_*`, `poll_events`, `EventDispatcher::poll_next_event` | `COMPUTE` | enqueue a request / pop a lock-free ring |
| `EventDispatcher::wait_for_event`, `FrameTick` source | `ASYNC` | parks the routine until an event or `timeout_ns` |
| `Swapchain::acquire_next_frame`, `present_frame`, `present_frame_paced`, `resize_buffers`, `set_present_mode`, `set_color_space` | `ASYNC` | acquire may wait for vblank; resize waits for in-flight fences |
| `Canvas2D` recording calls, `Path2D`, `TextShaper::layout/measure/hit_test`, `UiNode::*`, `CompositorEngine::composite_frame` | `COMPUTE` | pure recording / layout; `O(commands)` |
| `Canvas2D::flush`, `read_pixels_async`, `Image2D::decode_async`, `TextShaper::register_font_async`, clipboard calls | `ASYNC` | GPU queue / codec / selection-owner round trips |
| `GpuQueue::submit`, `write_buffer_async`, `wait_idle`, `Fence::wait` | `ASYNC` | completion delivered by `$intr` from the display/GPU interrupt source |

`SYNC-GATE`: none. The top-half ISR of the display controller only acknowledges the vblank/flip interrupt and enqueues a completion (engine-owned); user code never runs there. **Cancellation**: dropping the `$handle` of `acquire_next_frame` returns the image to the swapchain unrendered; dropping `submit`'s handle does not cancel GPU work already queued (GPU commands are not preemptible) but releases the completion callback; the fence still signals.

## 8.3 Platform matrix

| Capability | Wayland | X11 | Win32/DXGI | Cocoa/Metal | DRM/KMS (headless) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Window position set | advisory | yes | yes | yes | n/a |
| Exclusive fullscreen | no (use `BorderlessFullscreen` + direct scanout plane) | `_NET_WM_STATE_FULLSCREEN` | DXGI exclusive / FSE | native fullscreen | yes (modeset) |
| `Immediate` (tearing) | `wp_tearing_control_v1` | yes (`Present` with no vsync) | `ALLOW_TEARING` | `displaySyncEnabled=false` | async page flip |
| HDR10 / scRGB | `wp_color_management_v1` | no | yes (`DXGI_COLOR_SPACE_*`) | EDR (`wantsExtendedDynamicRangeContent`) | HDR_OUTPUT_METADATA plane property |
| VRR | `wp_presentation` + compositor adaptive sync | `_VARIABLE_REFRESH` atom | `ALLOW_TEARING` + VRR on | ProMotion | `VRR_ENABLED` CRTC property |
| Raw relative mouse | `zwp_relative_pointer_v1` | `XInput2` | `RawInput` | `CGAssociateMouseAndMouseCursorPosition` | evdev |
| IME | `text-input-v3` | XIM / `ibus` | TSF | `NSTextInputClient` | n/a |
| Window thread rule | any thread owning the event queue | any | creating thread | main thread | n/a |

# 9. STATE MACHINE LIFECYCLE MODEL ($stmac)

Illegal calls for the current state (for example `present_frame` while in `$state_disp_surface_configured`) return `ERR_DISP_INVALID_STATE`; each guard variable below is set by the engine from the completed `$handle` of the matching `ASYNC` call.

The acquisition, rendering, and hardware presentation lifecycle is governed by **`disp_swapchain_render_fsm`**.
- **Strict Invariant**: In all state machine models, **every individual state MUST strictly be defined as an individual `$struct`**.

```vetra
# Definition of individual state structs
$struct: $state_disp_uninit {
    $id: 0;
    $name: "DISP_UNINITIALIZED";
    $desc: "Display subsystem or swapchain not yet created";
}

$struct: $state_disp_surface_configured {
    $id: 1;
    $name: "SURFACE_CONFIGURED";
    $desc: "Window surface bound and swapchain allocated in GPU VRAM";
}

$struct: $state_disp_frame_acquired {
    $id: 2;
    $name: "FRAME_ACQUIRED";
    $desc: "Front/back buffer acquired from swapchain presentation queue";
}

$struct: $state_disp_rendering_active {
    $id: 3;
    $name: "RENDERING_ACTIVE";
    $desc: "2D Canvas or 3D GPU render pass executing draw calls";
}

$struct: $state_disp_presentation_pending {
    $id: 4;
    $name: "PRESENTATION_PENDING";
    $desc: "Draw commands recorded and submitted; waiting for GPU raster completion";
}

$struct: $state_disp_frame_presented {
    $id: 5;
    $name: "FRAME_PRESENTED";
    $desc: "Framebuffer successfully flipped to scanout engine";
}

$struct: $state_disp_device_lost {
    $id: 6;
    $name: "DISPLAY_DEVICE_LOST";
    $desc: "GPU hardware hang or surface destruction encountered";
}

# State machine declaration
$stmac: ($name <- "disp_swapchain_render_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_disp_uninit;

    # 1. Uninit -> Surface Configured
    $transition: ($from <- &$state_disp_uninit, $to <- &$state_disp_surface_configured, $guard <- (surface_init_success == true)) {
        $current_state <- &$state_disp_surface_configured;
    }

    # 2. Surface Configured -> Frame Acquired
    $transition: ($from <- &$state_disp_surface_configured, $to <- &$state_disp_frame_acquired, $guard <- (buffer_acquired == true)) {
        $current_state <- &$state_disp_frame_acquired;
    }

    # 3. Frame Acquired -> Rendering Active
    $transition: ($from <- &$state_disp_frame_acquired, $to <- &$state_disp_rendering_active, $guard <- (pass_started == true)) {
        $current_state <- &$state_disp_rendering_active;
    }

    # 4. Rendering Active -> Presentation Pending
    $transition: ($from <- &$state_disp_rendering_active, $to <- &$state_disp_presentation_pending, $guard <- (render_pass_ended == true)) {
        $current_state <- &$state_disp_presentation_pending;
    }

    # 5. Presentation Pending -> Frame Presented
    $transition: ($from <- &$state_disp_presentation_pending, $to <- &$state_disp_frame_presented, $guard <- (vblank_flipped == true)) {
        $current_state <- &$state_disp_frame_presented;
    }

    # 6. Frame Presented -> Next Frame Acquired (Render Loop Cycle)
    $transition: ($from <- &$state_disp_frame_presented, $to <- &$state_disp_frame_acquired, $guard <- (next_frame_requested == true)) {
        $current_state <- &$state_disp_frame_acquired;
    }

    # Error / Device Loss Transitions
    $transition: ($from <- &$state_disp_rendering_active, $to <- &$state_disp_device_lost, $guard <- (gpu_lost_detected == true)) {
        $current_state <- &$state_disp_device_lost;
    }
    $transition: ($from <- &$state_disp_presentation_pending, $to <- &$state_disp_device_lost, $guard <- (present_error == true)) {
        $current_state <- &$state_disp_device_lost;
    }

    # Recovery and resize transitions (added in round 2)
    $transition: ($from <- &$state_disp_device_lost, $to <- &$state_disp_surface_configured, $guard <- (device_and_swapchain_recreated == true)) {
        $current_state <- &$state_disp_surface_configured;       # new GpuDevice + Swapchain; all old resource ids invalid
    }
    $transition: ($from <- &$state_disp_frame_presented, $to <- &$state_disp_surface_configured, $guard <- (swapchain_out_of_date == true)) {
        $current_state <- &$state_disp_surface_configured;       # resize_buffers completed; next acquire starts a fresh cycle
    }
    $transition: ($from <- &$state_disp_frame_acquired, $to <- &$state_disp_device_lost, $guard <- (gpu_lost_detected == true)) {
        $current_state <- &$state_disp_device_lost;
    }
}
```

---

# 10. VRR / DIRECT SCANOUT COMPOSITOR PIPELINE ($pl)

```vetra
$pl: ($name <- "disp_vrr_compositor_pipeline"; $pipelining <- "parallel"; $parallelism <- "MIME") {
    $stage: "damage_rect_cull" { $micro_routine: "compute_dirty_tile_mask"() -> void {} }
    $stage: "drm_atomic_flip"  { $nano_routine: "submit_kms_vrr_pageflip"() -> void {} }
}
```

---

# 11. EXPORT DECLARATIONS ($export)

The public interface of `$std::disp` conforms strictly to Vetra's 22-category taxonomy:

```vetra
$export: {
    $obj: {
        WindowHandle,
        WindowHandleExt,
        Swapchain,
        SwapchainExt,
        Path2D,
        Canvas2D,
        Canvas2DExt,
        Image2D,
        TextShaper,
        EventDispatcher,
        UiNode,
        UiNodeExt,
        CompositorEngine,
        GpuDevice,
        CommandBuffer,
        GpuQueue,
        Fence
    };
    $fn: {
        enumerate_monitors,
        get_primary_monitor,
        monitor_ext,
        set_monitor_mode,
        create_window,
        create_swapchain
    };
    $struct: {
        DisplayResolution,
        MonitorDescriptor,
        WindowConfig,
        Framebuffer,
        Color,
        Paint,
        FontDescriptor,
        MouseEvent,
        KeyEvent,
        Event,
        Rect,
        WindowPlacement,
        ImeState,
        ClipboardData,
        HdrMetadata,
        PresentStats,
        MonitorDescriptorExt,
        Transform2D,
        StrokeStyle,
        GradientStop,
        GlyphRun,
        TextLayout,
        TextStyle,
        LayoutStyle,
        HitResult,
        Modifiers,
        TouchEvent,
        StylusEvent,
        GamepadEvent,
        DropEvent,
        ImeEvent,
        GpuDeviceInfo,
        BufferDesc,
        TextureDesc,
        ColorAttachment,
        RenderPassDesc,
        PipelineDesc,
        $state_disp_uninit,
        $state_disp_surface_configured,
        $state_disp_frame_acquired,
        $state_disp_rendering_active,
        $state_disp_presentation_pending,
        $state_disp_frame_presented,
        $state_disp_device_lost
    };
    $enum: {
        WindowStyle,
        ColorFormat,
        PresentMode,
        PaintStyle,
        EventType,
        EventTypeExt,
        DispError,
        CursorIcon,
        CursorGrab,
        ThemeVariant,
        ColorSpace,
        BlendMode,
        LineCap,
        LineJoin,
        FillRule,
        TileMode,
        FilterQuality,
        Shader,
        ImageFilter,
        Display,
        FlexDirection,
        JustifyContent,
        AlignItems,
        Position,
        Dimension,
        QueueKind,
        BufferUsage,
        TextureFormat,
        LoadOp,
        StoreOp,
        PrimitiveTopology,
        CompareFn,
        GpuBackend
    };
    $stmac: {
        disp_swapchain_render_fsm
    };
    $pl: {
        disp_vrr_compositor_pipeline
    }
}
```

---

# 12. PRACTICAL IMPLEMENTATION & INGESTION EXAMPLE

The following application illustrates creating a window, configuring a low-latency Mailbox swapchain, and rendering anti-aliased vector graphics and typography at display refresh rate:

```vetra
at $env:$path::$default <- "std.disp.window" get { "create_window", "WindowConfig", "WindowStyle" }
at $env:$path::$default <- "std.disp.surface" get { "create_swapchain", "PresentMode", "ColorFormat" }
at $env:$path::$default <- "std.disp.canvas" get { "Canvas2D", "Color", "Paint", "PaintStyle", "FontDescriptor" }
at $env:$path::$default <- "std.disp.event" get { "EventType", "Event" }

$const: u32 KEY_ESCAPE <- 0x1000_0000u32;

$fn:"main"() -> Result[void, DispError] {
    # 1. Initialize window (ASYNC: the .await parks only this routine)
    $var: WindowConfig cfg <- WindowConfig(
        title: "Telemetry Display Monitor",
        width: 1920u32,
        height: 1080u32,
        style: WindowStyle::DecoratedResizable,
        vsync_enabled: true,
        high_dpi_aware: true
    );
    $var: WindowHandle window <- create_window(cfg).await?;

    # 2. Configure GPU swapchain with Mailbox present mode (lowest latency tearing-free)
    $var: Swapchain swapchain <- create_swapchain(window, PresentMode::Mailbox, ColorFormat::Rgba8Unorm, 3u32).await?;

    # 3. Main event & presentation loop
    $var: bool running <- true;
    while (running) {
        # Process input events (COMPUTE: pops the lock-free ring, never parks)
        $var: $list[Event] events <- window.poll_events();
        for ev in events {
            $match (ev.type) {
                EventType::WindowCloseRequested => { running <- false; },
                EventType::KeyDown => {
                    if (ev.key.key_code == KEY_ESCAPE) { running <- false; }
                },
                EventType::WindowResize => {
                    swapchain.resize_buffers(window.config.width, window.config.height).await?;
                },
                _ => {}
            }
        }

        # Acquire frame from swapchain (ASYNC; 16 ms timeout)
        $var: Framebuffer frame <- $match (swapchain.acquire_next_frame(16000000u64).await) {
            Ok(f) => f,
            Err(DispError::ERR_DISP_SWAPCHAIN_OUT_OF_DATE) => {
                swapchain.resize_buffers(window.config.width, window.config.height).await?;
                continue;
            },
            Err(DispError::ERR_DISP_SWAPCHAIN_TIMEOUT) => { continue; },     # occluded: skip this frame
            Err(e) => { $ret Err(e); }
        };

        # Draw frame via Canvas2D (COMPUTE recording)
        $var: Canvas2D canvas <- Canvas2D(target_framebuffer: frame);
        canvas.clear(Color::rgba(0.05, 0.05, 0.08, 1.0));

        $var: Paint hud_paint <- Paint(
            color: Color::rgba(0.12, 0.58, 0.95, 1.0),
            style: PaintStyle::Fill,
            stroke_width: 0.0,
            anti_alias: true
        );
        canvas.draw_rounded_rect(50.0, 50.0, 600.0, 300.0, 16.0, hud_paint);

        $var: FontDescriptor font <- FontDescriptor(family: "Inter", size_points: 24.0, weight: 700u32, italic: false);
        $var: Paint text_paint <- Paint(
            color: Color::rgba(1.0, 1.0, 1.0, 1.0),
            style: PaintStyle::Fill,
            stroke_width: 0.0,
            anti_alias: true
        );
        canvas.draw_text("TELEMETRY SENSOR MATRIX ONLINE", 80.0, 120.0, font, text_paint);

        # Submit and present (ASYNC: completes at the flip; errors map to DispError)
        canvas.flush().await?;
        $match (swapchain.present_frame(&frame).await) {
            Ok(_) => {},
            Err(DispError::ERR_DISP_DEVICE_LOST) => { $ret Err(DispError::ERR_DISP_DEVICE_LOST); },   # caller recreates device + swapchain
            Err(e) => { $ret Err(e); }
        }
    }

    window.close();
    $ret Ok(());
}
```

## 12.1 Second example: retained UI with damage tracking, layers and a test

```vetra
$fn:"build_dashboard"(f32 w, f32 h) -> Result[CompositorEngine, DispError] {
    $var: UiNode root <- UiNode::new();
    root.set_style(&LayoutStyle { direction: FlexDirection::Column, gap: (8.0, 8.0), padding: (12.0, 12.0, 12.0, 12.0), ..LayoutStyle::default() });
    for i from 0 to 5 {
        $var: UiNode tile <- UiNode::new();
        tile.set_style(&LayoutStyle { flex_grow: 1.0, min_height: Dimension::Points(80.0), ..LayoutStyle::default() });
        tile.set_layer(true);                          # animate opacity without repainting the tile contents
        root.children.push(tile);
    }
    root.compute_layout(w, h);
    $var: CompositorEngine comp <- CompositorEngine::new(root);
    $ret Ok(comp);
}

$test: "composite_redraws_only_damaged_tiles" {
    $var: CompositorEngine comp <- build_dashboard(800.0, 600.0).unwrap();
    comp.invalidate_rect(Rect { x: 10.0, y: 10.0, width: 40.0, height: 40.0 });
    $var: u32 redrawn <- comp.composite_frame(&canvas_for_test());
    assert(redrawn >= 1u32 && redrawn < 6u32);        # fewer than all 5 tiles + root
}

$test: "present_before_acquire_is_invalid_state" {
    $var: Swapchain sc <- headless_swapchain().unwrap();
    $match (sc.present_frame(&stale_frame()).await) {
        Err(e) => assert_eq(e, DispError::ERR_DISP_FRAME_NOT_ACQUIRED),
        Ok(_) => $fail("present without acquire must fail"),
    }
}

$test: "flex_row_distributes_free_space_by_grow" {
    $var: UiNode root <- row_with_children([1.0, 2.0, 1.0]);       # flex_grow 1:2:1 in 400 DIP width, no gap
    root.compute_layout(400.0, 100.0);
    assert_close(root.children[0].layout_bounds.width, 100.0, 1e-4, 1e-7);
    assert_close(root.children[1].layout_bounds.width, 200.0, 1e-4, 1e-7);
}

$bench: "composite_1000_nodes_single_dirty_rect"(iterations: 200, warmup: 10) {
    black_box(comp_1k.composite_frame(&canvas_1080p));
}
```

> **PENDING CONVENTION (R2-E5-01)**: `$match (...) { pat -> expr }` as an expression with `continue` inside arms, the `..LayoutStyle::default()` struct-update form, `UiNode::new()`/`CompositorEngine::new` constructors, and the test helpers (`headless_swapchain`, `canvas_for_test`, `row_with_children`) follow dominant sibling usage; the arrow-vs-fat-arrow `$match` form is the open item reported by A1 (`->` here, `=>` in collections). Closure/struct-update literal forms: `R2-A3-12`.

---

# 13. REFERENCE ADDENDUM: API CONTRACTS, PARITY MAP, EDGE CASES & TEST GUIDANCE

## 13.1 Cross-Language Parity Map

| Capability | C / C++ (SDL3 / GLFW / Skia / Vulkan WSI) | Python (`pygame` / `pyglet` / `skia-python`) | Rust (`winit` / `wgpu` / `vello`) | Java (AWT / JavaFX / LWJGL) | Vetra `$std::disp` |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Multi-monitor & windowing | `SDL_CreateWindow`, `glfwCreateWindow` | `pygame.display`, `pyglet.window` | `winit::Window`, `MonitorHandle` | `GraphicsEnvironment`, `Stage` | `enumerate_monitors`, `create_window`, `WindowHandle` |
| Swapchain & VRR pacing | `VkSwapchainKHR`, `IDXGISwapChain` | `glSwapBuffers` | `wgpu::Surface`, `PresentMode` | `BufferStrategy` | `Swapchain`, `PresentMode::VrrAdaptive`, `present_frame_paced` |
| 2D vector canvas & text | `SkCanvas`, `SkPath`, Cairo | `skia.Canvas`, `cairo.Context` | `vello::Scene`, `tiny-skia` | `Graphics2D`, `Canvas` | `Canvas2D`, `Path2D`, `FontDescriptor`, `Paint` |
| Input event loop | `SDL_PollEvent`, `glfwPollEvents` | `pygame.event.get()` | `EventLoop::run` | `EventQueue` | `EventDispatcher::poll_next_event`, `wait_for_event` |
| Retained UI damage tree | `SkSurface` dirty regions | custom | `egui` / `taffy` + damage | `DirtyRegionManager` | `CompositorEngine`, `UiNode`, `dirty_rectangles` |
| Flex/Grid layout | Yoga, `taffy` (C ABI) | `kivy` layouts | `taffy`, `egui` | JavaFX `HBox`/`GridPane` | `LayoutStyle`, `UiNode::compute_layout` |
| Cursor, clipboard, IME, DnD | `SDL_SetCursor`, `SDL_GetClipboardText`, `SDL_StartTextInput`, `glfwSetDropCallback` | `pyperclip`, `pygame.scrap` | `winit::window::Cursor`, `arboard`, `Ime` events | `Clipboard`, `Dragboard`, `InputMethodRequests` | `WindowHandleExt`, `ImeState`, `EventTypeExt::FileDropped` |
| HDR / color management | `VK_EXT_hdr_metadata`, `DXGI_HDR_METADATA_HDR10` | none | `wgpu::SurfaceConfiguration` (limited) | none | `ColorSpace`, `HdrMetadata`, `SwapchainExt::set_color_space` |
| GPU device/queue/pass | Vulkan/D3D12/Metal | `moderngl`, `wgpu-py` | `wgpu::{Device, Queue, CommandEncoder, RenderPass}` | LWJGL Vulkan, JOGL | `GpuDevice`, `GpuQueue`, `CommandBuffer`, `Fence` |
| Text shaping & layout | HarfBuzz + FriBidi + ICU line break, `SkParagraph`, Pango | `pygame.font` (no shaping), `uharfbuzz` | `cosmic-text`, `parley` | `TextLayout`, `java.text.Bidi` | `TextShaper`, `TextLayout` |
| Gradients, blend modes, filters | `SkShader`, `cairo_pattern_t`, `SkImageFilter` | `skia.Shader` | `vello::peniko::{Gradient, BlendMode}` | `LinearGradient`, `BlendMode`, `Effect` | `Shader`, `BlendMode`, `ImageFilter` |
| Gamepad | `SDL_GameController` | `pygame.joystick` | `gilrs` | none | `GamepadEvent` |

## 13.2 Contract Matrix

| Component | Complexity | Memory Ownership (`$vmem`) | Thread-Safety | Primary Errors |
| :--- | :--- | :--- | :--- | :--- |
| `create_window` / `WindowHandle` | `O(1)` OS handle alloc | `$tier2_dram` window state + OS `HWND`/`wl_surface` | Main/UI thread (OS window-system requirement; `ERR_DISP_WRONG_THREAD`) | `ERR_DISP_WINDOW_CREATE_FAILED`, `ERR_DISP_NO_DISPLAY` |
| `Swapchain::acquire_next_frame` | `O(1)` (blocks up to `timeout_ns` on `Fifo`) | Framebuffer backed by `$tier1_vram` (`$buf[u8]`) | Single presentation thread per swapchain | `Result[Framebuffer, DispError]` (timeout / out-of-date) |
| `Swapchain::resize_buffers` | `O(buffer_count)` VRAM realloc | Reallocates `$tier1_vram` backing | Must wait for in-flight GPU fences | `Result[void, DispError]` |
| `Canvas2D::draw_path` / `draw_text` | `O(segments + pixels)` | Records GPU commands into `target_framebuffer` | Single canvas context per frame | `ERR_DISP_PATH_INVALID`, `ERR_DISP_FONT_NOT_FOUND`, `ERR_DISP_GLYPH_ATLAS_FULL` |
| `GpuQueue::submit` | `O(commands)` driver encode | command buffers in `$tier2_dram`, resources in `$tier1_vram` | one thread per queue | `ERR_DISP_DEVICE_LOST`, `ERR_DISP_OUT_OF_VRAM` |
| `TextShaper::layout` | `O(chars + glyphs)` | glyph cache in `$tier1_vram` atlas | read-only after `register_font` | `ERR_DISP_FONT_NOT_FOUND` |
| `EventDispatcher::poll_next_event` | `O(1)` lock-free ring pop | Zero-allocation ring buffer in `$tier2_dram` | SPSC (OS event thread → app loop) | `ERR_DISP_EVENT_OVERFLOW` |
| `CompositorEngine::composite_frame` | `O(damaged_nodes)` | Culled against `dirty_rectangles` | Single UI/compositor thread | `ERR_DISP_DAMAGE_RECT_INVALID`, `ERR_DISP_LAYOUT_CYCLE` |

## 13.3 Edge Cases & Surface Lifecycle Invariants

1. **Swapchain out-of-date / `WindowResize`**: when `EventType::WindowResize` arrives or `acquire_next_frame`/`present_frame` reports an out-of-date surface, wait for GPU idle and call `Swapchain::resize_buffers(new_w, new_h)` before acquiring the next frame; if minimized (`width == 0 || height == 0`), skip acquisition until restored.
2. **High-DPI (`dpi_scale_factor`)**: logical layout coordinates (`UiNode::layout_bounds`) are in DIPs (device-independent pixels); multiply by `MonitorDescriptor::dpi_scale_factor` when sizing `Swapchain` physical pixels.
3. **Timeout on `acquire_next_frame(timeout_ns)`**: under `PresentMode::Fifo` or `VrrAdaptive`, `acquire_next_frame` may time out if the display is occluded or sleeping; handle `Err` gracefully instead of panicking.
4. **Device loss (`$state_disp_device_lost`)**: GPU driver resets transition `disp_swapchain_render_fsm` to `$state_disp_device_lost`; recreate the `Swapchain` and re-upload atlas/glyph caches.
5. **`Mailbox` vs `Fifo` vs `VrrAdaptive`**: `Mailbox` drops stale queued frames for minimal input latency; `VrrAdaptive` pairs with `present_frame_paced` and `query_vrr_bounds()` to avoid judder inside the monitor's VRR window.
6. **Zero-size / minimised window**: `width == 0 || height == 0` -> `acquire_next_frame` returns `ERR_DISP_SWAPCHAIN_OUT_OF_DATE`; keep polling events and skip rendering (do not call `resize_buffers(0, 0)`: `ERR_DISP_INVALID_WINDOW_CONFIG`).
7. **DPI change across monitors**: `WindowScaleFactorChanged` precedes the `WindowResize` that carries the new physical size; recompute `LayoutStyle` points -> pixels with `window.scale_factor()` before `resize_buffers`.
8. **Fractional scaling (Wayland `wp_fractional_scale_v1`)**: physical size = `round(logical * scale)` with `scale` a multiple of `1/120`; render at the physical size and mark the buffer scale `1` via `wp_viewporter` to avoid compositor resampling.
9. **Event coalescing**: continuous `MouseMove` events are coalesced to at most one per frame per window; discrete events (`KeyDown`, `MouseDown`, `FileDropped`) are never merged. Code that integrates raw motion must use `MouseRawDelta`, not position deltas.
10. **Present from a non-UI thread**: allowed on Win32/Vulkan/Wayland for `Swapchain` calls, forbidden for window creation and cursor changes on Cocoa/Win32 (`ERR_DISP_WRONG_THREAD`).
11. **Drop order**: a `Swapchain` must outlive every `Framebuffer` it produced; dropping it first cancels outstanding handles with `ERR_DISP_CANCELLED` and releases images after their fences retire.

## 13.4 Performance, Platform & Test Guidance

- **Platform Notes**: Linux Wayland uses `xdg_shell` + `wp_tearing_control` for `Immediate`; headless CI servers without a display server use `DRM/KMS` or offscreen `$std::graphics` software/compute targets.
- **Testing & Benchmarks**:
  - **Headless damage-cull test**: verify `CompositorEngine::composite_frame` redraws only nodes intersecting `dirty_rectangles` (`returned count < total nodes`).
  - **Swapchain resize fuzz**: issue rapid `resize_buffers` calls and verify zero `$tier1_vram` leaks or fence deadlocks.
  - **Benchmarks**: measure `Canvas2D::draw_text` glyphs/ms, `Path2D` cubic Bézier rasterization throughput, and end-to-end input-to-scanout latency under `Mailbox` vs `VrrAdaptive`.
  - **Layout conformance**: run the Flexbox/Grid sections of the web-platform-tests layout cases (converted to `LayoutStyle`) with `1e-3` DIP tolerance.
  - **Pacing test**: under `Fifo` at 60 Hz, `PresentStats::p99_frame_time_ms` for an idle loop must stay within `16.67 +/- 0.5` ms; under `Mailbox`, input-to-photon latency must be one frame lower than `Fifo` on the reference rig.
- **Migration table**:

| SDL3 / GLFW / winit / Skia / wgpu | Vetra |
| :--- | :--- |
| `SDL_CreateWindow` / `glfwCreateWindow` / `WindowBuilder::build` | `create_window(cfg).await?` |
| `SDL_PollEvent` loop / `EventLoop::run` | `window.poll_events()` or `EventDispatcher::wait_for_event(...).await` |
| `vkAcquireNextImageKHR` + `vkQueuePresentKHR` | `acquire_next_frame(...).await` / `present_frame(&f).await` |
| `SkCanvas::save/restore/saveLayer` | `Canvas2DExt::save/restore/save_layer` |
| `SkPaint::setShader(SkGradientShader::MakeLinear(...))` | `Canvas2DExt::set_shader(Shader::LinearGradient(...))` |
| `SkPath::addRRect`, `SkParsePath::FromSVGString` | `Path2D::rounded_rect`, `Path2D::from_svg_path_data` |
| `SDL_SetClipboardText` / `arboard::Clipboard::set_text` | `clipboard_write_async(...).await?` |
| `wgpu::Device::create_render_pipeline` | `GpuDevice::create_pipeline(&desc).await?` |
| `glfwSwapInterval(1)` / `PresentMode::Fifo` | `PresentMode::Fifo` |
| `SDL_StartTextInput` + `SDL_EVENT_TEXT_EDITING` | `set_ime(&ImeState{ enabled: true, .. })` + `EventTypeExt::ImePreedit` |
- **Cross-links**: [`std-graphics-library.md`](std-graphics-library.md), [`std-devtools-gui-library.md`](../devtools/base/std-devtools-gui-library.md), [`std-flowchart-library.md`](../core/std-flowchart-library.md), [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

## 13.5 Verified Linux scanout and buffer-sharing constants, window-system call signatures

Checked on the development host (Linux x86-64): **HEADER** = compiled and printed from `/usr/include/drm/*.h`, `/usr/include/x86_64-linux-gnu/asm/unistd_64.h`, `/usr/include/xcb/*.h`, `/usr/include/X11/Xlib.h`; **DOC** = vendor or protocol text, **UNVERIFIED** here. The Wayland, Vulkan, SDL, EGL and GL (core) headers are **not installed** on the host, so every Wayland/Vulkan/SDL/OpenGL name in the surrounding text is **UNVERIFIED** by header and rests on the official documentation only.

| Item | Value (HEADER) |
| :--- | :--- |
| `DRM_IOCTL_MODE_ATOMIC` (`DRM_IOWR(0xBC, struct drm_mode_atomic)`) | `0xC03864BC`; `sizeof(struct drm_mode_atomic) = 56` |
| `struct drm_mode_atomic` offsets | `flags` 0, `count_objs` 4, `objs_ptr` 8, `count_props_ptr` 16, `props_ptr` 24, `prop_values_ptr` 32, `reserved` 40, `user_data` 48 |
| atomic/page-flip flags | `DRM_MODE_PAGE_FLIP_EVENT = 0x1`, `DRM_MODE_PAGE_FLIP_ASYNC = 0x2`, `DRM_MODE_ATOMIC_TEST_ONLY = 0x100`, `DRM_MODE_ATOMIC_NONBLOCK = 0x200`, `DRM_MODE_ATOMIC_ALLOW_MODESET = 0x400` |
| other ioctls | `MODE_GETRESOURCES 0xC04064A0`, `MODE_SETCRTC 0xC06864A2`, `MODE_PAGE_FLIP 0xC01864B0`, `MODE_ADDFB2 0xC06864B8`, `MODE_CREATE_DUMB 0xC02064B2`, `PRIME_HANDLE_TO_FD 0xC00C642D` (export a GEM handle as a dma-buf fd) |
| fourcc | `DRM_FORMAT_ARGB8888 = 0x34325241` ("AR24"), `XRGB8888 = 0x34325258`, `ABGR8888 = 0x34324241`, `XRGB2101010 = 0x30335258`; `DRM_FORMAT_MOD_LINEAR = 0` |
| x86-64 syscalls | `__NR_ioctl = 16`, `__NR_sendmsg = 46`, `__NR_recvmsg = 47`; `SCM_RIGHTS` is defined in `bits/socket.h` |
| Xlib | `Window XCreateWindow(Display*, Window parent, int x, int y, unsigned width, unsigned height, unsigned border_width, int depth, unsigned class, Visual*, unsigned long valuemask, XSetWindowAttributes*)`; `int XPutImage(Display*, Drawable, GC, XImage*, int src_x, int src_y, int dest_x, int dest_y, unsigned width, unsigned height)` |
| XCB | `xcb_connection_t *xcb_connect(const char *displayname, int *screenp)`; `int xcb_flush(xcb_connection_t *)`; `xcb_create_window(c, depth, wid, parent, x, y, width, height, border_width, _class, visual, value_mask, value_list)` (13 arguments); `xcb_put_image(c, format, drawable, gc, width, height, dst_x, dst_y, left_pad, depth, data_len, const uint8_t *data)`; `xcb_poly_line` exists (`xproto.h`) |

The ioctl numbers encode direction, size and type through `_IOWR`; they are identical on x86-64, AArch64 and RISC-V (generic ioctl encoding) and differ on architectures with another direction-bit layout (MIPS, PowerPC, SPARC: **DOC**, UNVERIFIED); a binding must compute them from the structure size, as `<drm/drm.h>` does, and not store the hexadecimal literals.

**Buffer sharing and flip, as a contract.** (1) A client exports a GPU buffer as a dma-buf file descriptor (`DRM_IOCTL_PRIME_HANDLE_TO_FD`, or GBM/Vulkan external memory) and sends the **descriptor**, not the pixels, over the Wayland Unix socket as `SCM_RIGHTS` ancillary data of `sendmsg` (`46`). Correction to the source's description: the kernel attaches references to the open file descriptions to the message at `sendmsg` and installs **new** descriptor numbers in the receiver's table when the compositor calls `recvmsg` (`47`); the descriptor number differs between the processes, and the pixel memory is shared, never copied (**DOC**: `unix(7)`, `cmsg(3)`). The Wayland-level negotiation uses `zwp_linux_dmabuf_v1` (**DOC**, UNVERIFIED). (2) The compositor or a direct-scanout application commits framebuffers to planes with `ioctl(fd, DRM_IOCTL_MODE_ATOMIC, &req)` (`0xC03864BC`), flags `DRM_MODE_PAGE_FLIP_EVENT | DRM_MODE_ATOMIC_NONBLOCK = 0x201` to get a completion event without blocking, preceded by the same request with `DRM_MODE_ATOMIC_TEST_ONLY` (`0x100`) to validate bandwidth and plane constraints; a rejected test or commit maps to `ERR_DISP_ATOMIC_COMMIT_FAILED` and missing DRM master to `ERR_DISP_DRM_MASTER_DENIED` (8.1). The kernel waits on the buffer's fences before latching the new surface address at the next vertical blank (**DOC**: kernel DRM documentation). The source's `sys_ioctl` number `16` and the constant `0xC03864BC` are correct; its claim that the display engine reads "tile or linear" buffers is governed by the `DRM_FORMAT_MOD_*` modifier of the framebuffer (`DRM_FORMAT_MOD_LINEAR = 0`), which a plane must advertise through its `IN_FORMATS` property.

---

# 14. VERIFIED TEXT SHAPING, GLYPH RENDERING, COMPOSITOR AND SCANOUT CONCEPTS

This section records the checked facts behind `TextShaper`, `GlyphRun`, `Canvas2D::draw_text_layout`, `CompositorEngine` and the scanout pipeline of Section 10, so that the parts of the saved chat's graphics chapter that concern text and display are stated correctly. It changes no signature. Labels: **RUN** = executed C program on the development host (gcc 15.2.0), **EXACT** = integer arithmetic, **HEADER** = the host's `/usr/include/drm` and syscall headers (13.5), **DOC** = vendor, protocol or standard text, **UNVERIFIED** (FreeType, HarfBuzz, Cairo, Skia, GTK, LVGL, Dear ImGui, Wayland and Vulkan are not installed on the host). Pixel arithmetic that the text path shares with the 2D library (exact `/255`, premultiplication, sRGB, distance fields, top-left rule) is in [`std-graphics-library.md`](std-graphics-library.md) Sections 16 and 17.

## 14.1 The text pipeline, stage by stage

| Stage | What it computes | Vetra surface | Notes |
| :--- | :--- | :--- | :--- |
| 1 itemise | split the string into runs of one script, one direction and one font: Unicode bidirectional algorithm (UAX #9), script itemisation, font fallback | `TextShaper::layout` (4.2: "UAX #9 bidi, UAX #14 line breaking, font fallback") | a codepoint no fallback font covers yields `ERR_DISP_FONT_NOT_FOUND` |
| 2 map to glyphs | `cmap`: codepoint to glyph id, per font | inside `layout` | |
| 3 shape | OpenType `GSUB` (substitution: ligatures, contextual forms, mark composition) then `GPOS` (positioning: kerning, mark attachment, cursive); output per glyph: glyph id, advance, offset, cluster index into the source text | inside `layout`; result in `GlyphRun.glyph_ids` and `positions` | advances and offsets are in font design units scaled to the size; shaping depends on script, language and enabled features, so the same text can shape differently per run |
| 4 line breaking | break opportunities (UAX #14), width fitting (`TextStyle.max_width`), alignment | `TextLayout.line_ranges` | |
| 5 hinting and outline load | scale the outline to the pixel size, optional grid-fitting | font backend | sizes are 26.6 fixed point (below) |
| 6 rasterise | coverage bitmap per glyph: 8-bit grey, 3x horizontal subpixel (LCD), or a distance field | glyph cache in the `$tier1_vram` atlas (13.2) | bitmap or field is a style decision, 14.3 |
| 7 place and blend | glyph quads at `positions`, coverage times paint, blended per the canvas blend space | `Canvas2D::draw_text`, `draw_text_layout` | blend space rule: 14.2 |

Rules: the shaping result depends only on `(text, TextStyle, font bytes)`, never on the window system, so it is cached by `(font id, size, text hash)` (GUI library, rendering section) and is identical on every backend; rasterisation (stages 5 to 7) may differ per backend within the tolerances of 13.4. Glyph cache key: `(font id, glyph id, size in 1/64 px, subpixel offset class, render mode, hinting mode)`; a glyph positioned at a fractional pixel offset is rasterised for the nearest offset class (commonly quarter pixels) and reused. When the atlas is full after eviction the draw fails with `ERR_DISP_GLYPH_ATLAS_FULL` (8.1). PENDING CONVENTION R5-SPEC-30: `TextShaper` exposes no per-glyph `cluster` map, no OpenType feature list, no language tag and no vertical-text control; `GlyphRun` carries only ids and positions, so selection, caret positioning inside ligatures and font features are not expressible until the owner extends `TextStyle` and `GlyphRun`. PENDING CONVENTION R5-SPEC-32: the glyph-cache key, the subpixel offset quantisation (the quarter pixel above is the proposal) and the eviction policy are not part of any type here.

## 14.2 Glyph rasterisation facts and the blend-space rule

| Fact | Value / rule | Check |
| :--- | :--- | :--- |
| Fixed point of outline coordinates and sizes | 26.6: one pixel = 64 units; a 12 pt font at 96 dpi is `12 * 96 / 72 = 16` px = `1024` units | **EXACT**; FreeType's convention, **DOC** |
| LCD rendering, filtered | rasterise at 3x horizontal resolution (one sample per colour stripe, order R, G, B for the usual panel), then a 5-tap FIR across the subpixels; the default filter weights are `0x08 0x4D 0x56 0x4D 0x08`, the light filter `0x00 0x55 0x56 0x55 0x00` | taps and sums **DOC**; the sums are `256` for both (**EXACT**): unit gain, no brightness change |
| Response of the filters to a vertical edge (subpixel coverage `0` then `255`; subpixels `5..11` around an edge at subpixel `8`) | default: `0 7 84 170 247 255 255`, light: `0 0 84 170 255 255 255` | **RUN**; the default spreads the edge over 5 subpixels (more fringe suppression, softer), the light over 3 |
| LCD rendering, unfiltered ("Harmony") | FreeType builds without the patented filter shift the coverage per colour channel by a third of a pixel instead of filtering | **DOC**, **UNVERIFIED**: availability depends on how the library was configured |
| Per-channel blending | `out_c = dst_c + (paint_c - dst_c) * cov_c / 255` for each colour channel `c` with its own coverage `cov_c`; needs dual-source or per-channel blending and is meaningful only on an RGB-striped panel in a known orientation | formula **EXACT**; needs the exact `/255` of 16.6 |
| Blend space of the coverage | a half-covered black pixel on white is `127` when the coverage is applied to sRGB-encoded values and `187`/`188` in linear light (17.2); engines compensate with a luminance-dependent contrast and gamma pre-adjustment of the coverage (Skia, FreeType-based stacks: **DOC**), which is not an exact function and is therefore a backend choice | **RUN** for the two numbers |
| Determinism | LCD filtering, hinting and the pre-adjustment depend on the font backend and the panel; deterministic pixel tests use grey anti-aliasing, no hinting and no LCD (GUI library, test section) | consistent with 4.2's analytic-coverage contract |

Vetra rule: `Canvas2D` coverage blends premultiplied and sRGB-encoded by default (4.2 rasterisation contract: the Skia/Cairo/CSS behaviour); with `set_blend_in_linear(true)` the same coverage is applied in linear light, which makes thin glyphs lighter (17.2 numbers). Subpixel (LCD) text is a rendering option of the device, never of the shaping result. PENDING CONVENTION R5-SPEC-31: neither `TextStyle` nor `Canvas2D` has a field selecting grey versus LCD coverage, the LCD filter, the hinting mode or the panel stripe order; those defaults are backend-defined and not reproducible until added.

## 14.3 Bitmap, signed-distance and path rendering of text

| Approach | Strength | Limit | Vetra |
| :--- | :--- | :--- | :--- |
| Hinted bitmap glyphs in an atlas | sharp at small sizes, supports LCD | one entry per size and subpixel offset; blurry or blocky when scaled | `draw_text` default |
| Signed distance field (one channel) | one atlas entry serves a range of sizes; cheap outline, glow and shadow | rounds corners; no hinting; edge fidelity set by field resolution and `px_range` | `blit_msdf_glyph` with a single-channel atlas; formulas in graphics 17.4 |
| Multi-channel distance field | sharp corners at any size | about `10` px and below the reconstruction degrades; three channels of storage | `blit_msdf_glyph`; `inspect_msdf_font_atlas` (GUI library) |
| Direct outline filling (Bezier flattening or analytic coverage) | exact at any size, no atlas | costs per frame; needs the coverage rule of 4.2 | `Canvas2D::fill_path` with glyph outlines |

The path used for a draw is chosen by size and transform: small and unrotated uses bitmaps, large or animated scale uses fields or paths. This choice and its thresholds are a backend policy (not specified, see R5-SPEC-31).

## 14.4 Compositor and scanout model

| Step | Wayland-style system (**DOC**) | Kernel display (HEADER, 13.5) | Vetra |
| :--- | :--- | :--- | :--- |
| Client draws into a buffer | shared memory (CPU) or a GPU buffer shared as a dma-buf descriptor | dma-buf descriptor from `DRM_IOCTL_PRIME_HANDLE_TO_FD` | `Swapchain` image (3.2) |
| Client hands the buffer over | attach the buffer to the surface, report the damaged region, commit; the compositor sends a frame callback when it is a good time to draw again | descriptor travels as `SCM_RIGHTS` data over the Unix socket, received as a new descriptor number (13.5 contract) | `acquire_next_image` / present (3.2) |
| Compositor collects | surfaces form a tree with positions and damage; unchanged regions are not recomposited | none | `CompositorEngine::invalidate_rect`, `composite_frame` (6): returns the number of damaged layers redrawn |
| Output | either composite into a scanout buffer, or place one client buffer directly on a hardware plane (direct scanout) when format, modifier, size and scaling permit | planes, CRTC and connector are programmed by one atomic request with properties (framebuffer id, CRTC id, source and destination rectangles); test-only request first | `submit_kms_vrr_pageflip` stage of the Section 10 pipeline |
| Timing | the compositor aims at the next vertical blank; the presentation feedback event reports the actual time | the new framebuffer takes effect at a vertical blank; a flip event is signalled; at 60 Hz one frame is `16.667` ms; with variable refresh the blank is extended within the monitor's range | `PresentMode`, VRR pacing (3.1, 3.2) |
| Synchronisation | the client's rendering must be finished before scanout reads the buffer: implicit sync (the kernel waits on the buffer's fences) or explicit sync objects | fences on the dma-buf | PENDING CONVENTION R5-SPEC-33 |

PENDING CONVENTION R5-SPEC-33: `$std::disp` has no type for importing an external (dma-buf) buffer from another process, for a frame callback, for presentation feedback or for an explicit synchronisation object; `Swapchain` and `Framebuffer` model only buffers the library allocates. The constants and the call sequence of 13.5 are what a binding needs; the typed Vetra surface is not defined. Damage handling inside a window (dirty rectangles, layer culling) is complete in Section 6.

## 14.5 Library roles (vendor trivia as a table only)

| Library | Role in the stack | Vetra counterpart |
| :--- | :--- | :--- |
| HarfBuzz | shaping (stages 2 and 3 of 14.1); input: font, run text, script, direction, language, features | `TextShaper::layout` |
| FreeType | outline loading, hinting, grey, LCD and distance-field glyph bitmaps (stages 5 and 6) | glyph backend of `Canvas2D` |
| Cairo, Skia | 2D vector canvases: paths, strokes, gradients, blend modes, clips, layers | `Canvas2D`, `Canvas2DExt`, `$std::graphics::canvas` |
| Pixman | software compositing and scanline rasterisation of the 2D libraries | the software backend of `Canvas` (graphics 12.1) |
| Dear ImGui | immediate-mode UI: emits vertex and index buffers and clip rectangles each frame; no retained tree | the immediate path of `Canvas2D`; the retained path is `UiNode` + `CompositorEngine` |
| GTK, LVGL | retained widget toolkits (GTK on a window system and a GPU, LVGL for small displays with a partial-refresh frame buffer) | `UiNode` tree and the GUI library (`RetainedApp`); the partial-refresh model corresponds to damage rectangles |
| Wayland, X11, Win32 composition, Quartz | window systems: surfaces, input, buffer exchange | `$std::disp::window` and the platform matrix (8.3) |
| DRM/KMS | kernel display: planes, CRTCs, connectors, atomic commit, page flip events | `submit_kms_vrr_pageflip`, `ERR_DISP_ATOMIC_COMMIT_FAILED` |

## 14.6 Corrections to the source material (text, compositing and scanout)

| Claim in the saved chat | Checked statement |
| :--- | :--- |
| FreeType LCD rendering = "3x horizontal resolution, 5-tap FIR (ClearType), per-channel alpha" | accurate for the filtered mode; the default filter taps are `08 4D 56 4D 08` (sum `256`), the light filter `00 55 56 55 00` (sum `256`); builds without the filter use the unfiltered shifted-coverage mode instead (14.2, **DOC**) |
| "no chromatic aberration" from the FIR | the filter reduces colour fringes, it does not remove them; the edge response in 14.2 spreads over 5 subpixels |
| SDF text "blends in 1 cycle with 3 instructions" | the formula is `smoothstep` of the bilinear field value (graphics 17.4); timings are hardware facts **UNVERIFIED** |
| `DRM_IOCTL_MODE_ATOMIC_COMMIT = 0xC03864BC` with flags `PAGE_FLIP_EVENT | ATOMIC_NONBLOCK` in the ioctl assembly | the constant and flag values are right (13.5); but the flags live in the `flags` field of `struct drm_mode_atomic` (offset 0), not in a register argument: the listing only sets `edi`, `esi`, `rdx` and issues the call, so its comment about flags describes data that must already be in the request; `ioctl` returns `-errno` in `rax`, and `syscall` clobbers `rcx` and `r11` |
| "kernel duplicates the struct file pointer into the compositor's fd table at sendmsg" | the reference travels with the message and a new descriptor is installed at `recvmsg` (13.5) |
| Compositors "pass Wayland pixels over the socket as zero-copy": no pixels are sent | correct in effect for dma-buf and shared-memory buffers: only a descriptor is sent (13.5) |
| Text pipeline = "HarfBuzz (GPOS/GSUB) + FreeType" | omits itemisation, bidi, line breaking and fallback (14.1 stages 1 and 4), which decide what the shaper receives |
| Display engine "DMA-reads the surface at vertical blank" | the engine reads the scanout buffer continuously, line by line; the new base address is latched at the vertical blank (**DOC**) |

Test obligations (for `$test` blocks): shaping determinism (same `(text, style, font)` gives identical `GlyphRun` on every backend); the filter sums `256` and the edge response vectors of 14.2; the blend-space numbers of graphics 17.2; the unit conversion `12 pt` at `96 dpi` is `16` px = `1024` units of 26.6; a missing glyph gives `ERR_DISP_FONT_NOT_FOUND`; a full atlas gives `ERR_DISP_GLYPH_ATLAS_FULL`.
