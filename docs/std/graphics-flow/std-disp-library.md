# GUI & DISPLAY STANDARD LIBRARY SPECIFICATION ($std::disp / $std:$disp)

- **NOTE**: This specification defines the complete architecture, types, functions, windowing abstractions, swapchain presentation pipelines, 2D vector canvas rendering, event dispatch loops, and GPU hardware presentation bindings for the Standard Display & GUI Library (`$std::disp`, aliased as `$std:$disp`). For algorithmic 2D/3D rendering engines (Bézier/NURBS curves, Pineda/MSDF rasterization, Marching Squares/Cubes & Dual Contouring, BVH ray tracing, Monte Carlo path tracing, SVGF denoising, and skeletal/IK/spring animation), see **`$std::graphics`** ([`std-graphics-library.md`](std-graphics-library.md)). For high-level GUI/Web/TUI development tools (Retained/Immediate/MVU widgets, live Widget Inspector, Overdraw HUD, OS Accessibility UIA/AT-SPI2 bridge, Native Shell & GPU SSIM snapshots), see **`$std::devtools::gui`** ([`std-devtools-gui-library.md`](../devtools/std-devtools-gui-library.md)).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

The `$std::disp` library establishes the native graphical user interface (GUI) and hardware display presentation subsystem for Vetra. It bridges native OS windowing environments, bare-metal display controllers, high-performance swapchains, and GPU command processors.

| Sub-Namespace | Description | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$std::disp::window`** | Native OS windowing abstractions, display monitor topology, DPI scaling, fullscreen/borderless modes | `$vmem.$tier2_dram` |
| **`$std::disp::surface`** | Swapchains, double/triple framebuffers, presentation modes (FIFO, Mailbox, Immediate), V-Sync sync | `$vmem.$tier3_gpuram` |
| **`$std::disp::gpu`** | Low-level GPU command buffers, pipeline state objects (PSO), render passes, compute/raster shaders | `$vmem.$tier1_gpucache` |
| **`$std::disp::canvas`** | Immediate & retained 2D vector drawing, cubic Bézier curves, glyph rasterization, gradients, blend modes | `$vmem.$tier3_gpuram` |
| **`$std::disp::event`** | High-frequency input event dispatch (mouse, keyboard, multi-touch, stylus, window lifecycle events) | `$vmem.$tier2_dram` |
| **`$std::disp::compositor`**| Retained scene graph, dirty rectangle damage tracking, layout engine (Flexbox/Grid/Constraints) | `$vmem.$tier2_dram` |

---

# 2. WINDOWING & MULTI-MONITOR TOPOLOGY ($std::disp::window)

The windowing engine provides cross-platform abstractions across modern display servers:
- **Linux**: Wayland (`wl_surface` / `xdg_shell`) and X11 (`xcb`).
- **Windows**: Desktop Window Manager (`Win32` / `HWND` / DXGI).
- **macOS**: Quartz / Cocoa (`NSWindow` / `CAMetalLayer`).
- **Headless / Embedded**: Bare-metal Direct Rendering Manager / Kernel Mode Setting (`DRM/KMS`).

## 1. Monitor Descriptor & Display Modes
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
    $list[DisplayResolution]: supported_modes;
}

$fn:"enumerate_monitors"() -> $list[MonitorDescriptor];
$fn:"get_primary_monitor"() -> MonitorDescriptor;
```

## 2. Window Configuration & Lifecycle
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

