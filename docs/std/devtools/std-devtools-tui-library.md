# STANDARD TERMINAL USER INTERFACE (TUI) DEVELOPMENT TOOLS LIBRARY ($std::devtools::tui)

- **NOTE**: This specification defines **`$std::devtools::tui`** (a member module of the [`std-devtools`](std-devtools-library.md) package, registered in **`$default`** via `at $env:$path::$default <- "std.devtools.tui" get .`).
- **NOTE**: Provides full-stack cross-platform Terminal UI engineering: RAII `TerminalSession` (`termios` / Windows ConPTY VT), Alternate Screen, **Synchronized Output (`CSI ?2026h`)**, **Kitty Keyboard Protocol (`CSI u`)**, **SGR `1006` Mouse & Focus Events**, **Bracketed Paste**, **OSC 8 Hyperlinks & OSC 52 Clipboard**, **Kitty/Sixel Inline Pixel Graphics**, Unicode UAX #29 **Grapheme + `wcwidth`** `Cell` & **Double-Buffered Diff `CellBuffer`**, sub-cell **Braille & Quadrant `Canvas`**, **Constraint/Flex/Grid `Layout` Solver**, modal Vim-style `KeymapTrie`, complete **TUI Widget Toolkit** (`Block`, `Paragraph`, `Table`, `TreeView`, `Tabs`, `List`, `Gauge`, `Sparkline`, `BarChart`, `ScrollView`, `TextArea`, `CommandPalette`, `Modal`, `SplitPane`, `Toast`), and headless **`MockTerminalBackend` + Visual Snapshot Testing**.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

---

# 1. TERMINAL SESSION, CAPABILITIES & INPUT EVENTS (`tui::backend`, `tui::input`)

## 1. Terminal Capabilities & RAII Session (`termios` / ConPTY / Synchronized Frames)

```vetra
$struct: TerminalSize { u16 cols; u16 rows; u16 pixel_w; u16 pixel_h; }

$enum: InlineGraphicsProtocol { None, Sixel, KittyImage, ITerm2 }

$struct: TerminalCapabilities {
    bool truecolor_24bit;
    bool synchronized_output_2026;
    bool kitty_keyboard_protocol;
    bool sgr_mouse_1006;
    bool osc8_hyperlinks;
    bool osc52_clipboard;
    InlineGraphicsProtocol graphics;
}

$class: "TerminalSession" {
    $field: TerminalSize cached_size;
    $field: TerminalCapabilities caps;
    $field: bool raw_mode_active;
    $field: bool alt_screen_active;

    $fn:"enter_raw"(bool alt_screen, bool mouse) -> Result[TerminalSession, string];
    $fn:"query_capabilities"($self_ref) -> TerminalCapabilities;
    $fn:"size"($self_ref) -> TerminalSize;
    $fn:"begin_sync_frame"(&mut $self) -> Result[void, string]; # Writes CSI ?2026h
    $fn:"end_sync_frame"(&mut $self) -> Result[void, string];   # Writes CSI ?2026l + flush
    $fn:"flush_diff"(&mut $self, &CellBuffer prev, &CellBuffer next) -> Result[u32, string]; # Returns cells updated
    $fn:"set_clipboard_osc52"(&mut $self, string text) -> Result[void, string];
    $fn:"send_inline_image"(&mut $self, Rect area, $list<u8> rgba_pixels, u32 img_w, u32 img_h) -> Result[void, string];
    $fn:"poll_event"(&mut $self, u64 timeout_ms) -> Option<TuiEvent>;
    $fn:"poll_key_timeout"(&mut $self, u64 timeout_ms) -> Option<KeyCode>;
    $fn:"restore"(&mut $self) -> void; # Also called automatically on RAII drop / panic unwind
}
```

## 2. Disambiguated Keyboard, SGR Mouse, Paste & Resize Events

