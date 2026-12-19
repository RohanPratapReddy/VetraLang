# editor_support: status of the public names per part

The module merges the parts below; each part keeps its own checklist.

## Part `language_server` (converted from pygls)

Status words: built, subset, stub, out-of-scope.

| Name | Status | Reason |
| :--- | :--- | :--- |
| Content-Length framing (reader and writer) | built | language_server_frame_next, language_server_frame_header; Content-Type header is not written |
| JsonRPCProtocol.handle_message kind dispatch | subset | language_server_classify by key scan; no JSON decode |
| JsonRpcException codes (-32700..-32603, -32002, -32800..-32803) | built | language_server_error_code, language_server_is_reserved_code |
| JsonRpcException classes, FeatureAlreadyRegisteredError, CommandAlreadyRegisteredError, ThreadDecoratorError, ValidationError | out-of-scope | exception classes |
| uris.from_fs_path, to_fs_path | subset | language_server_path_to_uri, language_server_uri_to_path; no drive letter, UNC or netloc handling |
| uri_scheme, uri_with, urlparse | out-of-scope | URL library (core/url_tools) |
| PositionCodec utf-16 conversions | subset | language_server_utf16_col_to_byte, language_server_byte_to_utf16_col; no clamping, no utf-8/utf-32 encodings |
| TextDocument.offset_at_position, apply_change, word_at_position, lines | out-of-scope | document class; see devtools/terminal_app_framework and prompt_toolkit geometry |
| Workspace, folders, put/update/remove_text_document | stub | language_server_workspace_apply_change |
| LanguageServer.start_io, start_tcp, start_ws | stub | language_server_server_start_io, language_server_server_start_tcp |
| feature, command, thread decorators, FeatureManager | stub | language_server_feature_register |
| ServerCapabilitiesBuilder | out-of-scope | needs registry objects |
| send_request, send_notification, send_request_async, futures, cancel | stub | language_server_send_request |
| publish_diagnostics, show_message, apply_edit, get_configuration, register_capability, show_document | stub | language_server_publish_diagnostics |
| Progress, work_done_progress | out-of-scope | async objects |
| JsonRPCClient, LanguageClient | out-of-scope | process spawning |
| io_ readers (stdin, websocket), threads | out-of-scope | operating system I/O |
| lsprotocol types and cattrs converter | out-of-scope | covered by a serialization module |

## Part `semantic_token` (converted from lsp semantic tokens)

Status words: built, subset, stub, out-of-scope. Settings of editors and servers are configuration: documented in the doc, no code.

| Name | Status | Reason |
| :--- | :--- | :--- |
| SemanticTokensLegend standard token types (24) | built | semantic_token_st_type_index |
| standard token modifiers (10) | built | semantic_token_st_modifier_bit |
| relative integer encoding (deltaLine, deltaStartChar, length, type, modifiers) | built | semantic_token_st_encode, semantic_token_st_decode |
| ordering, overlap and zero length rules | built | semantic_token_st_encode, semantic_token_st_validate |
| multi line token splitting (multilineTokenSupport false) | out-of-scope | tokens are single line here; the splitter belongs to the producer |
| position encodings utf-16, utf-8, utf-32 | out-of-scope | columns are taken as given; conversion is in devtools/language_server_framework |
| SemanticTokensEdit, full/delta | built | semantic_token_st_delta, semantic_token_st_apply (one edit by prefix and suffix) |
| textDocument/semanticTokens/range | built | semantic_token_st_range |
| textDocument/semanticTokens/full request handling, resultId store | stub | semantic_token_st_handle_full, semantic_token_st_handle_delta |
| workspace/semanticTokens/refresh | stub | semantic_token_st_handle_full (request layer) |
| client capabilities (requests, formats, overlappingTokenSupport, serverCancelSupport, augmentsSyntaxTokens) | stub | semantic_token_st_negotiate |
| editor.semanticHighlighting.enabled, editor.semanticTokenColorCustomizations, selector matching | stub | semantic_token_st_theme_rule_match, semantic_token_st_settings_get |
| TextMate scope fallback of token types | out-of-scope | theme data |
| Pylance python.analysis.* and python.languageServer | out-of-scope | settings of a closed server; documented only |
| basedpyright basedpyright.analysis.* and disableLanguageServices | out-of-scope | settings; documented only |
| pyrefly python.pyrefly.* and pyrefly lsp | out-of-scope | settings; documented only |
| pygls feature registration for the semantic token methods | out-of-scope | see devtools/language_server_framework (pygls_feature_register stub) |
| semantic token computation from a syntax tree or symbol table | out-of-scope | needs a language analyser (core/lint_analysis, syntax_highlighting) |

## Part `syntax_highlight` (converted from pygments)

Status words: built, subset, stub, out-of-scope. Only the token tree (53 of about 90 types), escaping and colour helpers are algorithms; the rest needs strings as values, regular expression tables, classes and files.