$class: "WindowHandle" {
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

$fn:"create_window"(WindowConfig config) -> Result<WindowHandle, string>;
```

---

# 3. SWAPCHAINS, FRAMEBUFFERS & GPU PRESENTATION ($std::disp::surface)

Provides zero-copy frame allocation and synchronization between CPU composition passes and GPU display presentation.

## 1. Color Formats & Presentation Modes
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

## 2. Swapchain Allocation, VRR Pacing & Frame Acquisition
Framebuffers reside in **`$vmem.$tier3_gpuram`**, allowing direct GPU scanout:

```vetra
$struct: Framebuffer {
    u32 width;
    u32 height;
    ColorFormat format;
    $buf[u8] gpu_memory_buffer;  # Mapped directly to GPU VRAM ($tier3_gpuram)
    u64 fence_value;
}

$class: "Swapchain" {
    $field: WindowHandle window;
    $field: PresentMode present_mode;
    $field: ColorFormat color_format;
    $field: u32 buffer_count; # 2 for double buffering, 3 for triple buffering

    $fn:"acquire_next_frame"(u64 timeout_ns) -> Result<Framebuffer, string>;
    $fn:"present_frame"(&Framebuffer frame) -> Result<void, string>;
    $fn:"present_frame_paced"(&Framebuffer frame, u64 target_present_ns) -> Result<void, string>;   # Used by $std::graphics VFG / Flip Metering
    $fn:"query_vrr_bounds"() -> (u32, u32);   # Returns (min_vrr_hz, max_vrr_hz) for G-SYNC / FreeSync
    $fn:"resize_buffers"(u32 new_width, u32 new_height) -> Result<void, string>;
}

$fn:"create_swapchain"(WindowHandle window, PresentMode mode, ColorFormat format, u32 buffer_count) -> Result<Swapchain, string>;
```

---

# 4. 2D VECTOR CANVAS & HIGH-SPEED TYPOGRAPHY ($std::disp::canvas)

High-performance 2D drawing pipeline supporting anti-aliased geometry, curves, subpixel text, and shader brush fills.

## 1. Color, Paint & Vector Paths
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

$class: "Path2D" {
    $fn:"move_to"(f32 x, f32 y) -> void;
    $fn:"line_to"(f32 x, f32 y) -> void;
    $fn:"quadratic_curve_to"(f32 cx, f32 cy, f32 x, f32 y) -> void;
    $fn:"cubic_bezier_to"(f32 cx1, f32 cy1, f32 cx2, f32 cy2, f32 x, f32 y) -> void;
    $fn:"arc"(f32 center_x, f32 center_y, f32 radius, f32 start_angle, f32 end_angle) -> void;
    $fn:"close_path"() -> void;
}
```

## 2. Canvas Context & Text Rasterization
```vetra
$struct: FontDescriptor {
    string family;
    f32 size_points;
    u32 weight;
    bool italic;
}

$class: "Canvas2D" {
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

$class: "EventDispatcher" {
    $fn:"poll_next_event"() -> Option<Event>;
    $fn:"wait_for_event"(u64 timeout_ns) -> Option<Event>;
}
```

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

$class: "UiNode" {
    $field: Rect layout_bounds;
    $field: bool is_dirty;
    $field: $list[UiNode]: children;

    $fn:"mark_dirty"() -> void;
    $fn:"compute_layout"(f32 available_width, f32 available_height) -> void;
    $fn:"render_damage"(&Canvas2D canvas, Rect clip_damage) -> void;
}

$class: "CompositorEngine" {
    $field: UiNode root_node;
    $field: $list[Rect]: dirty_rectangles;

    $fn:"invalidate_rect"(Rect damage) -> void;
    $fn:"composite_frame"(&Canvas2D canvas) -> u32; # Returns count of damaged layers redrawn
}
```

---

# 7. STATE MACHINE LIFECYCLE MODEL ($stmac)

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
}
```

---

# 8. VRR / DIRECT SCANOUT COMPOSITOR PIPELINE ($pl)

```vetra
$pl: ($name <- "disp_vrr_compositor_pipeline"; $pipelining <- "parallel"; $parallelism <- "MIME") {
    $stage: "damage_rect_cull" { $micro_routine: "compute_dirty_tile_mask"() -> void {} }
    $stage: "drm_atomic_flip"  { $nano_routine: "submit_kms_vrr_pageflip"() -> void {} }
}
```

---

# 9. EXPORT DECLARATIONS ($export)

The public interface of `$std::disp` conforms strictly to Vetra's 22-category taxonomy:

```vetra
$export: {
    $obj: {
        WindowHandle,
        Swapchain,
        Path2D,
        Canvas2D,
        EventDispatcher,
        UiNode,
        CompositorEngine
    };
    $fn: {
        enumerate_monitors,
        get_primary_monitor,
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
        EventType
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

# 10. PRACTICAL IMPLEMENTATION & INGESTION EXAMPLE

The following application illustrates creating a window, configuring a low-latency Mailbox swapchain, and rendering anti-aliased vector graphics and typography at display refresh rate:

```vetra
at $env:$path::$default <- "std.disp.window" get { "create_window", "WindowConfig", "WindowStyle" }
at $env:$path::$default <- "std.disp.surface" get { "create_swapchain", "PresentMode", "ColorFormat" }
at $env:$path::$default <- "std.disp.canvas" get { "Canvas2D", "Color", "Paint", "PaintStyle", "FontDescriptor" }
at $env:$path::$default <- "std.disp.event" get { "EventType", "Event" }

$fn:"main"() -> void {
    # 1. Initialize window
    $struct: WindowConfig cfg <- WindowConfig(
        title: "Telemetry Display Monitor",
        width: 1920,
        height: 1080,
        style: WindowStyle.DecoratedResizable,
        vsync_enabled: true,
        high_dpi_aware: true
    );
    $reg: $win_res <- create_window(cfg);
    $var: $window <- $win_res.unwrap();

    # 2. Configure GPU swapchain with Mailbox present mode (lowest latency tearing-free)
    $reg: $sc_res <- create_swapchain($window, PresentMode.Mailbox, ColorFormat.Rgba8Unorm, 3);
    $var: $swapchain <- $sc_res.unwrap();

    # 3. Main event & presentation loop
    $var: bool $running <- true;
    while ($running) {
        # Process input events
        $list[Event]: $events <- $window.poll_events();
        for ($event in $events) {
            $match ($event.type) {
                WindowCloseRequested -> { $running <- false; },
                KeyDown -> {
                    if ($event.key.key_code == 27) { # Escape key
                        $running <- false;
                    }
                },
                _ -> {}
            }
        }

        # Acquire frame from swapchain
        $reg: $frame_res <- $swapchain.acquire_next_frame(16000000); # 16ms timeout
        $var: $frame <- $frame_res.unwrap();

        # Draw frame via Canvas2D
        $class: Canvas2D canvas <- Canvas2D(target_framebuffer: $frame);
        canvas.clear(Color.rgba(0.05, 0.05, 0.08, 1.0));

        # Draw decorative HUD rect
        $struct: Paint hud_paint <- Paint(
            color: Color.rgba(0.12, 0.58, 0.95, 1.0),
            style: PaintStyle.Fill,
            stroke_width: 0.0,
            anti_alias: true
        );
        canvas.draw_rounded_rect(50.0, 50.0, 600.0, 300.0, 16.0, hud_paint);

        # Draw HUD text
        $struct: FontDescriptor font <- FontDescriptor(
            family: "Inter",
            size_points: 24.0,
            weight: 700,
            italic: false
        );
        $struct: Paint text_paint <- Paint(
            color: Color.rgba(1.0, 1.0, 1.0, 1.0),
            style: PaintStyle.Fill,
            stroke_width: 0.0,
            anti_alias: true
        );
        canvas.draw_text("TELEMETRY SENSOR MATRIX ONLINE", 80.0, 120.0, font, text_paint);

        # Present frame to display scanout engine
        $swapchain.present_frame(&$frame);
    }

    $window.close();
}
```
