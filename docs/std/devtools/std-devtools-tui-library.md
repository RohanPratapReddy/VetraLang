# STANDARD TERMINAL USER INTERFACE (TUI) DEVELOPMENT TOOLS LIBRARY ($std::devtools::tui)

- **NOTE**: This specification defines **`$std::devtools::tui`** (a member module of the [`std-devtools`](std-devtools-library.md) package, registered in **`$default`** via `at $env:$path::$default <- "std.devtools.tui" get .`).
- **NOTE**: Provides full-stack cross-platform Terminal UI engineering: RAII `TerminalSession` (`termios` / Windows ConPTY VT), Alternate Screen, **Synchronized Output (`CSI ?2026h`)**, **Kitty Keyboard Protocol (`CSI u`)**, **SGR `1006` Mouse & Focus Events**, **Bracketed Paste**, **OSC 8 Hyperlinks & OSC 52 Clipboard**, **Kitty/Sixel Inline Pixel Graphics**, Unicode UAX #29 **Grapheme + `wcwidth`** `Cell` & **Double-Buffered Diff `CellBuffer`**, sub-cell **Braille & Quadrant `Canvas`**, **Constraint/Flex/Grid `Layout` Solver**, modal Vim-style `KeymapTrie`, complete **TUI Widget Toolkit** (`Block`, `Paragraph`, `Table`, `TreeView`, `Tabs`, `List`, `Gauge`, `LineGauge`, `Sparkline`, `BarChart`, `Chart`, `Scrollbar`, `Calendar`, `ScrollView`, `TextArea`, `CommandPalette`, `Modal`, `SplitPane`, `Toast`), an application runtime (`TuiApp` event loop, effects, timers), a **virtual-terminal pane** (`VtPane`: embedded PTY + VT500 parser), a **rich console** layer for non-fullscreen output (styled text, tables, progress bars, prompts), and headless **`MockTerminalBackend` + Visual Snapshot Testing**.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden in user-facing code and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*` (E4001).
- **NOTE (round 2)**: Types follow the conventions form (`str`, `char8`, `u8..u64`, `f64`, `$void`, `Option[T]`, `Result[T, E]`); methods take no explicit receiver (owner rule R3-1; bodies reach the instance through `$cslf`); all prior `Result[.., string]` signatures now return `Result[.., TuiError]` (Section 12). **Execution classes**: terminal I/O that can wait (`poll_event`, `flush_diff`, `read_line`, PTY reads/writes, clipboard and image output, capability queries that round-trip to the terminal) is `ASYNC` (returns `$handle[T]`, completion through `$intr_cycle`, the routine parks, never an OS thread); drawing into a `CellBuffer`, layout, styling, key-chord matching and every widget `render` is `COMPUTE` (no I/O, no allocation after warm-up). There is **no `SYNC-GATE`** in this module except the terminal-restore in `restore()`, which is performed from the panic/drop path and uses the *minimal synchronous* write of at most one 64-byte escape sequence batch followed by `tcsetattr` (the async runtime may already be torn down); it is documented as the sole blocking-looking operation and is bounded (no unbounded wait).

## Table of contents

1. Terminal session, backends and capabilities (`tui::backend`)
2. Input: parser, keyboard, mouse, paste, focus, resize (`tui::input`)
3. Styled text, colors, cells and the diff renderer (`tui::buffer`, `tui::text`)
4. Sub-cell graphics, charts and inline images (`tui::canvas`, `tui::chart`)
5. Layout solver (`tui::layout`)
6. Widget model and widget suite (`tui::widgets`)
7. Application runtime, focus FSM and keymaps (`tui::app`)
8. Embedded virtual terminal (`tui::vt`)
9. Rich console for line-oriented output (`tui::console`)
10. Headless mock backend and snapshot testing (`tui::test`)
11. Visual selection mode, `$export` manifest
12. Typed error model (`TuiError`, `E10620..E10639`) and edge cases
13. Thread-safety, ownership and complexity
14. Equivalent features in other languages and migration table
15. Performance and platform notes
16. Testing and benchmark guidance
17. Worked examples
18. Addendum `$export` declarations

---

# 1. TERMINAL SESSION, BACKENDS & CAPABILITIES (`tui::backend`)

## 1.1 Capabilities & RAII session (`termios` / ConPTY / Synchronized Frames)

```vetra
$struct: TerminalSize { u16 cols; u16 rows; u16 pixel_w; u16 pixel_h; }

$enum: InlineGraphicsProtocol { None, Sixel, KittyImage, ITerm2 }

$enum: ColorDepth { Mono, Ansi16, Ansi256, TrueColor }

$struct: TerminalCapabilities {
    bool truecolor_24bit;
    bool synchronized_output_2026;
    bool kitty_keyboard_protocol;
    bool sgr_mouse_1006;
    bool osc8_hyperlinks;
    bool osc52_clipboard;
    InlineGraphicsProtocol graphics;
    ColorDepth color_depth;
    bool bracketed_paste_2004;
    bool focus_events_1004;
    bool grapheme_clustering_2027;     # mode 2027: terminal does UAX #29 itself
    bool styled_underline_4;           # SGR 4:3 curly, 58 underline color
    bool osc_title;                    # OSC 0/2
    bool xtversion_reported;           # CSI > 0 q answered
    Option[str] terminal_name;         # from XTVERSION / TERM_PROGRAM
}

$class: "TerminalSession" {
    $field: TerminalSize cached_size;
    $field: TerminalCapabilities caps;
    $field: bool raw_mode_active;
    $field: bool alt_screen_active;

    $fn:"enter_raw"(bool alt_screen, bool mouse) -> Result[TerminalSession, TuiError];                         # COMPUTE+one blocking tcsetattr (setup path, bounded)
    $fn:"enter_with"(TerminalSetup setup) -> Result[TerminalSession, TuiError];                                # as enter_raw with full options
    $fn:"query_capabilities"() -> TerminalCapabilities;                                                   # COMPUTE: cached result of `probe_capabilities`
    $fn:"probe_capabilities"(u64 timeout_ms) -> $handle[Result[TerminalCapabilities, TuiError]];    # ASYNC: DA1/XTVERSION/DECRQM round trips
    $fn:"size"() -> TerminalSize;
    $fn:"begin_sync_frame"() -> Result[$void, TuiError]; # Writes CSI ?2026h
    $fn:"end_sync_frame"() -> Result[$void, TuiError];   # Writes CSI ?2026l + flush
    $fn:"flush_diff"(&CellBuffer prev, &CellBuffer next) -> $handle[Result[u32, TuiError]]; # ASYNC; Returns cells updated
    $fn:"set_clipboard_osc52"(str text) -> $handle[Result[$void, TuiError]];
    $fn:"request_clipboard_osc52"(u64 timeout_ms) -> $handle[Result[str, TuiError]];                # ASYNC: OSC 52 `?` query (often disabled by terminals)
    $fn:"send_inline_image"(Rect area, &$buf[u8] rgba_pixels, u32 img_w, u32 img_h) -> $handle[Result[$void, TuiError]];
    $fn:"poll_event"(u64 timeout_ms) -> $handle[Option[TuiEvent]];                                  # ASYNC
    $fn:"poll_key_timeout"(u64 timeout_ms) -> $handle[Option[KeyCode]];                             # ASYNC
    $fn:"set_title"(str title) -> $handle[Result[$void, TuiError]];                                 # OSC 2
    $fn:"set_cursor"(Option[(u16, u16)] pos, CursorStyle style) -> $handle[Result[$void, TuiError]];
    $fn:"bell"() -> $void;
    $fn:"suspend"() -> Result[$void, TuiError];                                                       # SIGTSTP-style job control: restore, stop, re-enter on SIGCONT
    $fn:"restore"() -> $void; # Also called automatically on RAII drop / panic unwind
}

$struct: TerminalSetup {
    bool alt_screen   <- true;
    bool mouse        <- false;
    bool bracketed_paste <- true;
    bool focus_events <- true;
    bool kitty_keyboard <- true;       # pushes flags; popped on restore
    u8   kitty_flags  <- 0b00001011;   # 1 disambiguate, 2 event types, 8 all keys as escapes
    bool hide_cursor  <- true;
    bool sync_output  <- true;
    bool line_wrap_off <- true;        # CSI ?7l
}

$enum: CursorStyle { Default, BlinkingBlock, SteadyBlock, BlinkingUnderline, SteadyUnderline, BlinkingBar, SteadyBar }
```

Setup order is symmetric to restore (LIFO): save `termios` -> raw mode (`cfmakeraw`-equivalent but keeping `OPOST` off and `ISIG` configurable) -> `?1049h` alt screen -> `?25l` -> `?2004h` -> `?1004h` -> `>flags u` (kitty push) -> mouse `?1000h ?1002h ?1006h`. `restore()` writes the inverse sequences in reverse order, then `tcsetattr(TCSADRAIN)`. It is also installed in the `$tc` panic hook and in the `SIGTERM`/`SIGINT`/`SIGHUP` handlers (the handler only sets a flag; the routine performs the restore at its next poll, except when the runtime is already unwinding).

## 1.2 Backend abstraction and platforms

```vetra
$trait: TuiBackend {
    $fn:"size"() -> TerminalSize;
    $fn:"write_all"(&$buf[u8] bytes) -> $handle[Result[$void, TuiError]];
    $fn:"read_input"(&mut $buf[u8] out, u64 timeout_ms) -> $handle[Result[u32, TuiError]];
    $fn:"capabilities"() -> TerminalCapabilities;
}
```

| Backend | Platform | Input source | Notes |
| :--- | :--- | :--- | :--- |
| `PosixBackend` | Linux, macOS, BSD | `/dev/tty` read via the async runtime (epoll/kqueue/io_uring); `SIGWINCH` -> `TuiEvent::Resize` | uses `terminfo` only for cursor-key application mode fallback; modern sequences are emitted directly |
| `ConPtyBackend` | Windows 10 1809+ | `ENABLE_VIRTUAL_TERMINAL_INPUT` + `WINDOW_BUFFER_SIZE_EVENT` | UTF-8 code page 65001 enforced; legacy console falls back to `Windows Console API` cell writes (no 2026/kitty) |
| `SshBackend` | any (remote session over `$std::net::ssh`) | channel data, `window-change` request | size from the SSH PTY request |
| `MockTerminalBackend` | headless | injected events | Section 10 |
| `SerialBackend` | `$baremetal`/embedded | UART | no mouse, `Ansi16`, 80x24 default; used with [`std-devtools-firmware-library.md`](std-devtools-firmware-library.md) monitors |

