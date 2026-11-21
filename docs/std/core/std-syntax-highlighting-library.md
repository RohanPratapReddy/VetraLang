# STANDARD SYNTAX HIGHLIGHTING & CODE COLORIZATION LIBRARY: TOKEN CLASSES, THEMES, THE TWO-LAYER MODEL, TERMINAL/HTML/SVG/LATEX RENDERERS, CUSTOM LEXERS, LSP SEMANTIC TOKENS & REPL ($std::highlight)

- **NOTE**: This specification defines the Standard Syntax Highlighting Library (`$std::highlight`): how Vetra source code (and, by plug-in, other languages) becomes **coloured text** in terminals, HTML, SVG, LaTeX and editors. It owns the token-class and theme model, the **two-layer pipeline** (layer 1: lexical tokens from the real Vetra lexer; layer 2: semantic tokens from the compiler or a language server), terminal capability handling (ANSI 16/256/truecolor, `NO_COLOR`, pagers), the renderers, the loader for TextMate-style and tree-sitter-style language definitions, the `textDocument/semanticTokens` encoding, REPL colourization and contrast-verified themes.
- **NOTE (status)**: **DESIGN**. Implemented anchor: only the bootstrap lexer (`vetra/platform/vdk/compiler/parts/lexing/lexer.vtra`): it produces tokens for the compiler but **skips comments**, has no column, and stops on the first lexical error, so it cannot colour comments or half-typed code by itself; the tolerant lexer this library depends on is specified in [`std-lint-and-analysis-library.md`](std-lint-and-analysis-library.md) Section 2.2. The TUI document already references a `highlight(source, language_id)` function "via std-devtools syntax queries" ([`../devtools/base/std-devtools-tui-library.md`](../devtools/base/std-devtools-tui-library.md) Section 3.2); **no such syntax-query facility exists elsewhere**, and this library supplies it. Numbers marked *verified* were computed or checked on the development host (Section 17); everything else is a design target.
- **NOTE (layering)**: this library lives in `std/core` and therefore **must not import `std/devtools`**. The TUI, GUI and web libraries depend on it, not the reverse: the adapters `Highlighter.to_tui_text`, GUI design-token export and web rendering are specified here as *data* (`HlStyle`, `Theme`) with the conversion functions living on the devtools side (Section 11). The same rule is checkable by the `std_tier` contract of the architecture checker ([`std-lint-and-analysis-library.md`](std-lint-and-analysis-library.md) Section 8.2).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard and strict snake_case. Foreign-language code appears only as tables and prose.
- **NOTE (siblings)**: [`std-lint-and-analysis-library.md`](std-lint-and-analysis-library.md) (tokens, CST, queries, LSP hooks), [`std-profiling-and-inspection-library.md`](std-profiling-and-inspection-library.md) (annotated line reports), [`std-debug-library.md`](std-debug-library.md) (source listings), [`std-testing-library.md`](std-testing-library.md) (coloured assertion diffs).

## Table of contents

1. Scope, namespace layout, execution classes, implemented versus design
2. Token classes and the theme model
3. The two-layer model (lexical + semantic) and the merge algorithm
4. Layer 1: lexical highlighting of Vetra (classification table, per-line state)
5. Incremental highlighting for editors and REPLs
6. Layer 2: semantic tokens from the compiler
7. Editor integration: LSP semantic tokens (legend, encoding, delta) and TextMate/tree-sitter layers
8. Terminal output: capability detection, `NO_COLOR`, colour downgrade, pagers
9. Renderers: HTML, Markdown, SVG, LaTeX, JSON, plain
10. Custom lexers for other languages (TextMate-style grammars, tree-sitter-style queries)
11. REPL colourization and integration with the TUI/GUI libraries
12. Themes and verified contrast
13. Full API reference
14. Performance targets (design)
15. Export declarations (`$export`)
16. Errors: `HighlightError` (`E14590..E14609`)
17. Verified computations
18. Parity and migration tables
19. Test plan
20. Corrections to the source survey
21. PENDING conventions `R13-HL-nn`

---

# 1. SCOPE, NAMESPACE LAYOUT, EXECUTION CLASSES, IMPLEMENTED VERSUS DESIGN

| Sub-namespace | Responsibility |
| :--- | :--- |
| `$std::highlight::class` | `TokenClass`, `HlStyle`, `Scope`, scope-to-class resolution |
| `$std::highlight::theme` | `Theme`, theme files, built-in themes, contrast checker |
| `$std::highlight::lex` | `Highlighter` (layer 1 driver), per-line state cache, language registry |
| `$std::highlight::semantic` | layer 2: `SemanticLayer`, LSP legend and encoding, delta |
| `$std::highlight::term` | capability detection, colour downgrade, SGR writer, pager |
| `$std::highlight::render` | HTML, Markdown, SVG, LaTeX, JSON, plain renderers |
| `$std::highlight::lang` | grammar loaders: `TextMateGrammar`, `QueryGrammar`; language packs |
| `$std::highlight::repl` | line-editor integration |

Execution classes: **COMPUTE** for tokenising and rendering in-memory text (never parks; a document over `1 Mi` bytes yields cooperatively every `64 Ki` bytes), **ASYNC** for file reads, pager spawning, terminal probes and any call that waits on a language server (`$handle[T]`), **SYNC-GATE** none.

| Item | State |
| :--- | :--- |
| Vetra lexer producing tokens | **IMPLEMENTED** (bootstrap compiler, see the note above for its limits) |
| tolerant lexer with trivia, restartable state | DESIGN, lint library 2.2 |
| the `Highlighter`, themes, renderers, terminal detection | DESIGN |
| semantic tokens from the compiler | DESIGN (needs the language-server feature set, **PENDING R6-VDK-13**: no `vetra lsp` command exists) |
| `TextMate`/tree-sitter style loaders | DESIGN |
| TUI `Style`, `Color`, `ColorDepth`, `Console` (consumers) | DESIGN in the devtools documents |

---

# 2. TOKEN CLASSES AND THE THEME MODEL

## 2.1 Closed set of token classes

Themes colour **classes**, not scopes: a closed list means every theme can be checked for completeness and contrast (Section 12), and a missing class is an error rather than a silent default. Classes are deliberately few; finer distinctions are *scopes* (2.2) that fall back to a class.

