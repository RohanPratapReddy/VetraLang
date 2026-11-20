# STANDARD DEVTOOLS EDITOR SUPPORT LIBRARY ($std::devtools::editor_support)

- **NOTE**: This specification defines **`$std::devtools::editor_support`**, the member module of the [`std-devtools`](std-devtools-library.md) package that groups every function of one area under function based names. It replaces the former stand alone modules listed below; each former module is one **part** of this module with the identifier prefix of its part.
- **NOTE**: Registered in **`$default`** via `at $env:$path::$default <- "std.devtools.editor_support" get .`. One facade `vetra/std/devtools/editor_support/vpi.vtra` exports every function of every part; names, status checklists and small known answer tests are kept per part (`editor_support/GAPS.md`, `editor_support/INTERFACES.md`, `tests/stdlib/devtools_editor_support`).
- **NOTE**: Reference tools (brand names) appear only in this prose and in the mapping tables; every module, file, function, constant and test name is function based.

## Parts of this module

| Part | Function | Identifier prefix | Reference tool converted | Former module |
| :--- | :--- | :--- | :--- | :--- |
| `language_server` | language server framework | `language_server_` | pygls | `language_server_framework` |
| `semantic_token` | semantic token encoding | `semantic_token_` | lsp semantic tokens | `semantic_token_encoding` |
| `syntax_highlight` | syntax highlighting tokens and formatters | `syntax_highlight_` | pygments | `syntax_highlighter` |
| `editor_widget` | code editor widget | `editor_widget_` | qscintilla | `code_editor_widget` |

---

## PART 1: LANGUAGE SERVER (module part `language_server`, converted from pygls)

- **NOTE**: This specification reverse engineers the Python package `pygls` (generic Language Server Protocol server and client framework built on `lsprotocol` and `cattrs`, version 1.x/2.x) and defines **`$std::devtools::editor_support`**, a member module of the [`std-devtools`](std-devtools-library.md) package.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (snake_case, `$import`/`$export`, status `int64`, out parameters). The semantic tokens payload that a pygls server sends is specified in [`std-devtools-editor-support-library`](std-devtools-editor-support-library.md).
- **NOTE**: The umbrella `devtools` module already has LSP diagnostics publishing (`devtools_lsp_publish`, stub); this module owns the transport and protocol plumbing.

#### Table of Contents
1. Purpose and architecture
2. Wire format: base protocol framing
3. JSON-RPC layer
4. LanguageServer API
5. Workspace and documents, position encoding
6. URIs
7. Transports and client
8. Edge cases, platform and security notes
9. Reverse engineered design in Vetra syntax
10. Real code
11. Export section

---

### 1. PURPOSE AND ARCHITECTURE

`pygls` lets a Python program implement a language server. Layers: `pygls.io_` (reader thread/loop and writer: `run_async`, `run_sync`, `StdinAsyncReader`, `WebSocketReader`), `pygls.protocol` (`JsonRPCProtocol`, `LanguageServerProtocol`: framing, dispatch, futures), `pygls.server` (`JsonRPCServer`, `LanguageServer(name, version, loop, protocol_cls, converter_factory, max_workers, text_document_sync_kind, notebook_document_sync)`), `pygls.workspace` (`Workspace`, `TextDocument`, `PositionCodec`), `pygls.feature_manager` (`FeatureManager`, `@server.feature(method, options)`, `@server.command(name)`, `@server.thread()`), `pygls.capabilities` (`ServerCapabilitiesBuilder`: derives `ServerCapabilities` from the registered features), `pygls.uris` (`from_fs_path`, `to_fs_path`, `uri_scheme`, `uri_with`, `urlparse`), `pygls.progress` (`Progress`, `create`, `begin`, `report`, `end`), `pygls.client` (`JsonRPCClient`, `LanguageClient`), `pygls.exceptions` (`JsonRpcException` with `code`, `message`, `data`; `JsonRpcParseError -32700`, `JsonRpcInvalidRequest -32600`, `JsonRpcMethodNotFound -32601`, `JsonRpcInvalidParams -32602`, `JsonRpcInternalError -32603`, `JsonRpcServerNotInitialized -32002`, `JsonRpcRequestCancelled -32800`, `JsonRpcContentModified -32801`, `JsonRpcServerCancelled -32802`, `JsonRpcRequestFailed -32803`, `FeatureAlreadyRegisteredError`, `FeatureNotificationError`, `CommandAlreadyRegisteredError`, `ThreadDecoratorError`, `ValidationError`, `PyglsError`).

### 2. WIRE FORMAT: BASE PROTOCOL FRAMING

Each message is `Content-Length: N\r\n` plus optional headers plus `\r\n` followed by exactly N bytes of UTF-8 JSON. Only `Content-Length` and `Content-Type` (`application/vscode-jsonrpc; charset=utf-8`) are defined; header names are case insensitive; unknown headers are ignored. Reader algorithm (`pygls.io_.run_async`/`_read`): read lines until the empty line; split each header at `:`; `Content-Length` is parsed as an integer; if absent the loop skips; then `readexactly(length)`; the body is passed to `protocol.handle_message(json.loads(body, object_hook=...))`. Writer: `protocol._send_data(data)`: `body = json.dumps(data, default=...)`, header `"Content-Length: {len(body_bytes)}\r\n" + "Content-Type: application/vscode-jsonrpc; charset=utf-8\r\n\r\n"`. Errors: a malformed header or invalid JSON yields a `JsonRpcParseError` response (when an id is known) or is logged.

### 3. JSON-RPC LAYER

`handle_message(message)`: an object with `method` and `id` is a request (`_handle_request`), with `method` only a notification (`_handle_notification`), with `id` and `result` a response (`_handle_response`) completing the future stored in `_request_futures[id]`, with `id` and `error` an error response (future set to `JsonRpcException`); anything else logs `Unknown message`. Dispatch: `$/cancelRequest` cancels the future of `params.id`; other methods are looked up in the feature manager (`fm.features`), built in `BUILTIN_FEATURES` for `initialize`, `initialized`, `shutdown`, `exit`, `$/setTrace`, `textDocument/didOpen|didChange|didClose`, `workspace/didChangeWorkspaceFolders`, `workspace/executeCommand`, `$/setTrace`. Handlers may be plain functions (run on the loop), coroutines (`asyncio.ensure_future`), or generators (yield a future). `@thread()` runs the handler in the `ThreadPoolExecutor(max_workers=2 default)`. Request results are serialised by the `cattrs` converter into the LSP structure; handler exceptions become `JsonRpcInternalError` responses (code `-32603`); unknown methods `-32601` (`Method Not Found`) for requests, ignored for notifications other than `$/` ones. `send_request(method, params, callback)` allocates an id (incrementing `uuid4` string or int), stores a future, writes the request. `send_notification(method, params)`. `lsp_initialize` stores `client_capabilities`, `workspace`, `trace`; before `initialize` requests other than `initialize` return `JsonRpcServerNotInitialized`. `shutdown` marks `_shutdown`, `exit` ends with code `0` after shutdown else `1`.

### 4. LANGUAGESERVER API