Capability detection order: (1) environment (`NO_COLOR`, `COLORTERM=truecolor|24bit`, `TERM`, `TERM_PROGRAM`, `WT_SESSION`, `KITTY_WINDOW_ID`, `TMUX`, `STY`); (2) active probes (DA1 `CSI c`, XTVERSION `CSI > 0 q`, `DECRQM CSI ? 2026 $ p`, kitty `CSI ? u`), each with a timeout (default 150 ms total) -- probes are skipped when `NO_PROBE=1` or stdout is not a tty. Inside `tmux`/`screen` features that need pass-through (OSC 52, images, 2026) are wrapped in DCS pass-through (`ESC P tmux; ...`) and only enabled when `allow-passthrough` is on.

`NO_COLOR`: when set (any non-empty value), colors degrade to `ColorDepth::Mono` while modifiers (bold/underline/reverse) remain. `Style` rendering quantises `Rgb` to the terminal depth using CIEDE2000 nearest in the 256-color cube/greys ramp or the ANSI-16 table (no dithering).

---

# 2. INPUT: PARSER, KEYBOARD, MOUSE, PASTE, FOCUS & RESIZE (`tui::input`)

## 2.1 Disambiguated keyboard, SGR mouse, paste & resize events

```vetra
$enum: KeyModifier { None, Shift, Ctrl, Alt, Super, Hyper, Meta, CapsLock, NumLock }

$enum: KeyCode {
    Char(char8 ch),
    Enter, Esc, Tab, BackTab, Backspace, Delete, Insert,
    Home, End, PageUp, PageDown,
    Up, Down, Left, Right,
    F(u8 num),                 # F1..F35
    KeypadChar(char8 ch), KeypadEnter, MediaPlay, MediaPause, MediaStop, MediaNext, MediaPrev,
    VolumeUp, VolumeDown, VolumeMute,
    Menu, PrintScreen, ScrollLock, Pause,
    Modifier(KeyModifier)      # lone modifier key press/release (kitty report-all-keys)
}

$struct: KeyEvent {
    KeyCode code;
    u8 modifiers_mask;
    bool is_repeat;
    bool is_release; # Populated when Kitty CSI u report-events is active
    Option[char8] shifted_key;       # kitty: key produced with Shift (for layout-independent binds)
    Option[char8] base_layout_key;   # kitty: key on the US layout (so Ctrl+C works on a Cyrillic layout)
    Option[str] text;                # kitty "report associated text"
}

$enum: MouseKind { Down, Up, Drag, Moved, ScrollUp, ScrollDown, ScrollLeft, ScrollRight }
$enum: MouseButton { Left, Right, Middle, None, Back, Forward }

$struct: MouseEvent {
    MouseKind kind;
    MouseButton button;
    u16 col;
    u16 row;
    u8 modifiers_mask;
    Option[(u32, u32)] pixel;        # SGR-Pixels 1016 when enabled
}

$enum: TuiEvent {
    Key(KeyEvent key),
    Mouse(MouseEvent mouse),
    Resize(u16 cols, u16 rows),
    Paste(str bracketed_text),
    FocusGained,
    FocusLost,
    Tick,
    Signal(i32 signo),               # SIGCONT after suspend, SIGUSR1 ...
    Raw($buf[u8] bytes)              # unparsed input (only when `raw_passthrough` is set)
}
```

Modifier bits in `modifiers_mask` follow the xterm/kitty encoding: Shift = 1, Alt = 2, Ctrl = 4, Super = 8, Hyper = 16, Meta = 32, CapsLock = 64, NumLock = 128.

## 2.2 Input parser

```vetra
$class: "InputParser" {
    $fn:"new"(bool kitty_active) -> InputParser;
    $fn:"feed"(&$buf[u8] bytes) -> $list[TuiEvent];       # COMPUTE; incremental: partial sequences are retained
    $fn:"flush_timeout"() -> $list[TuiEvent];              # COMPUTE: a lone ESC after `esc_delay_ms` (default 25) becomes Key(Esc)
    $fn:"reset"() -> $void;
}
```

The parser is a total, allocation-bounded VT input state machine (states Ground, Escape, EscapeIntermediate, CsiEntry/Param/Intermediate, Ss3, DcsPassthrough, OscString, Utf8Continuation, PasteBody). Invariants: it never panics on arbitrary bytes, malformed sequences are dropped (never stall), a paste body is capped at `max_paste_bytes` (default 16 MiB; excess is discarded and `TuiError::ErrPasteTooLarge` is raised once), CSI parameters are capped at 32 and each at `u32` (no overflow wrap).

| Input (xterm / kitty) | Event |
| :--- | :--- |
| `ESC [ A` / `ESC O A` | `Up` (application cursor keys) |
| `ESC [ 1 ; 5 C` | `Right` + Ctrl |
| `ESC [ 27 ; 5 ; 13 ~` / `ESC [ 13 ; 5 u` | `Enter` + Ctrl (disambiguated only with kitty) |
| `ESC [ 97 ; 5 u` | `Char('a')` + Ctrl, `is_release` false |
| `ESC [ 97 ; 5 : 3 u` | `Char('a')` + Ctrl, release |
| `ESC [ < 0 ; 12 ; 5 M` | `Mouse(Down, Left, col 11, row 4)` (SGR 1006 is 1-based on the wire) |
| `ESC [ I` / `ESC [ O` | `FocusGained` / `FocusLost` |
| `ESC [ 200 ~ ... ESC [ 201 ~` | `Paste(text)` |
| `ESC [ 8 ; rows ; cols t` | `Resize` (in-band resize, mode 2048) |

Key-chord matching against layout-independent keys: `KeyEvent::matches(&str spec) -> bool` (`"Ctrl+Shift+P"`, `"alt-enter"`, `"<Space>"`, `"F5"`), using `base_layout_key` when the terminal provides it.

---

# 3. STYLED TEXT, COLORS, CELLS & THE DIFF RENDERER (`tui::buffer`, `tui::text`)

## 3.1 Color, styles, Unicode `wcwidth` & double-buffered diff engine

```vetra
$enum: Color {
    Reset,
    Black, Red, Green, Yellow, Blue, Magenta, Cyan, Gray,
    DarkGray, LightRed, LightGreen, LightYellow, LightBlue, LightMagenta, LightCyan, White,
    Indexed(u8 palette_256),
    Rgb(u8 r, u8 g, u8 b)
}

$struct: Style {
    Color fg;
    Color bg;
    Color underline_color;
    u16 modifier_bits; # BOLD=1, DIM=2, ITALIC=4, UNDERLINE=8, DOUBLE_UNDER=16, CURLY_UNDER=32, STRIKE=64, REVERSED=128, BLINK=256, HIDDEN=512, DOTTED_UNDER=1024, DASHED_UNDER=2048, OVERLINE=4096
    Option[str] hyperlink_url; # Emits OSC 8 when present

    $fn:"default"() -> Style;
    $fn:"fg"(Color c) -> Style;
    $fn:"bg"(Color c) -> Style;
    $fn:"bold"() -> Style;
    $fn:"dim"() -> Style;
    $fn:"italic"() -> Style;
    $fn:"underlined"() -> Style;
    $fn:"reversed"() -> Style;
    $fn:"crossed_out"() -> Style;
    $fn:"link"(str osc8_url) -> Style;
    $fn:"patch"(Style other) -> Style;                 # other's non-default fields override
    $fn:"add_modifier"(u16 bits) -> Style;
    $fn:"remove_modifier"(u16 bits) -> Style;
}

$struct: Cell {
    str grapheme;  # UAX #29 cluster (handles ZWJ emoji, combining marks)
    u8 display_width; # 0 (continuation), 1 (narrow), 2 (wide CJK/emoji)
    Style style;
    bool skip;        # image-covered cell: never overwritten by the diff
}

$struct: Rect {
    u16 x; u16 y; u16 width; u16 height;

    $fn:"area"() -> u32;
    $fn:"inner"(u16 margin_h, u16 margin_v) -> Rect;
    $fn:"intersect"(Rect other) -> Rect;
    $fn:"union"(Rect other) -> Rect;
    $fn:"contains"(u16 x, u16 y) -> bool;
    $fn:"left"() -> u16;  $fn:"right"() -> u16;  $fn:"top"() -> u16;  $fn:"bottom"() -> u16;
    $fn:"clamp"(Rect outer) -> Rect;
    $fn:"centered"(u16 w, u16 h) -> Rect;
}

$class: "CellBuffer" {
    $field: Rect area;
    $field: $list[Cell] cells;

    $fn:"new"(TerminalSize size) -> CellBuffer;
    $fn:"area"() -> Rect;
    $fn:"get"(u16 x, u16 y) -> &Cell;
    $fn:"set_string"(u16 x, u16 y, str text, Style style) -> u16; # Truncates cleanly on wide-char boundary
    $fn:"set_line"(u16 x, u16 y, &Line line, u16 max_width) -> u16;
    $fn:"fill"(Rect region, Style style) -> $void;
    $fn:"clear"(Rect region) -> $void;
    $fn:"resize"(TerminalSize size) -> $void;     # preserves overlapping region, marks all dirty
    $fn:"diff_to_ansi"(&CellBuffer prev) -> str; # Minimal cursor moves + RLE SGR state
    $fn:"swap_from"(&CellBuffer next) -> $void;
    $fn:"merge"(&CellBuffer other, Rect at) -> $void;   # layer compositing for popups
}
```

## 3.2 Styled text model (`Span`, `Line`, `Text`)

