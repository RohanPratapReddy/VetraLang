# terminal_ui: status of the public names per part

The module merges the parts below; each part keeps its own checklist.

## Part `terminal_render` (converted from rich)

Status values: `built`, `subset`, `stub`, `out-of-scope`. Tests: `tests/stdlib/terminal_render`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| SGR attribute codes (bold dim italic underline blink blink2 reverse conceal strike underline2 frame encircle overline) | built | `terminal_render_attr_code`, `terminal_render_attribute_attrs` |
| SGR reset | built | `terminal_render_attribute_reset` |
| truecolor `38;2` / `48;2` | built | `terminal_render_attribute_rgb` |
| 8/16/256 palette `30..37 90..97 38;5;n` | built | `terminal_render_attribute_indexed` |
| `Color.downgrade` truecolor to 256 and to 16 | built | red-mean nearest match, `terminal_render_rgb_to_256`, `terminal_render_rgb_to_16` (ties to the first entry) |
| `Color.parse` names (`red`, `bright_blue`) | subset | the 16 standard names; no `#rrggbb`, `rgb()`, `color(n)`, no 256 names |
| `Rule` renderable | subset | plain line of U+2500, no title |
| `cell_len`, `set_cell_size` | out-of-scope | imported from tui/cli width functions |
| `rich.print`, `Console.print`, `Console.rule`, `Console.status` | subset | `terminal_render_print`, `console_print`; markup with rich's span model checked against rich 13.9.4 by `data/terminal_render_diff.py`; no `log`, no emoji codes, no highlighter |
| `rich.print_json`, `JSON` | built | `terminal_render_print_json` (indent 2, coloured), strict JSON syntax, ERR_TERMINAL_RENDER_BAD_JSON |
| `rich.inspect` | subset | `terminal_render_inspect` on JSON values (kind and per-key kinds); no object reflection exists in the language |
| `rich.pretty` (`pprint`, `Pretty`) | built | `terminal_render_pretty_repr`, width-aware, identical to `pretty_repr` on JSON values (differential test) |
| `rich.traceback` | subset | `traceback_render` and `report_error` over given frames; the language has no uncaught-exception hook, so `traceback_install` only switches `report_error` |
| `Console` (`width`, `height`, `color_system`) | built | size from terminal, COLUMNS/LINES, else 80x25; colour system decision identical to rich (differential test); `record`, `export_*` not built |
| markup (`[bold red]..[/]`) | built | closing by name, `\\[` escapes, unknown styles ignored, downgrade to 256/16 identical to rich |
| `Text`, `Span`, `Segment`, `Style` objects, `Theme`, `Highlighter` | out-of-scope | object model; the output layer is the SGR builders |
| `Table`, `Panel`, `Columns`, `Tree`, `Layout` | subset | `Panel` (title, rounded box, identical to rich on plain text), `Table`; no `Columns`, `Tree`, `Layout`; panels do not word-wrap or carry styles across lines |
| `Syntax` (pygments) | subset | `terminal_render_syntax_highlight(code, lexer, out, &n)`: the lexers of editor_support/syntax_highlight with rich's default theme (monokai) in the console colour system; no line numbers, no word wrap, no background |
| `Markdown` | out-of-scope | markdown parser module |
| `Progress`, `track`, `Live` | subset | `progress_track/advance/stop`, `live_update/stop`; redraw with CR on a terminal, final line otherwise; no spinner |
| `RichHandler` (logging) | out-of-scope | logging module |
| `python -m rich` demo | subset | `terminal_render_main` (all, colors, markup, json, panel) |
| `rich.prompt` (`Prompt`, `Confirm`, `IntPrompt`) | out-of-scope | owned by cli prompts |
| environment `NO_COLOR`, `FORCE_COLOR`, `COLORTERM`, `TERM`, `COLUMNS`, `LINES` | built | read by `console_detect_color_system` and `console_size` |

## Part `escape_color` (converted from colorama)

Status words: built, subset, stub, out-of-scope.

