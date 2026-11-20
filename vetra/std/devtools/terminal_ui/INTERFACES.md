# terminal_ui: interfaces and conventions per part

The module merges the parts below; each part keeps its own checklist.

## Part `terminal_render` (converted from rich)

Part `terminal_render` of the module `terminal_ui`; all parts share the facade `vpi.vtra`. `$import: $sd::terminal_ui;`  (`--root sd=<vetra>/std/devtools`).


| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Console`, `Style`, `Color`, `Text`, `Table` classes | functions on masks and components; `Console` is a stub | classes, strings as values |
| `Style` attribute set | bit mask `TERMINAL_RENDER_BOLD .. TERMINAL_RENDER_OVERLINE` | none |
| `Result[T, RichError]` | status `int64` + out parameters | generics |

Built: `terminal_render_put_byte`, `terminal_render_put_dec`, `terminal_render_put_control_sequence`, `terminal_render_attribute_reset`, `terminal_render_attr_code`, `terminal_render_attribute_attrs`, `terminal_render_attribute_rgb`, `terminal_render_attribute_indexed`, `terminal_render_palette`, `terminal_render_distance`, `terminal_render_nearest`, `terminal_render_rgb_to_256`, `terminal_render_rgb_to_16`, `terminal_render_color_index`, `terminal_render_rule`. Stubs: `terminal_render_print`, `terminal_render_print_json`, `terminal_render_inspect`, `terminal_render_pretty_repr`, `terminal_render_traceback_install`, `terminal_render_console_print`, `terminal_render_console_size`, `terminal_render_console_detect_color_system`, `terminal_render_markup_render`, `terminal_render_syntax_highlight`, `terminal_render_table_render`, `terminal_render_panel_render`, `terminal_render_progress_track`, `terminal_render_live_update`, `terminal_render_main`.

## Part `escape_color` (converted from colorama)

Part `escape_color` of the module `terminal_ui`; all parts share the facade `vpi.vtra`. `$import: $sd::terminal_ui;`  (`--root sd=<vetra>/std/devtools`).


Covered by an existing module: the general ANSI renderer is `core/syntax_highlighting` (render); no code is imported, the SGR builders here are the raw constants.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Fore.RED` (string) | `ESCAPE_COLOR_FORE_RED` (code) and `escape_color_code_to_chars` writing the bytes | strings as values |
| `Optional[bool]` options | `uint64` 0 None, 1 True, 2 False | option enums |
| regex match object | end offset, command byte, parameter range out parameters | regex library values |
| `Result[T, E]` | status `int64` (0 success, else `ERR_ESCAPE_COLOR_*`) | payload enums |

Functions: `escape_color_code_to_chars`, `escape_color_cursor_move`, `escape_color_cursor_pos`, `escape_color_clear`, `escape_color_set_title`, `escape_color_match_control_sequence`, `escape_color_match_title_sequence`, `escape_color_strip_escape`, `escape_color_extract_params`, `escape_color_wrap_policy`, `escape_color_win_color`, `escape_color_win_attr`; stubs `escape_color_init`, `escape_color_deinit`, `escape_color_just_fix_windows_console`, `escape_color_win32_set_attrs`, `escape_color_win32_get_screen_buffer_info`, `escape_color_stream_write`.

## Part `escape_text` (converted from termcolor)

Part `escape_text` of the module `terminal_ui`; all parts share the facade `vpi.vtra`. `$import: $sd::terminal_ui;`  (`--root sd=<vetra>/std/devtools`).


Covered by an existing module: none imported; SGR for 256 colours is in `devtools/syntax_highlighter`, constants and strip in `devtools/escape_color_compat`.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `COLORS["red"]` | `escape_text_color_code(name)` -> code or -1 | dictionaries with string keys |
| `color=None` | code 0 | option values |
| `attrs=["bold", "underline"]` | `&[uint64]` of SGR codes plus a count | lists of strings |
| environment reads | flags passed by the caller | environment library |
| `Result[T, E]` | status `int64` (0 success, else `ERR_ESCAPE_TEXT_*`) | payload enums |

Functions: `escape_text_color_code`, `escape_text_highlight_code`, `escape_text_attribute_code`, `escape_text_can_do_colour`, `escape_text_colored`; stubs `escape_text_cprint`, `escape_text_probe_environment`, `escape_text_colored_rgb`.

## Part `terminal_app` (converted from textual)

Part `terminal_app` of the module `terminal_ui`; all parts share the facade `vpi.vtra`. `$import: $sd::terminal_ui;`  (`--root sd=<vetra>/std/devtools`).