Decorators `@server.feature(types.TEXT_DOCUMENT_COMPLETION, types.CompletionOptions(trigger_characters=['.']))`, `@server.feature(types.TEXT_DOCUMENT_SEMANTIC_TOKENS_FULL, types.SemanticTokensLegend(token_types=[...], token_modifiers=[...]))`, `@server.command('myCommand')`, `@server.thread()`. Methods: `start_io(stdin, stdout)`, `start_tcp(host, port)`, `start_ws(host, port)`, `shutdown()`, `show_message(message, msg_type)`, `show_message_log`, `publish_diagnostics(uri, diagnostics, version)`, `apply_edit(edit, label)`, `apply_edit_async`, `send_notification`, `send_request`, `send_request_async`, `get_configuration(params, callback)`, `get_configuration_async`, `register_capability`, `unregister_capability`, `show_document`, `semantic_tokens_refresh`, `text_document_publish_diagnostics`, `workspace_apply_edit`, `progress`, `work_done_progress`, `lsp` (the protocol), `workspace`, `client_capabilities`, `server_capabilities`, `process_id`, `root_uri`, `thread_pool`, `loop`. The capabilities builder maps each registered method to a capability (`textDocumentSync` from `text_document_sync_kind` None=0, Full=1, Incremental=2).

### 5. WORKSPACE AND DOCUMENTS, POSITION ENCODING

`Workspace(root_uri, sync_kind, workspace_folders, position_encoding)`: `get_text_document(uri)`, `put_text_document`, `update_text_document(text_doc, change)`, `remove_text_document`, `add_folder`, `remove_folder`, `documents`, `folders`, `root_path`, `root_uri`. `TextDocument(uri, source, version, language_id, local, sync_kind, position_codec)`: `lines`, `source`, `path`, `offset_at_position(position)`, `word_at_position(position, re_start_word, re_end_word)`, `apply_change(change)` (full replace, or incremental `range` replace with the codec), `apply_incremental_change`, `apply_full_change`. `PositionCodec(encoding)`: `encoding` is `utf-16` (default), `utf-32` or `utf-8` as negotiated through `general.positionEncodings`; `client_num_units(chars)` (UTF-16 length: code points above U+FFFF count 2), `position_from_client_units(lines, position)` (clamps line to the line count, character to the line length: a position beyond the end maps to the end of line; a position inside a surrogate pair rounds down), `position_to_client_units(lines, position)`, `range_from_client_units`, `range_to_client_units`. Lines end with `\r\n`, `\n` or `\r`; `lines` keeps the terminators.

### 6. URIS

`from_fs_path(path)`: drive letters lower-cased, `\` to `/`, `urlunparse(('file', netloc, quote(path), ...))`; `quote` leaves letters, digits and `_.-~` and the safe `/` and encodes everything else as `%XX` with upper case hex of the UTF-8 bytes; `to_fs_path(uri)`: `urlparse`, `unquote(path)`, UNC netloc becomes `//netloc/path`, a Windows drive path `/c:/x` becomes `c:\x`; `uri_scheme`, `uri_with(uri, scheme, netloc, path, params, query, fragment)`. Percent decoding is of `%XX` pairs only; `+` is not a space.

### 7. TRANSPORTS AND CLIENT

stdio (default for editors: `start_io()` reads `sys.stdin.buffer` in a thread, writes `sys.stdout.buffer`), TCP (`asyncio.start_server`, one client at a time), WebSocket (`websockets` package, one JSON per frame without framing headers). `JsonRPCClient.start_io(cmd, *args, **kwargs)` spawns the server process with `asyncio.create_subprocess_exec` and connects pipes; `LanguageClient.initialize_async`, `text_document_did_open`, `shutdown_async`, `exit`, `stop`. Test helper `pygls.lsp.client`.

### 8. EDGE CASES, PLATFORM AND SECURITY NOTES

A `Content-Length` larger than memory must be bounded (this module caps at 64 MiB); a negative or non digit length is a protocol error; stdout must carry only protocol bytes (anything printed by handlers corrupts the stream: pygls redirects `print` in stdio mode to stderr when asked). Windows needs binary stdio. Cancellation arrives as a notification and races with the response. UTF-16 columns split surrogate pairs: positions inside a pair must round, not crash. File URIs from the client can contain `..` or encoded separators (`%2F`): normalise before use. Executing `workspace/executeCommand` runs registered handlers only. TCP mode listens on a network socket: bind to localhost.

### 9. REVERSE ENGINEERED DESIGN IN VETRA SYNTAX

Framing and classification are byte functions; JSON parsing is not (a full JSON codec is `$std::serialization`), so the classifier performs a depth one key scan. Error codes are functions of an index returning `int64` (negative). URIs and UTF-16 columns are exact transcriptions of the algorithms above.

```vtra
$lang: 1;
$import: $sd::language_server_framework;
$buf[uint8:64] ob;
$fn:"main"() -> int64 {
    $var: uint64 n <- 0;
    $var: uint64 off <- 0;
    $var: uint64 len <- 0;
    $var: uint64 kind <- 0;
    $var: int64 st <- language_server_frame_header(123, ob[0:64], &n);                                  # Content-Length: 123 CRLF CRLF
    st <- language_server_frame_next("Content-Length: 5\r\n\r\nhello", &off, &len);                       # 21, 5
    st <- language_server_classify("{\"id\":1,\"method\":\"initialize\"}", &kind);                        # LANGUAGE_SERVER_MSG_REQUEST
    st <- language_server_utf16_col_to_byte("a\xc3\xa9\xf0\x9f\x98\x80z", 4, &off);                       # 7
    $ret st;
}
```

Error band E11934..E11941: `ERR_LANGUAGE_SERVER_INVALID_HEADER`, `ERR_LANGUAGE_SERVER_NEED_MORE`, `ERR_LANGUAGE_SERVER_BAD_MESSAGE`, `ERR_LANGUAGE_SERVER_BAD_URI`, `ERR_LANGUAGE_SERVER_BUFFER_TOO_SMALL`, `ERR_LANGUAGE_SERVER_OUT_OF_RANGE`, `ERR_LANGUAGE_SERVER_NOT_IMPLEMENTED`.

```vtra
$export: { language_server_frame_header, language_server_frame_next, language_server_classify, language_server_error_code, language_server_is_reserved_code, language_server_uri_to_path, language_server_path_to_uri, language_server_utf16_col_to_byte, language_server_byte_to_utf16_col };
```

### 10. REAL CODE

`vetra/std/devtools/editor_support/` (parts `framing`, `stubs`, `errors`; tests `vetra/tests/stdlib/devtools_editor_support`). Built or subset: framing, header parsing, classification, error codes, URI conversion (file scheme), UTF-16 columns. Stubs: server start, feature registration, workspace changes, requests, diagnostics. Per-name table: `GAPS.md`.

### 11. EXPORT SECTION

The facade exports the codes, message kind constants and the functions above; the package index registers `$std::devtools::editor_support`.

---

## PART 2: SEMANTIC TOKEN (module part `semantic_token`, converted from lsp semantic tokens)

- **NOTE**: This specification defines the Language Server Protocol `textDocument/semanticTokens` feature (LSP 3.16 introduced, 3.17 current, 3.18 adds the `label` type) as a library, with its Python-ecosystem surface: the VS Code client settings, the Pylance, pyrefly and basedpyright servers, and the pygls registration API. It defines **`$std::devtools::semantic_token_semantic_tokens`**, a member module of the [`std-devtools`](std-devtools-library.md) package.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (snake_case, `$import`/`$export`, status `int64`, out parameters). The transport and JSON-RPC layer is [`std-devtools-editor-support-library`](std-devtools-editor-support-library.md); the highlighter that turns token classes into colours is `$std::syntax_highlighting` (its semantic part builds tokens from lexical spans).
- **NOTE**: Settings and capability names below are those documented for the protocol and the extension manifests; extension setting names change between releases and must be checked against the installed version.

#### Table of Contents
1. Purpose and architecture
2. Capabilities and registration
3. Legend: token types and modifiers
4. Wire encoding
5. Requests: full, delta, range
6. Server side computation
7. Client side: VS Code settings and theme rules
8. Python servers: Pylance, pyrefly, basedpyright
9. pygls registration
10. Edge cases, platform and security notes
11. Reverse engineered design in Vetra syntax
12. Real code
13. Export section

