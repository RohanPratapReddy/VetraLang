# STANDARD DEVTOOLS TERMINAL USER INTERFACE LIBRARY ($std::devtools::terminal_ui)

- **NOTE**: This specification defines **`$std::devtools::terminal_ui`**, the member module of the [`std-devtools`](std-devtools-library.md) package that groups every function of one area under function based names. It replaces the former stand alone modules listed below; each former module is one **part** of this module with the identifier prefix of its part.
- **NOTE**: Registered in **`$default`** via `at $env:$path::$default <- "std.devtools.terminal_ui" get .`. One facade `vetra/std/devtools/terminal_ui/vpi.vtra` exports every function of every part; names, status checklists and small known answer tests are kept per part (`terminal_ui/GAPS.md`, `terminal_ui/INTERFACES.md`, `tests/stdlib/devtools_terminal_ui`).
- **NOTE**: Reference tools (brand names) appear only in this prose and in the mapping tables; every module, file, function, constant and test name is function based.

## Parts of this module

| Part | Function | Identifier prefix | Reference tool converted | Former module |
| :--- | :--- | :--- | :--- | :--- |
| `terminal_render` | terminal rendering | `terminal_render_` | rich | `terminal_render` |
| `escape_color` | escape sequence colours and cursor control | `escape_color_` | colorama | `escape_color_compat` |
| `escape_text` | coloured text formatting | `escape_text_` | termcolor | `escape_text_color` |
| `terminal_app` | terminal application framework | `terminal_app_` | textual | `terminal_app_framework` |
| `file_view` | highlighting file viewer | `file_view_` | bat | `file_viewer` |
| `interactive_shell` | interactive shell | `interactive_shell_` | ipython | `interactive_shell_enhanced` |
| `prompt_repl` | prompt based read-eval-print loop | `prompt_repl_` | ptpython | `prompt_repl` |
| `line_editor` | line editor and full screen toolkit | `line_editor_` | prompt_toolkit | `line_editor_toolkit` |

---

## PART 1: TERMINAL RENDER (module part `terminal_render`, converted from rich)

- **NOTE**: This specification defines **`$std::devtools::terminal_ui`**, the member module of the [`std-devtools`](std-devtools-library.md) package that reverse engineers the third party `rich` package (rich text, tables, syntax highlighting, tracebacks, progress bars and object inspection in the terminal) into the Vetra design. Registered in **`$default`** via `at $env:$path::$default <- "std.devtools.terminal_ui" get .`.
- **NOTE**: Public surface covered: `rich.print`, `print_json`, `inspect`, `pretty`, `traceback.install`, `Console` and its options, markup, `Style`, `Color`, `Text`, `Table`, `Panel`, `Syntax`, `Progress`, `Live`, `Tree`, `Columns`, `Layout`, `Markdown`, `RichHandler`, `python -m rich`, ANSI rendering and color downsampling.
- **NOTE**: snake_case, status `int64` with registered `ERR_TERMINAL_RENDER_*` codes (band E11448..E11455), caller owned buffers. The ANSI escape builders and the color downsampling are built and tested in `vetra/std/devtools/terminal_ui`; renderables that need strings as values, objects or a terminal are stubs. Cell width is imported from `$std::devtools::tui` and `$std::devtools::cli`.

#### Table of contents

1. Purpose and architecture
2. Public surface
3. How rendering works (renderables, segments, ANSI)
4. Colors: systems, downgrade, SGR codes
5. Inspect, traceback, syntax, tables
6. Edge cases, platform and security notes
7. Converted design in Vetra
8. Real code
9. Export declarations (`$export`)

---

### 1. PURPOSE AND ARCHITECTURE

Pipeline: a renderable implements `__rich_console__(console, options)` and yields `Segment(text, style)` objects; `Console.print` collects the segments, applies the style of each (turning it into an SGR sequence for the detected color system) and writes the text. Layers: renderables (`Text`, `Table`, `Panel`, `Syntax`, `Markdown`, `Tree`, `Columns`, `Layout`, `Progress`, `Live`, `Pretty`, `Traceback`, `JSON`, `Rule`, `Align`, `Padding`, `Group`), the measure/layout protocol (`Measurement`, `ConsoleOptions`, `Constrain`), `Segment` operations (`split_lines`, `adjust_line_length`, `simplify`), `Style`/`Color`/`Theme`, `Console` (terminal detection, recording, export).

### 2. PUBLIC SURFACE

| Area | Names |
| :--- | :--- |
| top level | `rich.print(*objects, sep, end, file, flush)`, `rich.print_json(json=None, data=None, indent=2, ...)`, `rich.inspect(obj, console, title, help, methods, docs, private, dunder, sort, all, value)`, `rich.get_console()`, `rich.reconfigure(...)` |
| `rich.console` | `Console(color_system="auto", force_terminal, force_jupyter, force_interactive, soft_wrap, theme, stderr, file, quiet, width, height, style, no_color, tab_size, record, markup, emoji, highlight, log_time, log_path, log_time_format, legacy_windows, safe_box)`; methods `print`, `log`, `rule`, `status`, `input`, `print_json`, `print_exception`, `export_text`, `export_html`, `export_svg`, `save_text`, `save_html`, `save_svg`, `capture`, `pager`, `screen`, `clear`, `show_cursor`, `bell`; properties `size`, `width`, `height`, `is_terminal`, `is_dumb_terminal`, `color_system`, `encoding`, `options`; `ConsoleOptions`, `ConsoleRenderable`, `RenderResult`, `Group`, `group` |
| `rich.style` / `rich.color` | `Style(color, bgcolor, bold, dim, italic, underline, blink, blink2, reverse, conceal, strike, underline2, frame, encircle, overline, link, meta)`, `Style.parse`, `Style.combine`, `Style.render`; `Color(name, type, number, triplet)`, `Color.parse`, `Color.downgrade`, `ColorSystem` (`STANDARD`=1, `EIGHT_BIT`=2, `TRUECOLOR`=3, `WINDOWS`=4), `ColorType`, `ColorTriplet`, `blend_rgb`, `parse_rgb_hex` |
| `rich.text` | `Text(text, style, justify, overflow, no_wrap, end, tab_size, spans)`, `Span`, `append`, `stylize`, `highlight_regex`, `wrap`, `split`, `align`, `truncate`, `from_markup`, `from_ansi` |
| `rich.markup` | `render`, `escape`, tags `[bold red on white]..[/]`, `[link=url]`, `[b]`, `[/b]` |
| `rich.table` | `Table`, `Column`, `Row`; `add_column`, `add_row`, `add_section`; `box`, `show_header`, `show_lines`, `row_styles`, `expand`, `title`, `caption`, `pad_edge`, `collapse_padding`, `leading` |
| `rich.panel`, `rule`, `tree`, `columns`, `layout`, `align`, `padding`, `box`, `bar`, `spinner` | `Panel`, `Rule(title, characters, style, align)`, `Tree`, `Columns`, `Layout`, `Align`, `Padding`, `Box` presets (`ASCII`, `SQUARE`, `ROUNDED`, `HEAVY`, `DOUBLE`, ...), `Bar`, `Spinner` |
| `rich.syntax` | `Syntax(code, lexer, theme, dedent, line_numbers, start_line, line_range, highlight_lines, code_width, tab_size, word_wrap, background_color, indent_guides)`, `Syntax.from_path`, pygments backed |
| `rich.markdown` | `Markdown` over `markdown-it-py` |
| `rich.progress` | `Progress`, `track`, `TaskID`, columns (`BarColumn`, `TextColumn`, `TimeRemainingColumn`, `SpinnerColumn`, `DownloadColumn`, ...), `open`, `wrap_file` |
| `rich.live`, `status` | `Live`, `Status` |
| `rich.pretty` | `pprint`, `Pretty`, `install`, `pretty_repr` |
| `rich.traceback` | `install(show_locals, width, extra_lines, theme, word_wrap, suppress, max_frames)`, `Traceback`, `Trace`, `Stack`, `Frame` |
| `rich.logging` | `RichHandler` |
| `rich.prompt` | `Prompt`, `Confirm`, `IntPrompt`, `FloatPrompt` |
| `rich.json` | `JSON` |
| `rich.cells` | `cell_len`, `set_cell_size`, `chop_cells` |
| `rich.ansi` | `AnsiDecoder` |
| module command | `python -m rich` (demo of everything), also `python -m rich.<module>` per module |
| environment | `NO_COLOR`, `FORCE_COLOR`, `TERM`, `COLORTERM`, `COLUMNS`, `LINES`, `TTY_COMPATIBLE`, `JUPYTER_COLUMNS` |

### 3. HOW RENDERING WORKS