```vetra
$struct: Span   { str content; Style style; }
$struct: Line   { $list[Span] spans; Style style; Alignment alignment; }
$struct: Text   { $list[Line] lines; Style style; Alignment alignment; }
$enum:   Alignment { Left, Center, Right }

$class: "TextOps" {
    $fn:"width"(&Line line) -> u32;                                         # COMPUTE: sum of cluster widths
    $fn:"wrap"(&Text text, u16 width, WrapMode mode) -> Text;               # COMPUTE: UAX #14 line-break opportunities
    $fn:"truncate"(&Line line, u16 width, str ellipsis) -> Line;            # COMPUTE: cluster-boundary safe
    $fn:"from_ansi"(str s) -> Text;                                         # parse SGR sequences (Paragraph accepts ANSI)
    $fn:"from_markdown"(str md) -> Text;                                    # headings, emphasis, code, lists, links (OSC 8)
    $fn:"highlight"(str source, str language_id) -> Text;                   # tree-sitter-class highlighting via std-devtools syntax queries
    $fn:"to_plain"(&Text t) -> str;
}

$enum: WrapMode { None, Word, WordTrim, Char }
```

**See also**: `TextOps.highlight` is implemented by [`../core/std-syntax-highlighting-library.md`](../core/std-syntax-highlighting-library.md) (`$std::highlight`: closed token classes, two-layer lexical plus semantic model, contrast-verified themes, `NO_COLOR`/depth rules, REPL highlighter); that library sits in `std/core` and does not import this package, so the `HlStyle` to `Style` adapter lives here.