---

### 1. PURPOSE AND ARCHITECTURE

Semantic tokens let a language server colour code with knowledge a lexer lacks (a name is a class, a parameter, a read only variable, a deprecated function). The server returns, for a document, a flat array of unsigned 32-bit integers (five per token) and a legend that says which index means which type/modifier; the client maps `(type, modifiers)` to a theme style and lays the result over the TextMate (lexical) highlighting. Contract: the data is relative (a delta of the previous token), sorted by position, and indexes refer to the legend sent in the server capabilities (`SemanticTokensOptions.legend`) so the stream stays compact.

### 2. CAPABILITIES AND REGISTRATION

Client (`textDocument.semanticTokens`, `SemanticTokensClientCapabilities`): `dynamicRegistration`, `requests {range: bool | {}, full: bool | {delta: bool}}`, `tokenTypes: string[]`, `tokenModifiers: string[]`, `formats: ['relative']`, `overlappingTokenSupport`, `multilineTokenSupport`, `serverCancelSupport`, `augmentsSyntaxTokens` (the semantic tokens are layered on top of the syntax tokens). Server (`SemanticTokensOptions`): `legend {tokenTypes, tokenModifiers}`, `range`, `full` (`bool` or `{delta: bool}`), `workDoneProgress`; registration options add `documentSelector` and `id`. Workspace capability `workspace.semanticTokens.refreshSupport` lets the server send `workspace/semanticTokens/refresh` (client then re-requests every visible document).

### 3. LEGEND: TOKEN TYPES AND MODIFIERS

Standard types, in the order of the specification's predefined list: `namespace` 0, `type` 1, `class` 2, `enum` 3, `interface` 4, `struct` 5, `typeParameter` 6, `parameter` 7, `variable` 8, `property` 9, `enumMember` 10, `event` 11, `function` 12, `method` 13, `macro` 14, `keyword` 15, `modifier` 16, `comment` 17, `string` 18, `number` 19, `regexp` 20, `operator` 21, `decorator` 22, and from 3.18 `label` 23. Standard modifiers: `declaration`, `definition`, `readonly`, `static`, `deprecated`, `abstract`, `async`, `modification`, `documentation`, `defaultLibrary`. A server may use any other strings (for example `selfParameter`, `clsParameter`, `builtin`); the index in the legend, not the name, goes on the wire. A modifier set is a bit set: bit `i` is the modifier at legend index `i` (`declaration` and `readonly` is `1 | 4 = 5`). The legend order is chosen by the server; the numbers above are the order of the standard names and match the module's constants when a server uses the standard legend as is.

### 4. WIRE ENCODING

`SemanticTokens { resultId?: string, data: uinteger[] }`. Five integers per token: `deltaLine` (line difference to the previous token, 0 for the first token the line of the token), `deltaStartChar` (the start character relative to the previous token start when `deltaLine == 0`, otherwise the absolute start character on the line), `length`, `tokenType` (legend index), `tokenModifiers` (bit set). Characters are counted in the negotiated position encoding (default UTF-16 code units; `general.positionEncodings` may select `utf-8` or `utf-32`). Tokens must be sorted by line then character; unless `overlappingTokenSupport` is true they must not overlap; a token must not span lines unless `multilineTokenSupport` is true (otherwise the server splits it per line). A token of length 0 is invalid. Example: `import os` on line 0 and `def f(x):` on line 2 give tokens `(0,0,6,keyword)`, `(0,7,2,namespace)`, `(2,0,3,keyword)`, `(2,4,1,function declaration)` encoded as `[0,0,6,15,0, 0,7,2,0,0, 2,0,3,15,0, 0,4,1,12,1]`.

### 5. REQUESTS: FULL, DELTA, RANGE

`textDocument/semanticTokens/full` (`SemanticTokensParams {textDocument}`) returns `SemanticTokens | null`. `textDocument/semanticTokens/full/delta` (`SemanticTokensDeltaParams {textDocument, previousResultId}`) returns `SemanticTokens | SemanticTokensDelta {resultId?, edits: SemanticTokensEdit[]}` where `SemanticTokensEdit {start, deleteCount, data?}` replaces `deleteCount` integers of the previous array at integer offset `start` by `data` (edits refer to the previous array, are non-overlapping and apply in order of the offsets; servers usually send one edit built from the common prefix and suffix); an unknown `previousResultId` is answered with a full result. `textDocument/semanticTokens/range` (`SemanticTokensRangeParams {textDocument, range}`) returns tokens whose start lies in the range, encoded relative to the first token returned. `workspace/semanticTokens/refresh` (server to client). `serverCancelSupport` allows `ServerCancelled (-32802)` with `data.retriggerRequest`; `ContentModified (-32801)` is the answer to a request for a document that changed while computing.

### 6. SERVER SIDE COMPUTATION

Pipeline: parse (full tree, or the cached analysis), walk the tree or the symbol table emitting `(line, startChar, length, typeIndex, modifierBits)` in source order, convert byte or code point columns to the negotiated encoding (`pygls` `PositionCodec`), split multi line tokens (strings, docstrings) per line unless supported, drop overlaps by keeping the innermost token, sort, delta encode, store the array under a new `resultId` (an incrementing counter or hash) for delta requests, answer. Python specifics: a name resolves to `class`, `function`, `method`, `parameter`, `variable`, `property`, `namespace` (module), `type`/`typeParameter` (annotations), `decorator` (`@name`), `enumMember`; `readonly` for constants and `Final`, `static` for `@staticmethod`, `async` for coroutines, `deprecated` for `@deprecated`, `defaultLibrary` for builtins and stdlib symbols; keywords, strings and numbers are usually left to the grammar (`augmentsSyntaxTokens`).

### 7. CLIENT SIDE: VS CODE SETTINGS AND THEME RULES

Settings: `editor.semanticHighlighting.enabled` (`true | false | "configuredByTheme"`, default `configuredByTheme`: a theme opts in with `"semanticHighlighting": true`), `editor.semanticTokenColorCustomizations` (`{ "enabled": bool, "rules": { "<selector>": "<color>" | { "foreground", "background", "fontStyle", "bold", "italic", "underline", "strikethrough" } } }`, may be scoped per theme `"[Theme Name]": {...}`), `editor.tokenColorCustomizations` (TextMate rules). Selector syntax: `tokenType[.modifier]*[:language]` (`function.declaration`, `variable.readonly:python`, `*.deprecated`, `class.defaultLibrary`); the most specific selector wins (language, then more modifiers, then a type match over `*`); standard types fall back to TextMate scopes (`class` to `entity.name.type.class`, `function` to `entity.name.function`, `variable.readonly` to `variable.other.constant`, `parameter` to `variable.parameter`, `property` to `variable.other.property`, `enumMember` to `variable.other.enummember`, `decorator` to `entity.name.function.decorator`). Languages can ship `semanticTokenTypes`, `semanticTokenModifiers` and `semanticTokenScopes` contributions in `package.json`. `editor.semanticHighlighting.enabled` is language overridable (`"[python]": {...}`).

### 8. PYTHON SERVERS: PYLANCE, PYREFLY, BASEDPYRIGHT

