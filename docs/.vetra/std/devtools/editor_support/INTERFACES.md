# editor_support: interfaces and conventions per part

The module merges the parts below; each part keeps its own checklist.

## Part `language_server` (converted from pygls)

Part `language_server` of the module `editor_support`; all parts share the facade `vpi.vtra`. `$import: $sd::editor_support;`  (`--root sd=<vetra>/std/devtools`).


Covered by an existing module: `devtools/devtools` has `devtools_lsp_publish` (stub) and an LSP error code; no code is shared. A full JSON codec is a serialization module; the classifier here is a depth one key scan only.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `JsonRpcException(code, message)` | `int64` code from `language_server_error_code(idx)` | exception classes |
| `Optional[...]` positions | status `ERR_LANGUAGE_SERVER_OUT_OF_RANGE` | option types |
| incremental reader (`readexactly`) | `language_server_frame_next` over the receive buffer, `ERR_LANGUAGE_SERVER_NEED_MORE` to wait | streams |
| `Position(line, character)` utf-16 | columns in `uint64`, byte offsets in out parameters | records |
| `Result[T, E]` | status `int64` (0 success, else `ERR_LANGUAGE_SERVER_*`) | payload enums |

Functions: `language_server_frame_header`, `language_server_frame_next`, `language_server_classify`, `language_server_error_code`, `language_server_is_reserved_code`, `language_server_uri_to_path`, `language_server_path_to_uri`, `language_server_utf16_col_to_byte`, `language_server_byte_to_utf16_col`; stubs `language_server_server_start_io`, `language_server_server_start_tcp`, `language_server_feature_register`, `language_server_workspace_apply_change`, `language_server_send_request`, `language_server_publish_diagnostics`.

## Part `semantic_token` (converted from lsp semantic tokens)

Part `semantic_token` of the module `editor_support`; all parts share the facade `vpi.vtra`. `$import: $sd::editor_support;`  (`--root sd=<vetra>/std/devtools`).


Covered by an existing module: `core/syntax_highlighting/semantic` already encodes `HlSemantic` tokens (byte columns, class numbers) and computes a delta; it is not imported because its encode, decode and delta functions are not in that facade's export list. This module is the LSP wire form (legend indexes, modifier bit sets, validation, range, edits applied to the previous array). Transport is `devtools/language_server_framework`.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `uinteger[]` data | `&[uint64]` of integers below 2^32 | uint32 slices |
| token object | flat quintuple `line, start, length, type, modifier set` in a `&[uint64]` | records in slices |
| `SemanticTokensEdit {start, deleteCount, data}` | three out parameters and a slice of the new array | records |
| legend strings | `semantic_token_st_type_index(name)`, `semantic_token_st_modifier_bit(name)` for the standard names | strings as values |
| `Result[T, E]` | status `int64` (0 success, else `ERR_LSP_ST_*`) | payload enums |

Functions: `semantic_token_st_type_index`, `semantic_token_st_modifier_bit`, `semantic_token_st_encode`, `semantic_token_st_decode`, `semantic_token_st_validate`, `semantic_token_st_delta`, `semantic_token_st_apply`, `semantic_token_st_range`; stubs `semantic_token_st_handle_full`, `semantic_token_st_handle_delta`, `semantic_token_st_negotiate`, `semantic_token_st_theme_rule_match`, `semantic_token_st_settings_get`.

## Part `syntax_highlight` (converted from pygments)

Part `syntax_highlight` of the module `editor_support`; all parts share the facade `vpi.vtra`. `$import: $sd::editor_support;`  (`--root sd=<vetra>/std/devtools`).


Covered by an existing module: the general highlighter (token classes, themes, ANSI/HTML renderers, semantic tokens) is `std/core/syntax_highlighting`; this module adds only the Pygments token tree and formatter helpers, and imports nothing from it.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Token.Name.Function` (tuple subclass) | id constant `SYNTAX_HIGHLIGHT_T_NAME_FUNCTION` and `syntax_highlight_token_parent` | tuples and attribute chains |
| `STANDARD_TYPES[t]` string | `syntax_highlight_token_short(t, out, &wrote)` bytes written to the caller buffer | strings as values |
| `Result[T, E]` | status `int64` (0 success, else `ERR_SYNTAX_HIGHLIGHT_*`) and `&uint64` out parameters | payload enums |
| lexer / formatter / style objects | a lexer id (`SYNTAX_HIGHLIGHT_L_*`, from `syntax_highlight_get_lexer_by_name`), a formatter name, a style id | classes, regex tables as values |

Functions: `syntax_highlight_token_parent`, `syntax_highlight_token_is_subtype`, `syntax_highlight_token_short`, `syntax_highlight_html_escape`, `syntax_highlight_closest_256`, `syntax_highlight_attribute_256`, `syntax_highlight_attribute_truecolor`, `syntax_highlight_line_count`; `syntax_highlight_highlight(code, lexer_id, formatter, style, out, &wrote)`, `syntax_highlight_lex(code, lexer_id, &mut types, &mut starts, &mut ends)`, `syntax_highlight_get_lexer_by_name`, `syntax_highlight_lexer_for_filename`, `syntax_highlight_guess_lexer`, `syntax_highlight_get_style_by_name`, `syntax_highlight_cmdline_main`. Token ids 0..52 are Pygments' standard types, 53..62 finer ones (Name.Attribute, Comment.PreprocFile, Name.Builtin.Pseudo, String.Affix, Number.Oct, Number.Bin, String.Char, Name.Variable.Magic, Name.Function.Magic, String.Backtick).

## Part `editor_widget` (converted from qscintilla)

Part `editor_widget` of the module `editor_support`; all parts share the facade `vpi.vtra`. `$import: $sd::editor_support;`  (`--root sd=<vetra>/std/devtools`).


Covered by an existing module: widget geometry is `devtools/gui`, highlighting classes are `core/syntax_highlighting`; neither is imported here.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `SendScintilla(msg, wParam, lParam)` | constants `EDITOR_COMMAND_*` and the stub `editor_widget_send_message` | object handles |
| `QColor` | packed `0xRRGGBB` in `uint64`; Scintilla colour via `editor_widget_rgb_to_editor` | records |
| lexer `styleText(start, end)` runs | three `&[uint64]` arrays (start, length, style) expanded by `editor_widget_fill_styles` | callbacks |
| `-1` result of `EDITOR_COMMAND_BRACEMATCH` | status `ERR_EDITOR_WIDGET_NOT_FOUND` | option types |
| `Result[T, E]` | status `int64` (0 success, else `ERR_EDITOR_WIDGET_*`) | payload enums |

Functions: `editor_widget_rgb_to_editor`, `editor_widget_editor_to_rgb`, `editor_widget_source_style_is_string`, `editor_widget_margin_digits`, `editor_widget_brace_match`, `editor_widget_fill_styles`, `editor_widget_eol_detect`; stubs `editor_widget_widget_create`, `editor_widget_send_message`, `editor_widget_lexer_style_text`, `editor_widget_apis_complete`, `editor_widget_print_document`, `editor_widget_macro_play`.