```vetra
$enum: TokenClass : u8 {
    Plain = 0,                # identifiers with no better information; punctuation-free default text
    Keyword = 1,              # `$`-keywords not listed below, bare keyword words (`as`, `in`, `all`)
    KeywordDecl = 2,          # declaration keywords: $fn $struct $cls $enum $trait $var $const $buf $arr $reg $pl $stmac $import $export ...
    KeywordControl = 3,       # $if $else $for $while $loop $match $switch $ret $yld $yield $break $continue $try $panic ...
    Attribute = 4,            # `@inline`, `@error_band(..)`, `@warn.allow(..)` (the whole `@name`)
    Decorator = 5,            # `$@ Name` applications
    TypeName = 6,             # types: primitives (`int32`, `u8`, `str`), user types (semantic layer)
    Function = 7,             # function and method names (semantic layer; declarations)
    Parameter = 8,            # parameters (semantic layer)
    Property = 9,             # fields and members (semantic layer)
    Constant = 10,            # `$const` names, SCREAMING names, enum members, `true`, `false`
    Number = 11,
    String = 12,
    StringEscape = 13,        # escape sequences and format braces inside strings
    Comment = 14,
    DocComment = 15,          # docstrings (`'''`, `"""`) in docstring position
    Operator = 16,
    Punctuation = 17,
    EngineDunder = 18,        # Phase-0 `__name__` engine tokens
    State = 19,               # `$stmac` state names (`$state_*`) (semantic layer)
    Tier = 20,                # `$tier0_cache` ... `$tier5_storage` and `$vmem` tier tags
    Invalid = 21              # lexical errors, legacy spellings flagged by E0811
}
```

The 22 classes map one-to-one onto the colour keys of the verified themes of Section 12 (`keyword`, `keyword_decl`, ... `invalid`; `Plain` is the `identifier` colour).

## 2.2 Scopes (extensible refinement)

A **scope** is a dotted name, most general first, as in TextMate: `keyword.control.loop`, `string.quoted.format`, `constant.numeric.hex`, `entity.name.function.declaration`. Language packs and themes may use any scope; the library resolves a scope to a class by **longest-prefix match** in the `scope_to_class` table, and to a style by the theme's rules with **specificity ordering** (a rule for `keyword.control` beats `keyword`; ties go to the later rule).

| Scope prefix | Class | Examples in Vetra |
| :--- | :--- | :--- |
| `comment.line`, `comment.block` | `Comment` | `# text`, `/? text ?/` |
| `string.doc` | `DocComment` | `'''...'''` in docstring position |
| `string.quoted` | `String` | `"text"`, `b"bytes"`, `c"cstr"`, `f"fmt {x}"` |
| `constant.character.escape`, `punctuation.section.interpolation` | `StringEscape` | `\n`, `\x41`, `{` `}` in `f"..."` |
| `constant.numeric` | `Number` | `1_000`, `0xDEAD_BEEFu64`, `1.5e-3f32` (suffix included) |
| `constant.language`, `constant.other` | `Constant` | `true`, `false`, enum members |
| `keyword.declaration` | `KeywordDecl` | `$fn`, `$struct`, `$var` |
| `keyword.control` | `KeywordControl` | `$if`, `$ret`, `$match` |
| `keyword.operator.word`, `keyword` | `Keyword` | `as`, `in`, `get` (import form), other `$name` keywords |
| `keyword.operator` | `Operator` | `<-`, `->`, `|>`, `<&s`, `+` |
| `entity.name.attribute` | `Attribute` | `@inline`, `@cfg(..)` |
| `entity.name.decorator` | `Decorator` | `$@ Retry` |
| `entity.name.type`, `storage.type` | `TypeName` | `int32`, `Option[T]` |
| `entity.name.function` | `Function` | the name in `$fn:"add"(..)` and call sites |
| `variable.parameter` | `Parameter` | `a`, `b` |
| `variable.other.property` | `Property` | `p.x` |
| `support.constant.engine` | `EngineDunder` | `__pipeline__` |
| `entity.name.state` | `State` | `$state_idle` |
| `support.constant.tier` | `Tier` | `$tier2_dram` |
| `punctuation` | `Punctuation` | `( ) { } [ ] , ; : .` |
| `invalid` | `Invalid` | unterminated string, `ret` (E0811), `E0816` identifier |

## 2.3 Style and theme

```vetra
$struct: HlColor { u8 r; u8 g; u8 b; }                      # sRGB; the terminal downgrade is computed from this single truth

$struct: HlStyle {
    Option[HlColor] fg;
    Option[HlColor] bg;
    bool bold; bool italic; bool underline; bool strike; bool dim;
    Option[str] link;                # OSC 8 hyperlink (terminal) or <a href> (HTML), used for diagnostics codes and doc links
}

$struct: ThemeRule { str selector; HlStyle style; }          # selector: a scope or a class name
$struct: SemanticRule { str selector; HlStyle style; }       # "function", "function.declaration", "*.readonly", "variable.unused"

$struct: UiColors {
    HlColor background;
    HlColor foreground;
    HlColor line_highlight;
    HlColor selection;
    HlColor line_number;
    HlColor line_number_active;
    HlColor diff_added;
    HlColor diff_removed;
    HlColor match_bracket;
}

$enum: ThemeKind : u8 { Dark = 0, Light = 1, HighContrastDark = 2, HighContrastLight = 3 }

$struct: Theme {
    str name;
    ThemeKind kind;
    UiColors ui;
    $map[u8, HlStyle] classes;               # key = TokenClass; every one of the 22 present (validate() enforces)
    $list[ThemeRule] rules;                  # scope refinements
    $list[SemanticRule] semantic_rules;      # layer-2 refinements
    f32 min_contrast;                        # the contract the theme was verified against (4.5 or 7.0)

    $fn:"style_for_class"(TokenClass c) -> HlStyle;
    $fn:"style_for_scope"(&Scope s) -> HlStyle;                                 # longest prefix, then specificity
    $fn:"style_for_semantic"(SemanticType t, u32 modifier_bits, TokenClass lexical) -> HlStyle;
    $fn:"validate"() -> Result[void, HighlightError];                            # ERR_HL_THEME_INCOMPLETE; contrast failures are reported by `check_contrast`
    $fn:"check_contrast"() -> $list[ContrastFinding];                            # every class against background, line highlight and selection
}
$struct: ContrastFinding { TokenClass class; str against; f32 ratio; f32 required; }
```

Theme files are YAML (the `yaml` fence form in the documents) or JSON, with `classes:` keyed by the lowercase snake_case class names, so a theme author writes the table of Section 12.2 directly. A theme file with a missing class is `ERR_HL_THEME_INCOMPLETE`; one with an unknown scope in `rules` is allowed (languages may define scopes the theme does not know) but a selector that is malformed is `ERR_HL_THEME_INVALID`.

---

# 3. THE TWO-LAYER MODEL

## 3.1 What editors actually do (corrected)

Editors colour code in two passes, and the survey's description needs two corrections:

| Layer | Source | When | Needs | In VS Code | In PyCharm / JetBrains IDEs | In Neovim, Helix, Zed |
| :-: | :--- | :--- | :--- | :--- | :--- | :--- |
| 1 syntactic | a **lexical or structural** grammar: no project knowledge | instantly, per keystroke, works on broken code | the text only | a **TextMate grammar** (regular-expression rules compiled to a line-by-line state machine; **not** tree-sitter) | the IDE's own **hand-written lexer and parser** (PSI), plus its annotator | tree-sitter grammars with highlight queries |
| 2 semantic | name resolution and types: the compiler or an analyser | after the project is analysed (tens to hundreds of ms) | resolved symbols | the language server's `textDocument/semanticTokens` response, overlaid by the theme's `semanticTokenColors` rules | the IDE's own analysis (**not** an LSP exchange) | LSP semantic tokens overlaid on tree-sitter captures (priority-ordered extmarks) |

Layer 2 does not replace layer 1: **tokens the server does not classify keep their layer-1 colour**, and while the server is busy or the file has errors the screen shows layer 1 alone. This is the design of this library: the layers are separate producers with a deterministic merge.

## 3.2 Producers

```vetra
$struct: HlToken { u32 start; u32 len; TokenClass class; Scope scope; u32 modifiers; }   # byte offsets; len > 0; sorted by start; non-overlapping within one layer

$trait: TokenLayer {
    $fn:"tokens"(&SourceFile f, Option[Span] range) -> $list[HlToken];     # COMPUTE for layer 1; layer 2 may return the last good result
    $fn:"revision"() -> u64;                                               # changes when the layer's output may change
}
```

**Layer 1** (`LexicalLayer`): the tolerant lexer plus the classification of Section 4. It is total (every byte of the file is covered by a token, or is white space).
**Layer 2** (`SemanticLayer`): tokens from the compiler's resolution/type queries (in-process) or from an LSP server (out of process), Section 6.

## 3.3 Merge algorithm (normative)

Inputs: layer-1 tokens `L` (sorted, covering), layer-2 tokens `S` (sorted, possibly sparse, from a document version `v_s`), the current document version `v`.

1. If `v_s != v` (the semantic result is stale), **adjust** `S` by the pending edits (shift tokens after the edit by the edit's byte delta; drop tokens that overlap an edited range) so that a keystroke does not cause a visible flash of wrong colours; if the adjustment is not possible (large edit, unknown edits) drop `S` entirely.
2. For each layer-1 token `t`: find the layer-2 tokens whose range lies inside `t`'s range. If exactly one semantic token covers `t` exactly, the **semantic class replaces** `t.class`; if the semantic token covers a *sub-range* (for example the identifier inside the string literal `"add"` of `$fn:"add"(..)`), split `t` into up to three pieces and classify the middle piece semantically, the others lexically.
3. Modifiers always **add** to the style (`declaration` may add bold, `readonly` may add italic, `deprecated` adds strike, `unused` adds dim): they never remove a colour.
4. A layer-2 token that falls on lexical `Comment`, `DocComment` or `String` text **in a position the lexer calls literal text** is ignored (a server must not recolour the interior of a comment). The one exception is the *name string* of a declaration (below).
5. Output: a covering token list with final `(class, scope, modifiers)` per piece, then `theme.style_for_*` produces the styles.

**Vetra's distinctive case: a declaration name is a string literal.** In `$fn:"add"(int32 a, int32 b) -> int32 { .. }` the name `"add"` is lexically a *string* (it is a `"..."` token) and semantically a *function declaration*. Layer 1 can only say "string" (layer 1 may apply a syntactic heuristic: the string that directly follows `$fn:`, `$struct:`, `$cls:` etc. is a name, so the lexical layer already emits scope `entity.name.function.declaration` for it, **without** a server); layer 2 then refines (`function` with `declaration` or, for a call site, the resolved kind). This case is exactly why a pure TextMate/regex highlighter is adequate for Vetra *declarations* but not for *uses* (a call `add(1, 2)` and a variable use look the same lexically).

---

# 4. LAYER 1: LEXICAL HIGHLIGHTING OF VETRA

## 4.1 Classification table

The input is the token stream of the tolerant lexer (lint library Section 2.2: `Keyword` with `keyword_id`, `Operator` with `operator_id`, `Identifier`, `Integer`, `Float`, `String`, `Comment`, `DocString`, `Invalid`, virtual semicolons, trivia). The bootstrap lexer's kind numbers (`TK_KW_*`, `TK_OP_*`) are the source of truth for the keyword and operator tables, **generated** into this library and into the editor grammars of Section 7.5 so that a new keyword cannot be added to the lexer without reaching the highlighter.

| Lexical fact | Class | Scope | Notes |
| :--- | :--- | :--- | :--- |
| declaration keyword (table `declaration_keywords`) | `KeywordDecl` | `keyword.declaration.<kw>` | the `$` is part of the keyword token |
| control keyword (table `control_keywords`) | `KeywordControl` | `keyword.control.<kw>` | includes `$ret`, `$yld`, `$yield` |
| other `$name` keyword; bare `as`, `in`, `all`, `get`, `alias`, `at` in import position | `Keyword` | `keyword`, `keyword.operator.word` | |
| legacy spellings `ret`, `yld`, `yield`, `$return:` | `Invalid` | `invalid.deprecated` | the registry audit `E0811` flags them; the colour mirrors the diagnostic |
| `@name` (attribute), including `@warn.allow` dotted names | `Attribute` | `entity.name.attribute` | arguments inside `( )` are coloured by their own tokens |
| `$@` followed by a name | `Decorator` | `entity.name.decorator` | the `$@` and the name are one visual unit |
| `$tier0_cache` ... `$tier5_storage`, `$tier` tags | `Tier` | `support.constant.tier` | from a closed table |
| `$state_*` identifiers after `$struct:` in a `$stmac` | `State` | `entity.name.state` | layer 2 recovers the rest |
| `__name__` Phase-0 token | `EngineDunder` | `support.constant.engine` | width classes (`12/28/60`) are not distinguished |
| `true`, `false` | `Constant` | `constant.language.boolean` | |
| integer and float literals | `Number` | `constant.numeric.integer`, `.float`, `.hex`, `.binary`, `.octal` | a width suffix (`u64`, `f32`) gets scope `constant.numeric.suffix` and the same class |
| string literals `"..."`, `b"..."`, `c"..."`, `f"..."` | `String` | `string.quoted.*` | escapes (`\n`, `\x41`, `\u{..}`) are `StringEscape` pieces; in `f"..."` the braces and the expression are separate tokens (the expression is lexed as code: **injection**, Section 5.3) |
| `'''...'''`, `"""..."""` as the first statement of an item | `DocComment` | `string.doc` | elsewhere they are ordinary multi-line strings |
| `# ...` | `Comment` | `comment.line` | special markers (`TODO`, `FIXME`, `safety:`) may take scope `comment.line.marker` |
| `/? ... ?/` (non-nesting) | `Comment` | `comment.block` | an unterminated block is `Invalid` only when the editor is not mid-edit (5.2) |
| `//` floor division, `/*`, `*/` GCF/LCM | `Operator` | `keyword.operator.arithmetic` | **never comments** |
| `<-`, `->`, `<-=>`, `<&s`, `>&s`, `|>` | `Operator` | `keyword.operator.assignment`, `.pointer`, `.pipeline` | longest match as in the lexer |
| `( ) { } [ ] , ; : . ::` | `Punctuation` | `punctuation.*` | |
| identifier | `Plain` | `variable.other` | refined by layer 2; a name that matches a primitive type (`int32`, `u8`, `str`, `float64`, `bool`) is `TypeName` lexically |
| `Invalid` token | `Invalid` | `invalid.illegal` | |

## 4.2 Context rules (the few places lexing alone is not enough)

1. **Declaration names**: after `$fn:`, `$struct:`, `$cls:`, `$enum:`, `$trait:`, `$stmac:`, `$pl:` and `$var:` (type then name) the next string literal or identifier is a *name*: `entity.name.function.declaration` and the corresponding class (`Function`, `TypeName`, ...). This is a purely syntactic rule.
2. **Docstring position**: a `'''`/`"""` literal is `DocComment` when it is the first token inside the braces of an item or the first item of a module; the decision needs one token of look-behind and is therefore cheap.
3. **Import form**: in `at $env:$path::... <- "..." get { "a", "b" }` the strings are *paths and names*: scope `string.quoted.import`.
4. **Interpolation**: inside `f"..."` a `{` opens code until the matching `}` (nesting counted; `{{`/`}}` are literal braces); the code is lexed by the same lexer with state `FString{depth}`.

## 4.3 What layer 1 cannot know (and says so)

A use of a name (variable versus function versus type versus constant versus parameter) cannot be decided without resolution. Layer 1 colours an unknown identifier `Plain` and relies on layer 2 for the rest. Its only heuristics are the cheap, local, *safe* ones above; a heuristic that could be wrong (for example "an identifier followed by `(` is a function") is **not** used in layer 1 because layer 2 will decide it correctly and a flash of the wrong colour is worse than no colour.

---

# 5. INCREMENTAL HIGHLIGHTING

## 5.1 Per-line state (the TextMate idea, applied to the Vetra lexer)

The tolerant lexer is restartable at line starts with a tiny state (`Code`, `LineComment`, `BlockComment`, `TripleSingle`, `TripleDouble`, `FString{depth}` + quote kind; lint library Section 2.2 property 3). `Highlighter` stores, per line, the state at line start and the tokens of the line. After an edit on line `k`:

1. relex line `k` from its stored start state;
2. if the state at the **end** of line `k` equals the stored start state of line `k+1`, stop (the rest is unchanged);
3. otherwise continue relexing line `k+1`, and so on until the states agree or the end of the file.

Typical edits stop at step 2. An edit that opens a `/?` or a `'''` changes the state of every following line until the matching close; that is inherent and bounded by the file length (the same behaviour as TextMate and as CPython's `tokenize` restart).

```vetra
$struct: LineTokens { LexState start_state; $list[HlToken] tokens; LexState end_state; }

$class: "Highlighter" {
    $fn:"new"(&Theme theme, &LanguageRegistry langs) -> Highlighter;
    $fn:"open"(&SourceFile f, str language_id) -> HighlightDoc;
    $fn:"update"(&mut HighlightDoc d, &$list[TextEdit] edits, u32 new_version) -> HighlightDelta;   # COMPUTE: relexes only the damaged lines (5.1)
    $fn:"tokens"(&HighlightDoc d, Option[Span] range) -> $list[HlToken];                            # merged layer 1 + layer 2, covering
    $fn:"styled_lines"(&HighlightDoc d, u32 first_line, u32 last_line) -> $list[StyledLine];        # what the renderers consume
    $fn:"set_semantic"(&mut HighlightDoc d, SemanticTokens t, u32 for_version) -> void;             # feeds layer 2 (Section 6)
}
$struct: HighlightDelta { u32 first_changed_line; u32 last_changed_line; }
$struct: StyledLine { u32 line; $list[StyledSpan] spans; }
$struct: StyledSpan { u32 start_col_byte; u32 len; HlStyle style; TokenClass class; }
```

## 5.2 Editing-state tolerance

While the user types, the end of the buffer is routinely invalid (an open string, an unclosed `/?`). The rule for **interactive** use (`HighlightMode::Interactive`, the default for REPLs and editors): a trailing unterminated string, triple-quoted string or block comment **that reaches the end of the buffer** is classified as the class it is *becoming* (`String`, `DocComment`, `Comment`), **not** `Invalid`. In `HighlightMode::Batch` (rendering a file, a diagnostic snippet, documentation) the same text is `Invalid`, matching the compiler's `E0812`/`E0813`.

## 5.3 Injections

A *language injection* is a region of one language coloured by another: the code inside `f"{...}"` (Vetra in Vetra), a ```` ```vetra ```` fence inside a Markdown or doc comment, a SQL or JSON string literal marked by the user. `LanguageRegistry` resolves the injected language by id and calls its highlighter on the region with the region's start state; nesting depth is capped (default `4`, `ERR_HL_INJECTION_DEPTH`).

---

# 6. LAYER 2: SEMANTIC TOKENS FROM THE COMPILER

## 6.1 Legend

The legend is the contract between producer and consumer. It consists of **token types** (index = position) and **modifiers** (bit index = position). Standard names are used wherever one exists so that editors colour them without a Vetra-specific theme.

```vetra
$enum: SemanticType : u8 {
    Namespace = 0, Type = 1, Class = 2, Enum = 3, Interface = 4, Struct = 5, TypeParameter = 6,
    Parameter = 7, Variable = 8, Property = 9, EnumMember = 10, Event = 11, Function = 12,
    Method = 13, Macro = 14, Keyword = 15, Modifier = 16, Comment = 17, String = 18, Number = 19,
    Regexp = 20, Operator = 21, Decorator = 22,                      # the 23 standard types of LSP 3.17, in the standard order
    State = 23, Tier = 24                                            # Vetra additions (custom names "state", "tier")
}

$enum: SemanticModifier : u8 {
    Declaration = 0, Definition = 1, Readonly = 2, Static = 3, Deprecated = 4, Abstract = 5,
    Async = 6, Modification = 7, Documentation = 8, DefaultLibrary = 9,                 # the 10 standard modifiers of LSP 3.17
    Exported = 10, Unsafe = 11, Unused = 12, Generated = 13                              # Vetra additions
}
```

**Correction to a common description.** `readonly` is a **modifier** (bit 2 above), not a token type: a constant is `variable` + `readonly`, or `enumMember`; `decorator` **is** a token type. A legend that lists `readonly` among the types breaks clients that match names against the standard set.

## 6.2 Classification rules (compiler side)

| Resolved fact | `SemanticType` | Modifiers |
| :--- | :--- | :--- |
| the name in `$fn:"x"(..)` (the string literal) | `Function` (or `Method` inside `$cls`/`$impl`) | `Declaration`, `Definition`; `Exported` if in `$export`; `Async` for async functions |
| a call or reference to a function | `Function`/`Method` | `DefaultLibrary` if from `$std` |
| a struct, class, enum, trait, alias name (declaration or use) | `Struct`, `Class`, `Enum`, `Interface` (for traits), `Type` | `Declaration` at declarations |
| a generic parameter `[T]` | `TypeParameter` | |
| a parameter | `Parameter` | `Declaration` at the declaration |
| a local binding | `Variable` | `Readonly` for non-mutable, `Modification` at assignment targets |
| a field or member | `Property` | `Readonly` for immutable fields; `Static` for statics |
| `$const`, `$static` | `Variable` | `Readonly`, `Static` |
| an `$enum` variant | `EnumMember` | |
| a module or package path component | `Namespace` | |
| a `$stmac` state struct name | `State` | |
| a `$tier*` tag in a type position | `Tier` | |
| `$@ Name` application | `Decorator` | |
| `@attr` (attribute name) | `Decorator` (attributes are the decorator family of the standard legend; layer 1 already colours them `Attribute`) | |
| a macro or template call | `Macro` | |
| anything in an `$unsafe` block | unchanged | add `Unsafe` |
| an item flagged by the lints `unused_*`, `unreachable_code` | unchanged | add `Unused` (also the LSP diagnostic tag `Unnecessary`) |
| `@deprecated` item use | unchanged | add `Deprecated` |

Names in code that the server cannot resolve (error nodes) are **not emitted**: layer 1's colour stays. The server never emits tokens for punctuation, comments or whitespace (layer 1 owns them).

## 6.3 Data structures

```vetra
$struct: SemanticToken { u32 line; u32 start_char; u32 length; u32 token_type; u32 modifier_bits; }   # absolute; 0-based line; character in the negotiated PositionEncoding

$struct: SemanticTokens { Option[str] result_id; $list[u32] data; }       # the relative encoding of Section 7.2

$class: "SemanticLayer" {
    $fn:"compute"(&CheckSession s, str path, Option[Span] range) -> $list[SemanticToken];   # from the compiler's resolution queries (in-process)
    $fn:"from_lsp"(&SemanticTokens t, &Legend legend, PositionEncoding enc) -> $list[HlToken];  # decode a server response
    $fn:"to_lsp"(&$list[SemanticToken] toks, &Legend legend) -> SemanticTokens;               # encode (server side)
}
```

---

# 7. EDITOR INTEGRATION: LSP SEMANTIC TOKENS, TEXTMATE, TREE-SITTER

## 7.1 Protocol surface (LSP 3.17)

| Item | Definition |
| :--- | :--- |
| capability (client) | `textDocument.semanticTokens`: `requests.range` (bool), `requests.full` (bool or `{delta}`), `tokenTypes[]`, `tokenModifiers[]`, `formats: ["relative"]`, optional `overlappingTokenSupport`, `multilineTokenSupport`, `serverCancelSupport`, `augmentsSyntaxTokens` |
| capability (server) | `semanticTokensProvider`: `legend { tokenTypes[], tokenModifiers[] }`, `range`, `full` (bool or `{ delta: true }`) |
| requests | `textDocument/semanticTokens/full`, `textDocument/semanticTokens/full/delta`, `textDocument/semanticTokens/range`; server-to-client `workspace/semanticTokens/refresh` |
| response | `SemanticTokens { resultId?, data: uinteger[] }`; delta: `SemanticTokensDelta { resultId?, edits: [{ start, deleteCount, data? }] }` over the integer array |
| positions | UTF-16 code units by default; UTF-8 or UTF-32 when negotiated through `general.positionEncodings` |

## 7.2 Encoding (verified)

Each token is **five integers**, in document order:

`deltaLine, deltaStartChar, length, tokenType, tokenModifiers`

- `deltaLine` = this token's line minus the previous token's line (the first token is relative to line 0).
- `deltaStartChar` = this token's start character **minus the previous token's start character if on the same line** (`deltaLine == 0`), otherwise the **absolute** start character on its line.
- `length` in the negotiated encoding's units; a token is single-line unless `multilineTokenSupport` was negotiated (otherwise the server splits it per line).
- `tokenType` = index into the legend's `tokenTypes`.
- `tokenModifiers` = bit set: bit `i` set means legend `tokenModifiers[i]` applies.
- Tokens are sorted and **do not overlap** unless `overlappingTokenSupport`.

The encoding was verified on the host with an encoder and decoder written for the purpose: the three tokens of the protocol's own example `(line 2, char 5, len 3, type 0, mods 3)`, `(2, 10, 4, 1, 0)`, `(5, 2, 7, 2, 0)` encode to `[2,5,3,0,3, 0,5,4,1,0, 3,2,7,2,0]` and decode back identically.

**Worked Vetra example (verified).** Source (two lines used; the closing brace line carries no token):

```text
$fn:"add"(int32 a, int32 b) -> int32 {
    $ret a + b;
}
```

Legend used for the example: types `[keyword, string, function, parameter, type, operator]` (indices 0..5), modifiers `[declaration, definition, readonly]` (bits 0..2).

| Line | Start char | Length | Token | Type | Modifier bits |
| :-: | :-: | :-: | :--- | :--- | :-: |
| 0 | 0 | 3 | `$fn` | keyword (0) | 0 |
| 0 | 4 | 5 | `"add"` | function (2) | `declaration`+`definition` = 3 |
| 0 | 10 | 5 | `int32` | type (4) | 0 |
| 0 | 16 | 1 | `a` | parameter (3) | `declaration` = 1 |
| 0 | 19 | 5 | `int32` | type (4) | 0 |
| 0 | 25 | 1 | `b` | parameter (3) | `declaration` = 1 |
| 0 | 28 | 2 | `->` | operator (5) | 0 |
| 0 | 31 | 5 | `int32` | type (4) | 0 |
| 1 | 4 | 4 | `$ret` | keyword (0) | 0 |
| 1 | 9 | 1 | `a` | parameter (3) | 0 |
| 1 | 11 | 1 | `+` | operator (5) | 0 |
| 1 | 13 | 1 | `b` | parameter (3) | 0 |

Encoded `data` (60 integers):

```text
[0,0,3,0,0,  0,4,5,2,3,  0,6,5,4,0,  0,6,1,3,1,  0,3,5,4,0,  0,6,1,3,1,
 0,3,2,5,0,  0,3,5,4,0,  1,4,4,0,0,  0,5,1,3,0,  0,2,1,5,0,  0,2,1,3,0]
```

Note how the second token is relative (`4 = 4 - 0`), the third is `10 - 4 = 6`, and the first token of line 1 restarts with the absolute column (`1,4,...`), then `9 - 4 = 5`.

## 7.3 Delta responses

`full/delta` compares the previous array (identified by `resultId`) with the new one and returns edits on the **integer array**: `start` and `deleteCount` count integers, not tokens. A simple correct algorithm: find the longest common prefix and suffix of the two arrays; the edit is `{ start: prefix_len, deleteCount: old_len - prefix_len - suffix_len, data: new[prefix_len .. new_len - suffix_len] }`, and `data` is omitted when empty. Verified on the example by inserting one token on a later line: the delta is `start = 15`, `deleteCount = 0`, `data = [2,0,3,2,0]` (an insertion at the end of the three-token array of 7.2). Because relative encoding makes the first token after an insertion depend on the inserted one, a server that cannot compute the minimal edit may return a single edit replacing the tail; a client must apply edits in order.

```vetra
$fn:"encode_relative"(&$list[SemanticToken] sorted) -> $list[u32];                 # COMPUTE; ERR_HL_TOKENS_UNSORTED when not sorted or overlapping
$fn:"decode_relative"(&$list[u32] data) -> Result[$list[SemanticToken], HighlightError];   # ERR_HL_ENCODING_INVALID when len % 5 != 0
$fn:"delta"(&$list[u32] old, &$list[u32] new) -> $list[SemanticTokensEdit];
$fn:"apply_delta"(&$list[u32] old, &$list[SemanticTokensEdit] edits) -> Result[$list[u32], HighlightError];
$struct: SemanticTokensEdit { u32 start; u32 delete_count; $list[u32] data; }
```

## 7.4 Behaviour in editors (how the layers show up)

| Editor | Layer 1 | Layer 2 |
| :--- | :--- | :--- |
| VS Code and forks | a TextMate grammar contributed by the extension (Section 7.5); colours by scope through the theme's `tokenColors` | `semanticTokenColors` in the theme and `editor.semanticTokenColorCustomizations` in settings; the setting `editor.semanticHighlighting.enabled` (`true`, `false`, or `configuredByTheme`) gates it; semantic rules override TextMate colours only where they define a style; unresolved scopes fall back through `semanticTokenScopes` to TextMate scopes |
| JetBrains IDEs | the plugin's lexer and syntax highlighter | the plugin's annotator (native, not LSP); LSP4IJ-style clients can show LSP semantic tokens |
| Neovim | tree-sitter captures or Vim syntax | `vim.lsp.semantic_tokens` extmarks with priority above tree-sitter; the highlight groups `@lsp.type.<type>` and `@lsp.mod.<modifier>` |
| Helix, Zed | tree-sitter queries | LSP semantic tokens where the editor supports them |

## 7.5 Generated grammars (single source of truth)

The lexer's keyword and operator tables are the source of truth. This library **generates**, from them, (a) a TextMate grammar (`vetra.tmLanguage.json`: patterns for comments `#` and `/? ?/`, strings with escapes and `f"` interpolation, numbers with suffixes, `$keywords` split into declaration and control groups, `@attributes`, `$@` decorators, `__dunder__` engine tokens, operators longest-first), and (b) tree-sitter-style highlight queries for the grammar of Section 10.3 once it exists. Generation is deterministic; a CI check regenerates and compares, so the grammar cannot drift from the lexer.

```vetra
$fn:"generate_textmate"(&KeywordTables t) -> str;          # JSON text of the grammar
$fn:"generate_highlight_queries"(&KeywordTables t) -> str; # query source (Section 10.3)
```

Limits of the TextMate form for Vetra (stated, not hidden): it cannot know a use from a declaration beyond the syntactic rule of 4.2 (1); it cannot match brackets semantically; the `f"..."` interpolation needs a stack and uses the grammar's `begin/end` nesting with a bounded depth (`4`).

---

# 8. TERMINAL OUTPUT

## 8.1 Colour policy (decision order, normative)

The decision whether to emit colour at all follows this order (first match wins). It restates the common conventions and was checked against the interpreter shipped on the host, whose `can_colorize` applies the same relative order: a non-empty `NO_COLOR` wins over `FORCE_COLOR`.

1. explicit command-line flag or API argument: `--color=always|never|auto` (`term.color`);
2. the product variable, if defined for the tool (`VETRA_COLOR=0|1`; PENDING R13-HL-04);
3. `NO_COLOR` set to a **non-empty** string: no colour (the convention at `no-color.org`: presence of a non-empty value disables colour; an empty value is ignored);
4. `FORCE_COLOR` or `CLICOLOR_FORCE` set to a non-empty, non-`0` value: colour even if not a terminal;
5. `CLICOLOR=0`: no colour;
6. `TERM=dumb`: no colour;
7. the output is not a terminal (`isatty` false, or a redirect or pipe): no colour;
8. otherwise colour, at the depth of 8.2.

## 8.2 Depth detection

```vetra
$enum: ColorDepth : u8 { Mono = 0, Ansi16 = 1, Ansi256 = 2, TrueColor = 3 }     # the same variants as the TUI library's ColorDepth

$struct: TermCaps { ColorDepth depth; bool hyperlinks_osc8; bool italic; bool underline_styles; Option[HlColor] background; bool is_tty; u16 width; }

$fn:"detect_caps"(&Env env, &Stream out) -> TermCaps;                                # COMPUTE: environment only
$fn:"probe_caps"(&mut Terminal t, u64 timeout_ms) -> $handle[Result[TermCaps, HighlightError]];   # ASYNC: queries, never required
```

Environment order for the depth: `COLORTERM` equal to `truecolor` or `24bit` gives `TrueColor`; terminal identity (`TERM_PROGRAM`, or the `XTVERSION` reply) of terminals known to support 24-bit gives `TrueColor`; Windows consoles with virtual-terminal processing give `TrueColor`; `TERM` ending in `256color` gives `Ansi256`; `TERM` of `xterm`, `screen`, `linux`, `vt100` family gives `Ansi16`; anything else `Ansi16` when colour is on. `tmux`/`screen` need `COLORTERM` passed through; a multiplexer without it is detected as `Ansi256` and never **assumed** truecolor. When `probe_caps` is allowed (interactive TUI) the terminal is asked for its background (`OSC 11`, answer `rgb:rrrr/gggg/bbbb`) and for truecolor support (set a 24-bit colour then query the setting with `DECRQSS`); a probe that times out leaves the environment result in place.

## 8.3 SGR output and downgrade

| Depth | Foreground | Background | Reset |
| :--- | :--- | :--- | :--- |
| `TrueColor` | `ESC [ 38 ; 2 ; R ; G ; B m` | `ESC [ 48 ; 2 ; R ; G ; B m` | `ESC [ 0 m` |
| `Ansi256` | `ESC [ 38 ; 5 ; N m` | `ESC [ 48 ; 5 ; N m` | same |
| `Ansi16` | `ESC [ 30..37 m`, bright `ESC [ 90..97 m` | `ESC [ 40..47 m`, bright `ESC [ 100..107 m` | same |
| attributes | bold `1`, dim `2`, italic `3`, underline `4`, strike `9` (omitted when `italic: false` caps) | | |

**To 256 colours** (verified): the palette is 16 system colours (indices 0..15), a 6x6x6 cube at `16 + 36r + 6g + b` with component levels `0, 95, 135, 175, 215, 255`, and 24 greys at `232..255` with levels `8 + 10i`. The nearest entry is chosen by a weighted RGB distance (the "redmean" metric: `(2 + rbar/256) dr^2 + 4 dg^2 + (2 + (255 - rbar)/256) db^2`) over cube and grey entries only (the 16 system colours are excluded because terminals redefine them). The verified dark theme after this quantisation keeps a minimum contrast of **5.51** against its background (Section 12), the verified light theme **4.51**: both still pass AA.

**To 16 colours**: the system palette is **not** a colour specification (every terminal and user theme redefines it) so nearest-colour arithmetic is meaningless. The renderer uses a **hand-tuned class map** instead (for example `KeywordDecl` -> bright magenta, `String` -> green, `Comment` -> bright black plus dim, `Number` -> yellow, `TypeName` -> cyan), avoids plain blue for text, and relies on the user's palette for legibility. Measured on the common xterm default palette, the contrast of the 16 entries against black ranges from **1.00** (black) through **2.23** (blue `0000ee`) and **3.60** (red `cd0000`) to **21.00** (white), and against white from **1.07** (bright yellow) to **21.00**: no single entry is safe on both backgrounds, which is why the 16-colour map is only a fallback and why `OSC 11` background probing, when available, enables a **contrast guard** (shift lightness until the ratio against the probed background is at least 4.5, within the palette's reach).

**Line-end discipline**: every styled line ends with `ESC [ 0 m` and the next line re-emits the active style, so truncation, `less -R` horizontal scrolling and copy-paste of a single line never leak a style into following text.

## 8.4 Pager

```vetra
$struct: PagerConfig { Option[str] command; bool only_if_taller; bool wrap; }
$fn:"page"(&str styled_text, PagerConfig cfg, &TermCaps caps) -> $handle[Result[void, HighlightError]];
```

Rules: a pager is started only when stdout is a terminal and the content is taller than the screen (`only_if_taller`, as `less -F`), using `PAGER` (documented by the CLI document) or the default `less` with the flags that keep colour and avoid the alternate-screen flash (`-F -R -X`); the TUI library already replicates these semantics for `--help`. A pager that fails to start falls back to direct output (`ERR_HL_PAGER_FAILED` as a warning). Colour is kept **in the stream** (ANSI), not re-derived by the pager; `NO_COLOR` therefore applies *before* the pager.

## 8.5 Terminal rendering options

```vetra
$struct: TermRenderOptions {
    bool line_numbers;
    Option[$list[u32]] highlight_lines;      # emphasise lines (bright gutter, `line_highlight` background)
    Option[(u32, u32)] line_range;           # 1-based inclusive
    u16 tab_width;                           # default 4
    Option[u16] wrap_width;                  # None = no wrap; wrapping is ANSI-aware and display-width-aware
    bool show_whitespace;
    bool hyperlinks;                         # OSC 8 on doc/diagnostic references
    HighlightMode mode;                      # Batch or Interactive
    Option[u16] gutter_diff_markers;         # git-style +/-/~ markers when a diff source is supplied
}
$enum: HighlightMode : u8 { Batch = 0, Interactive = 1 }
$fn:"render_ansi"(&HighlightDoc d, &Theme t, &TermCaps caps, &TermRenderOptions o) -> str;          # COMPUTE
$fn:"render_snippet"(&HighlightDoc d, Span primary, u16 context_lines, &TermCaps caps) -> str;      # for diagnostic carets: the human sink of the lint library uses this
```

Widths use the TUI library's display-width rules (East Asian Width, ZWJ clusters). Wrapping must not split an escape sequence or a grapheme cluster.

---

# 9. RENDERERS

All renderers are pure functions of `(StyledLines, Theme, options)`: **byte-identical output for identical input** (no timestamps, sorted CSS rules, stable class order), so golden tests are possible.

| Renderer | Output | Notes |
| :--- | :--- | :--- |
| `render_html` | `<pre class="vhl vhl-<theme>"><code>` with `<span class="vhl-<class>">` per styled span; optional `<style>` block with the theme (or inline `style=` attributes with `inline_styles: true`) | class names are the closed `TokenClass` names with `_` written as `-` (`vhl-keyword-decl`); text escaped `&` `<` `>` `"` `'`; line numbers by `data-line` attributes shown through CSS `::before`, so copy-paste does not include them; whitespace preserved by `<pre>`; each line is one element for deep links (`id="L12"` when `anchors: true`); accessible: no information carried by colour alone (diagnostic markers have text) |
| `render_markdown` | a fenced code block with info string (`vetra`, `text`, ...) | the fence is longer than any run of backticks inside the code; highlighting is left to the consumer (Markdown has no colour), but `render_markdown_ansi` renders a Markdown document for terminals with injections for fenced blocks |
| `render_svg` | `<svg>` with one `<text xml:space="preserve">` per line and `<tspan fill=..>` per span | monospace advance of `char_width_em` (default `0.6`) times the font size; wide characters take two cells; background `<rect>`; the SVG embeds no external font or script; suitable for README images and the profiler's annotated reports |
| `render_latex` | a `Verbatim` environment (fancyvrb) with `commandchars` and one macro per class, e.g. `\VHL{keyword_decl}{text}`, plus a generated style file defining the colours (`\definecolor` + `\textcolor`) | in the verbatim text only `\`, `{`, `}` need escaping (emitted as macros `\VHLbs{}`, `\VHLob{}`, `\VHLcb{}`); line numbers through the `numbers=left` option |
| `render_json` | an array of `{line, start, len, class, scope, modifiers}` objects (byte columns and UTF-16 columns) | for tools that colour themselves |
| `render_plain` | the text without styling | the `NO_COLOR` target; identical bytes to the input when no transformation (tab expansion off) |
| `render_ansi` | Section 8 | |

```vetra
$struct: HtmlOptions { bool inline_styles; bool line_numbers; bool anchors; Option[str] css_prefix; bool include_stylesheet; }
$struct: SvgOptions { f32 font_size_px; f32 char_width_em; f32 line_height_em; u32 padding_px; bool line_numbers; Option[str] title; }
$struct: LatexOptions { bool line_numbers; str env_name; bool emit_style_file; }

$fn:"render_html"(&HighlightDoc d, &Theme t, HtmlOptions o) -> str;
$fn:"render_svg"(&HighlightDoc d, &Theme t, SvgOptions o) -> str;
$fn:"render_latex"(&HighlightDoc d, &Theme t, LatexOptions o) -> (str, Option[str]);   # (body, style file text)
$fn:"render_markdown"(str code, str language_id) -> str;
$fn:"render_json"(&HighlightDoc d) -> str;
$fn:"render_plain"(&HighlightDoc d) -> str;
```

One call, any format: `highlight_to(text, language_id, theme, OutputFormat)` is the equivalent of Pygments' `highlight(code, lexer, formatter)`.

---

# 10. CUSTOM LEXERS FOR OTHER LANGUAGES (DESIGN)

## 10.1 Registry and language packs

```vetra
$struct: LanguageInfo { str id; $list[str] aliases; $list[str] extensions; $list[str] first_line_patterns; $list[str] mime_types; }

$trait: LanguageHighlighter {
    $fn:"info"() -> &LanguageInfo;
    $fn:"initial_state"() -> LexState;
    $fn:"highlight_line"(&str line, LexState entry) -> (LineTokens);        # restartable: the same contract as Vetra's per-line state
    $fn:"injections"() -> $list[InjectionRule];
}

$class: "LanguageRegistry" {
    $fn:"builtin"() -> LanguageRegistry;                                    # vetra, text, json, yaml, markdown, ebnf, sh, c: the minimal built-in set
    $fn:"register"(&mut LanguageRegistry self, &LanguageHighlighter h) -> Result[void, HighlightError];
    $fn:"load_grammar"(&mut LanguageRegistry self, str path) -> Result[str, HighlightError];     # returns the language id
    $fn:"detect"(&LanguageRegistry self, str file_name, &str first_line) -> Option[str];          # extension, then shebang/first-line pattern
    $fn:"get"(&LanguageRegistry self, str id) -> Option[&LanguageHighlighter];
}
```

The built-in set is **deliberately small** (Vetra itself, plain text, JSON, YAML, Markdown, EBNF, shell, C) because every shipped grammar is a maintenance and test obligation; everything else is a **language pack** installed as a package (`$installed`) that registers grammars through the same API. Pygments' hundreds of lexers and tree-sitter's grammar collection are packs, not part of the core std.

## 10.2 TextMate-style grammars

`TextMateGrammar` loads a JSON (or YAML) grammar with the TextMate structure: `scopeName`, `patterns[]`, `repository{}`, and rules of three forms: `match` + `name` + `captures`, `begin`/`end` (+ `beginCaptures`, `endCaptures`, `contentName`, nested `patterns`, `while`), and `include` (`#repository-key`, `$self`, `source.other` for cross-grammar). Execution: a **line-by-line state machine** with a stack of open `begin/end` rules; at each position the earliest match among the active patterns wins (ties: first listed), exactly as TextMate/Oniguruma do. The line-start stack is the `LexState`, so the per-line caching of Section 5.1 applies unchanged.

Regular expressions are compiled with `$std::regex` ([`std-regex-library.md`](std-regex-library.md)), which gives linear-time matching for the common constructs (the `L` lane) and routes `begin/end` rules with **back-references** (`end: "\\1"` for heredocs, delimiters) and **look-around** (`B` lane) to the scoped backtracking engine with its work ceiling (so a hostile grammar cannot hang the highlighter: `ERR_HL_REGEX_BUDGET`). Two dialect differences are handled by the loader's pattern translator rather than ignored:

| Oniguruma (TextMate) | `$std::regex` | Translation |
| :--- | :--- | :--- |
| `\h` = hexadecimal digit | `\h` = horizontal space | rewritten to `[0-9A-Fa-f]` |
| `\H` = non-hex | `\H` = non-horizontal space | rewritten to `[^0-9A-Fa-f]` |
| `\G` anchors at the end of the previous match on the line | `\G` anchors at the search start offset | the engine passes the previous match end as the search start (`find_at`) so the two agree |
| `\K` (keep) | not provided | `ERR_HL_GRAMMAR_UNSUPPORTED` naming the rule; the grammar is rejected, not partly loaded |
| `(?<name>..)`, `\k<name>`, possessive, atomic, `(?i)` inline flags | supported | none |

A grammar that loads is validated: every `include` resolves, every scope name is a legal dotted name, the rule graph has no empty-match loop (a `begin` that can match the empty string without consuming input is `ERR_HL_GRAMMAR_INVALID`).

## 10.3 Tree-sitter-style grammars (incremental, error-tolerant)

The second family colours from a **syntax tree**, not from regular expressions: an incremental parser keeps a tree and re-parses only the edited region; error recovery keeps the rest of the tree usable while the user types; colour comes from **highlight queries** (patterns with capture names such as `@keyword`, `@function`, `@variable.parameter`, `@string`) run over the tree. In this library:

```vetra
$trait: IncrementalParser {
    $fn:"parse"(&str text) -> SyntaxTreeHandle;
    $fn:"reparse"(&SyntaxTreeHandle old, &$list[TextEdit] edits, &str new_text) -> SyntaxTreeHandle;   # reuses unchanged subtrees
    $fn:"root"(&SyntaxTreeHandle t) -> NodeHandle;
}

$class: "QueryGrammar" {
    $fn:"new"(&IncrementalParser parser, str highlight_queries, str injection_queries) -> Result[QueryGrammar, HighlightError];
    $fn:"highlight"(&QueryGrammar g, &SyntaxTreeHandle t, Option[Span] range) -> $list[HlToken];         # captures -> scopes -> classes
}
```

The query language is the `SyntaxQuery` of the lint library (Section 2.4: node patterns, field names, `@captures`, `#eq?`/`#match?` predicates, alternation). The capture-name to scope mapping is a table (`@keyword` -> `keyword`, `@function.definition` -> `entity.name.function.declaration`, `@variable.parameter` -> `variable.parameter`, `@string.escape` -> `constant.character.escape`, `@comment.documentation` -> `string.doc`, ...). **Vetra itself** uses this form for *structure-aware* layer-1 colouring once the resilient parser's incremental reparse exists (lint library 2.6); until then the lexical layer of Section 4 is the whole of layer 1. A pure-Vetra tree-sitter grammar for **other** languages needs a grammar compiler that is **not specified** here (PENDING R13-HL-06): the API above accepts any `IncrementalParser`, including foreign ones loaded as plug-ins.

## 10.4 Choosing

| Need | Use |
| :--- | :--- |
| fast, always-available colour, works on broken text | `LanguageHighlighter` (lexical) or `TextMateGrammar` |
| colour by syntax role (function name versus call), robust matching of nesting | `QueryGrammar` over an incremental parser |
| colour by meaning (resolved symbols) | layer 2 (`SemanticLayer`), Vetra only |
| a language nobody maintains for us | a TextMate grammar from the language's community, loaded by `load_grammar` (licence permitting) |

---

# 11. REPL COLOURIZATION AND TUI/GUI INTEGRATION

## 11.1 REPL

The interpreter's REPL session ([`../../engines/interpreter-engine.md`](../../engines/interpreter-engine.md) Section 2.3, `$interp`) reads lines on its own fiber; highlighting must never delay it. Contract:

```vetra
$class: "ReplHighlighter" {
    $fn:"new"(&Theme theme, &TermCaps caps) -> ReplHighlighter;
    $fn:"highlight_buffer"(&mut ReplHighlighter self, &str buffer, u32 cursor_byte) -> StyledBuffer;   # COMPUTE: every keystroke
    $fn:"is_complete"(&ReplHighlighter self, &str buffer) -> bool;                                     # lexical completeness (open strings, comments, brackets)
    $fn:"highlight_prompt"(&ReplHighlighter self, str prompt) -> str;
    $fn:"highlight_traceback"(&ReplHighlighter self, &Diagnostic d) -> str;
}
$struct: StyledBuffer { $list[StyledLine] lines; Option[(u32, u32)] matching_bracket; }
```

1. **Layer 1 only** while typing: the buffer is relexed with `HighlightMode::Interactive` (5.2), per-line state cached, typically one line per keystroke; target `<= 0.2 ms` per keystroke on a 100-line buffer (design target).
2. **Layer 2 in a REPL** is the interpreter's own symbol table (names defined earlier in the session): identifiers that resolve in the session scope can be classed (`Function`, `TypeName`, `Constant`) by a direct query, with no language server involved; unresolved names stay `Plain`. The query is a hash lookup per identifier.
3. **Bracket matching** is lexical (a stack over `( ) { } [ ]`, ignoring brackets inside strings and comments); `matching_bracket` is returned for the cursor.
4. **Prompts, diagnostics, tracebacks**: coloured with the same theme through the diagnostics renderer (`render_snippet`), so an error in the REPL looks like an error from `vetra check`.
5. **Not a tty or `NO_COLOR`**: `render_plain`; **history** stores plain text, never escape sequences.

*Reference (verified on the host)*: the interpreter's new REPL colours input lines from its tokenizer: its `gen_colors` yields spans tagged `keyword`, `keyword_constant`, `builtin`, `comment`, `string`, `number`, `op`, `definition` (the name after `def`/`class`, a one-token syntactic heuristic exactly like Section 4.2 rule 1) and treats soft keywords such as `match` as plain unless context proves otherwise; its spans carry **inclusive** end offsets. Vetra spans are half-open `[start, end)` to match the diagnostic model; the difference is noted so a port of the same tests does not shift by one.

## 11.2 TUI and Console

`$std::devtools::tui` consumes this library through two adapter functions that live in the devtools package (so `core` never imports it):

| Consumer API | Adapter |
| :--- | :--- |
| `TextOps.highlight(source, language_id)` ([`../devtools/base/std-devtools-tui-library.md`](../devtools/base/std-devtools-tui-library.md) Section 3.2) | `Highlighter.styled_lines` -> `Text` (`Span`/`Line`) with `HlStyle` -> TUI `Style` (colour copied; `ColorDepth` downgrade performed by the TUI's own diff renderer, which already owns the capability probe) |
| `Console.print_json` (pretty + highlighted) | the JSON language of the built-in set |
| `Console.print`/`println` markup | out of scope: markup is the TUI's own |
| TUI code viewer / editor widgets | `Highlighter` in `Interactive` mode on the widget's buffer; `update(edits)` per edit; widget scroll asks `styled_lines(first, last)` for the visible window only |
| Visual snapshot tests (headless backend) | `render_ansi` with a fixed `TermCaps` for deterministic goldens |

## 11.3 GUI and web

| Consumer | Adapter |
| :--- | :--- |
| `$std::devtools::gui` design tokens (`colors_rgba` semantic names such as `text.primary`, `surface.raised`, `accent`) | `Theme.ui` and `Theme.classes` export to the token map: `code.keyword_decl`, `code.string`, ... plus `code.background`, `code.selection`; the GUI's contrast audit ([`../devtools/base/std-devtools-gui-library.md`](../devtools/base/std-devtools-gui-library.md) a11y rules) can run `Theme.check_contrast` on the same data |
| Native code editor widget | there is none specified in the GUI library; if one is added it uses `Highlighter` with `update(edits)` and semantic tokens from a `CheckSession` |
| Web UI and documentation (`vetra doc --theme=light\|dark\|auto`) | `render_html` with `include_stylesheet`; `auto` emits both themes under `@media (prefers-color-scheme)` |
| diagnostics in editors | the LSP diagnostic bridge carries text; colour is the editor's |

---

# 12. THEMES AND VERIFIED CONTRAST

## 12.1 Rule

WCAG 2.x relative luminance and contrast ratio, computed on sRGB hex colours:

`channel_lin = c/255 / 12.92` if `c/255 <= 0.04045`, else `((c/255 + 0.055)/1.055)^2.4`; `L = 0.2126 R + 0.7152 G + 0.0722 B`; `ratio = (L_lighter + 0.05)/(L_darker + 0.05)`.

Thresholds used: **4.5** for normal text (AA), **7.0** for AAA, 3.0 for large text and non-text UI. Every built-in theme guarantees **text classes against all three of its backgrounds** (editor background, current-line highlight, selection) at the threshold of its kind: 4.5 for `vetra_dark` and `vetra_light`, 7.0 for `vetra_contrast`. The colours below were chosen and then **computed** (Section 17): the numbers are not estimates.

```vetra
$fn:"relative_luminance"(HlColor c) -> f64;
$fn:"contrast_ratio"(HlColor a, HlColor b) -> f64;                  # >= 1.0, symmetric
$fn:"meets"(HlColor fg, HlColor bg, f64 threshold) -> bool;
$fn:"adjust_lightness"(HlColor fg, HlColor bg, f64 threshold) -> HlColor;   # used by the 16-colour contrast guard: moves fg along lightness until it meets the threshold, or returns the best effort
```

## 12.2 Built-in themes (verified ratios against the editor background)

Backgrounds: `vetra_dark` `#1e1f26` (line highlight `#2a2c36`, selection `#2b2f42`); `vetra_light` `#fafafa` (line highlight `#eceef3`, selection `#e1e7f7`); `vetra_contrast` `#000000` (line highlight `#1a1a1a`, selection `#0d1730`). Minimum ratio over **all classes and all three backgrounds**: dark **4.77**, light **4.67**, contrast **7.17** (each at or above its threshold). The worst class on the editor background alone: dark `invalid` 5.92, light `comment` 5.53, contrast `invalid` 8.65.

| Token class | dark | ratio | light | ratio | contrast | ratio |
| :--- | :--- | :-: | :--- | :-: | :--- | :-: |
| `keyword` | `#c792ea` | 6.82 | `#7b3fb5` | 6.25 | `#d9a7ff` | 10.92 |
| `keyword_decl` | `#ff7b9c` | 6.70 | `#b3174b` | 6.41 | `#ff9bb3` | 10.59 |
| `keyword_control` | `#ffa657` | 8.48 | `#a14a00` | 5.76 | `#ffb866` | 12.30 |
| `attribute` | `#7ee0c3` | 10.43 | `#00695c` | 6.34 | `#7fffd4` | 17.16 |
| `decorator` | `#e3b341` | 8.44 | `#8a5a00` | 5.68 | `#ffe066` | 16.11 |
| `identifier` (`Plain`) | `#d7dae0` | 11.72 | `#24262c` | 14.49 | `#ffffff` | 21.00 |
| `type_name` | `#5cc8ff` | 8.72 | `#005f99` | 6.50 | `#7fd8ff` | 13.17 |
| `function` | `#82aaff` | 7.15 | `#1c4fb0` | 7.20 | `#a8c4ff` | 12.00 |
| `parameter` | `#f2b8a2` | 9.50 | `#9a3d1f` | 6.57 | `#ffc4ad` | 13.75 |
| `property` | `#b4d6a4` | 10.24 | `#2f6b1a` | 6.21 | `#c8f0b0` | 16.55 |
| `constant` | `#f0c674` | 10.19 | `#7a5200` | 6.63 | `#ffe08a` | 16.28 |
| `number` | `#f78c6c` | 6.98 | `#b53a00` | 5.64 | `#ffab91` | 11.49 |
| `string` | `#9ccc65` | 8.79 | `#2d6a00` | 6.34 | `#b6f08a` | 15.82 |
| `string_escape` | `#7fdbca` | 10.08 | `#00695f` | 6.32 | `#8ff5e5` | 16.36 |
| `comment` | `#959db2` | 6.05 | `#5e6676` | 5.53 | `#c4c9d6` | 12.67 |
| `doc_comment` | `#9aa3b8` | 6.49 | `#4f5869` | 6.86 | `#d0d4de` | 14.15 |
| `operator` | `#89ddff` | 10.83 | `#006a8e` | 5.83 | `#a0e8ff` | 15.48 |
| `punctuation` | `#aab0c0` | 7.57 | `#4a505c` | 7.76 | `#e0e3ea` | 16.35 |
| `engine_dunder` | `#ff9ac1` | 8.32 | `#b0125f` | 6.49 | `#ffb0d0` | 12.37 |
| `state` | `#ffd37a` | 11.61 | `#80580a` | 6.06 | `#ffe49a` | 16.82 |
| `tier` | `#6be0e0` | 10.45 | `#006d6d` | 5.90 | `#8ff0f0` | 15.89 |
| `invalid` | `#ff6b6b` | 5.92 | `#c4001a` | 5.98 | `#ff8080` | 8.65 |

Style modifiers (not colour): `comment` and `doc_comment` are italic; `invalid` is underlined (curly where `styled_underline` is supported) so error meaning is **never carried by colour alone**; `Unused` dims; `Deprecated` strikes through; `Declaration` is bold only in `vetra_contrast`.

Colour-vision deficiency is **not** verified: keywords and strings are separated by luminance as well as hue, but no simulation was run (PENDING R13-HL-08).

## 12.3 Theme tooling

`vetra` ships `Theme.check_contrast()` as a library function; a theme file is accepted by the registry only if it declares `min_contrast` and passes it (`ERR_HL_THEME_CONTRAST` otherwise, a warning for user themes, an error for built-ins). `auto` mode of documentation output pairs `vetra_light` and `vetra_dark`.

---

# 13. FULL API REFERENCE (SUMMARY)

| Function / type | Signature | Class |
| :--- | :--- | :-: |
| `Highlighter::new` | `(&Theme, &LanguageRegistry) -> Highlighter` | COMPUTE |
| `Highlighter.open` | `(&SourceFile, str language_id) -> HighlightDoc` | COMPUTE |
| `Highlighter.update` | `(&mut HighlightDoc, &$list[TextEdit], u32 version) -> HighlightDelta` | COMPUTE |
| `Highlighter.tokens` | `(&HighlightDoc, Option[Span]) -> $list[HlToken]` | COMPUTE |
| `Highlighter.styled_lines` | `(&HighlightDoc, u32, u32) -> $list[StyledLine]` | COMPUTE |
| `Highlighter.set_semantic` | `(&mut HighlightDoc, SemanticTokens, u32) -> void` | COMPUTE |
| `highlight_to` | `(str text, str language_id, &Theme, OutputFormat) -> Result[str, HighlightError]` | COMPUTE |
| `Theme.style_for_class` / `_scope` / `_semantic` | see 2.3 | COMPUTE |
| `Theme.validate`, `check_contrast` | `() -> Result[void, HighlightError]`, `() -> $list[ContrastFinding]` | COMPUTE |
| `load_theme` | `(str path) -> $handle[Result[Theme, HighlightError]]` | ASYNC |
| `builtin_theme` | `(str name) -> Option[Theme]` (`vetra_dark`, `vetra_light`, `vetra_contrast`) | COMPUTE |
| `detect_caps` / `probe_caps` | see 8.2 | COMPUTE / ASYNC |
| `render_ansi`, `render_snippet` | see 8.5 | COMPUTE |
| `render_html`, `render_svg`, `render_latex`, `render_markdown`, `render_json`, `render_plain` | see 9 | COMPUTE |
| `page` | see 8.4 | ASYNC |
| `encode_relative`, `decode_relative`, `delta`, `apply_delta` | see 7.3 | COMPUTE |
| `SemanticLayer.compute`, `from_lsp`, `to_lsp` | see 6.3 | COMPUTE |
| `generate_textmate`, `generate_highlight_queries` | see 7.5 | COMPUTE |
| `LanguageRegistry.*` | see 10.1 | COMPUTE |
| `TextMateGrammar::load`, `QueryGrammar::new` | see 10.2, 10.3 | COMPUTE |
| `ReplHighlighter.*` | see 11.1 | COMPUTE |
| `relative_luminance`, `contrast_ratio`, `meets`, `adjust_lightness` | see 12.1 | COMPUTE |

---

# 14. PERFORMANCE TARGETS (design targets, not measured)

| Operation | Target |
| :--- | :--- |
| layer-1 tokenise a file | within 1.5x of the tolerant lexer; `>= 100 MB/s` single core |
| incremental update after one-line edit (no state change) | `<= 0.2 ms` |
| incremental update opening a block comment in a 5000-line file | proportional to the affected lines; `<= 5 ms` |
| `styled_lines` for a 60-line window | `<= 0.1 ms` |
| `render_ansi` | `>= 20 MB/s`; first byte `<= 1 ms` for snippets |
| merge of layer 1 and layer 2 for a 5000-line file | `<= 2 ms` |
| semantic tokens encode/decode | `>= 50 MB/s` of integer data; delta `O(n)` |
| TextMate grammar | `>= 20 MB/s` for grammars without back-references |
| memory | `<= 24 bytes` per token; per-line cache `<= 64 bytes` + tokens |

---

# 15. EXPORT DECLARATIONS (`$export`)

Registered lazily; `at $env:$path::$default <- "std.highlight" get .`.

```vetra
$export: {
    $obj: { Highlighter, SemanticLayer, LanguageRegistry, TextMateGrammar, QueryGrammar, ReplHighlighter };
    $fn: {
        highlight_to, builtin_theme, load_theme,
        detect_caps, probe_caps, render_ansi, render_snippet, render_html, render_svg, render_latex,
        render_markdown, render_json, render_plain, page,
        encode_relative, decode_relative, delta, apply_delta,
        generate_textmate, generate_highlight_queries,
        relative_luminance, contrast_ratio, meets, adjust_lightness
    };
    $struct: {
        HlColor, HlStyle, ThemeRule, SemanticRule, UiColors, Theme, ContrastFinding,
        HlToken, LineTokens, HighlightDoc, HighlightDelta, StyledLine, StyledSpan, StyledBuffer,
        SemanticToken, SemanticTokens, SemanticTokensEdit, Legend,
        TermCaps, TermRenderOptions, PagerConfig, HtmlOptions, SvgOptions, LatexOptions,
        LanguageInfo
    };
    $enum: { TokenClass, ThemeKind, SemanticType, SemanticModifier, ColorDepth, HighlightMode, OutputFormat, HighlightError };
    $trait: { TokenLayer, LanguageHighlighter, IncrementalParser }
}
```

---

# 16. ERRORS: `HighlightError` (`E14590..E14609`)

One new `@error_band` enum in the registry style ([`../../conventions/error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) Section 8.12: core-std overflow band, slot `E14590..E14609`, 14 variants used, width 20).

```vetra
@error_band("E14590..E14609")
$enum: HighlightError : u16 {
    ERR_HL_THEME_INCOMPLETE       = 14590,
    ERR_HL_THEME_INVALID          = 14591,
    ERR_HL_THEME_CONTRAST         = 14592,
    ERR_HL_UNKNOWN_LANGUAGE       = 14593,
    ERR_HL_GRAMMAR_INVALID        = 14594,
    ERR_HL_GRAMMAR_UNSUPPORTED    = 14595,
    ERR_HL_REGEX_BUDGET           = 14596,
    ERR_HL_INJECTION_DEPTH        = 14597,
    ERR_HL_TOKENS_UNSORTED        = 14598,
    ERR_HL_ENCODING_INVALID       = 14599,
    ERR_HL_STALE_SEMANTIC         = 14600,
    ERR_HL_PAGER_FAILED           = 14601,
    ERR_HL_OUTPUT_UNSUPPORTED     = 14602,
    ERR_HL_PROBE_TIMEOUT          = 14603
}
```

| Variant | Trigger | Severity |
| :--- | :--- | :--- |
| `ERR_HL_THEME_INCOMPLETE` | a theme does not define all 22 classes | error |
| `ERR_HL_THEME_INVALID` | a malformed selector, colour or file | error |
| `ERR_HL_THEME_CONTRAST` | a class fails the theme's declared `min_contrast` | warning for user themes, error for built-ins |
| `ERR_HL_UNKNOWN_LANGUAGE` | no language for an id, alias or extension; the text is rendered as plain | warning |
| `ERR_HL_GRAMMAR_INVALID` | unresolved `include`, bad scope name, empty-match loop | error |
| `ERR_HL_GRAMMAR_UNSUPPORTED` | a construct the dialect translator cannot express (`\K`) | error |
| `ERR_HL_REGEX_BUDGET` | a grammar rule exceeded the regex work ceiling on a line; the line is left uncoloured | warning |
| `ERR_HL_INJECTION_DEPTH` | injection nesting beyond the cap | warning |
| `ERR_HL_TOKENS_UNSORTED` | semantic tokens unsorted or overlapping without overlap support | error |
| `ERR_HL_ENCODING_INVALID` | relative data length not a multiple of five, or an index outside the legend | error |
| `ERR_HL_STALE_SEMANTIC` | semantic tokens for an older version that could not be adjusted; dropped | info |
| `ERR_HL_PAGER_FAILED` | the pager could not be started | warning |
| `ERR_HL_OUTPUT_UNSUPPORTED` | unknown output format or a feature the format cannot carry | error |
| `ERR_HL_PROBE_TIMEOUT` | a terminal probe received no answer | info |

---

# 17. VERIFIED COMPUTATIONS

All computed on the development host with `python3` used only as a calculator (no package installed, no network). They are reproducible from the formulas of this document.

| Check | Result |
| :--- | :--- |
| contrast black on white | `21.00` |
| contrast `#767676` on white | `4.54` (passes AA); `#777777` on white `4.48` (fails): the boundary grey |
| xterm default blue `#0000ee` on black | `2.23`; VGA blue `#0000aa` on black `1.58` |
| xterm 16 palette on black / white | red `cd0000` 3.60 / 5.84; green `00cd00` 9.73 / 2.16; yellow `cdcd00` 12.33 / 1.70; bright blue `5c5cff` 4.43 / 4.74; bright black `7f7f7f` 5.24 / 4.00; magenta `cd00cd` 4.48 / 4.69 |
| the three built-in themes | the table of 12.2; minima over all text classes and backgrounds: dark 4.77, light 4.67, contrast 7.17 |
| dark theme quantised to the 256-colour cube/grey by the redmean metric | minimum contrast 5.51 (class `invalid` -> index 203 `#ff5f5f`); e.g. `comment` `#959db2` -> index 247 `#9e9e9e` (6.13), `keyword` `#c792ea` -> 176 `#d787d7` (6.52), `string` `#9ccc65` -> 149 `#afd75f` (9.93) |
| light theme quantised the same way | minimum contrast 4.51 |
| 256-colour layout | cube indices `16 + 36r + 6g + b`, levels `0,95,135,175,215,255`; greys `232..255` = `8 + 10i` |
| LSP relative encoding | protocol example encodes to `[2,5,3,0,3,0,5,4,1,0,3,2,7,2,0]` and decodes back; the Vetra example of 7.2 encodes to 60 integers; delta example `start 15, deleteCount 0, data [2,0,3,2,0]` |
| UTF-16 length | a line with one emoji has 20 scalar values, 21 UTF-16 code units and 23 UTF-8 bytes: the three positional encodings disagree on the same line, so conversion is mandatory |
| CPython `can_colorize` order | `PYTHON_COLORS`, non-empty `NO_COLOR` (no colour), `FORCE_COLOR` (colour), `TERM=dumb`, not a tty |
| CPython REPL tokens | `gen_colors` spans use **inclusive** ends; classes `keyword`, `keyword_constant`, `builtin`, `comment`, `string`, `number`, `op`, `definition`; `match` as a plain name when used as an identifier |

---

# 18. PARITY AND MIGRATION TABLES

| Source | Capability | Vetra |
| :--- | :--- | :--- |
| rich `Syntax` | terminal code blocks with theme, line numbers, highlighted lines, word wrap, `Console` colour system detection | `render_ansi` with `TermRenderOptions`; `Console` in the TUI library calls it |
| rich `Console`, `inspect`, `Traceback` | pretty output, tracebacks with source context | `render_snippet`, `ReplHighlighter.highlight_traceback`; value inspection is the debug library |
| Pygments `highlight(code, lexer, formatter)` | lexers (hundreds), formatters: HTML, ANSI (16/256/true), LaTeX, SVG, RTF, image; styles | `highlight_to`; formatters: HTML, ANSI, SVG, LaTeX, JSON, plain (RTF and raster images are not provided: PENDING R13-HL-09); lexers: built-in minimal set + packs |
| Pygments `guess_lexer`, `pygmentize -g` | content-based language guessing | `LanguageRegistry.detect` (name and first line only; content guessing is not provided) |
| Pygments `RegexLexer` states | state-machine regex lexers | `TextMateGrammar` (same model) and `LanguageHighlighter` |
| ipython / ptpython / prompt_toolkit | live input colouring, bracket matching | `ReplHighlighter` (11.1) |
| Python 3.13/3.14 REPL | coloured prompt and tracebacks (3.13); input syntax highlighting (3.14) | the same two features, with a theme and `NO_COLOR` rules |
| textual `TextArea` (tree-sitter highlighting, themes) | an editor widget with parser-based colour | TUI widget + `Highlighter` + `QueryGrammar` (widget: TUI library) |
| tree-sitter highlight queries, `tree-sitter-highlight` | incremental parse + captures | `IncrementalParser`, `QueryGrammar`, `SyntaxQuery` |
| `bat` (cat with highlighting, line numbers, git markers, pager) | file viewer | `render_ansi` with `line_numbers`, `gutter_diff_markers`, `page`; the command is PENDING (R13-HL-05) |
| highlight.js, Prism | highlighting in browsers, auto-detection, class-based CSS | `render_html` (class-based or inline), CSS from a theme; no in-browser lexer |
| VS Code TextMate grammars + `semanticTokenColors` | two layers | `generate_textmate` + semantic layer + legend |
| LSP `textDocument/semanticTokens` | encoding, delta, legend | Section 7 |
| `less -R`, `PAGER` | pager with ANSI | `page` |
| colorama, termcolor, `NO_COLOR` convention | simple ANSI colouring, Windows console | `detect_caps` and the SGR writer; Windows virtual-terminal mode via the TUI backend |
| Sphinx / MkDocs code blocks (Pygments) | documentation highlighting | `vetra doc` with `render_html` |

Migration idioms: Pygments `HtmlFormatter(full=True, style="monokai")` -> `render_html(.., HtmlOptions{ include_stylesheet: true, .. })` with a theme (themes named after Pygments styles are not shipped; theme files can be written from the table of Section 12.2); `Terminal256Formatter(style=..)` -> `render_ansi` with `TermCaps{ depth: Ansi256 }`; `rich.Syntax(code, "python", theme="monokai", line_numbers=True, highlight_lines={2})` -> `TermRenderOptions{ line_numbers: true, highlight_lines: Some([2]), .. }`.

---

# 19. TEST PLAN

| Area | Test | Pass criterion |
| :--- | :--- | :--- |
| classification | one positive case per row of 4.1 | scope and class equal the table |
| totality | every file of the repository plus truncations | tokens cover all non-whitespace bytes; no gap, no overlap |
| incremental | random edits; compare `update` with fresh `open` | identical token lists; relexed line count reported |
| state stop | an edit not changing line-end state | exactly one line relexed |
| interactive vs batch | an unterminated string at the buffer end | `String` in interactive, `Invalid` in batch |
| merge | semantic token inside the string `"add"` of a declaration; stale semantic result after an edit | split pieces classified as 3.3 step 2; adjusted or dropped, never mis-coloured |
| LSP encoding | the protocol example and the Vetra example of 7.2; random token sets encode-decode round trip; delta apply equals new | exact integers |
| LSP positions | tokens on lines with emoji in UTF-8, UTF-16, UTF-32 | lengths in the negotiated units |
| colour policy | the 8 rules in all combinations (a truth table) | decision equals 8.1 |
| depth detection | environment fixtures (`COLORTERM`, `TERM`, `TERM_PROGRAM`, tmux) | as 8.2 |
| downgrade | truecolor to 256 and 16 for every class of every theme | the 256 minima of 17; 16-colour map never emits plain blue for text |
| SGR writer | reset at line end; style carried to next line start; no escape split by wrapping | as stated |
| renderers | goldens per renderer (html, svg, latex, json, plain, markdown) for a fixed fixture; escaping fixtures (`<`, `&`, backticks, `\`, `{`) | byte equal |
| accessibility | HTML has no colour-only meaning; invalid is underlined | as stated |
| themes | `check_contrast` for the three built-ins | all at or above their `min_contrast` over editor, line-highlight, selection backgrounds |
| TextMate | a grammar with begin/end, back-reference end, include; `\h` translation; `\K` rejection | as stated |
| regex budget | a catastrophic rule | `ERR_HL_REGEX_BUDGET`, line uncoloured, run completes |
| generated grammar | regenerate `vetra.tmLanguage.json` from the lexer tables and compare | equal; adding a keyword to the table changes the grammar |
| REPL | typing sequences; multi-line state; bracket matching; `NO_COLOR` | plain output when disabled; history has no escapes |
| layering | the `std_tier` contract: `std/core` does not import `std/devtools` | no violation |
| performance | targets of Section 14 | reported; gated via `--baseline` |

```vetra
$test: "semantic_encoding_matches_protocol_example" {
    $var: $list[SemanticToken] toks <- [
        SemanticToken { line: 2u32, start_char: 5u32, length: 3u32, token_type: 0u32, modifier_bits: 3u32 },
        SemanticToken { line: 2u32, start_char: 10u32, length: 4u32, token_type: 1u32, modifier_bits: 0u32 },
        SemanticToken { line: 5u32, start_char: 2u32, length: 7u32, token_type: 2u32, modifier_bits: 0u32 }
    ];
    $var: $list[u32] data <- encode_relative(&toks);
    assert_eq(data, [2u32, 5u32, 3u32, 0u32, 3u32, 0u32, 5u32, 4u32, 1u32, 0u32, 3u32, 2u32, 7u32, 2u32, 0u32]);
    assert_eq(decode_relative(&data).unwrap(), toks);
}

$test: "builtin_themes_meet_their_contrast_contract" {
    for (name in ["vetra_dark", "vetra_light", "vetra_contrast"]) {
        $var: Theme t <- builtin_theme(name).unwrap();
        assert_eq(t.validate().is_ok(), true);
        assert_eq(t.check_contrast().len(), 0u64);
    }
    assert_true(contrast_ratio(HlColor { r: 0u8, g: 0u8, b: 0u8 }, HlColor { r: 255u8, g: 255u8, b: 255u8 }) > 20.99f64);
}

$bench: "incremental_update_single_line"(iterations: 20, warmup: 3) {
    $var: Highlighter h <- Highlighter::new(&builtin_theme("vetra_dark").unwrap(), &LanguageRegistry::builtin());
    $var: HighlightDoc d <- h.open(&load_corpus_file("large_module.vtra"), "vetra");
    for (i in 0..1000u32) { black_box(h.update(&mut d, &[one_char_edit(i)], i + 1u32)); }
}
```

---

# 20. CORRECTIONS TO THE SOURCE SURVEY

The survey (a saved assistant conversation about Python tooling) was read critically; checks used the interpreter on the host and calculators; nothing was installed.

| Claim in the survey | Finding |
| :--- | :--- |
| the first layer of VS Code and PyCharm is "structural syntax (tree-sitter)" | **wrong for both**: VS Code colours with **TextMate grammars** first (tree-sitter is used by Neovim, Helix, Zed, Emacs); JetBrains IDEs use their **own lexers and PSI** and native analysis, not a language server |
| semantic tokens "(class, enum, interface, parameter, property, decorator, readonly)" | `readonly` is a token **modifier**, not a type; the 23 standard types and 10 standard modifiers of LSP 3.17 are listed in Section 6.1 |
| PyCharm receives semantic tokens from "pyrefly or basedpyright" | JetBrains' Python colouring is native; LSP servers feed VS Code, Neovim and similar clients |
| `python -m rich your_script.py --line-numbers` colourises a file | the right module is `rich.syntax` (`python -m rich.syntax file.py`); `python -m rich` prints a demonstration |
| "Python 3.13+ added basic built-in REPL colorization" | 3.13 added a coloured prompt and tracebacks; **input-line syntax highlighting arrived in 3.14** (confirmed on the host: the REPL's `gen_colors` produces the spans) |
| the survey's tree-sitter output `string -> f"Hello, {name}" (bytes 38..54)` | wrong offsets: recomputed, the literal is at bytes 41..57 for the source as printed; the other captured offsets are right |
| Spyder "full desktop code editor (used in Spyder IDE)" with QScintilla | doubtful: Spyder's editor uses its own highlighters, not QScintilla; not relied on |
| textual `TextArea.code_editor(...)` with `theme="vscode_dark"` etc. | the constructor and the theme names are consistent with its documented API; the sample's indentation of `compute` is broken in the source text (a transcription artefact); not otherwise checked |
| Pygments "500+ languages" | consistent with its documented lexer count (several hundred); not re-counted |
| "Traditional tools like Pygments only use regular expressions, so they color every identifier the same way" | broadly true for identifiers that cannot be told apart lexically; but Pygments and TextMate **do** distinguish some names by context (a name after `def`/`class`, decorators): the syntactic heuristics of Section 4.2 are the same idea |
| colour in terminals "24-bit TrueColor" by default (rich) | rich downgrades by detected capability (truecolor, 256, 16), as this library does; assuming truecolor is a bug (multiplexers, old terminals) |

---

# 21. PENDING CONVENTIONS (`R13-HL-nn`)

| Id | Subject | State |
| :--- | :--- | :--- |
| `R13-HL-01` | the `TokenClass` list (22 classes) as a normative closed set, and the scope-to-class table | proposed |
| `R13-HL-02` | semantic legend custom names (`state`, `tier`, modifiers `exported`, `unsafe`, `unused`, `generated`) | proposed; depends on `R6-VDK-13` (language server) |
| `R13-HL-03` | the declaration-name heuristic of Section 4.2 (string after `$fn:` is a name) as part of the lexical layer | proposed; relies on the declaration forms staying `$kw:"name"` |
| `R13-HL-04` | a product colour variable (`VETRA_COLOR`) and the order of Section 8.1 | proposed; the CLI document is linked, not edited |
| `R13-HL-05` | a command that prints a file with highlighting (`bat` parity), e.g. `vetra cat` or `vetra doc --render`; the editor-facing `vetra lsp` | not defined |
| `R13-HL-06` | grammar compilation for foreign tree-sitter-style grammars in pure Vetra | not designed |
| `R13-HL-07` | the built-in language set (vetra, text, json, yaml, markdown, ebnf, sh, c) and the language-pack mechanism | proposed |
| `R13-HL-08` | colour-vision-deficiency simulation for the built-in themes | not verified |
| `R13-HL-09` | RTF and raster-image renderers (Pygments parity) | not provided |
| `R13-HL-10` | default `char_width_em` of SVG output (0.6) versus measured font metrics | proposed |
| `R13-HL-11` | tree-sitter-style grammar for Vetra itself (needs the incremental reparse of the lint library and the node-kind registry `R10-DCV-01`) | depends on `R13-LINT-03` |

Cross-links: [`std-lint-and-analysis-library.md`](std-lint-and-analysis-library.md) · [`std-regex-library.md`](std-regex-library.md) · [`../devtools/base/std-devtools-tui-library.md`](../devtools/base/std-devtools-tui-library.md) · [`../devtools/base/std-devtools-gui-library.md`](../devtools/base/std-devtools-gui-library.md) · [`../devtools/base/std-devtools-library.md`](../devtools/base/std-devtools-library.md) · [`../../engines/interpreter-engine.md`](../../engines/interpreter-engine.md) · [`../../platform/vdk/11-development-workflow-and-editor-integration.md`](../../platform/vdk/11-development-workflow-and-editor-integration.md) · [`../../conventions/strings-and-encoding.md`](../../conventions/strings-and-encoding.md) · [`../../conventions/error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md).