```vetra
$enum: KeyModifier { None, Shift, Ctrl, Alt, Super, Hyper }

$enum: KeyCode {
    Char(char ch),
    Enter, Esc, Tab, BackTab, Backspace, Delete, Insert,
    Home, End, PageUp, PageDown,
    Up, Down, Left, Right,
    F(u8 num)
}

$struct: KeyEvent {
    KeyCode code;
    u8 modifiers_mask;
    bool is_repeat;
    bool is_release; # Populated when Kitty CSI u report-events is active
}

$enum: MouseKind { Down, Up, Drag, Moved, ScrollUp, ScrollDown, ScrollLeft, ScrollRight }
$enum: MouseButton { Left, Right, Middle, None }

$struct: MouseEvent {
    MouseKind kind;
    MouseButton button;
    u16 col;
    u16 row;
    u8 modifiers_mask;
}

$enum: TuiEvent {
    Key(KeyEvent key),
    Mouse(MouseEvent mouse),
    Resize(u16 cols, u16 rows),
    Paste(string bracketed_text),
    FocusGained,
    FocusLost,
    Tick
}
```

---

# 2. GRAPHEME `CellBuffer` DIFF RENDERER & BRAILLE CANVAS (`tui::buffer`)

## 1. Color, Styles, Unicode `wcwidth` & Double-Buffered Diff Engine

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
    u16 modifier_bits; # BOLD=1, DIM=2, ITALIC=4, UNDERLINE=8, DOUBLE_UNDER=16, CURLY_UNDER=32, STRIKE=64, REVERSED=128
    Option<string> hyperlink_url; # Emits OSC 8 when present

    $fn:"default"() -> Style;
    $fn:"fg"(Color c) -> Style;
    $fn:"bg"(Color c) -> Style;
    $fn:"bold"($self) -> Style;
    $fn:"italic"($self) -> Style;
    $fn:"underlined"($self) -> Style;
    $fn:"link"($self, string osc8_url) -> Style;
}

$struct: Cell {
    string grapheme;  # UAX #29 cluster (handles ZWJ emoji, combining marks)
    u8 display_width; # 0 (continuation), 1 (narrow), 2 (wide CJK/emoji)
    Style style;
}

$struct: Rect {
    u16 x; u16 y; u16 width; u16 height;

    $fn:"area"($self_ref) -> u32;
    $fn:"inner"($self_ref, u16 margin_h, u16 margin_v) -> Rect;
    $fn:"intersect"($self_ref, Rect other) -> Rect;
}

$class: "CellBuffer" {
    $field: Rect area;
    $field: $list<Cell> cells;

    $fn:"new"(TerminalSize size) -> CellBuffer;
    $fn:"area"($self_ref) -> Rect;
    $fn:"get"($self_ref, u16 x, u16 y) -> &Cell;
    $fn:"set_string"(&mut $self, u16 x, u16 y, string text, Style style) -> u16; # Truncates cleanly on wide-char boundary
    $fn:"fill"(&mut $self, Rect region, Style style) -> void;
    $fn:"diff_to_ansi"($self_ref, &CellBuffer prev) -> string; # Minimal cursor moves + RLE SGR state
    $fn:"swap_from"(&mut $self, &CellBuffer next) -> void;
}
```

## 2. Sub-Cell Pixel Graphics (`Braille` 2x4 & `Quadrant` 2x2 Canvas)

```vetra
$enum: SubcellMarker { Braille, HalfBlock, Quadrant, Dot }

$class: "TuiCanvas" {
    $fn:"new"(Rect bounds, float64 x_min, float64 x_max, float64 y_min, float64 y_max, SubcellMarker marker) -> TuiCanvas;
    $fn:"draw_point"(&mut $self, float64 x, float64 y, Color color) -> void;
    $fn:"draw_line"(&mut $self, float64 x0, float64 y0, float64 x1, float64 y1, Color color) -> void;
    $fn:"draw_rect"(&mut $self, float64 x, float64 y, float64 w, float64 h, Color color) -> void;
    $fn:"draw_circle"(&mut $self, float64 cx, float64 cy, float64 radius, Color color) -> void;
    $fn:"render"($self_ref, &mut CellBuffer buf) -> void;
}
```

---

# 3. CONSTRAINT LAYOUT SOLVER, KEYMAP TRIE & WIDGET SUITE (`tui::layout`, `tui::widgets`)

## 1. Linear Constraint / Split Solver

```vetra
$enum: Constraint {
    Min(u16 cols_or_rows),
    Max(u16 cols_or_rows),
    Length(u16 exact),
    Percentage(u16 pct_0_to_100),
    Ratio(u32 num, u32 den),
    Fill(u16 weight)
}