`Console.print(*objects)` converts each object with `rich_cast` / `render_str`, calls `render` which flattens renderables to `Segment` lists, `Segment.split_and_crop_lines` honors the width, then `_buffer` collects segments. On `_check_buffer`, `_render_buffer` joins them: for each segment with a style and when `color_system` is set, `style.render(text, color_system=..., legacy_windows=...)` returns `"\x1b[" + attrs + "m" + text + "\x1b[0m"`. The attribute string of `Style._make_ansi_codes` is the join with `;` of: the attribute codes in the fixed order bold 1, dim 2, italic 3, underline 4, blink 5, blink2 6, reverse 7, conceal 8, strike 9, underline2 21, frame 51, encircle 52, overline 53, then the foreground color code, then the background color code. Colors: `Color.get_ansi_codes(foreground)`: default none, standard (index 0..7) `30+n` or `40+n`, indexes 8..15 `82+n` / `92+n`, eight bit `38;5;n` / `48;5;n`, truecolor `38;2;r;g;b` / `48;2;r;g;b`. Hyperlinks use OSC 8 (`ESC ] 8 ; ; url ESC \`). Styles are cached (`lru_cache`) because rendering the same style repeats.

### 4. COLORS

Detection (`Console._detect_color_system`): not a terminal or `dumb` -> none; Windows legacy console -> `WINDOWS` or standard; `COLORTERM` containing `truecolor` or `24bit` -> truecolor; `TERM` ending `-256color` -> eight bit; otherwise standard. `NO_COLOR` set to a non empty value removes colors but keeps bold etc.; `FORCE_COLOR` forces a terminal.

Downgrade (`Color.downgrade(system)`): truecolor -> eight bit uses a conversion through the palette: grays and the 6x6x6 cube are checked by distance; truecolor -> standard uses `Palette.match(color)`. The matching distance is the weighted `redmean` formula `sqrt(((512 + rm) * dr^2 >> 8) + 4 * dg^2 + ((767 - rm) * db^2 >> 8))` with `rm = (r1 + r2) // 2`. The converted design uses the same distance without the square root over the full 256 entry palette (16 standard colors, the 216 cube with levels 0, 95, 135, 175, 215, 255, the 24 grays `8 + 10k`), first entry wins on ties, which is a documented subset of the original eight bit path.

### 5. INSPECT, TRACEBACK, SYNTAX, TABLES

`inspect` builds a `Panel` with the signature (`inspect.signature`, highlighted), the first docstring paragraph, and a table of attributes sorted by name (`Table.grid` of `attr = value` rows; callables with their signature), hiding private (`_x`) and dunder names unless asked. `Traceback.from_exception` reads the exception chain (`__cause__`, `__context__`), extracts frames with `traceback.walk_tb`, shows source context with `Syntax` around the line (`extra_lines` default 3), local variables when `show_locals`, and collapses recursion (`max_frames` 100, repeated frames summarized). `Syntax` tokenizes with pygments, maps token types to styles of the `theme` (`monokai` default), draws line numbers and indent guides. `Table` measures columns (`Measurement`), distributes the width (`ratio_distribute`, `collapse_widths`), draws with a `Box` set of line characters (U+2500 family), pads with cell width from `cell_len`.

### 6. EDGE CASES, PLATFORM AND SECURITY NOTES

- Width: wide (East Asian) characters count 2 cells, combining marks 0; `cell_len` uses a table plus a cache; mistakes break box alignment.
- Windows: legacy console needs the win32 API for colors; Windows Terminal and 10+ with VT enabled use ANSI.
- Jupyter: rendering goes to HTML.
- Terminal injection: text printed by `print` is not escaped; user data containing `ESC` can move the cursor or retitle the window, so `escape()` handles markup brackets only; `Text.from_ansi` and `AnsiDecoder` parse untrusted ANSI.
- `inspect` and `pretty` call `repr` and read attributes (properties run code).
- `Live` redraws with cursor control; two Live displays at once are an error (`LiveError`).
- Output to a pipe has no colors and fixed width 80 unless `COLUMNS` is set.
- Thread safety: `Console` has a lock; `Progress` runs a refresh thread.

### 7. CONVERTED DESIGN IN VETRA

```vtra
$lang: 1;
$import: ./errors;
$const: uint64 TERMINAL_RENDER_BOLD <- 1;        # bit mask of attributes, TERMINAL_RENDER_OVERLINE <- 4096

$fn:"terminal_render_attribute_reset"(&[uint8] out, &uint64 n) -> int64;                          # ESC [ 0 m
$fn:"terminal_render_attr_code"(uint64 bit) -> uint64;                                      # 1,2,3,4,5,6,7,8,9,21,51,52,53
$fn:"terminal_render_attribute_attrs"(uint64 mask, &[uint8] out, &uint64 n) -> int64;             # ESC [ 1 ; 3 m
$fn:"terminal_render_attribute_rgb"(uint64 background, uint64 red, uint64 green, uint64 blue, &[uint8] out, &uint64 n) -> int64;
$fn:"terminal_render_attribute_indexed"(uint64 background, uint64 index, &[uint8] out, &uint64 n) -> int64;
$fn:"terminal_render_rgb_to_256"(uint64 red, uint64 green, uint64 blue, &uint64 index) -> int64;
$fn:"terminal_render_rgb_to_16"(uint64 red, uint64 green, uint64 blue, &uint64 index) -> int64;
$fn:"terminal_render_color_index"(&[uint8] name, &uint64 index) -> int64;                   # black..white, bright_*
$fn:"terminal_render_rule"(uint64 width, &[uint8] out, &uint64 n) -> int64;
```

The renderable protocol becomes a trait `Renderable` with `render(width, out)` once traits are available; segments are `(text slice, style mask, foreground, background)` records; `Console` is a record plus functions that write to a sink. The builders above are the leaf operations that every renderable ends in.

### 8. REAL CODE

Folder `vetra/std/devtools/terminal_ui` (`vpi.vtra`, `errors.vtra`, `ansi.vtra`, `stubs.vtra`, `INTERFACES.md`, `GAPS.md`); tests `vetra/tests/stdlib/devtools_terminal_ui`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| `terminal_render_attribute_reset`, `terminal_render_attribute_attrs`, `terminal_render_attribute_rgb`, `terminal_render_attribute_indexed`, `terminal_render_attr_code`, `terminal_render_palette`, `terminal_render_distance`, `terminal_render_nearest`, `terminal_render_rgb_to_256`, `terminal_render_rgb_to_16` | built | pure |
| `terminal_render_color_index` | subset | 16 standard names |
| `terminal_render_rule` | subset | no title |
| `print`, `print_json`, `inspect`, `pretty`, `traceback`, `Console`, markup, `Table`, `Panel`, `Syntax`, `Progress`, `Live`, `python -m rich` | stub | terminal, objects, strings as values |
| `Text`, `Style`, `Theme`, `Markdown`, `RichHandler`, `Prompt`, `cell_len` | out-of-scope | object model, other modules |

Error band: E11448..E11455.

### 9. EXPORT DECLARATIONS ($export)

```vtra
$export: { ERR_TERMINAL_RENDER_BUFFER_TOO_SMALL, ERR_TERMINAL_RENDER_BAD_COLOR, ERR_TERMINAL_RENDER_BAD_STYLE, ERR_TERMINAL_RENDER_BAD_WIDTH, ERR_TERMINAL_RENDER_BAD_MARKUP,
    ERR_TERMINAL_RENDER_NO_TERMINAL, ERR_TERMINAL_RENDER_BAD_STATE, ERR_TERMINAL_RENDER_NOT_IMPLEMENTED, TERMINAL_RENDER_BOLD, TERMINAL_RENDER_DIM, TERMINAL_RENDER_ITALIC, TERMINAL_RENDER_UNDERLINE,
    TERMINAL_RENDER_BLINK, TERMINAL_RENDER_BLINK2, TERMINAL_RENDER_REVERSE, TERMINAL_RENDER_CONCEAL, TERMINAL_RENDER_STRIKE, TERMINAL_RENDER_UNDERLINE2, TERMINAL_RENDER_FRAME, TERMINAL_RENDER_ENCIRCLE, TERMINAL_RENDER_OVERLINE,
    terminal_render_put_byte, terminal_render_put_dec, terminal_render_put_control_sequence, terminal_render_attribute_reset, terminal_render_attr_code, terminal_render_attribute_attrs, terminal_render_attribute_rgb, terminal_render_attribute_indexed,
    terminal_render_palette, terminal_render_distance, terminal_render_nearest, terminal_render_rgb_to_256, terminal_render_rgb_to_16, terminal_render_color_index, terminal_render_rule, terminal_render_print,
    terminal_render_print_json, terminal_render_inspect, terminal_render_pretty_repr, terminal_render_traceback_install, terminal_render_console_print, terminal_render_console_size,
    terminal_render_console_detect_color_system, terminal_render_markup_render, terminal_render_syntax_highlight, terminal_render_table_render, terminal_render_panel_render,
    terminal_render_progress_track, terminal_render_live_update, terminal_render_main };
```

---

## PART 2: ESCAPE COLOR (module part `escape_color`, converted from colorama)

- **NOTE**: This specification reverse engineers the Python package `colorama` (ANSI constants, stream wrapper, ANSI to Windows console translation) and defines **`$std::devtools::terminal_ui`**, a member module of the [`std-devtools`](std-devtools-library.md) package.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (snake_case, `$import`/`$export`, status `int64`, out parameters).
- **NOTE**: The ANSI renderer of the standard library is `$std::syntax_highlighting` and the Pygments style SGR builders are in `$std::devtools::pygments`; this module owns the legacy constant tables, CSI/OSC recognition and the Windows attribute mapping.

#### Table of Contents
1. Purpose and architecture
2. Constants (`colorama.ansi`)
3. Stream wrapper (`colorama.initialise`, `AnsiToWin32`)
4. Translation to the Windows console (`colorama.win32`, `winterm`)
5. Public names and environment
6. Edge cases, platform and security notes
7. Reverse engineered design in Vetra syntax
8. Real code
9. Export section

---

### 1. PURPOSE AND ARCHITECTURE

Colorama makes ANSI escape sequences work on Windows and lets programs strip them when the output is not a terminal. Three layers: `colorama.ansi` (string constants `Fore`, `Back`, `Style`, `Cursor`, `clear_screen`, `clear_line`, `set_title`), `colorama.ansitowin32` (`AnsiToWin32`: finds sequences in text, strips them or converts them to Win32 console calls), `colorama.initialise` (`init()` replaces `sys.stdout` and `sys.stderr` by `StreamWrapper` objects). `colorama.win32` binds `kernel32` through `ctypes` (`GetConsoleScreenBufferInfo`, `SetConsoleTextAttribute`, `SetConsoleCursorPosition`, `FillConsoleOutputCharacterA`, `FillConsoleOutputAttribute`, `SetConsoleTitleW`, `GetConsoleMode`, `SetConsoleMode`); `colorama.winterm.WinTerm` keeps the console style state. Since 0.4.6 `just_fix_windows_console()` enables `ENABLE_VIRTUAL_TERMINAL_PROCESSING` (0x0004) and makes the wrapper unnecessary on Windows 10+.

### 2. CONSTANTS

`CSI = ESC [`, `OSC = ESC ]`, `BEL = 0x07`; `code_to_chars(code) = CSI + str(code) + 'm'`. `AnsiCodes` builds attributes from the class constants (every integer attribute becomes the escape string). `AnsiFore`: `BLACK 30`, `RED 31`, `GREEN 32`, `YELLOW 33`, `BLUE 34`, `MAGENTA 35`, `CYAN 36`, `WHITE 37`, `RESET 39`, and the bright forms `LIGHTBLACK_EX 90` .. `LIGHTWHITE_EX 97`. `AnsiBack`: `BLACK 40` .. `WHITE 47`, `RESET 49`, `LIGHTBLACK_EX 100` .. `LIGHTWHITE_EX 107`. `AnsiStyle`: `BRIGHT 1`, `DIM 2`, `NORMAL 22`, `RESET_ALL 0`. `AnsiCursor`: `UP(n)`, `DOWN(n)`, `FORWARD(n)`, `BACK(n)` give `CSI n A|B|C|D`, `POS(x, y)` gives `CSI y ; x H`. `clear_screen(mode=2)` gives `CSI mode J`, `clear_line(mode=2)` gives `CSI mode K`, `set_title(title)` gives `OSC 2 ; title BEL`. Instances: `Fore`, `Back`, `Style`, `Cursor`.

### 3. STREAM WRAPPER

`init(autoreset=False, convert=None, strip=None, wrap=True)`: when `wrap` is false and any other option is set it raises `ValueError`; `wrapped_stdout`/`wrapped_stderr` are `wrap_stream(orig, convert, strip, autoreset, wrap)` results, `sys.stdout` is replaced and `atexit.register(reset_all)` writes `Style.RESET_ALL`. `deinit()` restores the originals. `colorama_text(*args, **kwargs)` is a context manager around `init`/`deinit`; `reinit()` re-wraps. `AnsiToWin32(wrapped, convert, strip, autoreset)`: policy

- `conversion_supported = on_windows and winapi_test()` (`winapi_test` is true when the console API calls succeed; false after the virtual terminal mode is enabled)
- `strip = conversion_supported or (not closed and not isatty)` when `strip` is None
- `convert = conversion_supported and not closed and isatty` when `convert` is None
- `should_wrap() = convert or strip or autoreset`

`write(text)`: if `strip` or `convert`: `write_and_convert(text)` else write as is; with `autoreset` a `reset_all()` follows every write. `write_and_convert`: `ANSI_CSI_RE = \001?\033\[((?:\d|;)*)([a-zA-Z])\002?` and `ANSI_OSC_RE = \001?\033\]([^\a]*)(\a)\002?`: text between matches is written as is, each match becomes `convert_ansi(command, params)` (only if `convert`) or is dropped; OSC `0;` and `2;` set the title (`winterm.set_title`) when converting. The `\001` and `\002` bytes are the readline prompt markers.

`extract_params(command, paramstring)`: for `H` and `f` fields are split on `;`, empty fields mean 1, padded to two values; for other commands empty fields are skipped, and an empty list defaults to `(0,)` for `J K m` and `(1,)` for `A B C D`. `convert_ansi`: `m` calls `win32_calls[param]` for each param (`style` codes 0, 1, 2, 22; foreground 30..37 and 90..97; background 40..47 and 100..107; reset 39 and 49), `J` clears the screen (`erase_screen`, modes 0, 1, 2), `K` the line, `H`/`f` positions the cursor (1 based, relative to the window), `A B C D` move relatively.

### 4. TRANSLATION TO THE WINDOWS CONSOLE

Attribute word: foreground bits 0..3 (`FOREGROUND_BLUE 1`, `GREEN 2`, `RED 4`, `INTENSITY 8`), background bits 4..7 (`BACKGROUND_BLUE 16`, `GREEN 32`, `RED 64`, `INTENSITY 128`). The ANSI order black red green yellow blue magenta cyan white (index bits red=1, green=2, blue=4) differs from the console order, so red and blue bits are swapped: `win = ((i & 1) << 2) | (i & 2) | ((i & 4) >> 2)`. `WinStyle`: `NORMAL 0`, `BRIGHT 1` (foreground intensity), `BRIGHT_BACKGROUND 128`. `WinTerm.fore(fore, light, on_stderr)`, `back`, `style`, `reset_all`, `set_console` apply `SetConsoleTextAttribute(handle, attrs)` with `attrs = fore | back << 4 | style` and `_default` saved at construction. Cursor and erase operations read `CONSOLE_SCREEN_BUFFER_INFO` (`dwSize`, `dwCursorPosition`, `srWindow`).

### 5. PUBLIC NAMES AND ENVIRONMENT

`colorama.__all__`: `init`, `deinit`, `reinit`, `just_fix_windows_console`, `colorama_text`, `Fore`, `Back`, `Style`, `Cursor`, `AnsiToWin32`. Environment: colorama itself reads none; callers combine `NO_COLOR`, `FORCE_COLOR`, `TERM`. Version 0.4.6.

### 6. EDGE CASES, PLATFORM AND SECURITY NOTES

An incomplete sequence at a chunk boundary is written as text, so streaming writes can leave split sequences (the regex is not stateful). `init()` twice stacks wrappers unless `deinit()`. Replacing `sys.stdout` breaks code that holds the original reference. `strip=True` removes colour but not other control characters; untrusted text should be sanitised with an allow list because OSC 2 sets titles and some terminals answer title queries (injection). Wide characters are not accounted for in cursor math.

### 7. REVERSE ENGINEERED DESIGN IN VETRA SYNTAX

Constants become `$const: uint64 CR_FORE_*`; builders write into a caller buffer and return the byte count through `&uint64`. Matching is anchored at an offset and returns the end offset and command byte. No hidden state is kept; stream wrappers are stubs.

```vtra
$lang: 1;
$import: $sd::escape_color_compat;
$buf[uint8:64] ob;
$fn:"main"() -> int64 {
    $var: uint64 n <- 0;
    $var: uint64 attr <- 0;
    $var: int64 st <- escape_color_code_to_chars(ESCAPE_COLOR_FORE_RED, ob[0:64], &n);       # ESC [ 31 m
    st <- escape_color_strip_escape("a\x1b[1;32mb", ob[0:64], &n);                   # "ab"
    st <- escape_color_win_attr(91, &attr);                                         # 12
    $ret st;
}
```

Error band E11886..E11893: `ERR_ESCAPE_COLOR_BAD_CODE`, `ERR_ESCAPE_COLOR_BUFFER_TOO_SMALL`, `ERR_ESCAPE_COLOR_NOT_FOUND` (no sequence at the offset), `ERR_ESCAPE_COLOR_NOT_IMPLEMENTED`.

```vtra
$export: { escape_color_code_to_chars, escape_color_cursor_move, escape_color_cursor_pos, escape_color_clear, escape_color_set_title, escape_color_match_control_sequence, escape_color_match_title_sequence, escape_color_strip_escape, escape_color_extract_params, escape_color_wrap_policy, escape_color_win_color, escape_color_win_attr };
```

### 8. REAL CODE

`vetra/std/devtools/terminal_ui/` (parts `codes`, `ansi`, `stubs`, `errors`; tests `vetra/tests/stdlib/devtools_terminal_ui`). Built: all `Fore/Back/Style` constants that matter (the 8 plus bright ranges are named by their ends), builders for code, cursor moves, `POS`, clear, title; CSI and OSC matching, stripping, parameter extraction, wrap policy, Windows attribute mapping. Stubs: `init`, `deinit`, `just_fix_windows_console`, console API, stream write. Per-name table: `GAPS.md`.

### 9. EXPORT SECTION

The facade exports the codes, constants and functions of section 7; the package index registers `$std::devtools::terminal_ui`.

---

## PART 3: ESCAPE TEXT (module part `escape_text`, converted from termcolor)

- **NOTE**: This specification reverse engineers the Python package `termcolor` (version 2.4 table) and defines **`$std::devtools::terminal_ui`**, a member module of the [`std-devtools`](std-devtools-library.md) package.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (snake_case, `$import`/`$export`, status `int64`, out parameters).
- **NOTE**: Related modules: [`std-devtools-terminal-ui-library`](std-devtools-terminal-ui-library.md) (constants, strip, Windows), [`std-devtools-editor-support-library`](std-devtools-editor-support-library.md) (256 colour SGR); the rich renderer is `$std::syntax_highlighting`.

#### Table of Contents
1. Purpose and architecture
2. Tables
3. `colored` and `cprint`
4. Colour decision (`_can_do_colour`)
5. Public names and command line
6. Edge cases, platform and security notes
7. Reverse engineered design in Vetra syntax
8. Real code
9. Export section

---

### 1. PURPOSE AND ARCHITECTURE

`termcolor` is a single module (`termcolor/termcolor.py` plus `__init__.py`, `__main__.py`, `py.typed`) with three dictionaries, `colored`, `cprint` and one private decision function. No state is kept; output is plain text with SGR (Select Graphic Rendition) escape sequences `ESC [ n m`. Public API of `__all__`: `ATTRIBUTES`, `COLORS`, `HIGHLIGHTS`, `RESET`, `colored`, `cprint`.

### 2. TABLES

`RESET = "\033[0m"`. `ATTRIBUTES`: `bold 1`, `dark 2`, `italic 3`, `underline 4`, `blink 5`, `reverse 7`, `concealed 8`, `strike 9` (`italic` and `strike` arrived after 2.4 and are included). `COLORS`: `black 30` (alias `grey 30`), `red 31`, `green 32`, `yellow 33`, `blue 34`, `magenta 35`, `cyan 36`, `light_grey 37`, `dark_grey 90`, `light_red 91`, `light_green 92`, `light_yellow 93`, `light_blue 94`, `light_magenta 95`, `light_cyan 96`, `white 97`. `HIGHLIGHTS`: the key `on_<color>` for every colour, with the value `COLORS[color] + 10` (`on_black 40` ... `on_light_grey 47`, `on_dark_grey 100` ... `on_white 107`). Newer releases add 8-bit and RGB tuples (`colored(text, (255, 0, 0))` emitting `38;2;r;g;b`); that form is a stub here.

### 3. COLORED AND CPRINT

`colored(text, color=None, on_color=None, attrs=None, *, no_color=None, force_color=None) -> str`:

1. `result = str(text)`.
2. if not `_can_do_colour(no_color=no_color, force_color=force_color)` return `result` unchanged.
3. `fmt_str = "\033[%dm%s"`; if `color is not None`: `result = fmt_str % (COLORS[color], result)`; if `on_color is not None`: `result = fmt_str % (HIGHLIGHTS[on_color], result)`; if `attrs is not None`: for each `attr` in order `result = fmt_str % (ATTRIBUTES[attr], result)`.
4. `result += RESET`.

The layering is therefore: attributes in reverse order first, then the background, then the foreground, then the text, then `ESC[0m`. An unknown key raises `KeyError`. `cprint(text, color=None, on_color=None, attrs=None, *, no_color=None, force_color=None, **kwargs)` is `print(colored(...), **kwargs)`.

### 4. COLOUR DECISION

```
def _can_do_colour(*, no_color=None, force_color=None):
    if no_color is not None and no_color: return False
    if force_color is not None and force_color: return True
    if "ANSI_COLORS_DISABLED" in os.environ: return False
    if "NO_COLOR" in os.environ: return False
    if "FORCE_COLOR" in os.environ: return True
    if os.environ.get("TERM") == "dumb": return False
    if not hasattr(sys.stdout, "fileno"): return False
    try: return os.isatty(sys.stdout.fileno())
    except io.UnsupportedOperation: return sys.stdout.isatty()
```

An environment variable counts when it is present, even empty (the `no-color.org` rule says non-empty, termcolor 2.x does not check the value). From 2.1 the result is cached per call, not per process, so tests can change the environment; Windows relies on colorama or virtual terminal mode.

### 5. PUBLIC NAMES AND COMMAND LINE

`python -m termcolor` prints a demonstration: every colour name on every `on_` background with each attribute, using `cprint`; there are no options. The module needs no third party package.

### 6. EDGE CASES, PLATFORM AND SECURITY NOTES

`text` is not escaped: text that already holds escape sequences nests inside the layers, and an inner `RESET` ends the outer style early (caller concern). `bold` and `dark` are `1` and `2` on most terminals; `blink`, `concealed`, `strike` are often ignored; `concealed` text still copies. `NO_COLOR` set to an empty value disables colour here. Untrusted text can carry OSC sequences (title change, clipboard writes on some terminals); strip control bytes before colouring. `FORCE_COLOR` emits escapes into files and pipes.

### 7. REVERSE ENGINEERED DESIGN IN VETRA SYNTAX

The dictionaries are lookup functions returning the SGR code (or -1); colours and attributes are passed as codes, `None` is 0. The environment is read by the caller and passed as flags. The output is written to a caller buffer; a buffer that is too small returns `ERR_ESCAPE_TEXT_BUFFER_TOO_SMALL` after writing as much as fits.

```vtra
$lang: 1;
$import: $sd::escape_text_color;
$buf[uint8:80] ob;
$fn:"main"() -> int64 {
    $var: uint64 n <- 0;
    $var: Arr[uint64:2] attrs;
    $var: bool on <- escape_text_can_do_colour(0, 0, 0, 0, 0, 0, 1);    # a terminal
    attrs[0] <- 1; attrs[1] <- 4;                               # bold, underline
    $ret escape_text_colored("Hi", escape_text_color_code("red") as uint64, 44, attrs[0:2], 2, 1, ob[0:80], &n);
}
```

Error band E11894..E11901: `ERR_ESCAPE_TEXT_UNKNOWN_COLOR`, `ERR_ESCAPE_TEXT_UNKNOWN_ATTRIBUTE`, `ERR_ESCAPE_TEXT_BUFFER_TOO_SMALL`, `ERR_ESCAPE_TEXT_NOT_IMPLEMENTED`.

```vtra
$export: { escape_text_color_code, escape_text_highlight_code, escape_text_attribute_code, escape_text_can_do_colour, escape_text_colored };
```

### 8. REAL CODE

`vetra/std/devtools/terminal_ui/` (parts `colors`, `stubs`, `errors`; tests `vetra/tests/stdlib/devtools_terminal_ui`, known answers equal to a transcription of the Python layering). Built: the three tables, `colored`, `_can_do_colour`; stubs: `cprint`, environment probing, RGB form. Per-name table: `GAPS.md`.

### 9. EXPORT SECTION

The facade exports the codes and functions above; the package index registers `$std::devtools::terminal_ui`.

---

## PART 4: TERMINAL APP (module part `terminal_app`, converted from textual)

- **NOTE**: This specification reverse engineers the Python package `textual` (application framework, CSS, widgets, themes, `TextArea` code editor with tree-sitter highlighting) and defines **`$std::devtools::terminal_ui`**, a member module of the [`std-devtools`](std-devtools-library.md) package.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (snake_case, `$import`/`$export`, status `int64`, out parameters). Terminal text widgets of the library already exist in `$std::devtools::tui`; this module adds the Textual specific colour, document and name tables and stubs the framework.

#### Table of Contents
1. Purpose and architecture
2. Application, DOM, messages, reactive
3. CSS (TCSS) engine
4. Colour system and themes
5. TextArea and `code_editor`
6. Tree-sitter highlighting
7. Rendering pipeline and drivers
8. Command line (`textual`)
9. Edge cases, platform and security notes
10. Reverse engineered design in Vetra syntax
11. Real code
12. Export section

---

### 1. PURPOSE AND ARCHITECTURE

Textual builds terminal (and web) apps from an asyncio event loop, a widget DOM, a CSS dialect and a Rich based renderer. Layers: **driver** (reads stdin bytes, parses escape sequences into `events.Key`/`Mouse`/`Resize`, writes frames) → **App** (`textual.app.App`, owns the message pump, screen stack, themes, bindings, command palette) → **Screen** (compositor, focus chain, `Screen.query`) → **Widget** (`Widget.render()` returns a Rich renderable or `Visual`; layout by `styles.layout`: vertical, horizontal, grid, dock) → **Compositor** (clips widget `Strip`s into the final line list; `Strip` = list of Rich `Segment(text, style)` with a cached cell length) → driver output with diffing of changed lines.

### 2. APPLICATION, DOM, MESSAGES, REACTIVE

`App(driver_class=None, css_path=None, watch_css=False, ansi_color=False)`: `compose()` yields widgets, `run(headless, inline, mouse, size, auto_pilot)`, `run_async`, `exit(result, return_code, message)`, `push_screen/pop_screen/switch_screen`, `install_screen`, `action_*` methods dispatched by bindings (`BINDINGS = [Binding(key, action, description, show, priority, key_display)]`), `notify(message, title, severity, timeout)`, `theme`/`register_theme`/`available_themes`, `set_class`, `query_one`, `call_later`, `call_after_refresh`, `set_timer`, `set_interval`, `run_worker` and the `@work` decorator (`thread`, `exclusive`, `group`), `suspend()`, `copy_to_clipboard`, `deliver_text`, `simulate_key`, `run_test()` returning a `Pilot` (`press`, `click`, `hover`, `pause`, `resize_terminal`, `exit`). `DOMNode`: `id`, `classes`, `name`, `styles`, `css_path_nodes`, `walk_children`, `query`. `Message` classes use `@on(Message, selector)` handlers and `on_<namespace>_<name>` method naming; `post_message` is thread safe, bubbling is controlled by `Message.bubble`, `stop()`, `prevent_default()`. `reactive(default, layout, repaint, init, always_update, recompose, bindings, toggle_class)` with `watch_<name>`, `validate_<name>`, `compute_<name>`, `var`, `Reactive.set_reactive`, `data_bind`.

### 3. CSS (TCSS)

Parser: tokenizer by regex `Expect` tables (`textual.css.tokenize`), selectors (type, `#id`, `.class`, `:pseudo` (`hover`, `focus`, `disabled`, `dark`, `light`, `inline`, `first-child`, `last-child`, `even`, `odd`), universal `*`, combinators ` `, `>`), specificity tuple `(important, id, class+pseudo, type)`, nesting with `&`, variables `$name: value;`, `@media`, `!important`. About 130 properties (`width height min-* max-* margin padding border (borders: ascii blank dashed double heavy hidden hkey inner none outer panel round solid tab tall thick vkey wide) outline background color text-style (bold italic underline strike reverse) text-align opacity display visibility layout dock layer overflow scrollbar-* grid-size grid-columns grid-rows column-span row-span offset transition align content-align hatch tint background-tint link-* keyline`). Units: `cells`, `%`, `fr`, `w`, `h`, `vw`, `vh`, `auto`. Colours: names (CSS3 + `ansi_*`), `#rgb`, `#rrggbb`, `#rrggbbaa`, `rgb()`, `rgba()`, `hsl()`, `hsla()`, `auto <alpha>%` (contrast text), `$variable`, `$primary-lighten-2`, `$primary 50%`. Computed through `RulesMap`, applied by `Stylesheet.apply(node)`.

### 4. COLOUR SYSTEM AND THEMES

`textual.color.Color(r, g, b, a=1.0, ansi=None, auto=False)`: `parse(text)`, `from_hsl`, `hex`, `rgb`, `hsl`, `brightness` = `(299 r + 587 g + 114 b) / 255000`, `is_light`, `blend(destination, factor, alpha)` (`r = r1 + (r2 - r1) * factor`, int truncation), `lighten(amount)`/`darken(amount)` (HLS lightness shift), `tint`, `with_alpha`, `get_contrast_text(alpha=0.95)` (white if `brightness < 0.5` else black), `multiply_alpha`, `clamped`, `normalized`, `inverse`, `monochrome`, `__add__`. `ColorSystem(primary, secondary, warning, error, success, accent, background, surface, panel, boost, dark, luminosity_spread=0.15, text_alpha=0.95)` generates variables `$primary`, `$primary-lighten-1..3`, `$primary-darken-1..3`, `$primary-muted`, `$text`, `$text-muted`, `$text-disabled`, `$foreground`, `$boost`, ... `Theme(name, primary, secondary, warning, error, success, accent, foreground, background, surface, panel, boost, dark, luminosity_spread, text_alpha, variables)`. Built-in app themes: `textual-dark`, `textual-light`, `nord`, `gruvbox`, `catppuccin-mocha`, `textual-ansi`, `dracula`, `tokyo-night`, `monokai`, `flexoki`, `catppuccin-latte`, `solarized-light`, `solarized-dark`, and further additions per release. `ansi_color=True` maps colours to the terminal palette (`textual-ansi`).

### 5. TEXTAREA AND CODE_EDITOR

`TextArea(text, language, theme, soft_wrap, tab_behavior ('focus'|'indent'), read_only, show_cursor, show_line_numbers, line_number_start, max_checkpoints, name, id, classes, disabled, tooltip, compact)`; `TextArea.code_editor(...)` is the same with `soft_wrap=False`, `tab_behavior='indent'`, `show_line_numbers=True`. Attributes: `text`, `document`, `selection`, `cursor_location`, `cursor_at_start_of_line`, `indent_width`, `indent_type`, `theme`, `language`, `soft_wrap`, `cursor_blink`, `match_cursor_bracket`, `cursor_screen_offset`, `matching bracket`. Methods: `load_text`, `insert`, `delete`, `replace`, `edit(Edit)`, `undo/redo` (checkpoints, 200 default), `move_cursor`, `move_cursor_relative`, `select_all`, `select_line`, `selected_text`, `get_target_document_location`, `wrapped_document`, `register_language(name, language, highlight_query)`, `register_theme(TextAreaTheme)`, `available_languages`, `available_themes`, `clear`, `action_cursor_*`, `action_delete_*`. `Document.get_index_from_location(location)`/`get_location_from_index(index)` use `(row, column)` with column counted in code points; `get_line`, `line_count`, `get_text_range`, `get_size`, `newline` detection (`\n`, `\r\n`, `\r`). Indent: `soft tab` inserts `indent_width - column % indent_width` spaces. Built-in `TextAreaTheme` names: `css`, `monokai`, `dracula`, `github_light`, `vscode_dark`; fields `base_style`, `gutter_style`, `cursor_style`, `cursor_line_style`, `cursor_line_gutter_style`, `bracket_matching_style`, `selection_style`, `syntax_styles` (dict from capture name to Rich `Style`). Languages (with `textual[syntax]`): `python json markdown yaml toml rust html css xml regex sql javascript java go bash`.

### 6. TREE-SITTER HIGHLIGHTING

`textual._tree_sitter` imports `tree_sitter` and the language wheels. For each language a highlight query (`highlights/<lang>.scm`) is compiled to a `Query`; `TextArea._build_highlight_map` runs `query.captures(root_node, start_point, end_point)` for the visible line range, and fills `_highlights: dict[line, list[(start_byte_col, end_byte_col, capture_name)]]`. Capture names like `keyword`, `string`, `comment`, `function`, `number`, `type`, `variable`, `constant`, `operator`, `punctuation.bracket`, `heading.1`, `string.special` are looked up with dotted fallback (`string.special.url` → `string.special` → `string`) in `syntax_styles`. Edits call `tree.edit(...)` then incremental `parser.parse(callback, old_tree)`. Parse is synchronous but bounded by a timeout (`parser.timeout_micros`); invalid trees leave the previous highlights.

### 7. RENDERING PIPELINE AND DRIVERS

Linux/macOS driver: puts stdin in raw mode (`termios`, `tty.setcbreak`), enables the alternate screen `ESC[?1049h`, mouse `ESC[?1000h ESC[?1003h ESC[?1015h ESC[?1006h`, bracketed paste `ESC[?2004h`, Kitty keyboard `ESC[>1u`, synchronized output `ESC[?2026h`; a `XTermParser` state machine turns bytes into `Key` events with the `ANSI_SEQUENCES_KEYS` table (about 500 entries). Windows driver uses the Console API with `ReadConsoleInputW`. Web driver speaks a JSON/binary protocol to a browser (`textual serve`). Headless driver is used in tests. Output: each frame is diffed per line, segments converted to SGR by `Style.render` (truecolor `38;2;r;g;b`, 256 `38;5;n`, 16 `3x/9x`, depending on `ColorSystem` detected from `COLORTERM`/`TERM`).

### 8. COMMAND LINE

`textual run [--dev] [--port P] [--press KEYS] [--screenshot N] [--command] path:App`, `textual console [-x GROUP] [-v] [--port P]`, `textual serve`, `textual keys`, `textual borders`, `textual colors`, `textual diagnose`, `textual easing`, `textual-web`.

### 9. EDGE CASES, PLATFORM AND SECURITY NOTES

East Asian wide characters and emoji use `cell_len` (Unicode width tables); combining marks are zero width. The TextArea tab key by default moves focus (accessibility). `--dev` enables the devtools websocket on localhost: never expose it. Paste events can inject control sequences (the parser strips ESC from bracketed paste). On Windows legacy consoles only 16 colours work. `Color.parse` rejects 4 and 5 digit hex strings.

### 10. REVERSE ENGINEERED DESIGN IN VETRA SYNTAX

Colours are packed `0xRRGGBB` in `uint64`, brightness is scaled by 1000, blend factors are percent (no floats). Documents are byte slices with row/column out parameters. The widget tree, reactive attributes and the CSS engine need classes, closures and async and are stubs.

```vtra
$lang: 1;
$import: $sd::terminal_app_framework;
$fn:"main"() -> int64 {
    $var: uint64 bg <- 0;
    $var: uint64 idx <- 0;
    $var: int64 st <- terminal_app_color_parse_hex("#336699", &bg);
    $var: uint64 fg <- terminal_app_color_contrast_text(bg, 95);            # white blended 95% over the background
    st <- terminal_app_location_to_index("ab\ncd", 1, 1, &idx);             # 4
    $if (terminal_app_language_supported("python")) { st <- 0; }
    $ret st;
}
```

Error band E11878..E11885: `ERR_TERMINAL_APP_BAD_COLOR`, `ERR_TERMINAL_APP_OUT_OF_RANGE`, `ERR_TERMINAL_APP_UNKNOWN_NAME`, `ERR_TERMINAL_APP_BUFFER_TOO_SMALL`, `ERR_TERMINAL_APP_NOT_IMPLEMENTED`. Tree-sitter highlighting is delegated to `$std::syntax_highlighting` and `$std::lint_analysis` token streams when the grammar is a Vetra grammar.

```vtra
$export: { terminal_app_color_parse_hex, terminal_app_color_blend, terminal_app_color_brightness_milli, terminal_app_color_contrast_text, terminal_app_color_hex, terminal_app_document_line_count, terminal_app_location_to_index, terminal_app_index_to_location, terminal_app_indent_spaces, terminal_app_theme_index, terminal_app_textarea_theme_index, terminal_app_language_supported };
```

### 11. REAL CODE

`vetra/std/devtools/terminal_ui/` (parts `color`, `text`, `stubs`, `errors`; tests `vetra/tests/stdlib/devtools_terminal_ui`). Built: hex parse, blend, brightness, contrast text, hex output, document line count, location/index conversions, indent width, theme and language name tables. Subset: `Color.blend` without alpha; no HLS lighten/darken (stub). Stubs: App, CSS, tree-sitter highlighting, frame rendering. Out of scope: drivers, web serve, devtools console. Per-name status in `GAPS.md`.

### 12. EXPORT SECTION

The facade exports the error codes and the functions of section 10; the package index registers the final spelling `$std::devtools::terminal_ui`.

---

## PART 5: FILE VIEW (module part `file_view`, converted from bat)

- **NOTE**: This specification reverse engineers the `bat` command (a `cat` clone with syntax highlighting, paging, git gutter) and its library crate `bat` (`PrettyPrinter`, `Input`, `Controller`, assets). It defines **`$std::devtools::terminal_ui`**, a member module of the [`std-devtools`](std-devtools-library.md) package.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (snake_case, `$import`/`$export`, status `int64`, out parameters). As a command line tool with little API, the public surface documented here is the command line options, the style components, the configuration file keys and the environment variables.
- **NOTE**: Highlighting itself is `$std::syntax_highlighting`; the pager and terminal width belong to [`std-devtools-cli-library`](std-devtools-cli-library.md).

#### Table of Contents
1. Purpose and architecture
2. Command line options
3. Style components and presets
4. Line ranges, tabs, wrapping
5. Configuration file and environment
6. Pipeline internals
7. Edge cases, platform and security notes
8. Reverse engineered design in Vetra syntax
9. Real code
10. Export section

---

### 1. PURPOSE AND ARCHITECTURE

`bat [OPTIONS] [FILE]...` prints files with syntax highlighting, line numbers, a git change gutter, a header and a grid, and starts a pager when the output is longer than the screen. Architecture (Rust): `clap` argument parser → `app::App` (resolves config file, environment, tty state into `bat::config::Config`) → `Controller::run(inputs)` → for each `Input` (`File`, `Stdin`, `Bytes`) → `InputReader` (line reader that handles `\n`, `\r\n`, detects binary content by a NUL byte in the first 1024 bytes and a UTF-16 byte order mark) → `HighlightingAssets` (syntect `SyntaxSet` and `ThemeSet` loaded from the serialized cache `syntaxes.bin`, `themes.bin`, `metadata.yaml` in the cache directory; built with `bat cache --build`) → `Printer` (`InteractivePrinter`: decorations, wrapping, ANSI output; `SimplePrinter` for plain pass-through) → `OutputType` (pager child process or stdout).

### 2. COMMAND LINE OPTIONS

`-A, --show-all` (show non-printable characters: space `·`, tab `→`, newline `␊`, CR `␍`, NUL `␀`, ESC `␛`; implies `--nonprintable-notation` default `unicode`), `--nonprintable-notation <unicode|caret>`, `-p, --plain` (once: style plain; twice `-pp`: also disable the pager), `-l, --language <name>`, `-H, --highlight-line <N:M>` (repeatable), `--file-name <name>` (display and syntax detection name for stdin), `-d, --diff` (only lines with git changes), `--diff-context <N>`, `--tabs <T>` (0 passes tabs to the terminal), `--wrap <auto|never|character>`, `--chop-long-lines`, `--terminal-width <width|+offset|-offset>`, `-n, --number` (style numbers only), `--color <auto|never|always>`, `--italic-text <always|never>`, `--decorations <auto|never|always>`, `-f, --force-colorization`, `--paging <auto|never|always>`, `--pager <command>`, `-m, --map-syntax <glob:syntax>` (repeatable), `--ignored-suffix <suffix>`, `--theme <name>`, `--theme-light`, `--theme-dark`, `--list-themes`, `--squeeze-blank`, `--squeeze-limit <N>`, `--strip-ansi <auto|always|never>`, `--style <components>`, `-r, --line-range <N:M>` (repeatable), `-L, --list-languages`, `-u, --unbuffered`, `--binary <no-printing|as-text>`, `--completion <shell>`, `--no-config`, `--no-custom-assets`, `--lessopen`, `--no-lessopen`, `--config-dir`, `--config-file`, `--cache-dir`, `--diagnostic`, `--acknowledgements`, `-h, --help`, `-V, --version`. Subcommand `bat cache [--build|--clear] [--source <dir>] [--target <dir>] [--blank] [--acknowledgements]`. A name `-` means standard input; with no file names and stdin not a tty, stdin is read.

### 3. STYLE COMPONENTS AND PRESETS

Components: `changes` (git gutter marks `+` added, `~` modified, `-` removed above/below), `grid` (box lines `─ │ ┬ ┼ ┴`), `header` (alias of `header-filename`), `header-filename`, `header-filesize`, `numbers`, `rule` (horizontal rule between files), `snip` (the `8<` marker between disjoint line ranges). Presets: `default` = `changes,grid,header-filename,numbers,snip`; `full` = all components; `plain` = none; `auto` = default when stdout is a terminal, plain otherwise. A list with every item prefixed `+` or `-` edits the default set (`--style=-grid,+rule`); an unprefixed item starts from the empty set. The environment variable `BAT_STYLE` carries the same syntax.

### 4. LINE RANGES, TABS, WRAPPING

`--line-range` forms: `N` (one line), `N:M`, `N:` (to the end), `:M` (from line 1), `N:+K` (N..N+K), `N::C` (context: N-C..N+C, clamped at 1); a start greater than the end is an error (`Invalid line range`). With several ranges, `snip` marks a gap. `--tabs T` replaces a tab by `T - col % T` spaces, the column counted in characters and reset on newline; the default depends on the terminal. Wrapping: `auto` wraps long lines at the terminal width (default when a terminal), `character` wraps at any column, `never` truncates; wrapped continuation lines carry an empty number cell and the grid. Line number cell: right aligned in at least 4 columns, then ` │` with the grid.

### 5. CONFIGURATION FILE AND ENVIRONMENT

The config file (`bat --config-file`; default `~/.config/bat/config`, `%APPDATA%\bat\config`; `BAT_CONFIG_PATH` overrides, `BAT_CONFIG_DIR` the directory) holds one option per line (`--theme="TwoDark"`, `--tabs=4`, `--map-syntax "*.conf:INI"`), `#` comments, shell style quoting. Environment: `BAT_THEME`, `BAT_THEME_DARK`, `BAT_THEME_LIGHT`, `BAT_STYLE`, `BAT_PAGER` (default `less`, with `-FRX` added when the pager is `less`), `PAGER`, `BAT_PAGING`, `BAT_TABS`, `BAT_CACHE_PATH`, `BAT_OPTS`, `NO_COLOR`, `COLORTERM` (`truecolor`/`24bit` selects 24-bit colours, otherwise the 8-bit palette), `LESSOPEN`. Exit status 0 success, 1 error (missing file, bad option).

### 6. PIPELINE INTERNALS

Syntax choice order: `--language`, `--map-syntax` glob mappings, built in file name globs / extensions (after removing `--ignored-suffix`), first line regex (shebang, `<?xml`, ...), else plain text. Highlighting runs syntect's `HighlightLines` per line with the parse state carried across lines; style conversion to ANSI picks 24-bit `38;2;r;g;b` or maps to the 256 palette (`ansi_colours::ansi256_from_rgb`) when truecolor is not announced; the `ansi` theme maps to the 16 terminal colours. The git gutter shells out to libgit2 (`git2::Repository::diff_index_to_workdir`) and records changed line markers per file. Wrapping measures `unicode-width` columns; `--strip-ansi` removes CSI and OSC sequences from the input before highlighting. The pager is launched with the terminal in the normal screen; when `less` is the pager `-R` is added so colours survive and `-F` quits if the output fits one screen.

### 7. EDGE CASES, PLATFORM AND SECURITY NOTES

Binary files print `[bat warning]: Binary content from FILE will not be printed to the terminal (but will be if you pipe the output).` Directories print an error. A pager from `BAT_PAGER` or the config file runs as a command (risk when the config file is writable by others); `--lessopen` preprocessors execute arbitrary programs. Escape sequences in files are passed through unless `--strip-ansi` or `-A` is used. Windows enables virtual terminal processing for colour. Reading the file while it is written can print partial lines. The cache holds compiled assets only; a corrupt cache falls back to the built in set.

### 8. REVERSE ENGINEERED DESIGN IN VETRA SYNTAX

The command line value parsers and the gutter arithmetic are pure and are built; file reading, syntax detection, themes, git and the pager are stubs. Styles are a bit mask (`BAT_STYLE_*`), the open end of a line range is the all ones value.

```vtra
$lang: 1;
$import: $sd::file_viewer;
$buf[uint8:64] cell;
$fn:"main"() -> int64 {
    $var: uint64 mask <- 0;
    $var: uint64 lo <- 0;
    $var: uint64 hi <- 0;
    $var: uint64 n <- 0;
    $var: int64 st <- file_view_style_parse("-grid,+rule", 1, &mask);      # 117
    st <- file_view_parse_line_range("30::5", &lo, &hi);                   # 25 .. 35
    st <- file_view_line_number_cell(7, 20, cell[0:64], &n);               # "   7"
    $ret st;
}
```

Error band E11902..E11909: `ERR_FILE_VIEW_INVALID_STYLE`, `ERR_FILE_VIEW_INVALID_LINE_RANGE`, `ERR_FILE_VIEW_INVALID_CHOICE`, `ERR_FILE_VIEW_BUFFER_TOO_SMALL`, `ERR_FILE_VIEW_NOT_IMPLEMENTED`.

```vtra
$export: { file_view_style_parse, file_view_parse_line_range, file_view_expand_tabs, file_view_parse_choice, file_view_line_number_cell };
```

### 9. REAL CODE

`vetra/std/devtools/terminal_ui/` (parts `options`, `stubs`, `errors`; tests `vetra/tests/stdlib/devtools_terminal_ui`). Built: `--style` parsing, `--line-range` parsing, `--tabs` expansion, choice flags, line number cell. Stubs: `file_view_run`, syntax detection, themes, git changes, pager, cache. Per-option table: `GAPS.md`.

### 10. EXPORT SECTION

The facade exports the codes, the style constants and the functions of section 8; the package index registers `$std::devtools::terminal_ui`.

---

## PART 6: INTERACTIVE SHELL (module part `interactive_shell`, converted from ipython)

- **NOTE**: This specification reverse engineers the Python package `IPython` (interactive shell, input transformation, magics, history, completion, display system, kernel protocol client side) and defines **`$std::devtools::terminal_ui`**, a member module of the [`std-devtools`](std-devtools-library.md) package.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (snake_case, `$import`/`$export`, status `int64`, out parameters).
- **NOTE**: The generic REPL runtime of the standard library is `$std::interactive_shell`; the key and line editing layer is [`std-devtools-terminal-ui-library`](std-devtools-terminal-ui-library.md), the Pygments tokens [`std-devtools-editor-support-library`](std-devtools-editor-support-library.md). This module owns the IPython specific input syntax.

#### Table of Contents
1. Purpose and architecture
2. Input transformation (`IPython.core.inputtransformer2`)
3. Magics (`IPython.core.magics`)
4. History (`IPython.core.history`)
5. Completion (`IPython.core.completer`)
6. Display system and formatters
7. Terminal front end and prompts
8. Kernel and configuration
9. Command line
10. Edge cases, platform and security notes
11. Reverse engineered design in Vetra syntax
12. Real code
13. Export section

---

### 1. PURPOSE AND ARCHITECTURE

`InteractiveShell` (a `traitlets.config.SingletonConfigurable`, `IPython/core/interactiveshell.py`) owns the user namespace (`user_ns`, `user_global_ns`), the hooks (`ExtensionManager`, `DisplayHook`, `DisplayPublisher`, `HistoryManager`, `MagicsManager`, `AliasManager`, `PrefilterManager` in legacy mode, `Completer`), the compile cache and `run_cell(raw_cell, store_history, silent, shell_futures, cell_id)`. `run_cell` flow: `transform_cell` (input transformers) → `ast.parse` → `ast_transformers` (`NodeTransformer`s, for example the `%autoawait` top level `await` wrapper and `%run -t`) → `run_ast_nodes` (the last expression node is compiled in `'single'` mode so its value is displayed; `ast_node_interactivity` = `all | last | last_expr | none | last_expr_or_assign`) → results in `ExecutionResult(execution_count, error_before_exec, error_in_exec, info, result)`. `TerminalInteractiveShell` adds a prompt_toolkit `PromptSession`.

### 2. INPUT TRANSFORMATION

`TransformerManager` (`inputtransformer2.py`) has three phases: `cleanup_transforms` (`leading_empty_lines`, `leading_indent`, `classic_prompt`, `ipython_prompt`), `line_transforms` (none by default), `token_transformers` (`MagicAssign`, `SystemAssign`, `EscapedCommand`, `HelpEnd`). `classic_prompt` strips `>>> ` / `...` (regex `^(\s*)(>>>|\.\.\.)( |$)`) from lines when every line has the prompt; `ipython_prompt` strips `In [N]: ` and `   ...: ` (regex `^(\s*)(In \[\d+\]: |\s*\.\.\.: ?)`). `EscapedCommand` handles a line whose first token is an escape: `ESC_SHELL '!'` (`get_ipython().system(...)`), `ESC_SH_CAP '!!'` (`getoutput`), `ESC_HELP '?'`, `ESC_HELP2 '??'`, `ESC_MAGIC '%'` (`run_line_magic('name', 'rest')`), `ESC_MAGIC2 '%%'` (`run_cell_magic('name', 'line', 'body')`), `ESC_QUOTE ','` (`f("a", "b")`), `ESC_QUOTE2 ';'` (`f("a b")`), `ESC_PAREN '/'` (`f(a, b)`). `HelpEnd` recognises `obj?` and `obj??` at the end of a line. `MagicAssign` is `a = %magic args`; `SystemAssign` is `a = !cmd`. `check_complete(cell)` returns `(status, indent)` with status `complete | incomplete | invalid | unknown`: the cell is run through `tokenize`; an `IncompleteInputError` or an open bracket means `incomplete`; unmatched closing brackets mean `invalid`; if the last non blank line ends with `:` the indent is the last indent plus 4; for an indented last line the cell is incomplete until a blank line follows (the terminal then waits for the extra Enter).

### 3. MAGICS

`MagicsManager.register_function/magic_alias`, decorators `@line_magic`, `@cell_magic`, `@line_cell_magic`, `@magics_class`, `Magics.parse_options(arg_str, opt_str, *long_opts, mode)`. Built in line magics: `%alias %alias_magic %autoawait %autocall %automagic %autoindent %bookmark %cd %clear %colors %conda %config %cpaste %debug %dhist %dirs %doctest_mode %edit %env %gui %hist %history %killbgscripts %load %load_ext %loadpy %logoff %logon %logstart %logstate %logstop %lsmagic %macro %magic %mamba %matplotlib %micromamba %notebook %page %paste %pastebin %pdb %pdef %pdoc %pfile %pinfo %pinfo2 %pip %popd %pprint %precision %prun %psearch %psource %pushd %pwd %pycat %pylab %quickref %recall %rehashx %reload_ext %rerun %reset %reset_selective %run %save %sc %set_env %store %sx %system %tb %time %timeit %unalias %unload_ext %who %who_ls %whos %xdel %xmode`; cell magics: `%%bash %%capture %%debug %%file %%html %%javascript %%js %%latex %%markdown %%perl %%prun %%pypy %%python %%python2 %%python3 %%ruby %%script %%sh %%svg %%sx %%system %%time %%timeit %%writefile`. `%timeit` chooses the loop count so one run takes at least 0.2 s (`-n`, `-r 7`, `-t`, `-c`, `-p precision`, `-q`, `-o`), reporting `mean ± std. dev. of r runs, n loops each`; `%prun` uses `cProfile`; `%debug` post mortem `pdb`; `%run [-i -n -t -d -p -m -G] file args`; `%load_ext` imports an extension with `load_ipython_extension(ip)`.

### 4. HISTORY

`HistoryManager` stores sessions in SQLite `~/.ipython/profile_default/history.sqlite` (tables `sessions(session, start, end, num_cmds, remark)`, `history(session, line, source, source_raw)`, `output_history(session, line, output)`); `hist_file`, `hist_len`, `db_log_output`, `db_cache_size` (default 0), `get_range(session, start, stop, raw, output)`, `get_tail(n, raw, output, include_latest)`, `search(pattern, raw, search_raw, output, n, unique)`, `get_range_by_str(rangestr)`. In memory `input_hist_parsed`, `input_hist_raw`, `output_hist`, `dir_hist`; variables `_`, `__`, `___`, `_i`, `_ii`, `_iii`, `_i<N>`, `_<N>`, `In`, `Out`, `_oh`, `_dh`, `_exit_code`. Range strings (`%history`, `%macro`, `%save`, `%rerun`, `%recall`): `N`, `N-M` (inclusive, becomes `(N, M+1)`), `N-` (to the end), `~S/N-M` (session S back: `0` current), plus whitespace separated lists and `%history -g pattern`.

### 5. COMPLETION

`IPCompleter` combines `Completer` (python namespace attribute completion), `file_matches`, `magic_matches`, `python_matches`, `python_func_kw_matches`, `dict_key_matches`, `latex_matches` (`\alpha` to unicode via `latex_symbols`), `unicode_name_matches` (`\N{...}`), `fwd_unicode_match`, and Jedi (`use_jedi=True`, `jedi_matcher`), with the `CompletionSplitter` (delimiters ` \t\n` + `` `!@#$^&*()=+[{]}\|;:'",<>? ``, so `.`, `%` and `/` stay in the word). `complete(text, line_buffer, cursor_pos)` returns `(text, matches)`; the `completions()` generator yields `Completion(start, end, text, type, signature, _origin)`. `greedy`, `evaluation`, `limit_to__all__`, `merge_completions`, `omit__names`, `suppress_competing_matchers` are traits.

### 6. DISPLAY SYSTEM AND FORMATTERS

`DisplayFormatter.format(obj, include, exclude)` returns `(format_dict, metadata)` using the registered formatters for `text/plain`, `text/html`, `text/markdown`, `text/latex`, `application/json`, `application/javascript`, `image/png`, `image/jpeg`, `image/svg+xml`, `application/pdf`, looked up by `_repr_<format>_` methods and the `for_type` registry. `display(*objs, include, exclude, metadata, transient, display_id, raw, clear)`, `update_display`, `clear_output(wait)`, `Image`, `HTML`, `Markdown`, `Math`, `Latex`, `SVG`, `JSON`, `Audio`, `Video`, `YouTubeVideo`, `IFrame`, `FileLink`, `FileLinks`, `Code`, `ProgressBar`. The `pretty` module (`RepresentationPrinter`, `PrettyPrinter` with Wadler style groups, `max_width` 79, `max_seq_length` 1000) renders `text/plain`.

### 7. TERMINAL FRONT END AND PROMPTS

Prompts: input `In [N]: `, continuation `...: ` right justified to the width of the input prompt (`   ...: ` for N below 10), output `Out[N]: `. `TerminalInteractiveShell` options: `autoindent`, `colors` (`NoColor`, `Linux`, `LightBG`, `Neutral`), `highlighting_style` (a Pygments style), `editing_mode` (`emacs` | `vi`), `simple_prompt`, `confirm_exit`, `term_title`, `autosuggestions_provider` (`NavigableAutoSuggestFromHistory`), `display_completions` (`multicolumn` | `column` | `readlinelike`), `space_for_menu`, `mouse_support`, `prompt_includes_vi_mode`, `extra_open_editor_shortcuts`, `emacs_bindings_in_vi_insert_mode`, `shortcuts`; key bindings: `Enter` executes when `check_complete` is `complete`, `Esc Enter`/`Meta-Enter` inserts a newline, `F2` opens the editor, `Ctrl-O` newline, `Ctrl-D` exits on empty input.

### 8. KERNEL AND CONFIGURATION

The kernel (`ipykernel`) speaks the Jupyter messaging protocol over ZeroMQ (shell, iopub, stdin, control, heartbeat sockets; JSON messages signed with HMAC-SHA256 over `header`, `parent_header`, `metadata`, `content`, delimiter `<IDS|MSG>`); message types `execute_request/reply`, `inspect_request`, `complete_request`, `history_request`, `is_complete_request` (the same `check_complete`), `kernel_info_request`, `shutdown_request`, `comm_*`. Configuration: `traitlets` `Config` objects from `ipython_config.py` and `ipython_kernel_config.py` in `~/.ipython/profile_<name>` (`IPYTHONDIR`), command line `--TerminalInteractiveShell.autoindent=False`, aliases `--profile`, `--colors`, `--pylab`, `--matplotlib`, `-c`, `-m`, `-i`.

### 9. COMMAND LINE

`ipython [options] [file] [args]`, subcommands `profile (create|list|locate)`, `kernel`, `kernelspec`, `history (trim|clear)`, `locate`, `console`. Options: `--simple-prompt`, `--no-banner`, `--no-confirm-exit`, `--no-autoindent`, `--classic`, `--pdb`, `--quick`, `--i`, `--no-term-title`, `--autocall=0|1|2`, `--colors=...`, `--log-level`, `--ipython-dir`, `--gui=...`, `--ext=...`, `--logappend`, `--profile-dir`, `--help-all`, `--version`, `--sys-info`.

### 10. EDGE CASES, PLATFORM AND SECURITY NOTES

The shell evaluates arbitrary code and shell commands (`!`, `%sx`, `%%bash`); kernel sockets must bind to localhost with a key. Pasted prompts (`>>> `, `In [1]:`) are stripped only when every line carries one. Triple quoted strings and backslash continuations make a cell incomplete; strings in comments never open brackets. Unicode column widths matter for prompt alignment. `%timeit` measures with `timeit.Timer` (disables GC). History SQLite files are shared between sessions (locking; retry with `OperationalError` handling). On Windows `%%bash` needs WSL.

### 11. REVERSE ENGINEERED DESIGN IN VETRA SYNTAX

Line kinds are `IP_LINE_*` constants; completeness is `INTERACTIVE_SHELL_COMPLETE|INTERACTIVE_SHELL_INCOMPLETE|INTERACTIVE_SHELL_INVALID` with the suggested indent in an out parameter; history ranges are (session, start, stop exclusive, 0 stop = to the end). The shell, display system, kernel and SQLite history are stubs; `$std::interactive_shell` supplies the generic loop.

```vtra
$lang: 1;
$import: $sd::interactive_shell_enhanced;
$fn:"main"() -> int64 {
    $var: uint64 indent <- 0;
    $var: uint64 kind <- interactive_shell_classify_line("%%timeit -n 3");        # INTERACTIVE_SHELL_LINE_CELL_MAGIC
    $var: uint64 st <- interactive_shell_check_complete("if x:", &indent);        # INTERACTIVE_SHELL_INCOMPLETE, indent 4
    $var: uint64 sess <- 0;
    $var: uint64 lo <- 0;
    $var: uint64 hi <- 0;
    $var: int64 r <- interactive_shell_parse_range("~2/3-5", &sess, &lo, &hi);    # 2, 3, 6
    $ret r;
}
```

Error band E11910..E11917: `ERR_INTERACTIVE_SHELL_BAD_RANGE`, `ERR_INTERACTIVE_SHELL_BUFFER_TOO_SMALL`, `ERR_INTERACTIVE_SHELL_NO_MAGIC`, `ERR_INTERACTIVE_SHELL_NOT_IMPLEMENTED`.

```vtra
$export: { interactive_shell_classify_line, interactive_shell_magic_name, interactive_shell_strip_prompt, interactive_shell_check_complete, interactive_shell_parse_range, interactive_shell_prompt, interactive_shell_completion_start };
```

### 12. REAL CODE

`vetra/std/devtools/terminal_ui/` (parts `input`, `stubs`, `errors`; tests `vetra/tests/stdlib/devtools_terminal_ui`). Built: line classification, magic name, prompt stripping, check_complete (subset), history range token, prompts, completion start. Stubs: `run_cell`, magics, system, history fetch, completer, kernel. Per-name table: `GAPS.md`.

### 13. EXPORT SECTION

The facade exports the codes, the line kind constants and the functions above; the package index registers `$std::devtools::terminal_ui`.

---

## PART 7: PROMPT REPL (module part `prompt_repl`, converted from ptpython)

- **NOTE**: This specification reverse engineers the Python package `ptpython` (REPL and embeddable shell on prompt_toolkit, plus the `ptipython` and `ptpython` commands) and defines **`$std::devtools::terminal_ui`**, a member module of the [`std-devtools`](std-devtools-library.md) package.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (snake_case, `$import`/`$export`, status `int64`, out parameters).
- **NOTE**: ptpython is a thin layer over [`std-devtools-terminal-ui-library`](std-devtools-terminal-ui-library.md) (editing, completion menu, rendering) and shares IPython syntax with [`std-devtools-terminal-ui-library`](std-devtools-terminal-ui-library.md); the code module imports `devtools/interactive_shell_enhanced` for the completeness scan and the `In [N]` prompt.

#### Table of Contents
1. Purpose and architecture
2. `PythonInput` options
3. Key bindings
4. Completion, signature, docstring
5. Prompts and output
6. Embedding API
7. Configuration file and command line
8. Edge cases, platform and security notes
9. Reverse engineered design in Vetra syntax
10. Real code
11. Export section

---

### 1. PURPOSE AND ARCHITECTURE

Modules: `ptpython/python_input.py` (`PythonInput`: the configuration object and the prompt_toolkit `Application` factory, `PythonCommandLineInterface` historic), `ptpython/repl.py` (`PythonRepl(PythonInput)`: `run_async`, `run`, `_process_text`, `_execute`, `_compile_with_flags`, `_store_eval_result`, `show_result`, `_handle_exception`, `get_compiler_flags`, `PythonRepl.run_and_show_expression`, `embed`, `run_config`, `enable_deprecation_warnings`), `ptpython/key_bindings.py` (`load_python_bindings`, `load_sidebar_bindings`, `load_confirm_exit_bindings`, `load_exit_confirmation`), `ptpython/layout.py` (`create_layout`, `PythonSidebar`, `PythonSidebarNavigation`, `SignatureToolbar`, `PythonPromptMargin`, `CompletionVisualisation`, `status_bar`, `show_sidebar_button_info`, `meta_enter_message`, `exit_confirmation`, `show_docstring`), `ptpython/completer.py` (`PythonCompleter`, `DictionaryCompleter`, `HidePrivateCompleter`), `ptpython/validator.py` (`PythonValidator`), `ptpython/prompt_style.py` (`PromptStyle`, `IPythonPrompt`, `ClassicPrompt`), `ptpython/style.py` (`generate_style`, `default_ui_style`, `get_all_code_styles` = every Pygments style, `get_all_ui_styles`), `ptpython/lexer.py` (`PtpythonLexer` on `PygmentsLexer(PythonLexer)` plus magic detection), `ptpython/history_browser.py` (`PythonHistory`, F3), `ptpython/ipython.py` (`IPythonInput`, `IPythonValidator`, `IPythonCompleter`, `embed`), `ptpython/entry_points/run_ptpython.py` and `run_ptipython.py`, `ptpython/eventloop.py`, `ptpython/printer.py` (`OutputPrinter`), `ptpython/signatures.py` (`Signature`, `Parameter`, `get_signatures_using_jedi`, `get_signatures_using_eval`), `ptpython/utils.py` (`unindent_code`, `get_jedi_script_from_document`, `document_is_multiline_python`, `if_mousedown`, `get_ptpython_dict`). Flow: Application loop → buffer accept → `PythonRepl._process_text(line)` → compile `exec`/`eval` with `ast.PyCF_ALLOW_TOP_LEVEL_AWAIT` flags (so `await` works) → run in a thread or the event loop → `show_result` via `OutputPrinter` (pretty printed with Pygments tokens).

### 2. PYTHONINPUT OPTIONS

`PythonInput(get_globals, get_locals, history_filename, vi_mode, color_depth, input, output, extra_key_bindings, create_app, _completer, _validator, _lexer, _extra_layout_body, _extra_toolbars, _extra_buffer_processors, _accept_action, _on_exit, ...)`. Options (attributes settable in `config.py`): `show_signature`, `show_docstring`, `show_meta_enter_message`, `completion_visualisation` (`CompletionVisualisation.NONE | POP_UP | MULTI_COLUMN | TOOLBAR`), `completion_menu_scroll_offset`, `show_line_numbers`, `show_status_bar`, `wrap_lines`, `complete_while_typing`, `paste_mode`, `confirm_exit`, `accept_input_on_enter` (default 2), `enable_open_in_editor`, `enable_system_bindings`, `enable_input_validation`, `enable_history_search`, `enable_auto_suggest`, `enable_mouse_support`, `highlight_matching_parenthesis`, `vi_mode`, `insert_blank_line_after_output`, `insert_blank_line_after_input`, `enable_syntax_highlighting`, `enable_dictionary_completion`, `enable_fuzzy_completion`, `enable_output_formatting`, `complete_private_attributes` (`never | if-no-public | always`, `CompletePrivateAttributes`), `swap_light_and_dark`, `vi_start_in_navigation_mode`, `vi_keep_last_used_mode`, `min_brightness`, `max_brightness`, `code_colorscheme`, `ui_colorscheme`, `color_depth`, `title`, `cursor_shape_config`, `history_file`, `prompt_style` (`classic` or `ipython`), `show_exit_confirmation`, `options` (list of `OptionCategory` / `Option` displayed in the F2 sidebar: each `Option(title, description, get_current_value, get_values)` where `get_values` maps names to callbacks).

### 3. KEY BINDINGS

`Enter` (`handle_enter`): `empty_lines_required = accept_input_on_enter or 10000`; in paste mode, or with text after the cursor that is not blank, insert a newline with auto indent (`auto_newline`: copies the indent of the current line, plus four spaces when the text before the cursor ends with `:`, unindents after `return`, `pass`, `break`, `continue`, `raise` is not done); else if the document is not multi line python (`document_is_multiline_python`: contains `\n`, ends in a multi line string, or `text.rstrip()` ends with `:` or is an incomplete block per `PythonValidator`) the input is accepted at once (`b.validate_and_handle()`); a multi line input is accepted only when `document.text.replace(' ', '').endswith('\n' * (empty_lines_required - 1))` and the text has content (otherwise a plain newline is inserted). `Meta-Enter` (`escape enter`) always accepts. `F1` help, `F2` sidebar of options (arrows/enter/`space` toggle), `F3` history browser, `F4` toggle vi/emacs, `F6` paste mode, `F7` open the whole input in `$EDITOR` (`Ctrl-X Ctrl-E` too), `Tab`/`Shift-Tab` complete or indent (at the start of a line or after whitespace `Tab` inserts four spaces), `Ctrl-C` cancels input, `Ctrl-D` exits on empty input (with confirmation when `confirm_exit`), `Ctrl-Z` suspends, `Ctrl-L` clear screen, `Ctrl-R` history search, `Ctrl-Space` start completion, `Backspace` removes four spaces of indentation at once, `Ctrl-Left/Right` word moves.

### 4. COMPLETION, SIGNATURE, DOCSTRING

`PythonCompleter(get_globals, get_locals, get_jedi_script_from_document...)`: Jedi completions (`jedi.Interpreter(text, [locals, globals])`, then `script.complete(column, line)`) with fallback to `rlcompleter`-style `eval` of the attribute prefix in the namespace; `DictionaryCompleter` completes keys of `d["`; `HidePrivateCompleter` hides `_name` unless the typed text starts with `_`; fuzzy matching via prompt_toolkit `FuzzyCompleter` when `enable_fuzzy_completion`. The signature toolbar shows the call under the cursor (`Signature.get_display_text` with the current parameter highlighted, `bracket_start`, `index`); the docstring (F1 or `show_docstring`) is the `inspect.getdoc` of the object. `PythonValidator.validate(document)` runs `ast.parse` with the REPL flags; a `SyntaxError` becomes `ValidationError(cursor_position, message)`; incomplete input that is a multi line block is accepted only with the trailing blank line.

### 5. PROMPTS AND OUTPUT

`ClassicPrompt`: input `>>> `, continuation `... `, output none. `IPythonPrompt(python_input)`: `In [N]: `, continuation `...: ` right aligned to the width of `In [N]: `, output `Out[N]: ` (`python_input.current_statement_index`). `OutputPrinter` formats results with `pprint.pformat`/`repr` limited by terminal width, colours by `PygmentsLexer(PythonLexer)` with the selected `code_colorscheme`; exceptions use `traceback` with the REPL frames removed (`_handle_exception`, `TracebackException`).

### 6. EMBEDDING API

`embed(globals=None, locals=None, configure=None, vi_mode=False, history_filename=None, title=None, startup_paths=None, patch_stdout=False, return_asyncio_coroutine=False)` and `embed_async`; `PythonRepl.run_async`, `PythonRepl.run`, `repl.add_key_binding(...)`. `ptpython.ipython.embed` gives `ptipython`. Hooks: `repl.exit_message`, `repl.show_result`, `repl.get_input_prompt`, `repl.get_output_prompt`, `repl.get_compiler_flags`.

### 7. CONFIGURATION FILE AND COMMAND LINE

The config file `$XDG_CONFIG_HOME/ptpython/config.py` (default `~/.config/ptpython/config.py`; `--config-dir`) defines `configure(repl)` which assigns options (`repl.vi_mode = True`, `repl.use_code_colorscheme('pastie')`, `repl.add_key_binding('c-b')`). History: `~/.local/share/ptpython/history` (`--history-file`). Command line: `ptpython [--vi] [--config-dir DIR] [--history-file FILE] [-i] [--asyncio] [--light-bg] [--dark-bg] [--no-colors] [--version] [-h] [script.py] [args...]`; `-i` runs the script and enters the REPL, `--asyncio` runs on an asyncio loop, `--light-bg`/`--dark-bg` pick the style brightness; `ptipython` is the same with IPython input. Environment `PYTHONSTARTUP` is executed first; `PTPYTHON_CONFIG_HOME`.

### 8. EDGE CASES, PLATFORM AND SECURITY NOTES

The config file is executed Python: it has full user privileges. Jedi evaluation of `d[...]` and attribute access may call properties with side effects when `jedi` interpreter mode is on (use `enable_dictionary_completion` with care). Pasted text with blank lines inside a block is rejected unless paste mode is on. Wide characters in the prompt shift the status bar; mouse support interferes with terminal selection. Windows works through `prompt_toolkit` `Win32Output`; `ptipython` needs IPython. Input to `exec` may block the loop unless run in a thread.

### 9. REVERSE ENGINEERED DESIGN IN VETRA SYNTAX

The decisions of the REPL that are pure functions of the text are built: the Enter rule (`PTP_ENTER_*`), auto indent, option kinds and prompt strings. The loop, embedding and config execution are stubs; the line editor is the prompt_toolkit module and the evaluator the language's own `$std::interactive_shell`.

```vtra
$lang: 1;
$import: $sd::prompt_repl;
$buf[uint8:32] ob;
$fn:"main"() -> int64 {
    $var: uint64 n <- 0;
    $var: uint64 act <- prompt_repl_enter_action("if x:\n    y\n    ", 1, 2, 0);   # PROMPT_REPL_ENTER_ACCEPT
    $var: uint64 ind <- prompt_repl_auto_indent("if x:");                            # 4
    $var: int64 st <- prompt_repl_prompt(1, 12, 1, ob[0:32], &n);                    # "    ...: "
    $ret st;
}
```

Error band E11918..E11925: `ERR_PROMPT_REPL_UNKNOWN_OPTION`, `ERR_PROMPT_REPL_BAD_ARGUMENT`, `ERR_PROMPT_REPL_BUFFER_TOO_SMALL`, `ERR_PROMPT_REPL_NOT_IMPLEMENTED`.

```vtra
$export: { prompt_repl_enter_action, prompt_repl_auto_indent, prompt_repl_option_kind, prompt_repl_prompt };
```

### 10. REAL CODE

`vetra/std/devtools/terminal_ui/` (parts `repl`, `stubs`, `errors`; tests `vetra/tests/stdlib/devtools_terminal_ui`). Built or subset: the Enter rule, auto indent, option kinds, prompts; imports `devtools/interactive_shell_enhanced` (`interactive_shell_check_complete`, `interactive_shell_prompt`). Stubs: REPL loop, embed, config, signature, command line. Per-name table: `GAPS.md`.

### 11. EXPORT SECTION

The facade exports the codes, the `PROMPT_REPL_*` constants and the functions of section 9; the package index registers `$std::devtools::terminal_ui`.

---

## PART 8: LINE EDITOR (module part `line_editor`, converted from prompt_toolkit)

- **NOTE**: This specification reverse engineers the Python package `prompt_toolkit` (3.x: `PromptSession`, `Application`, layout, buffers, key bindings, completion, history, input and output backends) and defines **`$std::devtools::terminal_ui`**, a member module of the [`std-devtools`](std-devtools-library.md) package.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (snake_case, `$import`/`$export`, status `int64`, out parameters). Cell widths come from `$std::devtools::tui` (`tui_wcwidth`), imported, not copied.
- **NOTE**: The REPLs built on this library are [`std-devtools-terminal-ui-library`](std-devtools-terminal-ui-library.md) and [`std-devtools-terminal-ui-library`](std-devtools-terminal-ui-library.md); the generic readline layer is `$std::devtools::cli`.

#### Table of Contents
1. Purpose and architecture
2. Document and Buffer
3. Key system and key bindings
4. Input: VT100 parser
5. Output: Vt100_Output and renderer
6. Layout and widgets
7. Completion, validation, history, auto suggest
8. Shortcuts (`prompt`, dialogs)
9. Edge cases, platform and security notes
10. Reverse engineered design in Vetra syntax
11. Real code
12. Export section

---

### 1. PURPOSE AND ARCHITECTURE

prompt_toolkit is a pure Python library for line editing (`prompt()`, a readline replacement) and full screen applications. Data flow: `Input` (raw terminal read, `Vt100Input` → `Vt100Parser` → `KeyPress` objects) → `Application` (`key_processor`, `KeyProcessor` with key binding registry, `Layout`, focus) → `Renderer` (computes the new `Screen` from `Layout.container.write_to_screen`, diffs against the previous `Screen` with `_output_screen_diff`) → `Output` (`Vt100_Output` for POSIX and ConEmu, `Win32Output` for the legacy console). Async: the `Application.run_async` coroutine uses `asyncio`; `run()` wraps it in an event loop; invalidation is throttled by `min_redraw_interval` and `max_render_postpone_time`.

### 2. DOCUMENT AND BUFFER

`Document(text='', cursor_position=None, selection=None)` is immutable: `text`, `cursor_position`, `selection`, `current_char`, `char_before_cursor`, `text_before_cursor`, `text_after_cursor`, `current_line`, `current_line_before_cursor`, `current_line_after_cursor`, `lines`, `line_count`, `cursor_position_row`, `cursor_position_col` (code point count), `is_cursor_at_the_end`, `is_cursor_at_the_end_of_line`, `leading_whitespace_in_current_line`, `translate_index_to_position`, `translate_row_col_to_index`, `find(sub, in_current_line, include_current_position, ignore_case, count)`, `find_all`, `find_backwards`, `find_next_word_beginning(count, WORD)`, `find_next_word_ending(include_current_position, count, WORD)`, `find_previous_word_beginning(count, WORD)`, `find_previous_word_ending`, `find_start_of_previous_word`, `find_boundaries_of_current_word(WORD, include_leading_whitespace, include_trailing_whitespace)`, `find_matching_bracket_position(start_pos, end_pos)`, `find_enclosing_bracket_left/right`, `get_word_before_cursor(WORD, pattern)`, `get_word_under_cursor`, `get_cursor_left/right_position`, `get_cursor_up/down_position`, `get_start_of_line_position`, `get_end_of_line_position`, `get_column_cursor_position`, `selection_range`, `selection_ranges`, `selection_range_at_line`, `paste_clipboard_data`, `empty_line_count_at_the_end`, `is_cursor_at_the_end`. Words: `_FIND_WORD_RE = ([a-zA-Z0-9_]+|[^a-zA-Z0-9_\s]+)` (a run of word characters or a run of other non blank characters), `_FIND_BIG_WORD_RE = ([^\s]+)`. `find_next_word_beginning` returns the offset of the next match that starts after the cursor (a match at the cursor is skipped), `find_start_of_previous_word` the negative offset of the last match before the cursor. `Buffer(completer, auto_suggest, history, validator, tempfile_suffix, name, complete_while_typing, validate_while_typing, enable_history_search, document, accept_handler, read_only, multiline, on_text_changed, on_text_insert, on_cursor_position_changed, on_completions_changed, on_suggestion_set)` holds `text`, `cursor_position`, `selection_state`, undo stack (`_undo_stack`, `save_to_undo_stack`), `history_search_text`, `working_lines`, `complete_state`, `validation_state`; operations `insert_text(data, overwrite, move_cursor, fire_event)`, `delete_before_cursor`, `delete`, `transform_current_line`, `newline(copy_margin)`, `auto_up/auto_down`, `history_forward/backward`, `complete_next/previous`, `start_completion`, `validate`, `validate_and_handle`, `reset`, `undo`, `redo`, `cut_selection`, `copy_selection`, `open_in_editor`, `yank_nth_arg`, `yank_last_arg`, `swap_characters_before_cursor`, `join_next_line`.

### 3. KEY SYSTEM AND KEY BINDINGS

`Keys` enum: `Escape`, `ControlA`..`ControlZ` (`c-a`..`c-z`), `ControlAt` (`c-@`), `ControlBackslash`, `ControlSquareClose`, `ControlCircumflex`, `ControlUnderscore`, `Left/Right/Up/Down`, `Home`, `End`, `Insert`, `Delete`, `PageUp`, `PageDown`, `BackTab` (`s-tab`), `F1`..`F24`, `ControlLeft` ... `ShiftLeft` ..., `ControlShiftLeft`, `ScrollUp/Down`, `Vt100MouseEvent`, `BracketedPaste`, `CPRResponse`, `WindowsMouseEvent`, `Any`, `Ignore`; aliases `Enter = ControlM`, `Tab = ControlI`, `Backspace = ControlH`. Codes: `c-a`..`c-z` are bytes 1..26, `c-i` is 9, `c-m` is 13. `KeyBindings.add(*keys, filter, eager, is_global, save_before, record_in_macro)`; chords like `('escape', 'f')` for Meta-f; `Filter` objects (`has_focus`, `vi_mode`, `emacs_mode`, `is_multiline`, `completion_is_selected`, `has_selection`, `is_searching`, `in_paste_mode`, `shift_selection_mode`, `buffer_has_focus`, `has_completions`, `vi_insert_mode`, ...) composed by `&`, `|`, `~`. Presets: `load_basic_bindings` (enter, tab, delete, `Any`), `load_emacs_bindings` (`c-a c-e c-b c-f c-k c-u c-w c-y c-t c-d c-l c-r c-s c-x c-x`, `escape b/f/d/backspace`, `c-_` undo, `escape .` yank last arg), `load_vi_bindings` (normal, insert, visual, replace, text objects `iw aw i( a( i" a"`, registers, macros `q @`, `.` repeat), `load_mouse_bindings`, `load_auto_suggest_bindings`, `load_cpr_bindings`. `KeyProcessor` keeps the `input_queue`, matches the longest eager prefix; `flush` after `ttimeoutlen` (0.5 s) and `timeoutlen` (1.0 s) resolves ambiguous prefixes like Escape.

### 4. INPUT: VT100 PARSER

`Vt100Parser` is a generator state machine: it feeds characters through the prefix tree `ANSI_SEQUENCES` (`prompt_toolkit.input.ansi_escape_sequences`: about 150 entries, `\x1b[A` `Keys.Up`, `\x1b[1;5C` `Keys.ControlRight`, `\x1b[3~` `Keys.Delete`, `\x1b[Z` `Keys.BackTab`, `\x1bOP` `F1`, `\x1b[11~` `F1`, `\x1b[15~` `F5`, `\x1b[17~` `F6`, `\x1b[23~` `F11`, `\x1b[200~` bracketed paste start (paste ends at `\x1b[201~`), `\x1b[<...M` SGR mouse, `\x1b[row;colR` cursor position report). Unmatched escape prefixes are retried one character shorter (`_get_match`, `_input_parser_generator`). xterm modifier parameter `m` means `1 + shift(1) + alt(2) + ctrl(4)`. `Vt100Input` puts the tty in raw mode (`termios`, `cbreak`), reads via `os.read(fd, 1024)`, decodes UTF-8 incrementally; a lone `\x1b` is flushed by timeout. `Win32Input` uses `ReadConsoleInputW` events.

### 5. OUTPUT: VT100_OUTPUT AND RENDERER

`Vt100_Output` writes buffered text: `cursor_goto(row, column)` is `ESC[row;columnH` (1 based), `cursor_up/down/forward/backward(n)`, `erase_screen` (`ESC[2J ESC[H`), `erase_end_of_line` (`ESC[K`), `erase_down` (`ESC[J`), `enter_alternate_screen` (`ESC[?1049h`), `quit_alternate_screen` (`ESC[?1049l`), `enable_mouse_support` (`ESC[?1000h ESC[?1003h ESC[?1015h ESC[?1006h`), `enable_bracketed_paste` (`ESC[?2004h`), `hide_cursor` (`ESC[?25l`), `show_cursor` (`ESC[?25h`), `set_title` (`ESC]2;title BEL`), `reset_attributes` (`ESC[0m`), `set_attributes(attrs, color_depth)`, `ask_for_cpr` (`ESC[6n`), cursor shape (`ESC[n q`), `flush`. Colour depth (`ColorDepth`: `DEPTH_1_BIT`, `DEPTH_4_BIT`, `DEPTH_8_BIT`, `DEPTH_24_BIT`) from `PROMPT_TOOLKIT_COLOR_DEPTH`, `NO_COLOR`, `TERM` and `COLORTERM`; 8 bit uses `_256_colors` (nearest cube/grey colour), 4 bit the ANSI table by distance. `get_cwidth(text)` sums `wcwidth` of code points (zero for combining, two for wide); `Renderer.render(app, layout, is_done)` writes only changed rows (`_output_screen_diff` using `previous_screen`, `current_pos`, `last_style`), handles terminals that do not report size.

### 6. LAYOUT AND WIDGETS

Containers: `HSplit`, `VSplit`, `FloatContainer` with `Float`, `Window` (`content`, `width`, `height`, `wrap_lines`, `dont_extend_width`, `ignore_content_width`, `left_margins`, `right_margins`, `scroll_offsets`, `allow_scroll_beyond_bottom`, `get_vertical_scroll`, `style`, `z_index`), `ConditionalContainer`, `DynamicContainer`, `ScrollablePane`, `Dimension(min, max, weight, preferred)`. Controls: `BufferControl`, `FormattedTextControl`, `SearchBufferControl`, `DummyControl`, `UIControl`; margins `NumberedMargin`, `ScrollbarMargin`, `ConditionalMargin`, `PromptMargin`. Processors: `HighlightSearchProcessor`, `HighlightSelectionProcessor`, `HighlightMatchingBracketProcessor`, `PasswordProcessor`, `BeforeInput`, `AfterInput`, `AppendAutoSuggestion`, `ConditionalProcessor`, `ShowLeadingWhiteSpaceProcessor`, `ShowTrailingWhiteSpaceProcessor`, `TabsProcessor`, `DisplayMultipleCursors`, `ReverseSearchProcessor`. Widgets: `TextArea`, `Label`, `Button`, `Frame`, `Shadow`, `Box`, `VerticalLine`, `HorizontalLine`, `RadioList`, `CheckboxList`, `Checkbox`, `ProgressBar`, `Dialog`, `MenuContainer`, `MenuItem`, `SearchToolbar`, `SystemToolbar`, `FormattedTextToolbar`, `ValidationToolbar`, `CompletionsToolbar`, `CompletionsMenu`, `MultiColumnCompletionsMenu`. Formatted text: `HTML`, `ANSI`, `FormattedText`, `to_formatted_text`, `fragment_list_width`, `merge_formatted_text`. Styles: `Style.from_dict`, `Attrs(color, bgcolor, bold, underline, strike, italic, blink, reverse, hidden, dim)`, `pygments_token_to_classname`, `style_from_pygments_cls`, `merge_styles`, `default_ui_style`, `default_pygments_style`.

### 7. COMPLETION, VALIDATION, HISTORY, AUTO SUGGEST

`Completer.get_completions(document, complete_event)` yields `Completion(text, start_position, display, display_meta, style, selected_style)`; ready made `WordCompleter`, `PathCompleter`, `ExecutableCompleter`, `NestedCompleter`, `FuzzyCompleter`, `FuzzyWordCompleter`, `ThreadedCompleter`, `DummyCompleter`, `DynamicCompleter`, `merge_completers`; `CompleteEvent(text_inserted, completion_requested)`. `Validator.validate(document)` raises `ValidationError(cursor_position, message)`; `Validator.from_callable`, `ThreadedValidator`, `ConditionalValidator`, `DummyValidator`. `History` (`load_history_strings`, `store_string`, `append_string`, `get_strings`), `InMemoryHistory`, `FileHistory(filename)`, `ThreadedHistory`, `DummyHistory`. The `FileHistory` file format: every entry is stored as `"\n# <datetime str(datetime.now())>\n"` followed by one line per entry line prefixed with `+` and ended by `\n`; loading reads lines, a line starting with `+` is appended (prefix removed) to the current entry, any other line closes the current entry, and the final entry is closed at end of file; the entries are returned newest first by `get_strings`. `AutoSuggest`: `AutoSuggestFromHistory` (last history string starting with the current text), `ThreadedAutoSuggest`, `ConditionalAutoSuggest`, `DynamicAutoSuggest`; accepted with `Right` or `c-e`.

### 8. SHORTCUTS

`prompt(message, history, complete_while_typing, auto_suggest, completer, validator, lexer, vi_mode, ..., default, accept_default, ...)`, `PromptSession(...)`, `confirm`, `create_confirm_session`, `print_formatted_text`, `clear`, `set_title`, `choice`, `radiolist_dialog`, `yes_no_dialog`, `button_dialog`, `input_dialog`, `message_dialog`, `progress_dialog`, `ProgressBar`, `create_app_session`, `CompleteStyle` (`COLUMN`, `MULTI_COLUMN`, `READLINE_LIKE`), `print_container`. Console scripts: none; the `prompt_toolkit.contrib.telnet` and `contrib.ssh` servers and `contrib.regular_languages` (grammar based completion) exist.

### 9. EDGE CASES, PLATFORM AND SECURITY NOTES

Wide characters and emoji are two cells; ZWJ sequences are measured per code point, which overestimates. Bracketed paste prevents pasted text being interpreted as key bindings; disabling it lets pasted control sequences run bindings. A lone Escape needs `ttimeoutlen` to be told from a sequence prefix; over slow SSH links an arrow key can split. Windows: `Win32Output` has no 24 bit colour on legacy consoles; `ConEmu`/`Windows Terminal` use VT mode. The CPR (`ESC[6n`) reply can be injected by a hostile remote program and mis-position the cursor. Telnet and SSH servers expose the application to remote users. `FileHistory` is plain text and keeps passwords typed with `is_password=False`.

### 10. REVERSE ENGINEERED DESIGN IN VETRA SYNTAX

Key codes are `uint64` (printable ASCII is itself, control keys 1..26, virtual keys from 256, modifiers a 3 bit mask). The parser takes one chunk and returns key, modifiers and bytes consumed, or `ERR_LINE_EDITOR_NEED_MORE`. Documents are byte slices plus a cursor position; results are offsets. Output sequences are written to a caller buffer. Application, layout and completers are stubs that return `ERR_LINE_EDITOR_NOT_IMPLEMENTED`.

```vtra
$lang: 1;
$import: $sd::line_editor_toolkit;
$buf[uint8:64] ob;
$fn:"main"() -> int64 {
    $var: uint64 key <- 0;
    $var: uint64 mods <- 0;
    $var: uint64 used <- 0;
    $var: uint64 rel <- 0;
    $var: uint64 n <- 0;
    $var: int64 st <- line_editor_terminal_input_decode("\x1b[1;5C", &key, &mods, &used);       # right arrow with ctrl
    st <- line_editor_doc_next_word("foo  bar", 0, &rel);                               # 5
    st <- line_editor_out_sequence(LINE_EDITOR_OUT_CURSOR_GOTO, 3, 12, ob[0:64], &n);            # ESC [ 3 ; 12 H
    $ret st;
}
```

Error band E11926..E11933: `ERR_LINE_EDITOR_UNKNOWN_KEY`, `ERR_LINE_EDITOR_NEED_MORE`, `ERR_LINE_EDITOR_NOT_FOUND`, `ERR_LINE_EDITOR_BUFFER_TOO_SMALL`, `ERR_LINE_EDITOR_BAD_ARGUMENT`, `ERR_LINE_EDITOR_NOT_IMPLEMENTED`.

```vtra
$export: { line_editor_key_parse, line_editor_terminal_input_decode, line_editor_doc_row_col, line_editor_doc_next_word, line_editor_doc_prev_word, line_editor_doc_line_bounds, line_editor_history_encode, line_editor_history_get, line_editor_out_sequence, line_editor_string_width };
```

### 11. REAL CODE

`vetra/std/devtools/terminal_ui/` (parts `keys`, `document`, `output`, `stubs`, `errors`; tests `vetra/tests/stdlib/devtools_terminal_ui`). Built or subset: key names, VT100 decoding of the common sequences, Document cursor and word arithmetic, FileHistory encode and decode, Vt100_Output sequences, string width (imports `devtools/tui`). Everything else is stubbed or out of scope; per-name table in `GAPS.md`.

### 12. EXPORT SECTION

The facade exports the codes, key and output constants and the functions above; the package index registers `$std::devtools::terminal_ui`.