| Name | Status | Reason |
| :--- | :--- | :--- |
| code_to_chars | built | escape_color_code_to_chars |
| Fore (BLACK..WHITE, RESET, LIGHT*_EX) | subset | constants for the ends of each range and the named ones; others are code + n |
| Back (BLACK..WHITE, RESET, LIGHT*_EX) | subset | same |
| Style (BRIGHT, DIM, NORMAL, RESET_ALL) | built | constants |
| Cursor.UP, DOWN, FORWARD, BACK | built | escape_color_cursor_move |
| Cursor.POS | built | escape_color_cursor_pos |
| clear_screen, clear_line | built | escape_color_clear |
| set_title | built | escape_color_set_title |
| AnsiCodes, AnsiFore, AnsiBack, AnsiStyle, AnsiCursor | out-of-scope | class machinery; constants cover it |
| ANSI_CSI_RE, ANSI_OSC_RE | built | escape_color_match_control_sequence, escape_color_match_title_sequence |
| AnsiToWin32.strip_ansi / write_and_convert (strip) | built | escape_color_strip_escape |
| AnsiToWin32.extract_params | built | escape_color_extract_params |
| AnsiToWin32 strip/convert policy | built | escape_color_wrap_policy |
| AnsiToWin32.convert_ansi, call_win32, write_plain_text, reset_all | stub | needs console API |
| winterm WinColor mapping | built | escape_color_win_color, escape_color_win_attr |
| WinTerm, WinStyle fore/back/style/set_console | stub | escape_color_win32_set_attrs |
| win32 GetConsoleScreenBufferInfo, SetConsoleCursorPosition, FillConsole*, SetConsoleTitleW, GetConsoleMode, SetConsoleMode | stub | escape_color_win32_get_screen_buffer_info; operating system calls |
| init, deinit, reinit, colorama_text | stub | escape_color_init, escape_color_deinit |
| just_fix_windows_console | stub | escape_color_just_fix_windows_console |
| StreamWrapper, wrap_stream | stub | escape_color_stream_write; needs object streams |

## Part `escape_text` (converted from termcolor)

Status words: built, subset, stub, out-of-scope.