- **Pylance** (`ms-python.vscode-pylance`, closed source, built on Pyright): the server selected with `python.languageServer` (`Pylance`, `Default`, `Jedi`, `None`); it answers full, delta and range requests and adds `selfParameter` / `clsParameter` style modifiers; analysis settings under `python.analysis.*` (`typeCheckingMode` `off | basic | standard | strict`, `diagnosticMode` `openFilesOnly | workspace`, `autoImportCompletions`, `indexing`, `extraPaths`, `stubPath`, `inlayHints.*`) change what is resolved and so what is coloured; `python.analysis.diagnosticSeverityOverrides` does not affect tokens.
- **basedpyright** (fork of Pyright that includes the language server features Pylance keeps closed): extension settings under `basedpyright.analysis.*` (`typeCheckingMode` `off | basic | standard | strict | recommended | all`, default `recommended`; `diagnosticMode`; `inlayHints.*`) and `basedpyright.disableLanguageServices`, `basedpyright.importStrategy`; it implements semantic tokens (full, range, delta) so that colouring does not depend on Pylance.
- **pyrefly** (Meta's Rust type checker and language server): a language server started by `pyrefly lsp`, VS Code extension settings `python.pyrefly.displayTypeErrors`, `python.pyrefly.disableLanguageServices`, `python.pyrefly.lspPath`; semantic tokens are one of its LSP features alongside hover, go to definition, inlay hints; legend uses the standard types with the standard modifiers.
- When two servers both answer semantic tokens for Python, disable one (`python.languageServer: "None"` or `*.disableLanguageServices`), otherwise colours flicker between answers.

### 9. PYGLS REGISTRATION

```python
legend = types.SemanticTokensLegend(token_types=["keyword", "function"], token_modifiers=["declaration"])

@server.feature(types.TEXT_DOCUMENT_SEMANTIC_TOKENS_FULL, legend)
def tokens(ls, params):
    return types.SemanticTokens(data=[0, 0, 3, 0, 0])
```

`TEXT_DOCUMENT_SEMANTIC_TOKENS_FULL`, `TEXT_DOCUMENT_SEMANTIC_TOKENS_FULL_DELTA`, `TEXT_DOCUMENT_SEMANTIC_TOKENS_RANGE`, `WORKSPACE_SEMANTIC_TOKENS_REFRESH` are the method constants of `lsprotocol.types`; the capabilities builder sets `full = {delta: <delta feature registered>}` and `range = True` from the registered handlers and takes the legend from the options object of the first feature.

### 10. EDGE CASES, PLATFORM AND SECURITY NOTES

Wrong deltas corrupt every later token on a line, so servers validate (`semantic_token_st_validate`). A line of a document edited between request and response gives shifted tokens: answer `ContentModified`. Surrogate pairs are two units in UTF-16: a token must never start inside a pair. Very large files: servers stream by `range` for visible lines first. A malicious server can send huge arrays (bound the length by the document size, five integers per token at most one token per character). Themes may hide tokens by giving no style; clients ignore unknown legend entries. Clients must treat `resultId` as opaque.

### 11. REVERSE ENGINEERED DESIGN IN VETRA SYNTAX

Tokens are flat quintuples of `uint64` (absolute line, start, length, type index, modifier bit set); LSP data is the relative form in a `&[uint64]` (each integer is below 2^32). `semantic_token_st_encode`/`semantic_token_st_decode` convert, `semantic_token_st_validate` checks a wire array against a legend size, `semantic_token_st_delta`/`semantic_token_st_apply` build and apply `SemanticTokensEdit`, `semantic_token_st_range` answers a range request. Legend names are looked up by `semantic_token_st_type_index` and `semantic_token_st_modifier_bit`.

```vtra
$lang: 1;
$import: $sd::semantic_token_encoding;
$fn:"main"() -> int64 {
    $var: Arr[uint64:10] toks;
    $var: Arr[uint64:10] data;
    $var: uint64 n <- 0;
    toks[0] <- 0; toks[1] <- 0; toks[2] <- 6; toks[3] <- SEMANTIC_TOKEN_ST_KEYWORD; toks[4] <- 0;
    toks[5] <- 2; toks[6] <- 4; toks[7] <- 1; toks[8] <- SEMANTIC_TOKEN_ST_FUNCTION; toks[9] <- SEMANTIC_TOKEN_ST_MOD_DECLARATION;
    $var: int64 st <- semantic_token_st_encode(toks[0:10], 2, data[0:10], &n);          # [0,0,6,15,0, 2,4,1,12,1]
    $if (st == 0) { st <- semantic_token_st_validate(data[0:10], n, SEMANTIC_TOKEN_ST_TYPE_COUNT, SEMANTIC_TOKEN_ST_MODIFIER_COUNT, 0); }
    $ret st;
}
```

Error band E11950..E11957: `ERR_SEMANTIC_TOKEN_ST_BAD_TOKENS` (unsorted or overlapping input), `ERR_SEMANTIC_TOKEN_ST_BAD_DATA` (a wire array is malformed), `ERR_SEMANTIC_TOKEN_ST_UNKNOWN_NAME`, `ERR_SEMANTIC_TOKEN_ST_BUFFER_TOO_SMALL`, `ERR_SEMANTIC_TOKEN_ST_BAD_EDIT`, `ERR_SEMANTIC_TOKEN_ST_NOT_IMPLEMENTED`.

```vtra
$export: { semantic_token_st_type_index, semantic_token_st_modifier_bit, semantic_token_st_encode, semantic_token_st_decode, semantic_token_st_validate, semantic_token_st_delta, semantic_token_st_apply, semantic_token_st_range };
```

### 12. REAL CODE

`vetra/std/devtools/editor_support/` (parts `tokens`, `stubs`, `errors`; tests `vetra/tests/stdlib/devtools_editor_support`). Built: legend lookups, relative encoding and decoding, validation, delta edit and application, range filtering. Stubs: request handlers, capability negotiation, theme rule matching and settings (VS Code, Pylance, pyrefly, basedpyright are documented here and are configuration, not code). Per-name table: `GAPS.md`.

### 13. EXPORT SECTION

The facade exports the codes, the legend constants and the functions above; the package index registers `$std::devtools::semantic_token_semantic_tokens`.

---

## PART 3: SYNTAX HIGHLIGHT (module part `syntax_highlight`, converted from pygments)

- **NOTE**: This specification reverse engineers the Python package `pygments` (lexers, token tree, formatters, styles, filters, command line) and defines **`$std::devtools::editor_support`**, a member module of the [`std-devtools`](std-devtools-library.md) package.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (snake_case names, `$import`/`$export`, status `int64` results with registered `ERR_` codes, out parameters).
- **NOTE**: The general highlighter of the standard library is `$std::syntax_highlighting` (token classes, themes, ANSI and HTML renderers); this module is the Pygments compatible layer: the token type tree and its CSS short names, formatter helpers, and the stubs of the lexer registry.

#### Table of Contents
1. Purpose and architecture
2. Token types (`pygments.token`)
3. Lexers (`pygments.lexer`, `pygments.lexers`)
4. Formatters (`pygments.formatters`)
5. Styles and filters
6. Command line (`pygmentize`)
7. Utilities (`pygments.util`, `pygments.console`)
8. Edge cases, platform and security notes
9. Reverse engineered design in Vetra syntax
10. Real code
11. Export section

---

### 1. PURPOSE AND ARCHITECTURE

Pygments turns source text into a stream of `(tokentype, value)` pairs (lexing) and renders the stream with a formatter that consults a style. The top level functions are `lex(code, lexer)`, `format(tokens, formatter, outfile=None)` and `highlight(code, lexer, formatter, outfile=None)`, which is `format(lex(code, lexer), formatter)`. The pipeline is: lexer (options: `stripnl`, `stripall`, `ensurenl`, `tabsize`, `encoding`/`inencoding`, `filters`) → optional filter chain → formatter (options: `style`, `full`, `title`, `linenos`, `noclasses`, `cssclass`, `encoding`) → text or bytes. A lexer registry maps aliases, file name globs and MIME types to lexer classes (`pygments.lexers._mapping.LEXERS` is a generated table of about 550 entries; plugins add entry points `pygments.lexers`, `pygments.formatters`, `pygments.styles`, `pygments.filters`).

### 2. TOKEN TYPES

`pygments.token._TokenType` is a tuple subclass; `Token = _TokenType()` is the root and attribute access creates children (`Token.Name.Function`). `parent` is the shorter tuple, `split()` returns the path from the root, `__contains__(item)` is true when `item` equals or descends from self (`is_token_subtype(ttype, other)` = `ttype in other`). `string_to_tokentype('Name.Function')` walks attributes (an already built type is returned as is). `STANDARD_TYPES` maps types to the CSS short class: `Token ''`, `Text ''`, `Whitespace 'w'`, `Escape 'esc'`, `Error 'err'`, `Other 'x'`, `Keyword 'k'` (`Constant kc`, `Declaration kd`, `Namespace kn`, `Pseudo kp`, `Reserved kr`, `Type kt`), `Name 'n'` (`Attribute na`, `Builtin nb`, `Builtin.Pseudo bp`, `Class nc`, `Constant no`, `Decorator nd`, `Entity ni`, `Exception ne`, `Function nf`, `Function.Magic fm`, `Property py`, `Label nl`, `Namespace nn`, `Other nx`, `Tag nt`, `Variable nv`, `Variable.Class vc`, `Variable.Global vg`, `Variable.Instance vi`, `Variable.Magic vm`), `Literal 'l'` (`Date ld`), `String 's'` (`Affix sa`, `Backtick sb`, `Char sc`, `Delimiter dl`, `Doc sd`, `Double s2`, `Escape se`, `Heredoc sh`, `Interpol si`, `Other sx`, `Regex sr`, `Single s1`, `Symbol ss`), `Number 'm'` (`Bin mb`, `Float mf`, `Hex mh`, `Integer mi`, `Integer.Long il`, `Oct mo`), `Operator 'o'` (`Word ow`), `Punctuation 'p'` (`Marker pm`), `Comment 'c'` (`Hashbang ch`, `Multiline cm`, `PreProc cp`, `PreprocFile cpf`, `Single c1`, `Special cs`), `Generic 'g'` (`Deleted gd`, `Emph ge`, `Error gr`, `Heading gh`, `Inserted gi`, `Output go`, `Prompt gp`, `Strong gs`, `Subheading gu`, `EmphStrong gesp`, `Traceback gt`). The shortcut aliases `Keyword`, `Name`, `Comment`, `String`, `Number`, `Operator`, `Generic`, `Punctuation`, `Literal`, `Text`, `Whitespace`, `Error`, `Other`, `Escape` are module variables (`Text = Token.Text`, ...). String is a child of Literal, Number is a child of Literal; Comment, Keyword, Name, Operator, Punctuation, Generic are children of Token.

### 3. LEXERS

`Lexer` (metaclass `LexerMeta` wraps `analyse_text` into a 0.0..1.0 float): attributes `name`, `aliases`, `filenames`, `alias_filenames`, `mimetypes`, `priority`, `url`, `version_added`; methods `get_tokens(text, unfiltered=False)` (decodes bytes, via `chardet` fallback, normalises `\r\n` and `\r` to `\n`, `stripall`, `stripnl`, `tabsize` expand, `ensurenl`), `get_tokens_unprocessed(text)` (abstract, yields `(index, tokentype, value)`), `add_filter`, `analyse_text`. `RegexLexer` runs the `tokens` dict: state name → list of `(regex, action[, newstate])`; `action` is a token type, a callback, `bygroups(...)`, `using(Lexer|this, **kw)` or `default(state)`; `newstate` is a state name, `'#pop'`, `'#pop:n'`, `'#push'`, a tuple of states, `combined(...)`; rules support `include(state)`, `inherit`, `words(strings, prefix, suffix)` compiled to an optimised regex; `flags` default `re.MULTILINE`. The match loop: for the current state try each compiled rule at `pos`; on match run the action and state change; a `\n` outside a match resets the state stack to `['root']`; an unmatched character yields `Error` (or `Text` for newline). `ExtendedRegexLexer` threads a `LexerContext(text, pos, stack, end)` so callbacks may change position. `DelegatingLexer(root, language, ...)` lexes with the language lexer and re-lexes the `Other` tokens with the root lexer. Registry: `get_lexer_by_name`, `get_lexer_for_filename` (fnmatch of `filenames`, then `alias_filenames`, ties by `analyse_text` and `priority`), `get_lexer_for_mimetype`, `guess_lexer`, `guess_lexer_for_filename`, `get_all_lexers`, `find_lexer_class`, `find_lexer_class_by_name`, `load_lexer_from_file`; `ClassNotFound` is raised when nothing matches. `PythonLexer` (alias `python`, `py`, `python3`) is the reference lexer.

### 4. FORMATTERS

`Formatter(**options)`: `name`, `aliases`, `filenames`, `unicodeoutput`, `get_style_defs(arg='')`, `format(tokensource, outfile)`; `format` first runs `format_unencoded`. `NullFormatter` (text), `RawTokenFormatter` (`Token.X\t'value'` lines, optional gzip/bz2), `TestcaseFormatter`, `BBCodeFormatter`, `IRCFormatter`, `RtfFormatter`, `LatexFormatter` (`\PY{k}{...}`; escapes `\ { } # $ % & ^ _ ~`), `SvgFormatter`, `ImageFormatter` family (`PngImageFormatter`, `JpgImageFormatter`, `GifImageFormatter`, `BmpImageFormatter`; needs Pillow, font search by platform), `HtmlFormatter` (`<div class="highlight"><pre><span></span>...</pre></div>`; each token becomes `<span class="k">`; options `nowrap`, `full`, `style`, `noclasses` (inline `style="color: #008000"`), `classprefix`, `cssclass`, `cssstyles`, `prestyles`, `linenos` (`False`, `table`, `inline`), `linenostart`, `linenostep`, `linenospecial`, `nobackground`, `lineseparator`, `lineanchors`, `linespans`, `anchorlinenos`, `hl_lines`, `wrapcode`, `filename`, `debug_token_types`, `tagsfile`; escapes `& < > " '`), `TerminalFormatter` (16 colour ansi; `bg='light'|'dark'`, `colorscheme`, `linenos`), `Terminal256Formatter` (nearest of the 256 xterm table: 16 system colours, 6x6x6 cube with levels 0,95,135,175,215,255, 24 greys 8+10i; searches indexes 0..253 by squared distance; options `style`, `linenos`; emits `ESC[38;5;Nm` foreground, `ESC[48;5;Nm` background, `ESC[01m` bold, `ESC[04m` underline, `ESC[03m` italic, `ESC[0m` reset; the style attributes are cached per token type), `TerminalTrueColorFormatter` (`ESC[38;2;R;G;Bm`). `get_formatter_by_name`, `get_formatter_for_filename`, `find_formatter_class`, `get_all_formatters`, `load_formatter_from_file`.

### 5. STYLES AND FILTERS

`Style` metaclass `StyleMeta`: class attributes `background_color`, `highlight_color`, `line_number_color`, `line_number_background_color`, `line_number_special_color`, `line_number_special_background_color`, `styles` dict token → style string (`'bold #ffffff bg:#000000 border:#aaaaaa italic underline noinherit nobold roman sans mono'`). Every token type inherits the style of its parent unless `noinherit`; `style_for_token(token)` returns `{color, bold, italic, underline, bgcolor, border, roman, sans, mono, ansicolor, bgansicolor}`; colours accept `#rgb`, `#rrggbb`, `ansiblack`..`ansiwhite` names. `get_style_by_name`, `get_all_styles`, `STYLE_MAP` (about 50 styles, `default`, `monokai`, `friendly`, `emacs`, `solarized-dark`, `github-dark`, ...). Filters: `Filter`, `KeywordCaseFilter`, `NameHighlightFilter`, `RaiseOnErrorTokenFilter`, `VisibleWhitespaceFilter`, `GobbleFilter`, `TokenMergeFilter`, `SymbolFilter`, `CodeTagFilter`; `simplefilter` decorator, `get_filter_by_name`, `get_all_filters`.

### 6. COMMAND LINE

`pygmentize [-l lexer | -g | -f formatter | -S style -f formatter | -L [lexers|formatters|filters|styles] | -N filename | -C | -H type name] [-O opt=val,...] [-P opt=val] [-F filter[:opts]] [-s] [-o outfile] [-x] [-v] [-h] [-V] [infile]`. `-l` lexer name, `-g` guess, `-N` print the lexer alias for a file name, `-C` guess a lexer from stdin, `-s` line by line, `-x` allow custom lexer files, `-o` output file; exit status 0 ok, 1 on error, 2 on usage error.

### 7. UTILITIES

`pygments.util`: `get_bool_opt` (accepts `1 yes true on` / `0 no false off`, raises `OptionError`), `get_int_opt`, `get_list_opt`, `get_choice_opt`, `docstring_headline`, `make_analysator`, `shebang_matches`, `doctype_matches`, `html_doctype_matches`, `looks_like_xml`, `guess_decode`, `ClassNotFound`, `OptionError`. `pygments.console`: `ansiformat(attr, text)` (attr `*bold*`, `_underline_`, `+blink+`, `+`...), `colorize(color_key, text)` with `codes['black'..'white']` 30..37, `'bold'` 01, `'faint'` 02, `'standout'` 03, `'underline'` 04, `'blink'` 05, `'overline'` 06 and `darkgray`..`white` bright variants 90..97; `reset_color` is `ESC[39;49;00m`.

### 8. EDGE CASES, PLATFORM AND SECURITY NOTES

- Regex lexers can backtrack catastrophically on hostile text; the library offers no timeout. `ImageFormatter` loads system fonts and writes files; `load_lexer_from_file` and `-x` execute arbitrary Python (never enable for untrusted input). Unknown characters never raise: they become `Error` tokens. `tabsize` is applied before lexing, so offsets refer to the expanded text. Terminal formatters emit raw ESC bytes: strip control characters of untrusted text first (an embedded `ESC]` can retitle a terminal). Windows needs `colorama` for the ANSI formatters on old consoles.

### 9. REVERSE ENGINEERED DESIGN IN VETRA SYNTAX

Token types are fieldless ids (`$const: uint64 SYNTAX_HIGHLIGHT_T_*`) with a parent table, so `Token.Name.Function` is a number and `in` is an ancestor walk of at most four steps. Lexer rule tables need strings and lists as values and are a stub; the realistic target is that language lexers come from `$std::lint_analysis` token streams mapped through `$std::syntax_highlighting` classes.

```vtra
$lang: 1;
$import: $sd::syntax_highlighter;
$buf[uint8:64] ob;
$fn:"main"() -> int64 {
    $var: uint64 n <- 0;
    $var: int64 st <- syntax_highlight_token_short(SYNTAX_HIGHLIGHT_T_NAME_FUNCTION, ob[0:64], &n);   # "nf"
    $if (syntax_highlight_token_is_subtype(SYNTAX_HIGHLIGHT_T_STRING_DOUBLE, SYNTAX_HIGHLIGHT_T_LITERAL)) { st <- syntax_highlight_html_escape("<a & b>", ob[0:64], &n); }
    st <- syntax_highlight_attribute_256(syntax_highlight_closest_256(255, 0, 0), 0, ob[0:64], &n);        # ESC [ 38;5;9 m
    $ret st;
}
```

Error band E11870..E11877: `ERR_SYNTAX_HIGHLIGHT_UNKNOWN_TOKEN`, `ERR_SYNTAX_HIGHLIGHT_BUFFER_TOO_SMALL`, `ERR_SYNTAX_HIGHLIGHT_INVALID_ARGUMENT`, `ERR_SYNTAX_HIGHLIGHT_UNKNOWN_NAME`, `ERR_SYNTAX_HIGHLIGHT_NOT_IMPLEMENTED`. Out parameters: the byte count written (`&uint64`), never a silent truncation.

```vtra
$export: { syntax_highlight_token_parent, syntax_highlight_token_is_subtype, syntax_highlight_token_short, syntax_highlight_html_escape, syntax_highlight_closest_256, syntax_highlight_attribute_256, syntax_highlight_attribute_truecolor, syntax_highlight_line_count };
```

### 10. REAL CODE

`vetra/std/devtools/editor_support/` (facade `vpi.vtra`, parts `tokens`, `format`, `stubs`, `errors`; tests in `vetra/tests/stdlib/devtools_editor_support`). Checklist summary: built the 53 token ids, parent table, `is_token_subtype`, short names of the 53 listed types, HTML escape, 256 colour match (checked against `_closest_color` on sample colours), 256/true colour SGR builders, line count; stub: `highlight`, `lex`, lexer registry lookups, styles, command line; out of scope: image/RTF/LaTeX/SVG formatters, chardet, plugins. Per-name status: `GAPS.md` in the module folder.

### 11. EXPORT SECTION

The facade exports the error codes, the token ids named in `vpi.vtra`, and the functions of section 9; the final spelling `$std::devtools::editor_support` is registered by the package index.

---

## PART 4: EDITOR WIDGET (module part `editor_widget`, converted from qscintilla)

- **NOTE**: This specification reverse engineers `QScintilla` (the Qt port of the Scintilla editing component: classes `QsciScintillaBase`, `QsciScintilla`, `QsciLexer*`, `QsciAPIs`, `QsciCommand`, `QsciMacro`, `QsciPrinter`) and the PySide6 route to the same result (`QPlainTextEdit` plus `QSyntaxHighlighter`, the Qt "Code Editor Example"). It defines **`$std::devtools::editor_support`**, a member module of the [`std-devtools`](std-devtools-library.md) package.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (snake_case, `$import`/`$export`, status `int64`, out parameters). Qt widgets are a GUI concern: the `$std::devtools::gui` module owns widget geometry, this module owns the editor model: Scintilla messages, style tables, brace matching, style runs and line endings.
- **NOTE**: The official Python bindings of QScintilla are `PyQt5.Qsci` / `PyQt6.Qsci` (packages `QScintilla`, `PyQt6-QScintilla`); there is no official PySide6 binding, so PySide6 applications either wrap the C++ library with shiboken or build the editor from `QPlainTextEdit` (section 7).

#### Table of Contents
1. Purpose and architecture
2. Scintilla message protocol
3. `QsciScintilla` API
4. Lexers and styles
5. Auto completion, call tips, APIs
6. Commands, macros, printing
7. The PySide6 code editor
8. Edge cases, platform and security notes
9. Reverse engineered design in Vetra syntax
10. Real code
11. Export section

---

### 1. PURPOSE AND ARCHITECTURE

Scintilla (C++) keeps the document as a gap buffer of bytes (`CellBuffer`: text bytes with a parallel byte of style; line starts by `LineVector`), a view/layout engine (`EditView`, `ViewStyle`, `PositionCache`), margins, markers, indicators and a lexer interface (`ILexer5`, `Accessor`, `LexAccessor`, `StyleContext`, `WordList`, `PropSetSimple`; a lexer writes one style number per byte). QScintilla embeds it in a `QAbstractScrollArea` (`QsciScintillaBase`) and adds a Qt API (`QsciScintilla`), lexer classes (`QsciLexer`, `QsciLexerPython` ... about 70 languages), `QsciAPIs` (a prepared list of names for completion and call tips), `QsciCommandSet` (key bindings), `QsciMacro`, `QsciPrinter`, `QsciStyle`, `QsciStyledText`, `QsciDocument` (shared documents). All control goes through `SendScintilla(message, wParam, lParam)`; notifications return as Qt signals (`SCN_*`: `SCN_CHARADDED`, `SCN_UPDATEUI`, `SCN_MODIFIED`, `SCN_MARGINCLICK`, `SCN_STYLENEEDED`, `SCN_AUTOCSELECTION`...).

### 2. SCINTILLA MESSAGE PROTOCOL

Messages are numbers (`EDITOR_COMMAND_*`, base `2000`, lexer `4000`, optional `5000`): `EDITOR_COMMAND_STARTSTYLING 2032` (start position, mask), `EDITOR_COMMAND_SETSTYLING 2033` (length, style: styles the next length bytes), `EDITOR_COMMAND_SETTABWIDTH 2036`, `EDITOR_COMMAND_STYLESETFORE 2051` / `EDITOR_COMMAND_STYLESETBACK 2052` (colour `0xBBGGRR`), `EDITOR_COMMAND_STYLESETBOLD 2053`, `EDITOR_COMMAND_STYLESETITALIC 2054`, `EDITOR_COMMAND_STYLESETSIZE 2055`, `SCI_STYLESETFONT 2056`, `EDITOR_COMMAND_SETINDENT 2122`, `EDITOR_COMMAND_SETUSETABS 2124`, `EDITOR_COMMAND_SETMARGINTYPEN 2240`, `EDITOR_COMMAND_SETMARGINWIDTHN 2242`, `EDITOR_COMMAND_TEXTWIDTH 2276`, `EDITOR_COMMAND_BRACEHIGHLIGHT 2351`, `EDITOR_COMMAND_BRACEBADLIGHT 2352`, `EDITOR_COMMAND_BRACEMATCH 2353`, `EDITOR_COMMAND_SETLEXER 4001`. Style numbers 0..255, with predefined `EDITOR_STYLE_DEFAULT 32`, `EDITOR_STYLE_LINENUMBER 33`, `EDITOR_STYLE_BRACELIGHT 34`, `EDITOR_STYLE_BRACEBAD 35`, `STYLE_CONTROLCHAR 36`, `STYLE_INDENTGUIDE 37`, `STYLE_CALLTIP 38`; lexers use styles 0..31 (up to 39 with 6-bit styles in older releases). Colours are `0xBBGGRR`, i.e. the Qt `0xRRGGBB` with red and blue swapped. Positions are byte offsets into the UTF-8 document (`SC_CP_UTF8 65001`); QScintilla converts Qt character columns to bytes (`positionFromLineIndex`, `lineIndexFromPosition`). `EDITOR_COMMAND_BRACEMATCH(pos, maxReStyle)` returns the matching position or -1: the brace at `pos` is one of `( ) [ ] { } < >`, scanning in the direction of the brace with a depth counter, counting only braces whose style equals the style of the start brace (so braces inside strings and comments are ignored). Line end modes `EDITOR_EOL_CRLF 0`, `EDITOR_EOL_CR 1`, `EDITOR_EOL_LF 2`; `SCI_CONVERTEOLS`.

### 3. QSCISCINTILLA API

`QsciScintilla` properties (setter / getter): `setText/text`, `setCursorPosition(line, index)`, `getCursorPosition`, `setSelection`, `selectedText`, `lines()`, `length()`, `lineLength(line)`, `text(line)`, `insert`, `insertAt(text, line, index)`, `append`, `setModified`, `isModified`, `isUndoAvailable`, `undo`, `redo`, `setReadOnly`, `setEolMode`, `eolMode`, `setEolVisibility`, `convertEols`, `setIndentationsUseTabs`, `setIndentationWidth`, `setTabWidth`, `setAutoIndent`, `setBackspaceUnindents`, `setIndentationGuides`, `setTabIndents`, `setWrapMode` (`WrapNone`, `WrapWord`, `WrapCharacter`), `setWrapVisualFlags`, `setMarginType` (`NumberMargin`, `SymbolMargin`, `TextMargin`, ...), `setMarginWidth(margin, pixels | text)`, `setMarginLineNumbers(margin, bool)`, `setMarginsFont`, `setMarginsBackgroundColor`, `setMarginsForegroundColor`, `setMarginSensitivity`, `markerDefine(symbol or image)`, `markerAdd(line, id)`, `markerDelete`, `markerLine`, `setMarkerBackgroundColor`, `indicatorDefine`, `fillIndicatorRange`, `clearIndicatorRange`, `setBraceMatching` (`NoBraceMatch`, `StrictBraceMatch`, `SloppyBraceMatch`), `setMatchedBraceBackgroundColor`, `setUnmatchedBraceForegroundColor`, `setCaretLineVisible`, `setCaretLineBackgroundColor`, `setCaretForegroundColor`, `setCaretWidth`, `setSelectionBackgroundColor`, `setFolding(style, margin)` (`PlainFoldStyle`, `CircledFoldStyle`, `BoxedFoldStyle`, `CircledTreeFoldStyle`, `BoxedTreeFoldStyle`), `foldAll`, `foldLine`, `setFoldMarginColors`, `setEdgeMode` (`EdgeNone`, `EdgeLine`, `EdgeBackground`), `setEdgeColumn`, `setLexer(QsciLexer*)`, `lexer()`, `setAutoCompletionSource` (`AcsNone`, `AcsAll`, `AcsDocument`, `AcsAPIs`), `setAutoCompletionThreshold`, `setAutoCompletionCaseSensitivity`, `setAutoCompletionReplaceWord`, `setAutoCompletionShowSingle`, `setAutoCompletionUseSingle`, `setCallTipsStyle`, `setCallTipsVisible`, `findFirst(expr, re, cs, wo, wrap, forward, line, index, show, posix, cxx11)`, `findNext`, `replace`, `zoomIn/zoomOut/zoomTo`, `setUtf8`, `setFont`, `setPaper`, `setColor`, `setWhitespaceVisibility`, `ensureLineVisible`, `recolor`, `resetFoldMarginColors`, `SendScintilla`. Signals: `cursorPositionChanged(line, index)`, `textChanged`, `modificationChanged`, `selectionChanged`, `linesChanged`, `marginClicked(margin, line, modifiers)`, `userListActivated`, `SCN_*`.

### 4. LEXERS AND STYLES

`QsciLexer`: `language()`, `lexer()` (the Scintilla lexer name), `description(style)`, `defaultColor(style)`, `defaultPaper(style)`, `defaultFont(style)`, `defaultEolFill(style)`, `keywords(set)`, `styleBitsNeeded()`, `wordCharacters()`, `autoCompletionWordSeparators()`, `setColor/Paper/Font/EolFill(style)`, `setDefaultColor`, `readSettings`, `writeSettings`, `setAPIs(QsciAPIs*)`, `blockStart`, `blockEnd`, `blockLookback`, `indentationGuideView`, `braceStyle`, `defaultStyle`. `QsciLexerCustom.styleText(start, end)` (the Python hook: call `startStyling(pos)` and `setStyling(length, style)` for consecutive runs, `editor().text()` is the source), `setStyling(length, QsciStyle)`. `QsciLexerPython(parent, caseInsensitiveKeywords)` styles: `Default 0`, `Comment 1`, `Number 2`, `DoubleQuotedString 3`, `SingleQuotedString 4`, `Keyword 5`, `TripleSingleQuotedString 6`, `TripleDoubleQuotedString 7`, `ClassName 8`, `FunctionMethodName 9`, `Operator 10`, `Identifier 11`, `CommentBlock 12`, `UnclosedString 13`, `HighlightedIdentifier 14`, `Decorator 15`, `DoubleQuotedFString 16`, `SingleQuotedFString 17`, `TripleSingleQuotedFString 18`, `TripleDoubleQuotedFString 19`; properties `foldComments`, `foldQuotes`, `indentationWarning` (`NoWarning`, `Inconsistent`, `TabsAfterSpaces`, `Spaces`, `Tabs`), `v2UnicodeAllowed`, `v3BinaryOctalAllowed`, `v3BytesAllowed`, `stringsOverNewlineAllowed`, `highlightSubidentifiers`. Other lexers: `QsciLexerBash`, `Batch`, `CMake`, `CPP`, `CSharp`, `CSS`, `D`, `Diff`, `Fortran`, `HTML`, `IDL`, `Java`, `JavaScript`, `JSON`, `Lua`, `Makefile`, `Markdown`, `Matlab`, `Octave`, `Pascal`, `Perl`, `PO`, `PostScript`, `POV`, `Properties`, `Ruby`, `Spice`, `SQL`, `TCL`, `TeX`, `Verilog`, `VHDL`, `XML`, `YAML`.

### 5. AUTO COMPLETION, CALL TIPS, APIS

`QsciAPIs(lexer)`: `add(entry)`, `remove`, `clear`, `load(file)`, `prepare()` (a background thread builds a sorted word list; signals `apiPreparationStarted/Cancelled/Finished`), `loadPrepared`, `savePrepared`, `installedAPIFiles`, `autoCompletionSelected`, `callTips(context, commas, style, shifts)`; an entry is `name(arguments)` with `?n` for an image number. Completion: after `autoCompletionThreshold` typed characters, `startAutoCompletion` collects words from the document (`AcsDocument`, using the lexer word characters) or the APIs and shows a Scintilla user list (`SCI_AUTOCSHOW`) with the length of the typed prefix; word separators (for example `.` in Python) split the context for APIs. Call tips come from the matching API entries (`SCI_CALLTIPSHOW`, highlight range of the current argument by counting commas).

### 6. COMMANDS, MACROS, PRINTING

`QsciCommandSet` with `QsciCommand` entries (`command()` message, `key()`, `alternateKey()`, `description()`, `setKey`, `validKey`): about 130 default commands (`LineDown 2300`, `LineUp 2302`, `CharLeft 2304`, `WordLeft 2308`, `Home 2331`, `LineEnd 2314`, `Delete 2180`, `Undo 2176`, `Redo 2011`, `SelectAll 2013`, `LineCut`, `LineDuplicate`, `SelectionDuplicate`). `QsciMacro(parent)`: `startRecording`, `endRecording`, `play`, `load`, `save`, `clear` (records `SCN_MACRORECORD`). `QsciPrinter`: `printRange(editor, from, to)`, `setMagnification`, `setWrapMode`.

### 7. THE PYSIDE6 CODE EDITOR

The Qt example `codeeditor` builds an editor without QScintilla: `class CodeEditor(QPlainTextEdit)` with a child `LineNumberArea(QWidget)`; `lineNumberAreaWidth()` is `3 + fontMetrics().horizontalAdvance('9') * max(1, digits(blockCount()))` (digits counted by repeated division by ten, `max = max(1, blockCount())`); signals `blockCountChanged -> updateLineNumberAreaWidth` (`setViewportMargins(width, 0, 0, 0)`), `updateRequest -> updateLineNumberArea` (scroll or update the area), `cursorPositionChanged -> highlightCurrentLine` (`ExtraSelection` with `QColor(Qt.yellow).lighter(160)`, `FullWidthSelection`); `lineNumberAreaPaintEvent` iterates `firstVisibleBlock()` with `blockBoundingGeometry(block).translated(contentOffset()).top()` and draws `blockNumber + 1` right aligned; `resizeEvent` repositions the area. Syntax highlighting: `class Highlighter(QSyntaxHighlighter)` with `highlightBlock(text)`: rules are `(QRegularExpression, QTextCharFormat)`; `setFormat(start, length, format)` for each match; multi line state with `setCurrentBlockState` and `previousBlockState` (for triple quoted strings and block comments). Other pieces: `setTabStopDistance(4 * fontMetrics().horizontalAdvance(' '))`, `setLineWrapMode(NoWrap)`, `QFontDatabase.systemFont(FixedFont)`, brace matching by `QTextCursor.movePosition` and `ExtraSelection`s, completion by `QCompleter` attached to the editor, `QTextDocument` undo stack. Styles are `QTextCharFormat` (`setForeground(QColor)`, `setFontWeight(QFont.Bold)`, `setFontItalic`). Colours are Qt `0xRRGGBB` (`QColor.rgb()`); Scintilla uses `0xBBGGRR`, the conversion is `editor_widget_rgb_to_editor`.

### 8. EDGE CASES, PLATFORM AND SECURITY NOTES

Positions are bytes, lines/indexes are code points or bytes depending on the call (`lineIndexFromPosition` converts); a UTF-8 multi byte character split by a byte position corrupts styling. Styles are one byte per document byte; a lexer must style the whole range it is given or the rest keeps old styles. Folding relies on lexer fold levels (`SCI_SETFOLDLEVEL`) set by the lexer. Very long lines (>100k) make layout slow (use wrapping off or `setCaretLineVisible(False)`). `QsciAPIs.prepare` runs on a thread: do not destroy the lexer meanwhile. Printing needs a printer device. QScintilla files read with `load` are untrusted text: no escaping is needed in the widget, but embedded NULs are displayed as control characters (`STYLE_CONTROLCHAR`). Wayland/HiDPI: pixel widths such as `setMarginWidth` need scaling by the device pixel ratio.

### 9. REVERSE ENGINEERED DESIGN IN VETRA SYNTAX

The messages and Python lexer style numbers become constants; colour packing, brace matching, run expansion and line ending detection are pure functions on byte slices; the widget, lexer objects, APIs and printing are stubs. Styles are `uint64` run triples (start, length, style) expanded into a caller byte array.

```vtra
$lang: 1;
$import: $sd::code_editor_widget;
$fn:"main"() -> int64 {
    $var: uint64 m <- 0;
    $var: Arr[uint8:1] none;
    $var: uint64 sci <- editor_widget_rgb_to_editor(0x112233);                          # 0x332211
    $var: int64 st <- editor_widget_brace_match("f(a[1])", none[0:0], 1, &m);        # 6
    $var: uint64 mode <- 0;
    st <- editor_widget_eol_detect("a\r\nb", &mode);                                  # EDITOR_EOL_CRLF
    $ret st;
}
```

Error band E11942..E11949: `ERR_EDITOR_WIDGET_BAD_ARGUMENT`, `ERR_EDITOR_WIDGET_NOT_FOUND`, `ERR_EDITOR_WIDGET_OUT_OF_RANGE`, `ERR_EDITOR_WIDGET_NOT_IMPLEMENTED`.

```vtra
$export: { editor_widget_rgb_to_editor, editor_widget_editor_to_rgb, editor_widget_source_style_is_string, editor_widget_margin_digits, editor_widget_brace_match, editor_widget_fill_styles, editor_widget_eol_detect };
```

### 10. REAL CODE

`vetra/std/devtools/editor_support/` (parts `scintilla`, `stubs`, `errors`; tests `vetra/tests/stdlib/devtools_editor_support`). Built: message and style constants (the used subset), colour packing, brace matching (with the style rule), style run expansion, line ending detection, string style test, margin digit rule. Stubs: widget, messages, lexer styling, APIs, printing, macros. Per-name table: `GAPS.md`.

### 11. EXPORT SECTION

The facade exports the codes, the constants and the functions above; the package index registers `$std::devtools::editor_support`.