Width rules: `display_width` is computed from East Asian Width + emoji presentation (UTS #51): `Wide`/`Fullwidth` = 2; emoji with VS16 or in ZWJ sequences = 2 per cluster; combining marks/ZWJ/VS = 0 (merged into the previous cluster); control characters are rendered as `^X`/U+FFFD replacement (width 1); ambiguous-width characters follow `ambiguous <- narrow|wide` (default narrow; CJK locales set wide). When the terminal reports mode 2027 the width table is bypassed in favour of the terminal's own clustering and `CellBuffer` uses the `Cell` with `skip`-aware cursor resync after each wide cluster.

## 3.3 Diff algorithm

`diff_to_ansi(prev)` walks rows; for each maximal run of changed cells it emits one `CUP` (`CSI row;col H`) or, when the next changed cell is on the same row and within 4 columns, a `CUF`/spaces-run if cheaper (cost model in bytes). SGR is emitted only on style change (RLE). Wide-cell continuation cells are skipped. Row-level scroll optimisation (`DECSTBM` + `SU`/`SD`) is used when >= 70% of rows equal the previous frame shifted by k lines (`scroll_optimize <- true` default) and the terminal is not in the legacy-console backend. The renderer never writes the bottom-right cell with autowrap enabled (avoids implicit scroll) -- `line_wrap_off` is set instead. `flush_diff` returns the number of cells written; zero-diff frames emit **zero bytes**.

---

# 4. SUB-CELL GRAPHICS, CHARTS & INLINE IMAGES (`tui::canvas`, `tui::chart`)

## 4.1 Sub-cell pixel graphics (`Braille` 2x4 & `Quadrant` 2x2 canvas)

```vetra
$enum: SubcellMarker { Braille, HalfBlock, Quadrant, Dot, Sextant, Octant }

$class: "TuiCanvas" {
    $fn:"new"(Rect bounds, f64 x_min, f64 x_max, f64 y_min, f64 y_max, SubcellMarker marker) -> TuiCanvas;
    $fn:"draw_point"(f64 x, f64 y, Color color) -> $void;
    $fn:"draw_line"(f64 x0, f64 y0, f64 x1, f64 y1, Color color) -> $void;
    $fn:"draw_rect"(f64 x, f64 y, f64 w, f64 h, Color color) -> $void;
    $fn:"draw_circle"(f64 cx, f64 cy, f64 radius, Color color) -> $void;
    $fn:"draw_polyline"(&$list[(f64, f64)] pts, Color color) -> $void;
    $fn:"draw_text"(f64 x, f64 y, str text, Style style) -> $void;      # label layer drawn after the pixel layer
    $fn:"layer"() -> $void;                                             # new draw layer (later layers overwrite)
    $fn:"render"(&mut CellBuffer buf) -> $void;
}
```

Resolution: `Braille` 2x4 dots per cell (U+2800..U+28FF), `Quadrant` 2x2 (U+2596..U+259F), `HalfBlock` 1x2 (U+2580/2584), `Sextant` 2x3 (Unicode 13 Symbols for Legacy Computing), `Octant` 2x4 (Unicode 16). Points within one cell share one foreground color (the last drawn); this is the inherent cell-color limit, not a bug. Lines use Bresenham in dot space; circles use the midpoint algorithm.

## 4.2 Charts

```vetra
$struct: Dataset { str name; $list[(f64, f64)] data; GraphType kind; Style style; SubcellMarker marker; }
$enum:   GraphType { Scatter, Line, Bar, Step }
$struct: Axis { str title; f64 min; f64 max; $list[str] labels; Style style; AxisScale scale; }
$enum:   AxisScale { Linear, Log10, Symlog }

$class: "Chart" {
    $fn:"new"($list[Dataset] datasets, Axis x, Axis y) -> Chart;
    $fn:"legend_position"(Option[LegendPosition] pos) -> Chart;
    $fn:"block"(Block b) -> Chart;
    $fn:"hidden_legend_constraints"((Constraint, Constraint) c) -> Chart;
    $fn:"render"(Rect area, &mut CellBuffer buf) -> $void;
}
$enum: LegendPosition { TopLeft, TopRight, BottomLeft, BottomRight, Top, Bottom, Left, Right }

$class: "BarChart" {
    $fn:"new"($list[(str, u64)] bars) -> BarChart;
    $fn:"bar_width"(u16 w) -> BarChart;
    $fn:"bar_gap"(u16 g) -> BarChart;
    $fn:"group"($list[BarGroup] groups) -> BarChart;
    $fn:"direction"(Direction d) -> BarChart;                  # Vertical | Horizontal
    $fn:"render"(Rect area, &mut CellBuffer buf) -> $void;
}
$struct: BarGroup { str label; $list[(str, u64)] bars; }
```

Auto-axis uses "nice" tick generation (Heckbert); log axes drop non-positive samples (counted in `Chart::dropped_points()`).

## 4.3 Inline images

`TerminalSession::send_inline_image` picks the best of `KittyImage` (chunked 4096-byte base64 payloads, `a=T,f=32,s=W,v=H`, placement by cell rect, `q=2` quiet, deletion on `Drop`), `Sixel` (palette quantised to 256 with median-cut, RLE, DECGRI) and `ITerm2` (OSC 1337 `File=`). Cells covered by an image are flagged `skip` so the text diff does not overdraw them; `None` returns `ErrImageProtocolUnsupported` and callers fall back to `TuiCanvas`. Images are rescaled to the cell pixel size (`TerminalSize.pixel_w / cols`).

---

# 5. LAYOUT SOLVER (`tui::layout`)

## 5.1 Linear constraint / split solver

```vetra
$enum: Constraint {
    Min(u16 cols_or_rows),
    Max(u16 cols_or_rows),
    Length(u16 exact),
    Percentage(u16 pct_0_to_100),
    Ratio(u32 num, u32 den),
    Fill(u16 weight)
}

$enum: Flex { Legacy, Start, End, Center, SpaceBetween, SpaceAround, SpaceEvenly }

$class: "Layout" {
    $fn:"horizontal"($list[Constraint] constraints) -> Layout;
    $fn:"vertical"($list[Constraint] constraints) -> Layout;
    $fn:"gap"(u16 gap_cells) -> Layout;
    $fn:"margin"(u16 margin_cells) -> Layout;
    $fn:"flex"(Flex mode) -> Layout;
    $fn:"split"(Rect area) -> $list[Rect];
    $fn:"split_with_spacers"(Rect area) -> ($list[Rect], $list[Rect]);
    $fn:"split_grid"($list[Constraint] rows, $list[Constraint] cols, Rect area) -> $list[$list[Rect]];
}
```

Solver: constraints are priority-ordered (strongest first): `Length` > `Min`/`Max` bounds > `Percentage`/`Ratio` > `Fill` (proportional share of remaining space, rounding remainder to the earliest `Fill`s) -- a Cassowary-style linear system of `N` variables solved by an `O(N)` water-filling pass because the constraint graph is a chain (no general simplex needed). Overdetermined layouts shrink the **last** flexible cells first; widths never go negative; the sum of cell widths + gaps equals `area` exactly (invariant tested with property tests).

---

# 6. WIDGET MODEL & WIDGET SUITE (`tui::widgets`)

## 6.1 Widget traits

```vetra
$trait: Widget {
    $fn:"render"(Rect area, &mut CellBuffer buf) -> $void;                    # COMPUTE
}

$trait: StatefulWidget[S] {
    $fn:"render"(Rect area, &mut CellBuffer buf, &mut S state) -> $void;     # COMPUTE; state owned by the app (selection, scroll offsets)
}
```

Widgets are immutable value objects rebuilt every frame (immediate mode); persistent UI state lives in explicit `*State` structs. A widget must not allocate per cell and must clip to `area` (a `render` outside `buf.area()` is clipped, never a panic).

## 6.2 Widget suite

```vetra
$enum: BorderType { Plain, Rounded, Double, Thick, QuadrantInside, None }
$enum: Borders { None, Top, Right, Bottom, Left, All }          # bitflags combine with `|`

$class: "Block" {
    $fn:"bordered"() -> Block;
    $fn:"title"(str title_text) -> Block;
    $fn:"title_alignment"(Alignment a) -> Block;
    $fn:"title_bottom"(str t) -> Block;
    $fn:"borders"(u8 mask) -> Block;
    $fn:"border_type"(BorderType kind) -> Block;
    $fn:"border_style"(Style s) -> Block;
    $fn:"padding"(u16 l, u16 r, u16 t, u16 b) -> Block;
    $fn:"inner_area"(Rect area) -> Rect;
    $fn:"render"(Rect area, &mut CellBuffer buf) -> $void;
}

$class: "Paragraph" {
    $fn:"new"(str text_or_ansi) -> Paragraph;
    $fn:"from_text"(Text t) -> Paragraph;
    $fn:"wrap"(bool word_wrap) -> Paragraph;
    $fn:"alignment"(Alignment a) -> Paragraph;
    $fn:"block"(Block b) -> Paragraph;
    $fn:"scroll"(u16 offset_y, u16 offset_x) -> Paragraph;
    $fn:"line_count"(u16 width) -> u32;
    $fn:"render"(Rect area, &mut CellBuffer buf) -> $void;
}

$struct: ListState  { Option[u32] selected; u32 offset; }
$struct: TableState {
    Option[u32] selected_row; Option[u16] selected_col; u32 offset;

    $fn:"select_next"(u32 len) -> $void;       # wraps at the end when `wrap` is set by the widget, else clamps
    $fn:"select_prev"(u32 len) -> $void;
    $fn:"select"(Option[u32] row) -> $void;
}

$class: "List" {
    $fn:"new"($list[Line] items) -> List;
    $fn:"highlight_style"(Style s) -> List;
    $fn:"highlight_symbol"(str sym) -> List;
    $fn:"direction"(Direction d) -> List;                     # TopToBottom | BottomToTop
    $fn:"scroll_padding"(u16 n) -> List;
    $fn:"block"(Block b) -> List;
    $fn:"render"(Rect area, &mut CellBuffer buf, &mut ListState st) -> $void;
}

$class: "Table" {
    $fn:"new"($list[str] headers, $list[$list[str]] rows, $list[Constraint] col_widths) -> Table;
    $fn:"highlight_row"(Option[u32] selected_idx, Style style) -> Table;
    $fn:"highlight_column"(Option[u16] selected_idx, Style style) -> Table;
    $fn:"column_spacing"(u16 n) -> Table;
    $fn:"footer"($list[str] cells) -> Table;
    $fn:"block"(Block b) -> Table;
    $fn:"render"(Rect area, &mut CellBuffer buf, &mut TableState st) -> $void;
}

$class: "Tabs" {
    $fn:"new"($list[Line] titles) -> Tabs;
    $fn:"select"(u32 idx) -> Tabs;
    $fn:"divider"(str d) -> Tabs;
    $fn:"render"(Rect area, &mut CellBuffer buf) -> $void;
}

$class: "TreeView" {
    $fn:"new"(str root_label) -> TreeView;
    $fn:"add_child"(u64 parent_id, str label) -> u64;
    $fn:"toggle_expand"(u64 node_id) -> $void;
    $fn:"expand_all"() -> $void;
    $fn:"selected"() -> Option[u64];
    $fn:"handle_key"(KeyEvent ev) -> bool;
    $fn:"render"(Rect area, &mut CellBuffer buf) -> $void;
}

$class: "Sparkline" {
    $fn:"new"($list[f64] samples) -> Sparkline;
    $fn:"style"(Style s) -> Sparkline;
    $fn:"max"(f64 v) -> Sparkline;
    $fn:"render"(Rect area, &mut CellBuffer buf) -> $void;
}

$class: "Gauge" {
    $fn:"new"(f64 ratio_0_to_1, str label) -> Gauge;
    $fn:"use_unicode"(bool u) -> Gauge;                       # eighth-block precision
    $fn:"render"(Rect area, &mut CellBuffer buf) -> $void;
}

$class: "LineGauge" {
    $fn:"new"(f64 ratio_0_to_1) -> LineGauge;
    $fn:"filled_style"(Style s) -> LineGauge;
    $fn:"render"(Rect area, &mut CellBuffer buf) -> $void;
}

$struct: ScrollbarState { u32 content_length; u32 position; u32 viewport_length; }

$class: "Scrollbar" {
    $fn:"vertical_right"() -> Scrollbar;
    $fn:"horizontal_bottom"() -> Scrollbar;
    $fn:"render"(Rect area, &mut CellBuffer buf, &mut ScrollbarState st) -> $void;
}

$class: "Calendar" {
    $fn:"month"(i32 year, u8 month, $map[u32, Style] day_styles) -> Calendar;       # day-of-month -> style
    $fn:"show_weekdays_header"(bool s) -> Calendar;
    $fn:"render"(Rect area, &mut CellBuffer buf) -> $void;
}

$class: "TextArea" {
    $fn:"new"() -> TextArea;
    $fn:"set_text"(str s) -> $void;
    $fn:"text"() -> str;
    $fn:"enable_syntax_highlight"(str language_id) -> $void;
    $fn:"handle_key"(KeyEvent ev) -> bool;
    $fn:"handle_paste"(str text) -> $void;
    $fn:"undo"() -> bool;
    $fn:"redo"() -> bool;
    $fn:"cursor"() -> (u32, u32);
    $fn:"set_selection"((u32, u32) from, (u32, u32) to) -> $void;
    $fn:"copy_selection"() -> Option[str];
    $fn:"render"(Rect area, &mut CellBuffer buf) -> $void;
}

$class: "CommandPalette" {
    $fn:"new"($list[str] command_names) -> CommandPalette;
    $fn:"set_query"(str fuzzy_query) -> $void;
    $fn:"ranked_matches"() -> $list[str];
    $fn:"render"(Rect area, &mut CellBuffer buf) -> $void;
}

$class: "Modal" {
    $fn:"new"(Widget content, (Constraint, Constraint) size) -> Modal;     # centered; dims the underlay with Style::dim
    $fn:"close_on_esc"(bool b) -> Modal;
    $fn:"render"(Rect area, &mut CellBuffer buf) -> $void;
}

$class: "SplitPane" {
    $fn:"horizontal"(f32 ratio) -> SplitPane;
    $fn:"vertical"(f32 ratio) -> SplitPane;
    $fn:"drag"(MouseEvent ev) -> bool;                          # mouse-resizable divider
    $fn:"areas"(Rect area) -> (Rect, Rect);
}

$class: "Toast" {
    $fn:"new"(str message, u64 ttl_ms, ToastLevel level) -> Toast;
    $fn:"render"(Rect area, &mut CellBuffer buf) -> $void;
}
$enum: ToastLevel { Info, Success, Warning, Error }

$class: "ScrollView" {
    $fn:"new"(u16 content_w, u16 content_h) -> ScrollView;
    $fn:"scroll_by"(i32 dx, i32 dy) -> $void;
    $fn:"render_widget"(Widget w, Rect area) -> $void;
    $fn:"render"(Rect area, &mut CellBuffer buf) -> $void;
}
```

Widget behaviour notes: `List`/`Table` keep the selected row within `scroll_padding` of the viewport edges; `Table` column widths use the same `Constraint` solver as `Layout` (`Min`/`Max` honoured); `TextArea` is a rope-backed editor (grapheme-aware cursor, word motion per UAX #29, undo coalescing within 500 ms of typing, bracketed-paste insertion as one undo step, `Ctrl+A/E/K/W/U/Y/Z` emacs defaults, rebindable through `KeymapTrie`); `CommandPalette` ranks with a fuzzy matcher (subsequence match with bonuses for word starts/consecutive characters, fzf-v2 style; `O(N * M)`); `Modal` captures focus until closed; `SplitPane` clamps the ratio to `[0.05, 0.95]`.

---

# 7. APPLICATION RUNTIME, FOCUS FSM & KEYMAPS (`tui::app`)

## 7.1 Event loop

```vetra
$trait: TuiModel[Msg] {
    $fn:"update"(TuiEvent ev) -> $list[Effect[Msg]];          # pure state transition; COMPUTE
    $fn:"view"(Rect area, &mut CellBuffer buf) -> $void;          # COMPUTE: draw the whole frame
}

$enum: Effect[Msg] { None, Quit, Redraw, Batch($list[Effect[Msg]]), After(u64 delay_ms, Msg msg), Every(u64 period_ms, Msg msg), Spawn($handle[Msg] task), CopyToClipboard(str text), SetTitle(str title), Suspend, ExecExternal(str command, $list[str] args) }

$class: "TuiApp" {
    $fn:"new"(TerminalSetup setup) -> TuiApp;
    $fn:"tick_rate"(u64 ms) -> TuiApp;                              # 0 = no ticks (event-driven only)
    $fn:"max_fps"(u32 fps) -> TuiApp;                               # default 60, frame coalescing
    $fn:"run"(TuiModel model) -> $handle[Result[TuiModel, TuiError]];   # ASYNC main loop; returns the final model
}
```

Loop: `await poll_event(timeout = min(next_timer, frame_budget))` -> `update` -> collect effects -> if the model changed or `Redraw` -> `view` into the back buffer -> `flush_diff(prev, next)` wrapped in a synchronized frame -> swap. Redraws are coalesced to `max_fps`; resize events are debounced one frame. `ExecExternal` suspends the session, runs the child (see [`std-process-library.md`](../systems/std-process-library.md)), then restores and forces a full redraw (like `git commit` opening `$EDITOR`).

## 7.2 Focus state machine (`$stmac`) & Vim-style `KeymapTrie`

```vetra
$struct: $state_tui_normal  { str active_pane_id; u32 focus_index; }
$struct: $state_tui_insert  { str editor_id; u32 cursor_line; u32 cursor_col; }
$struct: $state_tui_command { str cmd_buffer; }
$struct: $state_tui_palette { str fuzzy_query; u32 selected_match; }
$struct: $state_tui_modal   { str dialog_id; }

$stmac: ($name <- "tui_mode_fsm"; $model <- deterministic-finite-automaton) {
    $states: [
        $struct:$state_tui_normal, $struct:$state_tui_insert,
        $struct:$state_tui_command, $struct:$state_tui_palette,
        $struct:$state_tui_modal, $struct:$state_tui_visual_select
    ];
    $init: $struct:$state_tui_normal;
    $transition: (from: $state_tui_normal,  to: $state_tui_insert,  on: enter_insert);
    $transition: (from: $state_tui_normal,  to: $state_tui_command, on: enter_cmd);
    $transition: (from: $state_tui_normal,  to: $state_tui_palette, on: open_palette);
    $transition: (from: $state_tui_normal,  to: $state_tui_modal,   on: open_modal);
    $transition: (from: $state_tui_normal,  to: $state_tui_visual_select, on: enter_visual);
    $transition: (from: *,                 to: $state_tui_normal,  on: escape);
}

$class: "KeymapTrie" {
    $fn:"new"() -> KeymapTrie;
    $fn:"bind"(str chord_seq, str action_id) -> Result[$void, TuiError]; # e.g., "g g", "Ctrl+P", "<Space> f f"; ErrKeymapConflict on prefix clash
    $fn:"bind_in_mode"(str mode, str chord_seq, str action_id) -> Result[$void, TuiError];
    $fn:"unbind"(str chord_seq) -> bool;
    $fn:"feed"(KeyEvent key) -> Option[str];
    $fn:"pending"() -> $list[KeyEvent];                  # for a which-key popup
    $fn:"set_timeout"(u64 ms) -> $void;            # ambiguity timeout (default 1000 ms) for prefix-and-complete chords
    $fn:"completions"() -> $list[(str, str)];            # (next key, action or "...") under the current prefix
}
```

`feed` returns `Some(action)` on a complete chord, `None` while a prefix is pending or on no match (pending state is then reset). Numeric prefixes (`3 j`) are exposed through `count()`.

---

# 8. EMBEDDED VIRTUAL TERMINAL (`tui::vt`)

A pane that hosts another terminal program (tmux/zellij/VS Code terminal pattern).

```vetra
$class: "VtParser" {
    $fn:"new"(u16 cols, u16 rows) -> VtParser;
    $fn:"feed"(&$buf[u8] bytes) -> $void;                  # COMPUTE: DEC ANSI parser (Paul Williams VT500 state machine) -> screen model
    $fn:"screen"() -> &CellBuffer;
    $fn:"cursor"() -> (u16, u16);
    $fn:"scrollback"() -> &$list[Line];
    $fn:"resize"(u16 cols, u16 rows) -> $void;             # reflows scrollback (soft-wrap flags)
    $fn:"title"() -> Option[str];
}

$class: "VtPane" {
    $fn:"spawn"(str program, $list[str] args, u16 cols, u16 rows) -> $handle[Result[VtPane, TuiError]];    # ASYNC: forkpty / ConPTY CreatePseudoConsole
    $fn:"write_key"(KeyEvent ev) -> $handle[Result[$void, TuiError]];                         # encodes the key as the child expects (application cursor mode aware)
    $fn:"pump"() -> $handle[Result[u32, TuiError]];                                             # ASYNC: read child output into the parser
    $fn:"resize"(u16 cols, u16 rows) -> $handle[Result[$void, TuiError]];                     # TIOCSWINSZ / ResizePseudoConsole
    $fn:"render"(Rect area, &mut CellBuffer buf) -> $void;
    $fn:"exit_status"() -> Option[i32];
}
```

Supported control set: C0, `ESC` sequences, CSI (cursor motion, `ED/EL/ICH/DCH/IL/DL`, `SGR` incl. 38/48/58 `:`/`;` forms, `DECSET/DECRST` 1, 7, 25, 47/1047/1049, 1000-1006, 2004, 2026), OSC 0/2/4/8/10/11/52/133 (shell-integration prompt marks), DCS (swallowed unless sixel passthrough). Unsupported sequences are ignored by state-machine design, never aborting the stream.

---

# 9. RICH CONSOLE FOR LINE-ORIENTED OUTPUT (`tui::console`)

For CLIs that do not take over the screen (Python `rich`, `click.echo`/`colorama`, Rust `indicatif`/`console`/`dialoguer`, Java `JLine`/`picocli.Ansi`).

```vetra
$class: "Console" {
    $fn:"stdout"() -> Console;
    $fn:"stderr"() -> Console;
    $fn:"force_color"(Option[bool] on) -> Console;             # None = autodetect (tty + NO_COLOR/CLICOLOR_FORCE)
    $fn:"print"(&Text t) -> $handle[Result[$void, TuiError]];
    $fn:"println"(str markup) -> $handle[Result[$void, TuiError]];   # `[bold red]text[/]` markup
    $fn:"print_table"(&Table t, u16 width) -> $handle[Result[$void, TuiError]];
    $fn:"print_json"(str json) -> $handle[Result[$void, TuiError]];  # pretty + highlighted
    $fn:"rule"(str title) -> $handle[Result[$void, TuiError]];
    $fn:"width"() -> u16;                                       # terminal width or 80 when not a tty
}

$class: "ProgressBar" {
    $fn:"new"(u64 total, ProgressStyle style) -> ProgressBar;
    $fn:"inc"(u64 n) -> $void;                            # COMPUTE; redraw throttled to 20 Hz on a background routine
    $fn:"set_message"(str msg) -> $void;
    $fn:"finish"() -> $handle[Result[$void, TuiError]];
}
$struct: ProgressStyle { str template; $list[str] spinner_frames; u8 bar_width; bool show_eta; bool show_rate; }

$class: "MultiProgress" {
    $fn:"new"() -> MultiProgress;
    $fn:"add"(ProgressBar pb) -> u32;
}

$class: "Prompt" {
    $fn:"confirm"(str question, bool default) -> $handle[Result[bool, TuiError]];
    $fn:"input"(str question, Option[str] default) -> $handle[Result[str, TuiError]];
    $fn:"password"(str question) -> $handle[Result[str, TuiError]];             # echo off; returns zeroizing buffer semantics (see $std::crypto Zeroizing)
    $fn:"select"(str question, &$list[str] options) -> $handle[Result[u32, TuiError]];
    $fn:"multi_select"(str question, &$list[str] options) -> $handle[Result[$list[u32], TuiError]];
}
```

Not-a-tty behaviour: `Console` strips all escapes; `ProgressBar` prints one line per 5 s (or per `log_interval`) instead of redrawing; `Prompt` returns `ErrNotATty` unless a default is supplied and `non_interactive <- true` (so CI never hangs).

---

# 10. HEADLESS MOCK BACKEND & VISUAL SNAPSHOT TESTING (`tui::test`)

```vetra
$class: "MockTerminalBackend" {
    $fn:"new"(u16 cols, u16 rows) -> MockTerminalBackend;
    $fn:"buffer"() -> &mut CellBuffer;
    $fn:"to_plain_lines"() -> $list[str];
    $fn:"to_ansi_snapshot"() -> str;
    $fn:"to_html_snapshot"() -> str;                              # for CI artefacts
    $fn:"inject_key"(KeyEvent ev) -> $void;
    $fn:"inject_mouse"(MouseEvent ev) -> $void;
    $fn:"inject_paste"(str text) -> $void;
    $fn:"inject_resize"(u16 cols, u16 rows) -> $void;
    $fn:"advance_time"(u64 ms) -> $void;                    # drives Tick/After/Every deterministically (virtual clock)
    $fn:"assert_tui_snapshot"(str golden_txt_path) -> Result[$void, TuiError];   # ErrSnapshotMismatch with a unified diff
}

$test: "tui_layout_split_and_snapshot" {
    $var: MockTerminalBackend mock <- MockTerminalBackend::new(40u, 10u);
    $var: $list[Rect] cols <- Layout::horizontal([Constraint::Percentage(50), Constraint::Fill(1)]).split(mock.buffer().area());
    Block::bordered().title("Left").render(cols[0], mock.buffer());
    Gauge::new(0.75, "75%").render(cols[1].inner(1u, 1u), mock.buffer());
    assert_true(mock.to_plain_lines()[0].contains("Left"));
}
```

Snapshot update workflow: `VETRA_UPDATE_SNAPSHOTS=1` rewrites golden files (cli test runner); mismatches report the first differing cell with its style delta. Snapshot files are plain UTF-8 text with an optional `.style` sidecar encoding attributes per run.

---

# 11. VISUAL SELECTION MODE STATE & UNIFIED `$export` MANIFEST

```vetra
$struct: $state_tui_visual_select {
    u32 anchor_line;
    u32 anchor_col;
    bool block_wise_rectangular;
}

$export: {
    TerminalSize, InlineGraphicsProtocol, ColorDepth, TerminalCapabilities, TerminalSetup, CursorStyle,
    TerminalSession, TuiBackend, InputParser,
    KeyModifier, KeyCode, KeyEvent, MouseKind, MouseButton, MouseEvent,
    TuiEvent, Color, Style, Cell, Rect, CellBuffer, Span, Line, Text, Alignment, TextOps, WrapMode,
    SubcellMarker, TuiCanvas, Dataset, GraphType, Axis, AxisScale, Chart, LegendPosition, BarChart, BarGroup,
    Constraint, Flex, Layout, Widget, StatefulWidget, KeymapTrie, BorderType, Borders, Block,
    Paragraph, List, ListState, Table, TableState, Tabs, TreeView, Sparkline, Gauge, LineGauge,
    Scrollbar, ScrollbarState, Calendar, TextArea, CommandPalette, Modal, SplitPane, Toast, ToastLevel, ScrollView,
    TuiModel, Effect, TuiApp, VtParser, VtPane,
    Console, ProgressBar, ProgressStyle, MultiProgress, Prompt,
    MockTerminalBackend, tui_mode_fsm,
    $state_tui_normal, $state_tui_insert, $state_tui_command,
    $state_tui_palette, $state_tui_modal, $state_tui_visual_select
};
```

---

# 12. TYPED ERROR MODEL & EDGE CASES (`$std::devtools::tui`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `TuiError` -> `@error_band("E10620..E10639")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E10620..E10639")
$enum: TuiError {
    ErrNotATty                  <- 10620, # Stdin/stdout is not an interactive terminal
    ErrRawModeFailed(str)       <- 10621, # termios / ConPTY SetConsoleMode failed
    ErrIoWriteFailed            <- 10622,
    ErrImageProtocolUnsupported <- 10623,
    ErrSnapshotMismatch(str)    <- 10624, # MockTerminalBackend golden diff failed
    ErrPasteTooLarge(u64)       <- 10625, # bracketed paste exceeded max_paste_bytes
    ErrKeymapConflict(str)      <- 10626, # chord is a prefix of / prefixed by an existing binding
    ErrCapabilityProbeTimeout   <- 10627, # terminal never answered DA1 (non-fatal; caps = environment guess)
    ErrPtySpawnFailed(str)      <- 10628, # VtPane forkpty / CreatePseudoConsole failed
    ErrTerminalTooSmall(TerminalSize) <- 10629, # below app minimum (cols, rows)
    ErrInvalidChord(str)        <- 10630, # unparsable chord spec
    ErrInputEof                 <- 10631, # tty closed (hangup)
    ErrClipboardDenied          <- 10632, # OSC 52 blocked by the terminal
    ErrInvalidMarkup(str)       <- 10633, # Console markup `[bold` unterminated
    ErrPromptAborted            <- 10634  # Ctrl+C / Esc in a Prompt
}

$fn:"tui_error_message"(TuiError err) -> str;
```

Codes `10635..10639` (5) remain free. `ErrCapabilityProbeTimeout` is returned only from `probe_capabilities`; `enter_raw` swallows it and uses the environment-derived capabilities.

**Edge cases**:
- `CellBuffer.set_string` checks `display_width` (`wcwidth`) of every UAX #29 grapheme cluster: if a 2-column CJK/emoji character would straddle the right edge of `Rect` or overwrite half of an existing wide char, it cleanly replaces the orphaned cell with a space rather than corrupting terminal cursor alignment.
- `TerminalSession.restore()` runs unconditionally on `Drop` (including panic unwind) to exit Alternate Screen (`CSI ?1049l`), disable SGR mouse (`CSI ?1006l`), disable bracketed paste (`CSI ?2004l`), pop kitty flags (`CSI < u`), show cursor, re-enable autowrap and restore original `termios`/ConPTY flags. Calling it twice is idempotent.
- `TerminalSession.flush_diff` wraps updates in `CSI ?2026h` ... `CSI ?2026l` (Synchronized Output) when supported, eliminating tearing and flicker on 60-120 Hz redraws.
- Resize during a frame: the new size is read at the start of the next `view`; the previous buffer is resized with all cells marked dirty (full repaint).
- A 0x0 or 1xN terminal (SSH during resize) renders nothing and keeps the session alive (`ErrTerminalTooSmall` only when the app declares `min_size`).
- Mouse coordinates are 1-based on the wire and 0-based in `MouseEvent`; coordinates > 223 require SGR (1006) -- the legacy X10 encoding is not supported.
- Unrecognised kitty flags from a terminal that ignores `CSI > flags u` are detected by the `CSI ? u` reply; absence leaves `kitty_keyboard_protocol = false` and `Ctrl+I` is then indistinguishable from `Tab` (documented limitation, same as crossterm).
- Interleaving: while a `TerminalSession` owns the tty, direct writes to stdout from other routines corrupt the display; use `TuiApp::log(str)` which queues text into a scrolling `Paragraph`, or redirect logs to a file (`$std::log` sink).

---

# 13. THREAD-SAFETY, OWNERSHIP & COMPLEXITY SUMMARY

| Type | Send | Sync | Ownership | Time Complexity |
| :--- | :-: | :-: | :--- | :--- |
| `TerminalSession` | yes | no | Owns raw TTY handle (`Drop` restores) | `O(C)` diff flush (`C` changed cells) |
| `CellBuffer` | yes | no | Owns `cols * rows` `Cell` vec | `O(W * H)` diff; `O(1)` swap |
| `Layout` | yes | yes | Stateless constraint solver | `O(N)` linear water-filling split |
| `KeymapTrie` | yes | no | Owns chord prefix trie | `O(1)` per key feed |
| `InputParser` | yes | no | Owns partial-sequence buffer (bounded) | `O(n)` bytes |
| `TextArea` | yes | no | Owns rope + undo stack | `O(log n)` edit, `O(h)` render (`h` visible rows) |
| `TuiApp` | yes | no | Owns session + model | per frame `O(W * H)` |
| `VtParser` | yes | no | Owns screen + scrollback (bounded, default 10 000 lines) | `O(n)` bytes |
| `MockTerminalBackend` | yes | no | Owns virtual `CellBuffer` | `O(W * H)` snapshot |

Memory: `CellBuffer` and scrollback are `$vmem.$tier2_dram`; hot diff rows may live in `$tier0_cache`-resident scratch; there is no GPU involvement (terminal output is byte-oriented). Static widget state is `Send`; widgets themselves are value types.

---

# 14. EQUIVALENT FEATURES IN OTHER STANDARD LIBRARIES

| Capability | C / C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| TUI Diff Grid + Widgets | `ncurses` / `FTXUI` | `textual` / `rich` | `ratatui` + `crossterm` | `lanterna` | `TerminalSession`, `CellBuffer`, `Layout` |
| Kitty `CSI u` + Sync 2026 | `notcurses` | `textual` | `crossterm` / `termwiz` | none | `TerminalCapabilities`, `begin_sync_frame` |
| Braille / Quadrant Canvas | `notcurses` | `drawille` | `ratatui::widgets::Canvas` | none | `TuiCanvas` |
| Elm-style app loop | `FTXUI` Component | `textual` App | `ratatui` + `tui-realm` / Bubble-Tea-like crates | none | `TuiModel`, `TuiApp`, `Effect` |
| Text editor widget | `ncurses` forms | `prompt_toolkit` | `tui-textarea` | `lanterna` TextBox | `TextArea` |
| Terminal-in-terminal | `libvterm`, `tmux` | `pyte` | `vt100`, `tui-term`, `alacritty_terminal` | `pty4j` | `VtParser`, `VtPane` |
| Inline images | `notcurses` (sixel/kitty) | `textual-image` | `ratatui-image` | none | `send_inline_image` |
| Rich output | `fmt` + ANSI | `rich` | `console`, `indicatif`, `owo-colors` | `picocli.Ansi`, `jansi` | `Console`, `ProgressBar`, `Prompt` |
| Prompts | `readline`, `linenoise` | `prompt_toolkit`, `questionary` | `dialoguer`, `inquire` | `JLine` | `Prompt` |
| Key parsing | `terminfo` | `readchar` | `crossterm::event` | `JLine KeyMap` | `InputParser`, `KeymapTrie` |
| Not provided | `curses` window/panel/`form`/`menu` C APIs, `terminfo` capability DB lookup for every escape (modern sequences are emitted directly) | `curses` module, Textual CSS (styling is `Style`/`Layout` code) | `termion` raw tty type | AWT `Console` blocking `readLine` | -- |

Migration notes: `ratatui::Terminal::draw(|f| ...)` -> `TuiApp::run` + `TuiModel::view`; `crossterm::event::poll/read` -> `await poll_event`; `Frame::render_stateful_widget` -> `StatefulWidget::render` with an app-owned state; `curses.wrapper(main)` -> `TerminalSession::enter_raw` + RAII; `rich.print("[b]x[/b]")` -> `Console::println("[bold]x[/]")`; `Layout::default().constraints(...)` -> `Layout::vertical(...)`.

---

# 15. PERFORMANCE & PLATFORM NOTES

- **Zero-Flicker Diffing**: `CellBuffer.diff_to_ansi` emits SGR attributes only when `Style` changes from the previous cell (RLE SGR compression) and skips identical cells between `prev` and `next`, keeping typical frame payloads `< 2 KiB` even on `200x60` terminals.
- **Windows ConPTY**: `TerminalSession.enter_raw` enables `ENABLE_VIRTUAL_TERMINAL_INPUT` and `ENABLE_VIRTUAL_TERMINAL_PROCESSING` and reads `WINDOW_BUFFER_SIZE_EVENT` natively.
- **Output batching**: one `write` per frame (frame bytes assembled in a reusable `$buf[u8]`); output is never split between a CSI introducer and its final byte; with `TCP`/SSH backends frames are additionally capped at 8 KiB per write so `Ctrl+C` stays responsive.
- **Width table**: UAX #11/#51 two-stage lookup table (`~8 KiB`), `O(1)` per code point; ASCII fast path skips the table and the grapheme segmenter entirely (`[0x20, 0x7E]` runs are width = byte count).
- **SIMD**: the ASCII/UTF-8 validation and the cell-equality scan in the diff use the portable vectors of [`std-simd-library.md`](../systems/std-simd-library.md) (SSE2/AVX2 on x86-64, NEON on ARM64), scalar fallback otherwise; identical output on all targets.
- **Platform matrix**: Linux (xterm-compatible, kitty, WezTerm, foot, Alacritty, GNOME VTE), macOS (Terminal.app lacks 2026/kitty/truecolor-fallback to 256, iTerm2, Ghostty), Windows (Windows Terminal full support; legacy conhost degraded), tmux/screen (pass-through rules above), Linux VT console (`TERM=linux`: 16 colors, no mouse via SGR, `Ansi16`).

---

# 16. TESTING & BENCHMARK GUIDANCE

- Drive all widget, layout, and `tui_mode_fsm` tests headlessly via `MockTerminalBackend` with `assert_tui_snapshot`, testing narrow (`40x12`), wide (`160x48`), and CJK/ZWJ-emoji truncation cases.
- Benchmark `CellBuffer.diff_to_ansi` throughput (frames/s) on a `200x60` grid with 10% and 100% dirty cells.
- Fuzz `InputParser::feed` and `VtParser::feed` with arbitrary byte streams (no panic, bounded memory, final state returns to Ground after `reset`).
- Property tests: `Layout::split` sums to `area` exactly; `Rect::intersect` is commutative; `TextOps::truncate(line, w)` has width `<= w` and never splits a cluster.

```vetra
$test: "tui_input_parser_kitty_ctrl_a_release" {
    $var: InputParser p <- InputParser::new(true);
    $var: $list[TuiEvent] evs <- p.feed(b"\x1b[97;5:3u");
    assert_eq(evs.len(), 1u);
    $match (evs[0]) {
        TuiEvent::Key(k) => { assert_true(k.is_release); assert_eq(k.code, KeyCode::Char('a')); },
        _                => { assert_true($false); }
    }
}

$test: "tui_wide_char_edge_truncation" {
    $var: MockTerminalBackend mock <- MockTerminalBackend::new(5u, 1u);
    mock.buffer().set_string(4u, 0u, "漢", Style::default());       # width 2 does not fit in the last column
    assert_eq(mock.to_plain_lines()[0], "     ");                    # replaced by a space, no half cell
}

$bench: "tui_diff_200x60_10pct_dirty" {
    $var: CellBuffer a <- CellBuffer::new(TerminalSize { cols: 200u16, rows: 60u16, pixel_w: 0u16, pixel_h: 0u16 });
    $var: CellBuffer b <- a.clone_with_dirty_fraction(0.10);
    bench_iter(|| { b.diff_to_ansi(&a) });                           # target: < 25 us on one core
}
```

---

# 17. WORKED EXAMPLES

## 17.1 A complete two-pane app with a table, a log gauge and a command palette

```vetra
$enum: Msg { Noop, Loaded($list[$list[str]] rows) }

$struct: AppModel {
    $list[$list[str]] rows;
    TableState table_state;
    f64 progress;
    Option[CommandPalette] palette;
    bool quit;
}

$impl: TuiModel for AppModel {
    $fn:"update"(TuiEvent ev) -> $list[Effect[Msg]] {
        $match (ev) {
            TuiEvent::Key(k) => {
                $if (k.matches("q") && $cslf.palette.is_none()) { $ret [Effect::Quit]; }
                $if (k.matches("Ctrl+P")) { $cslf.palette <- Some(CommandPalette::new(["open", "quit", "reload"])); }
                $if (k.matches("Down") || k.matches("j")) { $cslf.table_state.select_next($cslf.rows.len()); }
                $ret [Effect::Redraw];
            },
            TuiEvent::Tick => { $cslf.progress <- ($cslf.progress + 0.01).min(1.0); $ret [Effect::Redraw]; },
            _ => { $ret []; }
        }
    }

    $fn:"view"(Rect area, &mut CellBuffer buf) -> $void {
        $var: $list[Rect] panes <- Layout::vertical([Constraint::Fill(1), Constraint::Length(3)]).split(area);
        Table::new(["name", "state"], $cslf.rows.clone(), [Constraint::Percentage(60), Constraint::Fill(1)])
            .block(Block::bordered().title("services"))
            .highlight_row($cslf.table_state.selected_row, Style::default().reversed())
            .render(panes[0], buf, &mut $cslf.table_state.clone());
        Gauge::new($cslf.progress, "sync").render(panes[1], buf);
        $if ($cslf.palette.is_some()) {
            $cslf.palette.unwrap().render(area.centered(60u16, 10u16), buf);
        }
    }
}

$fn:"main"() -> $handle[Result[$void, TuiError]] {
    $var: AppModel m <- AppModel { rows: [["db", "up"], ["cache", "up"]], table_state: TableState::default(), progress: 0.0, palette: None, quit: $false };
    await TuiApp::new(TerminalSetup { mouse: $true, .. }).tick_rate(100u64).run(m)?;
    $ret Ok(());
}
```

## 17.2 Line-oriented CLI: progress, table and confirmation

```vetra
$fn:"report"($list[Row] rows) -> $handle[Result[$void, TuiError]] {
    $var: Console c <- Console::stdout();
    await c.rule("Build report");
    $var: ProgressBar pb <- ProgressBar::new(rows.len() as u64, ProgressStyle::default_bar());
    $for (r in rows) { process(r); pb.inc(1u64); }
    await pb.finish();
    await c.print_table(&to_table(&rows), c.width());
    $if (await Prompt::confirm("Publish?", $false)?) { await publish(); }
    $ret Ok(());
}
```

---

# 18. ADDENDUM EXPORT DECLARATIONS ($export)

> **Convention (`GAP-EXPORT-002`)**: Additive `$export: { ... }` blocks per module are normatively permitted under [`imports-and-exports.md`](../../conventions/imports-and-exports.md); duplicate symbol exports trigger `ERR_MOD_501`.

```vetra
$export: {
    $enum: { TuiError };
    $fn: { tui_error_message }
}
```

> **PENDING CONVENTION (R2-G1-04)**: bitflag combination of enum members with `|` (used by `Borders`, `KeyModifier` masks and `Block::borders(u8 mask)`); Rust `bitflags!`, C `enum` + `|`, C++ `std::bitset`/scoped-enum operators, Java `EnumSet`, Python `enum.Flag`. Proposed: an `$enum` with `@bitflags` attribute generating `|`, `&`, `contains`; until defined, masks are plain `u8`/`u16` integers as in `Style.modifier_bits`.
>
> **PENDING CONVENTION (R2-G1-05)**: generic traits with type parameters (`TuiModel[Msg]`, `StatefulWidget[S]`) and `$impl: Trait for Type` blocks use the `[T]` generics notation of the conventions; `Effect[Msg]` enum generics follow the same notation (struct-and-classes doc Section on `$impl`).

---

# 19. ADDENDUM: Python `curses` PUBLIC NAMES AND COMPATIBILITY LAYER (add-only)

`$std::devtools::tui::curses` is a thin compatibility facade over the existing `TerminalSession`, `CellBuffer` and widgets; every function is `COMPUTE` on the cell buffer except those that read input or flush (`ASYNC`, through the backend of section 1). Errors map to `TuiError` (section 12) kind `Curses`. Restrictions: functions that need a real terminal return `ERR_TUI_NO_TERMINAL` on the headless backend.

## 19.1 Functions

| Python | Vetra signature | Notes |
| :--- | :--- | :--- |
| `initscr()` | `curses_initscr() -> Result[CursesWindow, TuiError]` | enters raw alternate screen; returns the root window |
| `endwin()`, `isendwin()` | `curses_endwin() -> Result[void, TuiError]`, `curses_isendwin() -> bool` | |
| `wrapper(func)` | `curses_wrapper[T](Fn(&mut CursesWindow) -> T func) -> Result[T, TuiError]` | guarantees restore even on error |
| `newwin(nlines, ncols, begin_y, begin_x)` | `curses_newwin(uint32 nlines, uint32 ncols, uint32 begin_y, uint32 begin_x) -> Result[CursesWindow, TuiError]` | |
| `newpad(nlines, ncols)` | `curses_newpad(uint32 nlines, uint32 ncols) -> CursesPad` | |
| `curs_set(visibility)` | `curses_curs_set(CursorVisibility v) -> Result[CursorVisibility, TuiError]` | `Invisible`, `Normal`, `VeryVisible` |
| `cbreak`, `nocbreak`, `raw`, `noraw`, `echo`, `noecho`, `nl`, `nonl` | `curses_cbreak(bool on)` and the same pattern for `raw`, `echo`, `nl` | one boolean function per pair |
| `halfdelay(tenths)` | `curses_halfdelay(uint8 tenths)` | |
| `start_color`, `has_colors`, `can_change_color`, `use_default_colors`, `COLORS`, `COLOR_PAIRS` | `curses_start_color()`, `curses_has_colors() -> bool`, `curses_can_change_color() -> bool`, `curses_use_default_colors()`, `curses_colors() -> uint32`, `curses_color_pairs() -> uint32` | |
| `init_color`, `color_content`, `init_pair`, `pair_content`, `color_pair`, `pair_number` | `curses_init_color(uint16 n, uint16 r, uint16 g, uint16 b)`, `curses_color_content(uint16 n) -> (uint16, uint16, uint16)`, `curses_init_pair(uint16 n, int16 fg, int16 bg)`, `curses_pair_content(uint16 n) -> (int16, int16)`, `curses_color_pair(uint16 n) -> uint32`, `curses_pair_number(uint32 attr) -> uint16` | components 0..1000 integers |
| `beep`, `flash` | `curses_beep()`, `curses_flash()` | |
| `napms(ms)`, `delay_output(ms)` | `curses_napms(uint32 ms)` | ASYNC sleep |
| `doupdate`, `flushinp`, `typeahead`, `ungetch`, `unget_wch`, `ungetmouse`, `getmouse`, `mousemask`, `mouseinterval`, `has_key`, `keyname`, `unctrl`, `killchar`, `erasechar`, `get_escdelay`, `set_escdelay`, `get_tabsize`, `set_tabsize`, `getsyx`, `setsyx`, `getwin`, `putp`, `resizeterm`, `resize_term`, `is_term_resized`, `update_lines_cols`, `use_env`, `termname`, `termattrs`, `longname`, `baudrate`, `has_ic`, `has_il`, `intrflush`, `meta`, `noqiflush`, `qiflush`, `reset_prog_mode`, `reset_shell_mode`, `def_prog_mode`, `def_shell_mode`, `setupterm`, `tigetflag`, `tigetnum`, `tigetstr`, `tparm`, `filter`, `ncurses_version`, `version`, `LINES`, `COLS` | prefix `curses_` with the same word and Vetra types (`curses_getmouse() -> Result[MouseEvent, TuiError]`, `curses_keyname(uint32 k) -> str`, `curses_unctrl(uint32 ch) -> str`, `curses_termname() -> str`, `curses_tigetstr(str cap) -> Option[str]`, `curses_tparm(&[uint8] fmt, &[int64] args) -> Vec[uint8]`, `curses_lines() -> uint32`, `curses_cols() -> uint32`) | terminfo capabilities come from the backend capability table (section 1) |
| `error` | `TuiErrorKind::Curses` | |

## 19.2 Constants

| Python | Vetra | Notes |
| :--- | :--- | :--- |
| `COLOR_BLACK`, `COLOR_RED`, `COLOR_GREEN`, `COLOR_YELLOW`, `COLOR_BLUE`, `COLOR_MAGENTA`, `COLOR_CYAN`, `COLOR_WHITE` | `$const CURSES_COLOR_BLACK ... CURSES_COLOR_WHITE: int16` | 0 to 7 |
| `A_NORMAL`, `A_STANDOUT`, `A_UNDERLINE`, `A_REVERSE`, `A_BLINK`, `A_DIM`, `A_BOLD`, `A_ALTCHARSET`, `A_INVIS`, `A_PROTECT`, `A_ITALIC`, `A_CHARTEXT`, `A_COLOR`, `A_HORIZONTAL`, `A_LEFT`, `A_LOW`, `A_RIGHT`, `A_TOP`, `A_VERTICAL` | `$const CURSES_A_*: uint32` | mapped onto `CellAttrs` bits |
| `KEY_*` (`KEY_UP`, `KEY_DOWN`, `KEY_LEFT`, `KEY_RIGHT`, `KEY_HOME`, `KEY_END`, `KEY_NPAGE`, `KEY_PPAGE`, `KEY_BACKSPACE`, `KEY_DC`, `KEY_IC`, `KEY_ENTER`, `KEY_RESIZE`, `KEY_MOUSE`, `KEY_F0`..., `KEY_BTAB`, `KEY_MIN`, `KEY_MAX` and the rest of the ncurses set) | `$const CURSES_KEY_*: uint32` and `curses_key_f(uint8 n) -> uint32` for function keys | translated from `Key` events of section 2 |
| `BUTTON1_PRESSED`, `BUTTON1_RELEASED`, `BUTTON1_CLICKED`, `BUTTON1_DOUBLE_CLICKED`, `BUTTON1_TRIPLE_CLICKED` (buttons 1 to 5), `BUTTON_SHIFT`, `BUTTON_CTRL`, `BUTTON_ALT`, `ALL_MOUSE_EVENTS`, `REPORT_MOUSE_POSITION` | `$const CURSES_BUTTON_*: uint64` | |
| `ACS_*` line-drawing (`ACS_ULCORNER`, `ACS_LLCORNER`, `ACS_URCORNER`, `ACS_LRCORNER`, `ACS_LTEE`, `ACS_RTEE`, `ACS_BTEE`, `ACS_TTEE`, `ACS_HLINE`, `ACS_VLINE`, `ACS_PLUS`, `ACS_S1`, `ACS_S3`, `ACS_S7`, `ACS_S9`, `ACS_DIAMOND`, `ACS_CKBOARD`, `ACS_DEGREE`, `ACS_PLMINUS`, `ACS_BULLET`, `ACS_LARROW`, `ACS_RARROW`, `ACS_DARROW`, `ACS_UARROW`, `ACS_BOARD`, `ACS_LANTERN`, `ACS_BLOCK`, `ACS_LEQUAL`, `ACS_GEQUAL`, `ACS_PI`, `ACS_NEQUAL`, `ACS_STERLING`, `ACS_BSSB`, `ACS_SSBB`, `ACS_BBSS`, `ACS_SBBS`, `ACS_SBSS`, `ACS_SSSB`, `ACS_SSBS`, `ACS_BSSS`, `ACS_BSBS`, `ACS_SBSB`, `ACS_SSSS`) | `$const CURSES_ACS_*: uint32` (Unicode box glyph code points; ASCII fallback when the backend lacks them) | |
| `OK`, `ERR` | `Result` Ok/Err | not exposed as integers |
| `__version__`, `ncurses_version` | `$const CURSES_VERSION: str` | |

## 19.3 Class `CursesWindow`

```vetra
$cls: ($name <- "CursesWindow") {           # window object of newwin / subwin / derwin / initscr
    $method: "addch"(uint32 ch, uint32 attr);   $method: "addch_at"(uint32 y, uint32 x, uint32 ch, uint32 attr);
    $method: "addstr"(str s, uint32 attr);      $method: "addstr_at"(uint32 y, uint32 x, str s, uint32 attr);   $method: "addnstr"(str s, uint64 n, uint32 attr);
    $method: "insch"(uint32 ch, uint32 attr);   $method: "insstr"(str s, uint32 attr);   $method: "insnstr"(str s, uint64 n, uint32 attr);   $method: "insdelln"(int32 nlines);   $method: "insertln"();   $method: "deleteln"();   $method: "delch"();
    $method: "attron"(uint32 a);  $method: "attroff"(uint32 a);  $method: "attrset"(uint32 a);  $method: "attr_get"() -> (uint32, uint16);  $method: "color_set"(uint16 pair);  $method: "chgat"(int32 n, uint32 attr);
    $method: "bkgd"(uint32 ch, uint32 attr);  $method: "bkgdset"(uint32 ch, uint32 attr);  $method: "getbkgd"() -> uint32;
    $method: "border"(&[uint32; 8] chars);   $method: "box"(uint32 vertch, uint32 horch);   $method: "hline"(uint32 ch, uint32 n);   $method: "vline"(uint32 ch, uint32 n);
    $method: "clear"();  $method: "erase"();  $method: "clrtobot"();  $method: "clrtoeol"();  $method: "clearok"(bool on);
    $method: "refresh"() -> Result[void, TuiError];  $method: "noutrefresh"();  $method: "redrawwin"();  $method: "redrawln"(uint32 beg, uint32 n);
    $method: "touchwin"();  $method: "untouchwin"();  $method: "touchline"(uint32 start, uint32 count, bool changed);  $method: "is_linetouched"(uint32 line) -> bool;  $method: "is_wintouched"() -> bool;
    $method: "getch"() -> Result[int64, TuiError];  $method: "get_wch"() -> Result[CursesKey, TuiError];  $method: "getkey"() -> Result[str, TuiError];   # ASYNC unless nodelay
    $method: "getstr"(uint64 n) -> Result[Vec[uint8], TuiError];   $method: "inch"() -> uint32;   $method: "instr"(uint64 n) -> Vec[uint8];   $method: "in_wch"() -> CursesCell;
    $method: "getyx"() -> (uint32, uint32);  $method: "getbegyx"() -> (uint32, uint32);  $method: "getmaxyx"() -> (uint32, uint32);  $method: "getparyx"() -> (int32, int32);
    $method: "move"(uint32 y, uint32 x) -> Result[void, TuiError];  $method: "mvwin"(uint32 y, uint32 x) -> Result[void, TuiError];  $method: "mvderwin"(uint32 y, uint32 x);  $method: "resize"(uint32 nlines, uint32 ncols);
    $method: "subwin"(uint32 nlines, uint32 ncols, uint32 y, uint32 x) -> CursesWindow;   $method: "derwin"(uint32 nlines, uint32 ncols, uint32 y, uint32 x) -> CursesWindow;
    $method: "keypad"(bool on);  $method: "nodelay"(bool on);  $method: "notimeout"(bool on);  $method: "timeout"(int32 ms);  $method: "idlok"(bool on);  $method: "idcok"(bool on);  $method: "immedok"(bool on);  $method: "leaveok"(bool on);  $method: "scrollok"(bool on);  $method: "setscrreg"(uint32 top, uint32 bottom);  $method: "syncok"(bool on);  $method: "scroll"(int32 lines);
    $method: "overlay"(&CursesWindow dst, Option[CopyRegion] r);  $method: "overwrite"(&CursesWindow dst, Option[CopyRegion] r);  $method: "copywin"(&CursesWindow dst, CopyRegion r, bool overlay);
    $method: "putwin"[W: Writer](W out) -> Result[void, TuiError];  $method: "enclose"(uint32 y, uint32 x) -> bool;  $method: "encoding"() -> str;  $method: "cursyncup"();  $method: "syncup"();  $method: "syncdown"();  $method: "is_pad"() -> bool;
    $method: "delwin"();
}
$cls: ($name <- "CursesPad") {              # pad: window plus refresh with source rectangle
    $method: "refresh_pad"(uint32 pminrow, uint32 pmincol, uint32 sminrow, uint32 smincol, uint32 smaxrow, uint32 smaxcol) -> Result[void, TuiError];
    $method: "noutrefresh_pad"(uint32 pminrow, uint32 pmincol, uint32 sminrow, uint32 smincol, uint32 smaxrow, uint32 smaxcol);
    # all CursesWindow methods
}
```

## 19.4 `curses.panel`, `curses.textpad`, `curses.ascii`, `curses.has_key`

| Python | Vetra | Notes |
| :--- | :--- | :--- |
| `panel.new_panel(win)` | `curses_new_panel(&CursesWindow w) -> CursesPanel` | |
| `panel.bottom_panel`, `top_panel`, `update_panels`, `error` | `curses_bottom_panel() -> Option[CursesPanel]`, `curses_top_panel() -> Option[CursesPanel]`, `curses_update_panels()` | |
| `Panel` methods | `CursesPanel { above(), below(), bottom(), top(), hidden() -> bool, hide(), show(), move(y, x), replace(&CursesWindow), set_userptr(Any), userptr(), window() -> &CursesWindow }` | z-order stack over the cell buffer |
| `textpad.Textbox(win, insert_mode)` | `CursesTextbox { new(&mut CursesWindow w, bool insert_mode), edit(Option[Fn(uint32) -> uint32] validate) -> Result[str, TuiError], do_command(uint32 ch) -> bool, gather() -> str, stripspaces: bool }` | Emacs-like keys |
| `textpad.rectangle(win, uly, ulx, lry, lrx)` | `curses_rectangle(&mut CursesWindow w, uint32 uly, uint32 ulx, uint32 lry, uint32 lrx)` | |
| `ascii.NUL`, `SOH` ... `US`, `SP`, `DEL`, `ESC` and controlnames | `$const ASCII_NUL ... ASCII_DEL: uint8`; `$const ASCII_CONTROL_NAMES: &[str; 33]` | |
| `ascii.isalnum`, `isalpha`, `isascii`, `isblank`, `iscntrl`, `isdigit`, `isgraph`, `islower`, `isprint`, `ispunct`, `isspace`, `isupper`, `isxdigit`, `isctrl`, `ismeta` | `ascii_is_alnum(uint32 c) -> bool` and the same word set | |
| `ascii.ascii`, `ctrl`, `alt`, `unctrl` | `ascii_to_ascii(uint32 c) -> uint32`, `ascii_ctrl(uint32 c) -> uint32`, `ascii_alt(uint32 c) -> uint32`, `ascii_unctrl(uint32 c) -> str` | |
| `has_key.has_key(ch)` | `curses_has_key(uint32 ch) -> bool` | backend capability table |

## 19.5 Decisions and tests

| Item | Decision |
| :--- | :--- |
| Wide-character functions (`get_wch`, `unget_wch`, `in_wch`, `add_wch`) | provided; `CursesCell` carries a grapheme cluster, width from `text_locale` |
| Missing terminal | `curses_initscr` fails with `ERR_TUI_NO_TERMINAL`; tests use the headless mock backend |
| Windows | `PDCurses`-like behaviour through the console backend; `curses_setupterm`/`tigetstr` return `None` |
| Unicode `ACS_*` fallback | ASCII when the backend capability table lacks line drawing |
| `curses.window` as a type name | `CursesWindow`; no `window` alias |

Tests added (headless backend snapshots): window create/move/resize/overlay; `addstr` clipping and attributes; `box`/`border`/`hline`; color pair init and `color_pair`; pad refresh rectangle; panel z-order with `update_panels`; `Textbox.edit` key sequences; `ascii` predicates for all 128 values; `curses_wrapper` restore on error.