| Name | Status | Reason |
| :--- | :--- | :--- |
| Token, _TokenType, parent, split, `in` | subset | ids and parent table for 53 standard types; no user defined types |
| is_token_subtype | built | ancestor walk |
| string_to_tokentype | out-of-scope | needs strings as attribute paths |
| STANDARD_TYPES | subset | short names of the 53 ids; pseudo/label/date/regex/bin/oct/marker types missing |
| Text, Whitespace, Escape, Error, Other, Keyword, Name, Literal, String, Number, Operator, Punctuation, Comment, Generic | built | id constants |
| highlight, lex, format | built | `syntax_highlight_highlight` (formatters null, html, terminal256), `syntax_highlight_lex` (spans type/start/end); html and terminal256 output checked against Pygments 2.19.2 by `tests/vdk/vlib_run/data/syntax_highlight_diff.py` |
| Lexer, RegexLexer, ExtendedRegexLexer, DelegatingLexer, LexerContext | stub | classes and regex tables |
| include, inherit, bygroups, using, this, default, words, combined | out-of-scope | rule table builders for the regex engine |
| get_lexer_by_name, get_lexer_for_filename, guess_lexer | subset | `syntax_highlight_get_lexer_by_name`, `_lexer_for_filename`, `_guess_lexer` (shebang, JSON start, keyword scoring) over the seven lexers; no mimetype lookup, no `find_lexer_class`, no `load_lexer_from_file` |
| PythonLexer, CLexer, JsonLexer, BashLexer, IniLexer + Vetra and plain text | subset | `lexers.vtra`; Python, C, JSON, INI match Pygments token for token on the corpus and on every line prefix of it (so unterminated strings and comments too), including f-string fields, `%`/`{}` formats, docstrings, decorators, imports, preprocessor lines, case labels; Python and C also on real stdlib sources. Bash is a subset (no here-documents, arithmetic expansion contents, case patterns, command-position rules for builtins). The other ~545 lexers are not built |
| HtmlFormatter escape table | built | syntax_highlight_html_escape |
| HtmlFormatter linenos width | subset | syntax_highlight_line_count gives the count only |
| HtmlFormatter document, css, anchors, hl_lines | stub | strings and styles as values |
| Terminal256Formatter colour match | built | syntax_highlight_closest_256 |
| Terminal256Formatter, TerminalTrueColorFormatter SGR | built | syntax_highlight_attribute_256, syntax_highlight_attribute_truecolor; `highlight(..., "terminal256", style)` writes tokens as Terminal256Formatter does (colour, bold, underline, italic; background colours not used); styles default, monokai, friendly |
| TerminalFormatter, IRCFormatter, BBCodeFormatter, LatexFormatter, RtfFormatter, SvgFormatter, ImageFormatter family, RawTokenFormatter, TestcaseFormatter, NullFormatter | out-of-scope | not algorithms of the core; use syntax_highlighting renderers |
| get_formatter_by_name, get_all_formatters | stub | registry of strings |
| Style, StyleMeta, style_for_token, get_style_by_name, get_all_styles, STYLE_MAP | stub | dictionaries of strings |
| Filter, simplefilter, KeywordCaseFilter, NameHighlightFilter, RaiseOnErrorTokenFilter, VisibleWhitespaceFilter, GobbleFilter, TokenMergeFilter, SymbolFilter, CodeTagFilter | out-of-scope | needs generator pipelines |
| get_bool_opt, get_int_opt, get_list_opt, get_choice_opt | out-of-scope | option dictionaries |
| ansiformat, colorize | out-of-scope | see colorama and termcolor modules |
| pygmentize command line | subset | `syntax_highlight_cmdline_main`: -l -g -N -f (null html terminal256) -O style= -L -V -h; no -S -C -H -P -F -s -o -x -v |

## Part `editor_widget` (converted from qscintilla)

Status words: built, subset, stub, out-of-scope.

| Name | Status | Reason |
| :--- | :--- | :--- |
| EDITOR_COMMAND_* message numbers (styling, style set, margin, brace, lexer, tab, indent) | subset | the used 16 constants; about 1500 messages exist |
| EDITOR_STYLE_DEFAULT, EDITOR_STYLE_LINENUMBER, EDITOR_STYLE_BRACELIGHT, EDITOR_STYLE_BRACEBAD | built | constants |
| EDITOR_PYTHON_STYLE_* Python lexer styles (QsciLexerPython styles 0..19) | subset | constants for the main styles (FSTRING range ends named) |
| colour 0xBBGGRR conversion | built | editor_widget_rgb_to_editor, editor_widget_editor_to_rgb |
| EDITOR_COMMAND_BRACEMATCH, setBraceMatching | built | editor_widget_brace_match with the style rule; no sloppy/strict mode flag |
| QsciLexerCustom.styleText, startStyling, setStyling | subset | editor_widget_fill_styles expands runs; no callback |
| convertEols, eolMode detection | subset | editor_widget_eol_detect (detection only) |
| setMarginWidth, setMarginLineNumbers digits | subset | editor_widget_margin_digits convention |
| QsciScintilla (text, selection, undo, indentation, wrap, markers, indicators, folding, edge, caret, find/replace, zoom) | stub | editor_widget_widget_create, editor_widget_send_message |
| QsciScintillaBase SendScintilla, SCN_* signals | stub | editor_widget_send_message |
| QsciLexer base and the other lexers (Bash, CPP, HTML, JSON, SQL, XML, YAML, ...) | stub | editor_widget_lexer_style_text; lexing is lint_analysis |
| QsciLexerPython properties (foldComments, indentationWarning, v2/v3 flags) | out-of-scope | lexer objects |
| QsciAPIs, prepare, callTips, auto completion sources | stub | editor_widget_apis_complete |
| QsciCommandSet, QsciCommand | out-of-scope | key binding tables (see prompt_toolkit for key names) |
| QsciMacro | stub | editor_widget_macro_play |
| QsciPrinter | stub | editor_widget_print_document |
| QsciStyle, QsciStyledText, QsciDocument | out-of-scope | style objects |
| PySide6 CodeEditor, LineNumberArea, lineNumberAreaWidth | subset | width rule in editor_widget_margin_digits; widget is devtools/gui |
| QSyntaxHighlighter, QTextCharFormat, setFormat, block states | out-of-scope | Qt text document classes |