$class: "Layout" {
    $fn:"horizontal"($list<Constraint> constraints) -> Layout;
    $fn:"vertical"($list<Constraint> constraints) -> Layout;
    $fn:"gap"($self, u16 gap_cells) -> Layout;
    $fn:"margin"($self, u16 margin_cells) -> Layout;
    $fn:"split"($self_ref, Rect area) -> $list<Rect>;
    $fn:"split_grid"($list<Constraint> rows, $list<Constraint> cols, Rect area) -> $list<$list<Rect>>;
}
```

## 2. Focus State Machine (`$stmac`) & Vim-Style `KeymapTrie`

```vetra
$struct: $state_tui_normal  { string active_pane_id; u32 focus_index; }
$struct: $state_tui_insert  { string editor_id; u32 cursor_line; u32 cursor_col; }
$struct: $state_tui_command { string cmd_buffer; }
$struct: $state_tui_palette { string fuzzy_query; u32 selected_match; }
$struct: $state_tui_modal   { string dialog_id; }

$stmac: ($name <- "tui_mode_fsm"; $model <- deterministic-finite-automaton) {
    $states: [
        $struct:$state_tui_normal, $struct:$state_tui_insert,
        $struct:$state_tui_command, $struct:$state_tui_palette,
        $struct:$state_tui_modal
    ];
    $init: $struct:$state_tui_normal;
    $transition: (from: $state_tui_normal,  to: $state_tui_insert,  on: enter_insert);
    $transition: (from: $state_tui_normal,  to: $state_tui_command, on: enter_cmd);
    $transition: (from: $state_tui_normal,  to: $state_tui_palette, on: open_palette);
    $transition: (from: $state_tui_normal,  to: $state_tui_modal,   on: open_modal);
    $transition: (from: *,                 to: $state_tui_normal,  on: escape);
}

$class: "KeymapTrie" {
    $fn:"new"() -> KeymapTrie;
    $fn:"bind"(&mut $self, string chord_seq, string action_id) -> void; # e.g., "g g", "Ctrl+P", "<Space> f f"
    $fn:"feed"(&mut $self, KeyEvent key) -> Option<string>;
}
```

## 3. Comprehensive TUI Widget Suite

```vetra
$enum: BorderType { Plain, Rounded, Double, Thick, QuadrantInside, None }

$class: "Block" {
    $fn:"bordered"() -> Block;
    $fn:"title"($self, string title_text) -> Block;
    $fn:"border_type"($self, BorderType kind) -> Block;
    $fn:"inner_area"($self_ref, Rect area) -> Rect;
    $fn:"render"($self_ref, Rect area, &mut CellBuffer buf) -> void;
}

$class: "Paragraph" {
    $fn:"new"(string text_or_ansi) -> Paragraph;
    $fn:"wrap"($self, bool word_wrap) -> Paragraph;
    $fn:"block"($self, Block b) -> Paragraph;
    $fn:"scroll"($self, u16 offset_y, u16 offset_x) -> Paragraph;
    $fn:"render"($self_ref, Rect area, &mut CellBuffer buf) -> void;
}

$class: "Table" {
    $fn:"new"($list<string> headers, $list<$list<string>> rows, $list<Constraint> col_widths) -> Table;
    $fn:"highlight_row"($self, Option<u32> selected_idx, Style style) -> Table;
    $fn:"block"($self, Block b) -> Table;
    $fn:"render"($self_ref, Rect area, &mut CellBuffer buf) -> void;
}