| Name | Status | Reason |
| :--- | :--- | :--- |
| RESET | built | ESCAPE_TEXT_RESET_CODE (0), written as ESC [ 0 m |
| COLORS | built | escape_text_color_code |
| HIGHLIGHTS | built | escape_text_highlight_code (colour code + 10) |
| ATTRIBUTES | built | escape_text_attribute_code |
| colored | built | escape_text_colored with code arguments |
| colored, no_color / force_color keywords | built | escape_text_can_do_colour arguments |
| colored with RGB or 256 colour tuples (newer releases) | stub | escape_text_colored_rgb |
| cprint | stub | escape_text_cprint; needs stdout |
| _can_do_colour | built | escape_text_can_do_colour with flags from the caller |
| environment and isatty probing | stub | escape_text_probe_environment |
| python -m termcolor demo | out-of-scope | prints through cprint |

## Part `terminal_app` (converted from textual)

Status words: built, subset, stub, out-of-scope. Algorithms built: colour arithmetic in integers, document geometry, name tables.

| Name | Status | Reason |
| :--- | :--- | :--- |
| Color.parse | subset | hex forms only; no names, rgb(), hsl() |
| Color.blend, hex, brightness, get_contrast_text | built | integer percent factors, truncation toward zero |
| Color.lighten, darken, from_hsl, hsl, tint, inverse, monochrome, with_alpha | stub | HLS needs floats (terminal_app_color_lighten) |
| ColorSystem, Theme, register_theme, available_themes | subset | terminal_app_theme_index covers the registered theme names only |
| TextArea.code_editor, TextArea | stub | widget class; geometry is built separately |
| Document.get_index_from_location, get_location_from_index, line_count | built | terminal_app_location_to_index, terminal_app_index_to_location, terminal_app_document_line_count |
| TextArea indent_width and soft tab | built | terminal_app_indent_spaces |
| TextAreaTheme names, available_themes | subset | terminal_app_textarea_theme_index; no style records |
| TextArea.available_languages, register_language | subset | terminal_app_language_supported; no registration |
| tree-sitter highlight queries and capture fallback | stub | terminal_app_textarea_highlight |
| App, run, compose, push_screen, notify, BINDINGS, Binding | stub | terminal_app_app_run |
| Widget, DOMNode, Message, on, reactive, work, Worker, Timer | out-of-scope | classes, async, closures |
| CSS tokenizer, selectors, specificity, properties, Stylesheet | stub | terminal_app_css_parse |
| Compositor, Strip, Segment, rendering | stub | terminal_app_render_frame |
| drivers (Linux, Windows, web, headless), XTermParser | out-of-scope | terminal I/O |
| Pilot, run_test, snapshots | out-of-scope | async test harness |
| textual run, console, serve, keys, borders, colors, diagnose, easing | out-of-scope | command line over the app runtime |

## Part `file_view` (converted from bat)

Status words: built, subset, stub, out-of-scope. The tool is a command line program; the surface is its options, style components, config and environment.

| Name | Status | Reason |
| :--- | :--- | :--- |
| --style, BAT_STYLE and components changes, grid, header, header-filename, header-filesize, numbers, rule, snip, presets | built | file_view_style_parse |
| --line-range / -r | built | file_view_parse_line_range |
| --highlight-line / -H | built | same range syntax (file_view_parse_line_range) |
| --tabs, BAT_TABS | built | file_view_expand_tabs |
| --color, --decorations, --paging, --wrap, --binary, --strip-ansi values | built | file_view_parse_choice |
| gutter number cell | built | file_view_line_number_cell |
| --number / -n, --plain / -p, --show-all / -A, --nonprintable-notation | subset | mask and choice only; no renderer |
| --language, --map-syntax, --ignored-suffix, --file-name, -L | stub | file_view_detect_syntax |
| --theme, --theme-light, --theme-dark, --list-themes, BAT_THEME | stub | file_view_theme_by_name |
| --diff, --diff-context, changes gutter | stub | file_view_git_changes |
| --pager, --paging behaviour, BAT_PAGER, PAGER | stub | file_view_start_pager |
| bat cache --build/--clear/--source/--target/--blank | stub | file_view_cache_build |
| FILE arguments, stdin, binary detection, UTF-16 | stub | file_view_run |
| --terminal-width, --chop-long-lines, --squeeze-blank, --squeeze-limit, --italic-text, -f, -u | out-of-scope | terminal and stream behaviour |
| --lessopen, --no-lessopen | out-of-scope | runs external preprocessors |
| config file keys, BAT_CONFIG_PATH, BAT_CONFIG_DIR, BAT_OPTS | out-of-scope | file and environment reading |
| --completion, --config-dir, --config-file, --cache-dir, --diagnostic, --acknowledgements, --no-config, --no-custom-assets, -h, -V | out-of-scope | informational output |
| PrettyPrinter, Input, Controller, HighlightingAssets (library crate) | out-of-scope | Rust types; replaced by syntax_highlighting |

## Part `interactive_shell` (converted from ipython)

Status words: built, subset, stub, out-of-scope.

| Name | Status | Reason |
| :--- | :--- | :--- |
| TransformerManager.check_complete | subset | brackets, strings, comments, colon, backslash, indented block; no tokenizer exceptions |
| classic_prompt, ipython_prompt cleanup | subset | interactive_shell_strip_prompt for one line; the all-lines rule is the caller's |
| EscapedCommand (%, %%, !, !!, ?, ??, comma, semicolon, slash) | subset | interactive_shell_classify_line kinds; no rewrite to get_ipython() calls |
| HelpEnd, MagicAssign, SystemAssign | subset | HelpEnd kind only; assignments not detected |
| magic names, parse_options | subset | interactive_shell_magic_name; options parsing out-of-scope |
| range strings (history, macro, save, rerun, recall) | subset | one token (interactive_shell_parse_range) |
| prompts In/continuation | built | interactive_shell_prompt; Out prompt not built |
| CompletionSplitter | built | interactive_shell_completion_start |
| InteractiveShell, run_cell, ast_transformers, ExecutionResult | stub | interactive_shell_run_cell |
| all line and cell magics (%timeit, %run, %load_ext, ...) | stub | interactive_shell_run_magic |
| !, !!, %sx, getoutput | stub | interactive_shell_system |
| HistoryManager, SQLite tables, get_range, get_tail, search | stub | interactive_shell_history_fetch |
| IPCompleter, Jedi, latex and unicode completion, dict keys | stub | interactive_shell_complete |
| kernel, ZeroMQ, message signing | stub | interactive_shell_kernel_start |
| DisplayFormatter, display, HTML, Image, Markdown, pretty printer | out-of-scope | covered by core/pretty_print and syntax_highlighting |
| traitlets Config, profiles, extensions, aliases, prefilter | out-of-scope | configuration objects |
| TerminalInteractiveShell options and key bindings | out-of-scope | see the prompt_toolkit and ptpython modules |
| command line (ipython, profile, kernel, kernelspec, history, locate) | out-of-scope | process level |

## Part `prompt_repl` (converted from ptpython)

Status words: built, subset, stub, out-of-scope.

| Name | Status | Reason |
| :--- | :--- | :--- |
| Enter key rule (handle_enter, accept_input_on_enter, paste mode) | subset | prompt_repl_enter_action; multi line detection by interactive_shell_check_complete, no jedi/validator |
| auto_newline indent | subset | prompt_repl_auto_indent (indent + 4 after a colon; no dedent rules) |
| PythonInput options (show_signature .. history_file, ~40 names) | subset | prompt_repl_option_kind gives the kind only; no storage or callbacks |
| OptionCategory, Option, sidebar | out-of-scope | objects and callbacks |
| ClassicPrompt, IPythonPrompt | built | prompt_repl_prompt (output prompt Out[N] not built) |
| PythonRepl, run, run_async, _process_text, _execute, _compile_with_flags | stub | prompt_repl_repl_run |
| embed, embed_async, ptpython.ipython.embed | stub | prompt_repl_embed |
| run_config, config.py, configure(repl) | stub | prompt_repl_config_load; executes Python |
| signatures (Signature, Parameter, get_signatures_using_jedi / eval), docstring | stub | prompt_repl_signature |
| PythonCompleter, DictionaryCompleter, HidePrivateCompleter | out-of-scope | Jedi and namespaces |
| PythonValidator, IPythonValidator | out-of-scope | needs the language parser |
| load_python_bindings, sidebar and exit confirmation bindings, F1..F7 | out-of-scope | key binding objects (see prompt_toolkit) |
| layout (create_layout, status_bar, SignatureToolbar, PythonSidebar) | out-of-scope | prompt_toolkit layout |
| style generation (generate_style, code and ui colour schemes) | out-of-scope | see pygments and prompt_toolkit |
| PtpythonLexer, PygmentsLexer | out-of-scope | see pygments |
| history_browser, PythonHistory | out-of-scope | widget over prompt_toolkit |
| OutputPrinter, show_result, traceback filtering | out-of-scope | use core/pretty_print |
| entry points ptpython and ptipython (--vi, --config-dir, --history-file, -i, --asyncio, --light-bg, --dark-bg, --no-colors) | stub | prompt_repl_cli_main |
| utils (unindent_code, document_is_multiline_python, get_ptpython_dict) | subset | multi line check only |

## Part `line_editor` (converted from prompt_toolkit)

Status words: built, subset, stub, out-of-scope.

| Name | Status | Reason |
| :--- | :--- | :--- |
| Keys names (c-a..c-z, escape, enter, tab, backspace, arrows, home, end, delete, page keys, insert, s-tab, f1..f12) | subset | line_editor_key_parse; no f13..f24, modified names, c-@ and friends |
| Vt100Parser, ANSI_SEQUENCES (arrows, ~ keys, F keys, modifiers) | subset | line_editor_terminal_input_decode; no mouse, bracketed paste, CPR, 150 entry table |
| Vt100Input, Win32Input, raw mode, read | stub | line_editor_input_read |
| Document.cursor_position_row / col | built | line_editor_doc_row_col |
| Document.find_next_word_beginning, find_start_of_previous_word | built | line_editor_doc_next_word, line_editor_doc_prev_word (WORD=False) |
| Document.get_start_of_line_position, get_end_of_line_position, current_line | built | line_editor_doc_line_bounds |
| other Document methods (find, find_matching_bracket_position, selection, paste) | out-of-scope | not needed for the built paths |
| Buffer (editing, undo, completion state, validation) | out-of-scope | stateful class |
| FileHistory format, load_history_strings, store_string | built | line_editor_history_encode, line_editor_history_get (not newest first ordering) |
| InMemoryHistory, ThreadedHistory, DummyHistory | out-of-scope | objects |
| Vt100_Output cursor_goto, erase_down, erase_screen, alternate screen, bracketed paste, hide/show cursor, reset_attributes | built | line_editor_out_sequence |
| Vt100_Output set_attributes, color depth, mouse, cursor shape, set_title, ask_for_cpr | stub | needs attrs and environment |
| get_cwidth | subset | line_editor_string_width over tui_wcwidth range table |
| Renderer, Screen, diff output | stub | line_editor_render_layout |
| Application, run, run_async, key_processor | stub | line_editor_application_run |
| KeyBindings, filters, emacs/vi bindings | stub | line_editor_key_bindings_dispatch |
| Layout, containers, controls, margins, processors, widgets, dialogs | out-of-scope | class hierarchy |
| Completer, Completion, WordCompleter, PathCompleter, FuzzyCompleter, NestedCompleter | stub | line_editor_complete |
| Validator, AutoSuggest | out-of-scope | callbacks |
| Style, Attrs, HTML, ANSI, FormattedText | out-of-scope | use syntax_highlighting and colorama modules |
| prompt, PromptSession, confirm, print_formatted_text, shortcuts | stub | line_editor_prompt |
| contrib telnet, ssh, regular_languages | out-of-scope | network and grammar compilers |

## Update 2026-12-19: escape/text and escape/color

`escape/text/environment.vtra`: `escape_text_probe_environment` (termcolor's colour decision from ANSI_COLORS_DISABLED, NO_COLOR, FORCE_COLOR, TERM=dumb and isatty), `escape_text_cprint`, `escape_text_colored_rgb` (24 bit foreground). `escape/color/runtime.vtra`: `escape_color_init`, `escape_color_deinit`, `escape_color_stream_write` (strips escape sequences when stdout is not a terminal, appends the autoreset), `escape_color_just_fix_windows_console` (nothing to fix on POSIX), and the two win32 entries done as their POSIX equivalent (an attribute word becomes the matching `ESC[0;fg;bgm`; the screen buffer info is the terminal size). Conversion of ANSI sequences into console API calls is accepted and has no effect, because the terminal understands them. Output larger than 1 MiB in one `escape_color_stream_write` with stripping on answers ERR_ESCAPE_COLOR_BUFFER_TOO_SMALL. Tested with a pseudo terminal and several environments (`tests/vdk/vlib_run/data/escape_runtime_check.py`).