Covered by an existing module: terminal text widgets and width are in `devtools/tui` (`tui_wcwidth`); highlighting is `core/syntax_highlighting`. This module imports neither; it holds only the Textual specific colour and document arithmetic.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Color(r, g, b, a)` | packed `0xRRGGBB` in `uint64`; alpha as percent argument | float rung, records of floats |
| `Color.brightness` (float 0..1) | `terminal_app_color_brightness_milli` (0..1000) | floats |
| `Location = (row, column)` | two `uint64` out parameters | tuples |
| `Result[T, E]` | status `int64` (0 success, else `ERR_TERMINAL_APP_*`) and out parameters | payload enums |
| App, widgets, reactive, CSS | stubs returning `ERR_TERMINAL_APP_NOT_IMPLEMENTED` | classes, async, closures |

Functions: `terminal_app_color_parse_hex`, `terminal_app_color_blend`, `terminal_app_color_brightness_milli`, `terminal_app_color_contrast_text`, `terminal_app_color_hex`, `terminal_app_document_line_count`, `terminal_app_location_to_index`, `terminal_app_index_to_location`, `terminal_app_indent_spaces`, `terminal_app_theme_index`, `terminal_app_textarea_theme_index`, `terminal_app_language_supported`; stubs `terminal_app_app_run`, `terminal_app_css_parse`, `terminal_app_textarea_highlight`, `terminal_app_color_lighten`, `terminal_app_render_frame`.

## Part `file_view` (converted from bat)

Part `file_view` of the module `terminal_ui`; all parts share the facade `vpi.vtra`. `$import: $sd::terminal_ui;`  (`--root sd=<vetra>/std/devtools`).


Covered by an existing module: highlighting is `core/syntax_highlighting`, pager and terminal size are `devtools/cli` stubs; nothing is imported here.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `StyleComponents` set | bit mask `BAT_STYLE_*` in `uint64` | enum sets |
| `LineRange { lower, upper }` | two `uint64` out parameters, open end `FILE_VIEW_LINE_OPEN_END` | records of options |
| `clap` value enums | `file_view_parse_choice(kind, value, &idx)` | enums |
| `Result[T, E]` | status `int64` (0 success, else `ERR_FILE_VIEW_*`) | payload enums |

Functions: `file_view_style_parse`, `file_view_parse_line_range`, `file_view_expand_tabs`, `file_view_parse_choice`, `file_view_line_number_cell`; stubs `file_view_run`, `file_view_detect_syntax`, `file_view_theme_by_name`, `file_view_git_changes`, `file_view_start_pager`, `file_view_cache_build`.

## Part `interactive_shell` (converted from ipython)

Part `interactive_shell` of the module `terminal_ui`; all parts share the facade `vpi.vtra`. `$import: $sd::terminal_ui;`  (`--root sd=<vetra>/std/devtools`).


Covered by an existing module: the generic REPL runtime is `core/interactive_shell`; it is not imported here (no execution is built). Line editing is the prompt_toolkit module.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `check_complete(cell) -> (status, indent)` | `interactive_shell_check_complete(src, &indent) -> uint64` status constant | tuples |
| `Range (session, start, stop)` | three `uint64` out parameters, stop 0 = to the end | records |
| string prompts | `interactive_shell_prompt(n, cont, out, &wrote)` | strings as values |
| `Result[T, E]` | status `int64` (0 success, else `ERR_INTERACTIVE_SHELL_*`) | payload enums |

Functions: `interactive_shell_classify_line`, `interactive_shell_magic_name`, `interactive_shell_strip_prompt`, `interactive_shell_check_complete`, `interactive_shell_parse_range`, `interactive_shell_prompt`, `interactive_shell_completion_start`; stubs `interactive_shell_run_cell`, `interactive_shell_run_magic`, `interactive_shell_system`, `interactive_shell_history_fetch`, `interactive_shell_complete`, `interactive_shell_kernel_start`.

## Part `prompt_repl` (converted from ptpython)

Part `prompt_repl` of the module `terminal_ui`; all parts share the facade `vpi.vtra`. `$import: $sd::terminal_ui;`  (`--root sd=<vetra>/std/devtools`).


Covered by an existing module (imported, not duplicated): `devtools/interactive_shell_enhanced` (`$import: $sd::interactive_shell_enhanced;` in `repl.vtra`): `interactive_shell_check_complete` decides multi line input, `interactive_shell_prompt` writes the `In [N]` prompt. The line editor is `devtools/line_editor_toolkit`.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `PythonInput` attributes | `prompt_repl_option_kind(name)` (kind only, no storage) | objects with attributes |
| `accept_input_on_enter` (`int` or None) | `uint64`, 0 meaning never | option types |
| Enter handler side effects | action constant `PTP_ENTER_*` returned to the caller | key binding dispatch |
| `Result[T, E]` | status `int64` (0 success, else `ERR_PROMPT_REPL_*`) | payload enums |

Functions: `prompt_repl_enter_action`, `prompt_repl_auto_indent`, `prompt_repl_option_kind`, `prompt_repl_prompt`; stubs `prompt_repl_repl_run`, `prompt_repl_embed`, `prompt_repl_config_load`, `prompt_repl_signature`, `prompt_repl_cli_main`.

## Part `line_editor` (converted from prompt_toolkit)

Part `line_editor` of the module `terminal_ui`; all parts share the facade `vpi.vtra`. `$import: $sd::terminal_ui;`  (`--root sd=<vetra>/std/devtools`).


Covered by an existing module: cell width comes from `devtools/tui` (`$import: $sd::tui;` in `output.vtra`, `tui_wcwidth`); not duplicated. The generic readline layer is `devtools/cli` (stubs).

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Keys.ControlRight`, `KeyPress` | key code `uint64` plus modifier mask (`PT_MOD_*`) | enums with payloads |
| `Document(text, cursor_position)` | `&[uint8]` text and `uint64` position; results as offsets in out parameters | classes |
| `Optional[int]` (None) | status `ERR_LINE_EDITOR_NOT_FOUND` | option types |
| generator parser | one chunk in, key + consumed bytes out; `NEED_MORE` for a split sequence | generators |
| `Result[T, E]` | status `int64` (0 success, else `ERR_LINE_EDITOR_*`) | payload enums |

Functions: `line_editor_key_parse`, `line_editor_terminal_input_decode`, `line_editor_doc_row_col`, `line_editor_doc_next_word`, `line_editor_doc_prev_word`, `line_editor_doc_line_bounds`, `line_editor_history_encode`, `line_editor_history_get`, `line_editor_out_sequence`, `line_editor_string_width`; stubs `line_editor_prompt`, `line_editor_application_run`, `line_editor_complete`, `line_editor_render_layout`, `line_editor_key_bindings_dispatch`, `line_editor_input_read`.