$class: "TreeView" {
    $fn:"new"(string root_label) -> TreeView;
    $fn:"toggle_expand"(&mut $self, u64 node_id) -> void;
    $fn:"render"($self_ref, Rect area, &mut CellBuffer buf) -> void;
}

$class: "Sparkline" {
    $fn:"new"($list<float64> samples) -> Sparkline;
    $fn:"style"($self, Style s) -> Sparkline;
    $fn:"render"($self_ref, Rect area, &mut CellBuffer buf) -> void;
}

$class: "Gauge" {
    $fn:"new"(float64 ratio_0_to_1, string label) -> Gauge;
    $fn:"render"($self_ref, Rect area, &mut CellBuffer buf) -> void;
}

$class: "TextArea" {
    $fn:"new"() -> TextArea;
    $fn:"enable_syntax_highlight"(&mut $self, string language_id) -> void;
    $fn:"handle_key"(&mut $self, KeyEvent ev) -> bool;
    $fn:"undo"(&mut $self) -> bool;
    $fn:"redo"(&mut $self) -> bool;
    $fn:"render"($self_ref, Rect area, &mut CellBuffer buf) -> void;
}

$class: "CommandPalette" {
    $fn:"new"($list<string> command_names) -> CommandPalette;
    $fn:"set_query"(&mut $self, string fuzzy_query) -> void;
    $fn:"ranked_matches"($self_ref) -> $list<string>;
    $fn:"render"($self_ref, Rect area, &mut CellBuffer buf) -> void;
}
```

---

# 4. HEADLESS MOCK BACKEND & VISUAL SNAPSHOT TESTING (`tui::test`)

```vetra
$class: "MockTerminalBackend" {
    $fn:"new"(u16 cols, u16 rows) -> MockTerminalBackend;
    $fn:"buffer"(&mut $self) -> &mut CellBuffer;
    $fn:"to_plain_lines"($self_ref) -> $list<string>;
    $fn:"to_ansi_snapshot"($self_ref) -> string;
    $fn:"inject_key"(&mut $self, KeyEvent ev) -> void;
    $fn:"assert_tui_snapshot"($self_ref, string golden_txt_path) -> void;
}

$test: "tui_layout_split_and_snapshot" {
    $var: MockTerminalBackend mock <- MockTerminalBackend::new(40u, 10u);
    $var: $list<Rect> cols <- Layout::horizontal([Constraint::Percentage(50), Constraint::Fill(1)]).split(mock.buffer().area());
    Block::bordered().title("Left").render(cols[0], mock.buffer());
    Gauge::new(0.75, "75%").render(cols[1].inner(1u, 1u), mock.buffer());
    assert_true(mock.to_plain_lines()[0].contains("Left"));
}
```

---

# 5. VISUAL SELECTION MODE STATE, DIFF-FLUSH PIPELINE & UNIFIED `$export` MANIFEST

```vetra
$struct: $state_tui_visual_select {
    u32 anchor_line;
    u32 anchor_col;
    bool block_wise_rectangular;
}

$export: {
    TerminalSize, InlineGraphicsProtocol, TerminalCapabilities, TerminalSession,
    KeyModifier, KeyCode, KeyEvent, MouseKind, MouseButton, MouseEvent,
    TuiEvent, Color, Style, Cell, Rect, CellBuffer, SubcellMarker,
    TuiCanvas, Constraint, Layout, KeymapTrie, BorderType, Block,
    Paragraph, Table, TreeView, Sparkline, Gauge, TextArea,
    CommandPalette, MockTerminalBackend, tui_mode_fsm,
    $state_tui_normal, $state_tui_insert, $state_tui_command,
    $state_tui_palette, $state_tui_modal, $state_tui_visual_select
};
```

---

# 6. TYPED ERROR MODEL & EDGE CASES (`$std::devtools::tui`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `TuiError` -> `@error_band("E10620..E10639")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E10620..E10639")
$enum: TuiError {
    ErrNotATty,                 # Stdin/stdout is not an interactive terminal
    ErrRawModeFailed(string),   # termios / ConPTY SetConsoleMode failed
    ErrIoWriteFailed,
    ErrImageProtocolUnsupported,
    ErrSnapshotMismatch(string) # MockTerminalBackend golden diff failed
}

$fn:"tui_error_message"(TuiError err) -> string;
```

**Edge cases**:
- `CellBuffer.set_string` checks `display_width` (`wcwidth`) of every UAX #29 grapheme cluster: if a 2-column CJK/emoji character would straddle the right edge of `Rect` or overwrite half of an existing wide char, it cleanly replaces the orphaned cell with a space rather than corrupting terminal cursor alignment.
- `TerminalSession.restore()` runs unconditionally on `Drop` (including panic unwind) to exit Alternate Screen (`CSI ?1049l`), disable SGR mouse (`CSI ?1006l`), disable bracketed paste (`CSI ?2004l`), and restore original `termios`/ConPTY flags.
- `TerminalSession.flush_diff` wraps updates in `CSI ?2026h` ... `CSI ?2026l` (Synchronized Output) when supported, eliminating tearing and flicker on 60–120 Hz redraws.

---

# 7. THREAD-SAFETY, OWNERSHIP & COMPLEXITY SUMMARY

| Type | Send | Sync | Ownership | Time Complexity |
| :--- | :-: | :-: | :--- | :--- |
| `TerminalSession` | yes | no | Owns raw TTY handle (`Drop` restores) | `O(C)` diff flush (`C` changed cells) |
| `CellBuffer` | yes | no | Owns `cols * rows` `Cell` vec | `O(W * H)` diff; `O(1)` swap |
| `Layout` | yes | yes | Stateless constraint solver | `O(N)` Simplex/Cassowary linear split |
| `KeymapTrie` | yes | no | Owns chord prefix trie | `O(1)` per key feed |
| `MockTerminalBackend` | yes | no | Owns virtual `CellBuffer` | `O(W * H)` snapshot |

---

# 8. EQUIVALENT FEATURES IN OTHER STANDARD LIBRARIES

| Capability | C / C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| TUI Diff Grid + Widgets | `ncurses` / `FTXUI` | `textual` / `rich` | `ratatui` + `crossterm` | `lanterna` | `TerminalSession`, `CellBuffer`, `Layout` |
| Kitty `CSI u` + Sync 2026 | `notcurses` | `textual` | `crossterm` / `termwiz` | none | `TerminalCapabilities`, `begin_sync_frame` |
| Braille / Quadrant Canvas | `notcurses` | `drawille` | `ratatui::widgets::Canvas` | none | `TuiCanvas` |

---

# 9. PERFORMANCE & PLATFORM NOTES

- **Zero-Flicker Diffing**: `CellBuffer.diff_to_ansi` emits SGR attributes only when `Style` changes from the previous cell (RLE SGR compression) and skips identical cells between `prev` and `next`, keeping typical frame payloads `< 2 KiB` even on `200x60` terminals.
- **Windows ConPTY**: `TerminalSession.enter_raw` enables `ENABLE_VIRTUAL_TERMINAL_INPUT` and `ENABLE_VIRTUAL_TERMINAL_PROCESSING` and reads `WINDOW_BUFFER_SIZE_EVENT` natively.

---

# 10. TESTING & BENCHMARK GUIDANCE

- Drive all widget, layout, and `tui_mode_fsm` tests headlessly via `MockTerminalBackend` with `assert_tui_snapshot`, testing narrow (`40x12`), wide (`160x48`), and CJK/ZWJ-emoji truncation cases.
- Benchmark `CellBuffer.diff_to_ansi` throughput (frames/s) on a `200x60` grid with 10% and 100% dirty cells.

---

# 11. ADDENDUM EXPORT DECLARATIONS ($export)

> **Convention (`GAP-EXPORT-002`)**: Additive `$export: { ... }` blocks per module are normatively permitted under [`imports-and-exports.md`](../../conventions/imports-and-exports.md); duplicate symbol exports trigger `ERR_MOD_501`.

```vetra
$export: {
    $enum: { TuiError };
    $fn: { tui_error_message }
}
```
