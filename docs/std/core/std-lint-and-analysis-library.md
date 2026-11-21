# STANDARD STATIC-ANALYSIS LIBRARY: SYNTAX ACCESS, LINT, FORMAT, TYPE-CHECK SESSIONS, IMPORT ARCHITECTURE & DEAD CODE ($std::lint)

- **NOTE**: This specification defines the Standard Static-Analysis Library (`$std::lint`, also reachable as `$std::analysis`): the library behind `vetra check`, `vetra lint`, `vetra fmt` and the editor diagnostics. It gives tools (linters, formatters, codemods, dead-code finders, architecture checkers, language servers) one typed access path to the Vetra lexer, parser, concrete syntax tree, name resolution and type checker, and it specifies the rule engine, the autofix engine, the formatter, the import-architecture checker, the dead-code detector and the dependency analyser that run on that access path.
- **NOTE (status)**: **DESIGN**, with two implemented anchors that this document names precisely in Section 1.3: the bootstrap lexer (`vetra/platform/vdk/compiler/parts/lexing/lexer.vtra`, streaming and whole-unit modes, fatal on the first lexical error, no trivia retained) and the repository name-law linter (`vetra/platform/vdk/tools/lint_names.sh`, POSIX sh plus awk). Everything else in this document is a specification for the std devtools wave (see [`../../platform/vdk/9-documentation-formatting-and-lint-tools.md`](../../platform/vdk/9-documentation-formatting-and-lint-tools.md) Section 18).
- **NOTE (reuse, not redefinition)**: lint levels (`allow < warn < deny < forbid`), the lint groups (`correctness`, `style`, `perf`, `suspicious`, `pedantic`, `unsafe`, `deprecated`, `future_incompat`, `docs`), the attributes (`@warn.allow`, `@warn.expect`, `@error.deny`), `--cap-lints`, the `naming` rules `NAME-L01`..`NAME-L13` and the fix applicability values are **owned** by [`../../conventions/error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) Sections 3.3 to 3.5 and [`../../conventions/naming-and-identifiers.md`](../../conventions/naming-and-identifiers.md) Section 10. This document only **extends** them (new rule families, three proposed groups, new configuration keys) and marks each extension `PENDING` with an id `R13-LINT-nn` (Section 20).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard and strict snake_case ([`../../conventions/naming-and-identifiers.md`](../../conventions/naming-and-identifiers.md)). Foreign-language code appears only as tables and prose.
- **NOTE (siblings)**: profiling and inspection are in [`std-profiler-library.md`](std-profiler-library.md) and [`std-profiling-and-inspection-library.md`](std-profiling-and-inspection-library.md); the colour layer that consumes the same token streams is [`std-syntax-highlighting-library.md`](std-syntax-highlighting-library.md); test frameworks are [`std-testing-library.md`](std-testing-library.md) and interactive debugging is [`std-debug-library.md`](std-debug-library.md).

## Table of contents

1. Scope, namespace layout, execution classes, implemented versus design
2. Source access for tools: files, spans, tokens, trivia, syntax tree, queries, editing
3. The lint rule engine: rule model, levels, scopes, suppression, baselines
4. Rule catalog (reused rules by id, new rule families)
5. The autofix engine
6. The formatter (`$std::lint::format`) and the formatter identity
7. Type-check sessions: incremental checking, caching, diagnostics, baselines
8. Import architecture: contracts, layers, cycles
9. Dead-code detection (items, imports, states, commented-out code)
10. Package dependency analysis (`registrar.pkg.yml`)
11. Configuration files and per-project rule sets
12. Output formats: human, JSON, SARIF, GitHub annotations, GitLab, JUnit
13. Language-server hooks
14. Performance targets (design targets, not measured)
15. Export declarations (`$export`)
16. Errors: `LintError` (`E14500..E14529`) and reused codes
17. Parity and migration tables (ruff, flake8, pylint, mypy, pyright, pyrefly, ty, vulture, deadcode, deptry, import-linter, clippy, golangci-lint)
18. Test plan
19. Corrections to the source survey
20. PENDING conventions `R13-LINT-nn`

---

# 1. SCOPE, NAMESPACE LAYOUT, EXECUTION CLASSES, IMPLEMENTED VERSUS DESIGN

## 1.1 Two jobs, one front end

The surveyed Python ecosystem splits static analysis into **linting and formatting** (syntax, unused names, bug patterns, style) and **type checking** (cross-file inference), and dead code into three scopes (inside one file, across the project, across the dependency manifest). Vetra keeps the split of *jobs* but not the split of *front ends*: the compiler already owns lexer, resilient parser, two-pass name resolution and the bidirectional type checker ([`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Section 2), so every analysis tool of this library reads the **same memoized queries** as `vetrac` ([`../../platform/vdk/3-compiler-pipeline-and-bytecode-generation.md`](../../platform/vdk/3-compiler-pipeline-and-bytecode-generation.md) Section 9). There is no second parser, no astroid-style re-implementation and no divergence between "what the linter thinks the code means" and "what the compiler thinks".

| Sub-namespace | Responsibility | Information tier needed (Section 3.2) |
| :--- | :--- | :-: |
| `$std::lint::source` | `SourceFile`, `Span`, line index, text edits, UTF-8/UTF-16 position conversion | none |
| `$std::lint::syntax` | tolerant lexer, resilient parser, lossless syntax tree (CST), typed AST view, trivia, `SyntaxQuery`, `TreeEditor`, incremental reparse | token, syntax |
| `$std::lint::sema` | read-only view of name resolution, types, references, borrow facts (queries of the compiler) | names, types |
| `$std::lint::rules` | `Rule`, `RuleSet`, levels, suppression, the rule catalog | all |
| `$std::lint::fix` | `Fix`, `TextEdit`, conflict resolution, fixpoint application, safety verification | all |
| `$std::lint::format` | canonical formatter, formatter identity registry | syntax |
| `$std::lint::check` | `CheckSession`: incremental type checking, cache, baselines | types |
| `$std::lint::arch` | import graph, contracts (layers, forbidden, independence, acyclic), cycle reports | project |
| `$std::lint::dead` | item graph, reachability, confidence, safe deletion, whitelists | project |
| `$std::lint::deps` | manifest-versus-imports analysis (zombie, missing, misplaced packages) | project |
| `$std::lint::report` | sinks: human, JSON, SARIF, GitHub, GitLab, JUnit, LSP | none |

## 1.2 Execution classes

| Class | APIs | Rule |
| :-: | :--- | :--- |
| **COMPUTE** | position conversion, `SyntaxQuery` matching over an in-memory tree, rule visitors on one file, fix conflict resolution, formatter on an in-memory text, graph algorithms (Tarjan, BFS, reachability) | runs on the calling routine; never parks, never locks (trees are immutable values shared by `u32` ids); a run over more than `1 Mi` nodes inserts a cooperative `$yield` every `64 Ki` nodes |
| **ASYNC** | everything that reads or writes files or the cache: `ProjectSnapshot.load`, `CheckSession.update_file` (when it must re-read), `LintRun.run` over a workspace, `apply_fixes` to disk, `FormatRun.run`, report sinks writing files | return `$handle[T]`; file I/O completes through `io_uring`/IOCP ([`std-io-library.md`](std-io-library.md)); per-file work is one `$routine` on the `$worker_pool` |
| **SYNC-GATE** | none | the library owns no ISR, page-table commit or durability fence; the fixed-file write of Section 5.5 uses the temp-file-and-rename protocol of [`std-fs-library.md`](std-fs-library.md), an ordinary ASYNC operation |

## 1.3 Implemented versus design (exact)

| Item | State | Where |
| :--- | :--- | :--- |
| Lexer of the primitive level | **IMPLEMENTED**: `lx_begin`/`lx_scan` streaming, `lx_unit` whole-unit; one 32-byte record per token (word 0 `kind | flags << 16`, word 1 `line | unit << 40`, word 2 value, word 3 `text offset | raw length << 40`); token kinds `TK_*` in `constants.tbl` (identifier, integer, string, 8 keywords, 6 system-call keywords, 32 operators and punctuation; ladder levels add `lang`, `import`, `export`, `const`, `loop`, `for`, `switch`, `case`, `panic`, `assert`, `unreachable`, `as`, `in`, `all` and compound-assignment operators) | `vetra/platform/vdk/compiler/parts/lexing/lexer.vtra`, `lexer_extensions.vtra` |
| Limits of that lexer for tools | it records a line but **no column**; it **skips comments** (only the flag `TF_SPACE` says one preceded a token); a **lexical error is fatal** (tag 1, one message, compilation ends); virtual end-of-line semicolons have text offset `0` and raw length `0` | same files, header comment |
| Name-law linter | **IMPLEMENTED**: `lint_names.sh`: path rules `name-prefix`, `name-word`; text rules `text-word`, `text-dmp`; style rules `style-params` (more than 6 parameters), `style-length` (identifier over 60 characters), `style-dunder`, `style-global`, `style-local`, `style-fnlines` (function over 120 lines); exceptions file `lint_names.allow` (`RULE PATH [# reason]`); exit `0` clean, `1` violations, `2` usage | `vetra/platform/vdk/tools/` |
| Tolerant lexer, CST, `SyntaxQuery`, `TreeEditor`, incremental reparse | DESIGN (Section 2) | this document |
| Rule engine, catalog, autofix, baselines | DESIGN (Sections 3 to 5); the commands `vetra lint`, `vetra check`, `vetra fmt` are DESIGN too | VDK 9 Section 18 |
| Formatter and `fmt_ident` | DESIGN; `fmt_ident` is **PENDING R10-DCV-02** (owner: the DCVBF set) | Section 6 |
| Type-check sessions | DESIGN on top of the designed query graph; the implemented type checker is the bootstrap compiler's attribution part for levels 0, 1a, 1b | Section 7 |
| Architecture, dead-code, dependency analysis | DESIGN | Sections 8 to 10 |
| Diagnostic model, SARIF, LSP diagnostic bridge | DESIGN in [`../devtools/base/std-devtools-library.md`](../devtools/base/std-devtools-library.md) Section 2.1 and 5; this library produces `Diagnostic` values and does not redefine them | Section 12 |

The mapping between the implemented sh/awk linter and the design is deliberate: `NAME-L01`..`NAME-L13` are the language-level successors of `name-prefix`/`name-word` (which police *paths and prose of the repository*, a separate concern kept in the repository tooling), while the six `style-*` rules reappear as the complexity rules `too_many_arguments`, `identifier_length`, `function_length` of Section 4.5 with the same thresholds as defaults for compiler-part files.

---

# 2. SOURCE ACCESS FOR TOOLS

## 2.1 Files, spans, positions

```vetra
$struct: SourceFile {
    u32 file_id;
    str path;                       # logical workspace path, never a host absolute path in diagnostics
    str text;                       # UTF-8; a non-UTF-8 file is not a conforming Vetra source (rejected by the loader)
    u64 content_hash;               # BLAKE3-64 of text; the cache key of every query
    $list[u32] line_starts;         # byte offset of each line start; lines split on LF only (CR is white space, as in the bootstrap lexer)
    u32 version;                    # editor document version, 0 for files read from disk
}

$struct: Span { u32 file_id; u32 start; u32 end; }          # UTF-8 byte offsets, half-open [start, end)

$struct: LineCol { u32 line; u32 col; }                      # 1-based line, 1-based column counted in Unicode scalar values

$struct: TextEdit { Span span; str replacement; }            # one atomic replacement; insertion = empty span; deletion = empty replacement

$enum: PositionEncoding : u8 { Utf8 = 0, Utf16 = 1, Utf32 = 2 }

$class: "SourceIndex" {
    $fn:"line_col"(&SourceFile f, u32 byte_offset) -> LineCol;                              # COMPUTE, O(log lines)
    $fn:"to_source_span"(&SourceFile f, Span s, str label) -> SourceSpan;                   # the SourceSpan of the devtools diagnostic model
    $fn:"lsp_position"(&SourceFile f, u32 byte_offset, PositionEncoding enc) -> (u32, u32); # 0-based line, character in the negotiated unit
    $fn:"offset_from_lsp"(&SourceFile f, u32 line, u32 character, PositionEncoding enc) -> Result[u32, LintError];
}
```

Rule: spans are **byte offsets**; every conversion to a column or an editor position is computed on demand from the text. This is the same contract as the diagnostic model ([`../../conventions/error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) Section 3.4) and as CPython's `ast` (a node's `col_offset` counts UTF-8 **bytes**, which a private check on this host confirmed: the statement after `s = "é"; ` reports offset 10 for 9 characters). LSP positions default to UTF-16 code units, so a diagnostic on a line containing `"😀"` must be converted, never copied.

## 2.2 The tolerant lexer

The compiler lexer stops at the first lexical error because compilation cannot continue. A tool must keep going (an editor buffer is usually broken). `$std::lint::syntax` therefore wraps the compiler's scanner rules in a second mode:

```vetra
$enum: LexMode : u8 { Compiler = 0, Tolerant = 1 }

$enum: TokenKind : u16 {
    Eof = 0, Identifier = 1, Integer = 2, String = 3, Float = 4, Char = 5,
    Keyword = 16,                    # every `$name` keyword; the exact keyword is `keyword_id`
    SystemCall = 32,
    Operator = 64,                   # exact operator in `operator_id` (the compiler's TK_OP_* numbering)
    Comment = 200, DocString = 201,  # trivia kinds exist only in the lossless stream
    Whitespace = 202, Newline = 203,
    VirtualSemicolon = 210,          # the end-of-line rule's synthetic token: zero width
    Invalid = 250                    # unterminated string, stray byte, malformed number: the tolerant mode never fails
}

$struct: Token {
    TokenKind kind;
    u16 flags;                       # FIRST_ON_LINE, SPACE_BEFORE (as TF_FIRST, TF_SPACE of the compiler), PHASE_ZERO_DUNDER, IN_FSTRING
    u32 start;
    u32 len;                         # raw length in bytes; a string literal counts both quotes and its prefix
    u16 keyword_id;                  # meaningful for Keyword
    u16 operator_id;                 # meaningful for Operator
    u32 error_code;                  # 0, or the lexical registry code (E0812 unterminated block comment, E0813 unterminated triple-quote, E0816..E0818 identifier errors)
}

$class: "Lexer" {
    $fn:"lex"(&SourceFile f, LexMode mode) -> LexResult;                                    # COMPUTE; Tolerant never returns Err
    $fn:"lex_range"(&SourceFile f, u32 start, u32 end, LexState entry) -> LexResult;       # relexes a window; entry state = the state at `start` (inside block comment, inside triple-quote, inside f-string depth)
    $fn:"state_at"(&LexResult r, u32 byte_offset) -> LexState;
}
$struct: LexResult { $list[Token] tokens; $list[Token] trivia; $list[Diagnostic] diagnostics; }
```

Properties required of the tolerant mode (all checkable by the tests of Section 18):

1. **Totality**: for every byte string that is valid UTF-8, `lex` returns a token list whose lengths sum with the trivia lengths to the file length (`sum(len) == text.len`). Invalid regions become `Invalid` tokens carrying the same registry code the compiler would raise.
2. **Agreement**: on every file the compiler accepts, `Lexer.lex(.., Tolerant)` produces the same token kinds, offsets and lengths as `Compiler` mode (the differential test against the implemented bootstrap lexer is the acceptance gate).
3. **Restartability**: `lex_range` from a saved `LexState` equals the corresponding slice of a full lex. The state is tiny (`mode`: `Code`, `LineComment`, `BlockComment`, `TripleSingle`, `TripleDouble`, `FString{depth}`; plus the open-quote kind), which is what makes per-line caching possible for the highlighter ([`std-syntax-highlighting-library.md`](std-syntax-highlighting-library.md) Section 5).
4. **Comment forms**: `# line` and `/? block ?/` (non-nesting) are trivia; `//` is floor division and `/*`, `*/` are operators, never comments ([`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Section 2.1.1).

## 2.3 The syntax tree: lossless CST and typed AST view

Two views of one parse. The **CST** is lossless: every byte of the file belongs to exactly one token or trivia piece, so `tree.text() == file.text` for every input, including broken ones. The **AST view** is the typed, arena-indexed tree of the compiler (`u32` node ids, no pointers) obtained by projecting the CST; it is what the compiler's later phases consume.

```vetra
$struct: SyntaxNode {
    u32 id;                          # index into the tree's arena
    u16 kind;                        # NodeKind: FnItem, StructItem, ClsItem, EnumItem, StmacItem, VarStmt, IfStmt, CallExpr, ..., ErrExpr, ErrItem
    Span span;                       # without leading trivia of its first token and without trailing trivia of its last token
    Span full_span;                  # including that trivia
}

$class: "SyntaxTree" {
    $fn:"root"() -> SyntaxNode;
    $fn:"text"() -> str;                                                       # lossless: equals the source
    $fn:"children"(SyntaxNode n) -> $list[SyntaxElement];                      # nodes and tokens in source order
    $fn:"parent"(SyntaxNode n) -> Option[SyntaxNode];
    $fn:"tokens"(SyntaxNode n) -> $list[Token];
    $fn:"leading_trivia"(Token t) -> $list[Token];
    $fn:"trailing_trivia"(Token t) -> $list[Token];
    $fn:"node_at"(u32 byte_offset) -> Option[SyntaxNode];                      # innermost node containing the offset
    $fn:"covering"(Span s) -> SyntaxNode;                                      # smallest node that contains the span
    $fn:"walk"(SyntaxNode n, Walk order, $fn(&SyntaxNode) -> WalkControl visitor) -> void;    # preorder or postorder, with Skip/Stop
    $fn:"ancestors"(SyntaxNode n) -> $list[SyntaxNode];
    $fn:"has_errors"() -> bool;                                                # any ErrExpr / ErrItem / Invalid token
    $fn:"error_nodes"() -> $list[SyntaxNode];
    $fn:"to_ast"() -> AstView;                                                 # projection used by the compiler phases
}

$enum: Walk : u8 { Preorder = 0, Postorder = 1 }
$enum: WalkControl : u8 { Continue = 0, SkipChildren = 1, Stop = 2 }

$struct: ParseResult { SyntaxTree tree; $list[Diagnostic] diagnostics; bool complete; }   # complete == !tree.has_errors()

$class: "Parser" {
    $fn:"parse_file"(&SourceFile f) -> ParseResult;            # COMPUTE; resilient: always returns a tree (panic-mode recovery, sync tokens: `;`, matching `}`, next top-level `$` keyword)
    $fn:"parse_expr"(str text) -> ParseResult;                 # for REPL lines, `$inptreval`, rule fragments, highlighter injections
    $fn:"parse_with_limit"(&SourceFile f, u32 max_errors) -> ParseResult;    # `--max-errors`, default 100
}
```

**Trivia attachment rule (normative, makes edits and the formatter predictable).** A token's *trailing* trivia is the white space after it up to the end of its line **plus a line comment on that line**; all other trivia (blank lines, own-line comments, indentation) is the *leading* trivia of the next token. A docstring (`'''...'''`, `"""..."""`) is a `DocString` token, never trivia, because the formatter must keep its bytes. Consequence: deleting a statement removes its trailing comment with it and keeps the own-line comment block above the *next* statement, matching how a human reads `# why` above a line.

**Relation to DCVBF.** The recoverable bytecode set needs the same retained information (comments, literal spellings, import order, source map) when emission is requested ([`../../platform/vdk/3-compiler-pipeline-and-bytecode-generation.md`](../../platform/vdk/3-compiler-pipeline-and-bytecode-generation.md) Section 3.4; [`../../platform/dcvbf/3-inventory-of-recovered-information.md`](../../platform/dcvbf/3-inventory-of-recovered-information.md)). The CST of this section **is** that retained tree: `SyntaxTree.text()` reproduces the bytes the `RSRC` layout delta is computed against, and the `RAST` node kinds are the pending registry R10-DCV-01. This library does not define those kinds; it requires that its `NodeKind` numbering be the one R10-DCV-01 freezes (R13-LINT-03).

## 2.4 Queries: `SyntaxQuery`

Rules and highlighters should not hand-write tree walks for every pattern. `SyntaxQuery` is a small s-expression pattern language over `NodeKind`s and token kinds with named captures, in the spirit of tree-sitter queries (design reference only; Vetra's parser is its own and error nodes are `ErrExpr`/`ErrItem`, not tree-sitter `ERROR`).

```vetra
$struct: Capture { str name; SyntaxNode node; }
$struct: QueryMatch { u32 pattern_index; $list[Capture] captures; }

$class: "SyntaxQuery" {
    $fn:"compile"(str source) -> Result[SyntaxQuery, LintError];           # ERR_LINT_QUERY_INVALID with the offset of the bad token
    $fn:"matches"(&SyntaxTree t, Option[Span] within) -> $list[QueryMatch];  # COMPUTE, restricted to a range for incremental use
    $fn:"capture_names"() -> $list[str];
}
```

Pattern forms (normative subset): `(fn_item name: (identifier) @fn.name)` matches a node kind with a field; `(call_expr callee: (path_expr) @callee (#eq? @callee "span_begin"))` adds a predicate (`#eq?`, `#match?` with the `$std::regex` dialect, `#is-not? local`); `[ (a) (b) ]` is an alternation; `(x)*`, `(x)+`, `(x)?` repeat; `_` matches any node. A query that names a kind the grammar does not have fails at compile time, so a grammar change is caught by the test suite rather than by silent non-matching.

## 2.5 Editing: `TreeEditor`

```vetra
$class: "TreeEditor" {
    $fn:"begin"(&SyntaxTree t) -> TreeEditor;
    $fn:"replace_node"(SyntaxNode n, str text) -> TreeEditor;                  # keeps the leading trivia of n's first token and the trailing trivia of its last token
    $fn:"delete_node"(SyntaxNode n) -> TreeEditor;                             # trivia rule of Section 2.3
    $fn:"insert_before"(SyntaxNode anchor, str text) -> TreeEditor;            # copies the anchor's indentation
    $fn:"insert_after"(SyntaxNode anchor, str text) -> TreeEditor;
    $fn:"rename_token"(Token t, str new_text) -> TreeEditor;
    $fn:"finish"() -> Result[$list[TextEdit], LintError];                      # ERR_LINT_FIX_CONFLICT when two edits overlap
}
```

`TreeEditor` is the codemod primitive (libcst parity). It never prints a tree back to text: it produces `TextEdit`s on the original bytes, so everything it does not touch is preserved bit for bit.

## 2.6 Incremental reparse

`Parser.reparse(old: &ParseResult, edits: &$list[TextEdit]) -> ParseResult` reuses every subtree whose `full_span` is outside the damaged window. Window rule: the smallest ancestor of the edited range that is a block-level item (`FnItem`, `StructItem`, `ClsItem`, `StmacItem`, a top-level statement), widened to the nearest sync tokens; a damaged window that reaches the end of the file falls back to a full parse. Subtree identity is keyed by `(kind, full_span length, content hash)` so the query graph can keep downstream results (Section 7.2). Reference behaviour: incremental parsers of editors (tree-sitter) and the flowchart engine's subtree reuse ([`../../engines/flowchart-parser-engine.md`](../../engines/flowchart-parser-engine.md) Section 8.4); the cost target is Section 14.

## 2.7 Semantic view

`$std::lint::sema` exposes, read only, what the compiler's queries compute (never a copy):

| Query | Result |
| :--- | :--- |
| `resolve(Span use) -> Option[DefId]` | the definition a name use resolves to (two-pass resolution: order independent) |
| `definitions(SyntaxNode) -> $list[Def]` | items and bindings declared in a node |
| `references(DefId) -> $list[Span]` | every resolved use, including uses through `$export` surfaces of other packages in the workspace |
| `type_of(SyntaxNode) -> Option[TypeRef]` | inferred type (absent under error nodes: no cascading) |
| `signature_of(DefId) -> Signature` | parameters, return type, `$tier` tags, execution class |
| `visibility_of(DefId) -> Visibility` | `Private`, `Pkg` (`$pub(pkg)`), `Super`, `Public` (in `$export`) |
| `attributes_of(DefId) -> $list[Attr]` | `@inline`, `@used`, `@no_mangle`, `@cfg(..)`, ... |
| `callers(DefId)`, `impls_of(TraitRef)` | call graph and impl lookup |
| `import_edges(ModuleId) -> $list[ImportEdge]` | resolved `at $env:$path ...` edges with kind (Section 8.1) |
| `borrow_facts(DefId)` | loans and liveness from the MIR borrow checker, for lints such as `closure_captures_loop_var` |

Resolution is **path-exact**. This is the central difference from name-matching dead-code tools (a method called `run` on one type does not keep a `run` of another type alive) and the reason Section 9 can reach precision levels that the surveyed tools reach only with whitelists.

---

# 3. THE LINT RULE ENGINE

## 3.1 Rule model

Every rule is a value, registered once, with a stable identity. Identity has three spellings (kept from the `naming` group): a **rule id** `<FAMILY>-Lnn` (for example `NAME-L01`, `DEAD-L01`), a **lint name** in snake_case (the spelling used by `@warn.allow(...)`, `--deny=` and `lint.level.<rule>`), and a **diagnostic tag** `L_<UPPER_NAME>`. Lints carry no numeric `E####` (like the other style lints); the compiler's errors keep theirs.

```vetra
$enum: RuleScope : u8 { Token = 0, Syntax = 1, Names = 2, Types = 3, Project = 4 }
$enum: Level : u8 { Allow = 0, Warn = 1, Deny = 2, Forbid = 3 }
$enum: Applicability : u8 { MachineApplicable = 0, MaybeIncorrect = 1, HasPlaceholders = 2, Unspecified = 3 }   # exactly the registry's four values
$enum: FixClass : u8 { None = 0, Safe = 1, Unsafe = 2 }        # Safe == MachineApplicable, Unsafe == MaybeIncorrect (the ruff words, kept for the CLI help text)

$struct: RuleMeta {
    str rule_id;                     # "NAME-L01"
    str lint_name;                   # "non_snake_case"
    str tag;                         # "L_NON_SNAKE_CASE"
    str group;                       # one of the nine registry groups or a proposed one (Section 4.1)
    Level default_level;
    RuleScope scope;                 # the cheapest information tier that suffices
    Applicability best_fix;          # the weakest class this rule ever emits; Unspecified when it never fixes
    str summary;                     # one line, lowercase first word, no period
    str explanation;                 # text of `vetra lint --explain=<rule>`
    Option[str] since_edition;       # "2026"
    bool preview;                    # preview rules are off unless `lint.preview: true`; they never fail CI by default
}

$trait: Rule {
    $fn:"meta"() -> &RuleMeta;
    $fn:"node_kinds"() -> $list[u16];                                 # visit only these kinds (empty = whole-file entry point)
    $fn:"check_node"(&mut LintContext cx, SyntaxNode n) -> void;      # emits via cx.report(..)
    $fn:"check_file"(&mut LintContext cx) -> void;                    # Token/Syntax rules that need a whole-file pass
    $fn:"check_project"(&mut ProjectContext cx) -> void;              # Project-scope rules only
}

$class: "LintContext" {
    $fn:"file"() -> &SourceFile;
    $fn:"tree"() -> &SyntaxTree;
    $fn:"sema"() -> Option[&Sema];                                    # None for Token/Syntax scope runs
    $fn:"level_of"(&RuleMeta r, SyntaxNode at) -> Level;               # resolves attributes, config, CLI (Section 3.3)
    $fn:"report"(&RuleMeta r, Span primary, str message) -> DiagnosticBuilder;   # builder adds labels, notes, help, fixes
}
```

The five scopes are the main performance lever and the main difference to the surveyed linters: `ruff` is fast because most of its rules need only tokens or one file's AST; `pylint` can resolve attributes across files because it builds a project-wide model, and pays for it. Vetra runs a rule at the **cheapest tier that suffices**, and a run that selects only `Token`/`Syntax` rules never loads name resolution:

| Scope | Needs | Runs | Cost model |
| :-: | :--- | :--- | :--- |
| `Token` | token stream and trivia | per file, parallel | one linear pass |
| `Syntax` | CST | per file, parallel | one walk, all rules fused (each node visited once, rules dispatch on `node_kinds`) |
| `Names` | single-file resolution result | per file, parallel | resolution of that module only |
| `Types` | types of that module (`typeck` query) | per file, after its dependencies' signatures | reuses the compile cache |
| `Project` | whole-workspace graphs | once, after all per-file rules | graph build + algorithms (Sections 8 to 10) |

## 3.2 Run structure

```vetra
$struct: LintOptions {
    $list[str] paths;                     # empty = the workspace
    RuleSelection selection;              # which rules are active (Section 11.2)
    bool fix;                             # apply Safe fixes
    bool fix_unsafe;                      # also MaybeIncorrect (`--fix=all`)
    bool allow_dirty;                     # `--allow-dirty` (default false: ERR_CLI_DIRTY_TREE_REFUSED)
    Option[str] baseline_file;
    Level cap_dependency_lints;           # `--cap-lints`, default Warn for registry packages, Deny for the workspace's own packages
    u32 jobs;                             # 0 = one routine per core
    bool use_cache;
    bool preview;
}

$struct: LintSummary {
    u32 files_checked; u32 files_from_cache;
    u32 errors; u32 warnings; u32 fixed; u32 baselined; u32 suppressed;
    u64 elapsed_ns;
    $list[Diagnostic] diagnostics;         # deterministic order: (path, start, rule_id)
}

$class: "LintRun" {
    $fn:"run"(LintOptions opts) -> $handle[Result[LintSummary, LintError]];
    $fn:"run_on_text"(str path, str text, &RuleSelection sel) -> LintSummary;       # COMPUTE: editor and test entry point, no disk
    $fn:"list_rules"(&RuleSelection sel) -> $list[RuleMeta];                         # `--list-rules`
    $fn:"explain"(str rule_or_tag) -> Result[str, LintError];                        # `--explain`
}
```

Determinism: diagnostics are sorted by `(path, byte_start, rule_id)`; two runs on the same tree, configuration and tool version produce identical bytes in every output format. Parallelism never changes order (results are merged by a stable key).

## 3.3 Level resolution

For one rule at one node, the **effective level** is computed in this order (first match wins; this restates the registry rules in one algorithm and adds only the config layers):

1. a `forbid` anywhere in the chain (attribute outermost scope, manifest `$lints`, config, CLI) fixes the level; an attempt to lower it in an inner scope is a compile-time error (numeric code pending in the registry, R2-A3-16) and an attempt via `--allow` is `ERR_LINT_FORBID_OVERRIDE`;
2. the innermost attribute on an enclosing item: `@warn.allow(rule)`, `@warn.expect(rule)`, `@error.deny(rule)`;
3. the line-level directive of Section 3.4 (proposed);
4. command line: `--allow/--warn/--deny/--forbid=<rule|group|warnings>`;
5. `lint.overrides` entries whose `paths` match the file (Section 11.3);
6. manifest `$lints` and `lint.level.<rule>` of the project `.vetra/config.yml`, then the user `config.yml` (the standard layering of the CLI document Section 6.2);
7. the group default, then the rule's `default_level`.

`--cap-lints=<level>` clamps lints **emitted for dependency code**; it never lowers a workspace lint. `warnings` is the pseudo-group of every lint at `warn`; `--deny-warnings` equals `--deny=warnings`.

## 3.4 Suppression and baselines

| Mechanism | Scope | Stale check | Status |
| :--- | :--- | :--- | :--- |
| `@warn.allow(rule)` | module, item | never (as defined by the registry) | **existing** |
| `@warn.expect(rule)` | module, item | warns `unfulfilled_lint_expectation` when the rule did **not** fire | **existing** (itself PENDING R2-A3-16) |
| `# lint: allow(rule) reason: <text>` | the statement on the same line, or the next statement when alone on a line | `unused_suppression` fires when it matched nothing; `reason:` is mandatory for `deny`-level rules | **proposed**, R13-LINT-04 (attributes cannot target a single expression) |
| baseline file | whole project | entries that no longer match are reported by `--prune-baseline` | **proposed**, R13-LINT-05 |

**Baselines** (pyright `--baseline`, golangci-lint `new-from-rev`, SARIF `baselineState`): `vetra lint --write-baseline=<file>` records every current diagnostic as a `BaselineEntry`; later runs treat matching diagnostics as `baselined` (not reported, not failing) and report everything else. The fingerprint is **not** line-based, so it survives unrelated edits:

```vetra
$struct: BaselineEntry {
    str rule_id;
    str item_path;                  # enclosing item: "package::module::type::method"
    u64 message_hash;               # hash of the normalised message (numbers and spans stripped)
    u64 context_hash;               # hash of the primary token and its two neighbours on each side
    u32 count;                      # how many identical diagnostics in the same item are tolerated
}
$fn:"fingerprint"(&Diagnostic d, &SyntaxTree t) -> str;     # the value stored in Diagnostic.fingerprint and SARIF partialFingerprints
```

A baselined count that is exceeded (a *new* occurrence in the same item) is reported. The baseline is a plain text file committed to the repository; its format is JSON with sorted keys so diffs review well.

---

# 4. RULE CATALOG

## 4.1 Groups

The nine groups of the registry are used unchanged. Three groups are **proposed** (R13-LINT-01) because the surveyed ecosystems show recurring, separately-gated families that do not fit the nine:

| Group | Status | Contents | Default level |
| :--- | :--- | :--- | :--- |
| `correctness`, `style`, `perf`, `suspicious`, `pedantic`, `unsafe`, `deprecated`, `future_incompat`, `docs` | existing | see the registry | as registered |
| `naming` | existing (sub-group, naming document) | `NAME-L01`..`NAME-L13` | `warn` |
| `dead_code` | proposed | cross-file and intra-file unused items, commented-out code, zombie packages | `warn` |
| `architecture` | proposed | import contracts, layers, package cycles | `deny` for contracts the project declares (a declared contract that is violated is a project policy failure) |
| `complexity` | proposed | cyclomatic/cognitive complexity, length, nesting, arity | `allow` (opt in per project; the thresholds are configuration) |

## 4.2 Reused rules (index, no new definitions)

| Id | Lint name | Group | Source |
| :-: | :--- | :--- | :--- |
| `NAME-L01`..`NAME-L13` | `non_snake_case`, `non_upper_case_globals`, `non_snake_case_types`, `non_snake_case_variants`, `non_snake_case_type_params`, `acronym_run`, `trailing_underscore_misuse`, `identifier_length`, `shadows_builtin`, `confusable_case`, `foreign_name_unmapped`, `generated_code_naming`, `non_snake_case_file` | naming / pedantic / suspicious | [`../../conventions/naming-and-identifiers.md`](../../conventions/naming-and-identifiers.md) Section 10.3 |
| (names only; ids assigned in 4.3) | `unused_must_use`, `unreachable_code`, `overlapping_patterns`, `invalid_cast`, `mutable_transmute`, `float_equality`, `unsafe_pointer_cast`, `unsafe_block_without_comment`, `missing_docs`, `broken_intra_doc_link`, `unfulfilled_lint_expectation` | as registered | the registry Section 3.5 |
| (names only; ids assigned in 4.3) | `L_UNREACHABLE_ARM`, `L_UNREACHABLE_CODE`, `L_SWITCH_NO_DEFAULT`, `L_SPIN_WAIT`, `L_SHADOW_LOOP_VAR`, `L_ALWAYS_TRUE_COND`, `W_LEAK` | correctness / suspicious / perf | the control-flow and collections conventions |
| `E0811`, `E0812`, `E0813`, `E0814`, `E4001`, `E0382`, `ERR_MOD_501`, `WARN_MOD_401`, `ERR_MOD_003` | compile-time **audits of `vetra check`**, not lints: they have no level and cannot be allowed | errors | VDK 9 Section 2 |

## 4.3 Control flow, unused names, correctness (families `FLOW`, `UNUSED`, `BUG`)

Conventions of the tables: **Fix** is the weakest applicability emitted (`MA` = `machine_applicable`, `MI` = `maybe_incorrect`, `-` none); **Scope** is the `RuleScope`; names marked `*` are assigned by this document for lints the CLI document already describes in prose (R13-LINT-02).

| Id | Lint name | Group | Default | Scope | Condition | Fix |
| :-: | :--- | :--- | :-: | :-: | :--- | :-: |
| `FLOW-L01` | `unreachable_code` | correctness | deny | Syntax | statement after `$ret`, `$break`, `$continue`, `$panic`, or after a call returning never | MA delete |
| `FLOW-L02` | `unreachable_arm` | correctness | deny | Types | a `$match`/`$switch` arm after full coverage (`else:`/`_ =>` after exhaustive variants) | MA delete |
| `FLOW-L03` | `overlapping_patterns` | correctness | deny | Types | a pattern fully covered by earlier arms | MI delete |
| `FLOW-L04` | `switch_no_default` | pedantic | allow | Syntax | `$switch` statement over an integer with no `else:` | - |
| `FLOW-L05` | `non_exhaustive_switch`* | correctness | deny | Types | `$match` over an `$enum`, `Result`, `Option` that misses variants without `$default`/`else` | MI add arms with `$panic`-free `todo` placeholder (`HasPlaceholders`) |
| `FLOW-L06` | `spin_wait` | suspicious | warn | Syntax | `while (!flag.load(Acquire)) { }` in user code | MI replace by `await flag.wait()` |
| `FLOW-L07` | `shadow_loop_var` | suspicious | warn | Names | a binding in a loop body or a nested loop with the label/variable name of an enclosing loop | MI rename |
| `FLOW-L08` | `always_true_cond` | suspicious | warn | Types | a condition that is a constant, or compares a value with itself | - |
| `FLOW-L09` | `unreachable_state`* | correctness | warn | Project | a `$stmac` state `$struct: $state_*` with no inbound transition (the compiler also does not emit it) | MI delete state |
| `FLOW-L10` | `yield_outside_routine`* | correctness | deny | Names | `$yield` inside a function that is not a routine | - |
| `FLOW-L11` | `par_for_mut_capture`* | correctness | deny | Types | `$par_for` body capturing a `&mut` | - |
| `FLOW-L12` | `select_without_exit`* | suspicious | warn | Syntax | `$select` in a `$nano_routine` with no `$default` and no `$timeout` arm (blocks forever) | MI add `$timeout` placeholder |
| `FLOW-L13` | `irrefutable_if_let`* | style | warn | Types | `if let` whose pattern cannot fail | MA rewrite as a binding |
| `FLOW-L14` | `missing_tier_hint`* | pedantic | allow | Types | a `$var`/`$buf`/`$arr` large enough to matter (threshold configurable) with no `$vmem` tier tag | HasPlaceholders |
| `UNUSED-L01` | `unused_variables` | style | warn | Names | binding never read (`_x` does **not** mean unused in Vetra: [`../../conventions/naming-and-identifiers.md`](../../conventions/naming-and-identifiers.md) Section 3) | MA when the initializer is pure, else MI |
| `UNUSED-L02` | `unused_imports` | style | warn | Names | an imported name never used in the module (an `$export` re-export counts as a use) | MA delete the binding (delete the statement when it was the last) |
| `UNUSED-L03` | `unused_assignments` | style | warn | Names | a value assigned and overwritten or dropped before any read | MI delete |
| `UNUSED-L04` | `unused_parameters` | pedantic | allow | Names | a parameter never read (not for trait-impl methods whose signature is fixed) | - |
| `UNUSED-L05` | `unused_labels` | style | warn | Syntax | a loop label no `$break`/`$continue` names | MA delete |
| `UNUSED-L06` | `unused_must_use` | correctness | deny | Types | a `@must_use` value (`Result`, `Option`, handles) discarded | MI bind to `_`-named discard |
| `UNUSED-L07` | `unfulfilled_lint_expectation` | suspicious | warn | Names | `@warn.expect(x)` and `x` did not fire | MA delete the attribute |
| `UNUSED-L08` | `unused_suppression`* | suspicious | warn | Syntax | a `# lint: allow(..)` directive that matched nothing, or a baseline entry that matches nothing | MA delete |
| `BUG-L01` | `redefined_binding` | suspicious | warn | Names | a name bound twice in a scope with the first binding never read (pyflakes F811 class) | - |
| `BUG-L02` | `duplicate_map_key` | correctness | deny | Syntax | the same literal key twice in a `$dict` literal | MI delete the earlier |
| `BUG-L03` | `duplicate_enum_value` | correctness | deny | Syntax | two variants of one `$enum` with equal explicit discriminant | - |
| `BUG-L04` | `self_assignment` | suspicious | warn | Syntax | `x <- x` | MA delete |
| `BUG-L05` | `identical_branches` | suspicious | warn | Syntax | `$if`/`else` with equal bodies, or `$match` arms with equal bodies and distinct patterns | MI merge |
| `BUG-L06` | `identical_operands` | suspicious | warn | Syntax | `a == a`, `a - a`, `a && a` on pure operands | - |
| `BUG-L07` | `float_equality` | suspicious | warn | Types | `==` between floats (use `===` or a tolerance); `@warn.expect(float_equality)` documents exact-zero tests | MI replace with `===` |
| `BUG-L08` | `closure_captures_loop_var` | suspicious | warn | Types | a `$lambda`/spawned `$routine` captures a loop variable by reference and outlives the iteration (bugbear B023 class) | MI capture by value |
| `BUG-L09` | `swallowed_error` | suspicious | warn | Types | `$try` with an empty handler, or a `Result` matched to `Err(_) => {}` | - |
| `BUG-L10` | `defer_in_loop` | suspicious | warn | Syntax | `$defer` inside a loop body (resource held until the function ends) | - |
| `BUG-L11` | `lock_held_across_await` | suspicious | warn | Types | a lock guard live across an `await`/`$yield` | - |

## 4.4 Security, performance, docs (families `SAFE`, `PERF`, `DOC`)

Parity target: the bandit and perflint classes of rules, kept small and precise (no rule fires on a test-profile item unless it says so).

| Id | Lint name | Group | Default | Scope | Condition | Fix |
| :-: | :--- | :--- | :-: | :-: | :--- | :-: |
| `SAFE-L01` | `unsafe_pointer_cast` | unsafe | warn (`deny` in `$realtime`) | Types | registry rule | - |
| `SAFE-L02` | `unsafe_block_without_comment` | unsafe | warn | Syntax | an `$unsafe` block with no preceding `# safety:` comment | HasPlaceholders |
| `SAFE-L03` | `hardcoded_secret` | unsafe | warn | Syntax | a string literal assigned to a name matching `lint.secret_name_regex` (default `(?i)(password|secret|token|api_key|private_key)`) with entropy over the threshold | - |
| `SAFE-L04` | `weak_hash_algorithm` | unsafe | warn | Names | use of MD5 or SHA-1 of `$std::hash`/`$std::crypto` outside a `# compat:` context or the test profile | - |
| `SAFE-L05` | `dynamic_eval_non_literal` | unsafe | warn | Types | `$inptreval`/`$inptrexec` with an argument that is not a compile-time constant | - |
| `SAFE-L06` | `shell_with_dynamic_input` | unsafe | warn | Types | process spawn through a shell with a non-literal command | - |
| `SAFE-L07` | `tls_verify_disabled` | unsafe | deny | Types | certificate verification switched off in a non-test target | - |
| `PERF-L01` | `needless_copy` | perf | warn | Types | a copy of a value that is moved or borrowed afterwards | MI |
| `PERF-L02` | `redundant_clone` | perf | warn | Types | `.clone()` whose source is dead afterwards | MA |
| `PERF-L03` | `alloc_in_loop` | perf | warn | Types | an allocation whose size is loop-invariant inside a hot loop | MI hoist |
| `PERF-L04` | `string_concat_in_loop` | perf | warn | Types | repeated `+` on a growing string inside a loop | MI use a builder |
| `PERF-L05` | `list_without_capacity` | perf | warn | Types | a list pushed to in a loop with a statically known bound and created without capacity | MI |
| `DOC-L01` | `missing_docs` | docs | warn | Syntax | an exported item without a docstring | HasPlaceholders |
| `DOC-L02` | `broken_intra_doc_link` | docs | warn | Names | a doc link to a name that does not resolve | - |
| `DOC-L03` | `typo_identifier` | pedantic | allow | Token | an identifier or comment word listed in the built-in misspelling table (not a general spell checker; `recieve` -> `receive`) | MI rename across references |

## 4.5 Complexity, dead code, imports, architecture (families `CPLX`, `DEAD`, `IMPORT`, `ARCH`)

| Id | Lint name | Group | Default | Scope | Condition | Fix |
| :-: | :--- | :--- | :-: | :-: | :--- | :-: |
| `CPLX-L01` | `cyclomatic_complexity` | complexity | allow | Syntax | McCabe number over `lint.thresholds.cyclomatic` (default `15`) | - |
| `CPLX-L02` | `cognitive_complexity` | complexity | allow | Syntax | nesting-weighted score over `lint.thresholds.cognitive` (default `25`) | - |
| `CPLX-L03` | `too_many_arguments` | pedantic | allow | Syntax | more than `lint.thresholds.arguments` parameters (default `7`; `6` for compiler part files, as `style-params`) | - |
| `CPLX-L04` | `function_length` | complexity | allow | Syntax | more than `lint.thresholds.function_lines` (default `150`; `120` for compiler part files, as `style-fnlines`) | - |
| `CPLX-L05` | `nesting_depth` | complexity | allow | Syntax | blocks nested deeper than `lint.thresholds.nesting` (default `5`) | - |
| `CPLX-L06` | `file_length` | complexity | allow | Token | more than `lint.thresholds.file_lines` lines (default `2000`) | - |
| `DEAD-L01` | `unused_function` | dead_code | warn | Project | Section 9 | MI delete (cascade) |
| `DEAD-L02` | `unused_type` | dead_code | warn | Project | struct, class, enum, trait, alias never referenced | MI delete |
| `DEAD-L03` | `unused_constant` | dead_code | warn | Project | `$const`, `$static`, `$buf` never read | MI delete |
| `DEAD-L04` | `unused_field` | dead_code | warn | Project | a private field never read (written-only fields reported with the note "write-only") | MI delete |
| `DEAD-L05` | `unused_variant` | dead_code | warn | Project | an `$enum` variant never constructed nor matched (not for registry `ERR_*` variants: exempt, they are catalogued API) | MI delete |
| `DEAD-L06` | `unused_export` | dead_code | allow | Project | an `$export` entry of a **binary-only** package that nothing imports | MI delete the export entry |
| `DEAD-L07` | `unused_state`* | dead_code | warn | Project | `$stmac` state never entered | see `FLOW-L09` (the same finding, project-wide wording) |
| `DEAD-L08` | `commented_out_code` | dead_code | warn | Token | Section 9.7 | MI delete (never MA: a comment may be an intentional sketch) |
| `DEAD-L09` | `used_only_in_tests` | dead_code | allow | Project | an item reachable only from `$test`/`$bench`/`$fuzz`/`$kat`/`$verify` code | - |
| `DEAD-L10` | `unused_feature` | dead_code | warn | Project | a manifest `$features` entry no `@cfg(feature = ..)` or dependency forward references | MI delete |
| `DEP-L01` | `unused_dependency` | dead_code | warn | Project | Section 10 | MI delete the manifest entry |
| `DEP-L02` | `missing_dependency` | correctness | deny | Project | a package imported by source but not declared (normally already a resolution error; reported here for workspace tooling that resolves loosely) | MA add entry |
| `DEP-L03` | `transitive_dependency` | dead_code | warn | Project | imported directly but declared only by another dependency (only meaningful while the resolver permits it: R13-LINT-09) | MA add entry |
| `DEP-L04` | `misplaced_dependency` | style | warn | Project | a `$dependencies` entry used only by tests/benches/examples, or a `$dev_dependencies` entry used by `$lib`/`$bin` | MA move |
| `DEP-L05` | `duplicate_dependency_versions` | suspicious | allow | Project | two majors of one package in the resolved graph | - |
| `IMPORT-L01` | `wildcard_import` | pedantic | allow | Names | `get .` wildcard ingestion in library code | MI expand to the used names |
| `IMPORT-L02` | `duplicate_import` | style | warn | Names | the same name imported twice | MA delete |
| `IMPORT-L03` | `import_shadows_local` | suspicious | warn | Names | an import alias that a local binding shadows | - |
| `ARCH-L01` | `layer_violation` | architecture | deny | Project | Section 8.3 | - |
| `ARCH-L02` | `forbidden_import` | architecture | deny | Project | Section 8.3 | - |
| `ARCH-L03` | `independence_violation` | architecture | deny | Project | Section 8.3 | - |
| `ARCH-L04` | `acyclic_violation` | architecture | deny | Project | a cycle among the members of a declared acyclic set (including cycles that only exist through `$lazy`/`$dynamic` edges, which the compiler's `ERR_MOD_003` does not see) | - |
| `ARCH-L05` | `unlayered_module` | architecture | warn | Project | a module of an `exhaustive` layered container that is in no layer | - |

Import **sorting** is not a lint: the formatter sorts `$import`/`$export` entries (Section 6), so no `isort`-class rules exist and `--fix` and `fmt` cannot disagree. The same principle removes the pycodestyle line-and-whitespace rules (`E501`, `W291`, ...) from the catalog: whatever the canonical form decides is the formatter's business, not a lint's.

---

# 5. THE AUTOFIX ENGINE

## 5.1 Model

A `Fix` is a titled set of `TextEdit`s on one or more files, with the registry's applicability. This is `FixItSuggestion` of the diagnostic model plus a title:

```vetra
$struct: Fix {
    str title;                           # "remove unused import `x`"
    Applicability applicability;
    $list[TextEdit] edits;
    $list[str] required_rules;           # fixes that only make sense together (cascade)
    bool changes_semantics_note;         # true when MaybeIncorrect because meaning may change; shown in the CLI
}
```

| Applicability | Applied by | CLI |
| :--- | :--- | :--- |
| `MachineApplicable` | `--fix` | on by default with `--fix` |
| `MaybeIncorrect` | `--fix=all` (also `--fix --unsafe`) | never silently |
| `HasPlaceholders` | never | shown as a hint with `<type>`-style holes |
| `Unspecified` | never | shown only |

## 5.2 Application algorithm

1. Collect fixes from the diagnostics of one pass; discard those below the selected applicability.
2. **Conflict resolution**: order by `(path, start)`; a fix whose edits overlap an already accepted fix is deferred, not dropped (reported as a conflict only if it is still conflicting after the loop ends); two identical edits are merged.
3. Apply edits **from the end of the file to the start** so earlier offsets stay valid; the applied file text is the result.
4. **Verify**: re-lex and re-parse. If the file now has error nodes that it did not have before, or if the lexical token stream changed outside the edited spans, the fix set for that file is **rolled back** and reported as `ERR_LINT_FIX_BREAKS_PARSE` naming the rule that produced the first offending edit (binary search over the accepted fixes finds it).
5. Re-run the rules; loop until no fix applies or `max_passes` (default `10`) is reached (`ERR_LINT_FIX_NOT_CONVERGED` when still changing). Convergence is what makes cascades (an import that becomes unused after a function is removed) work.
6. Optionally verify with the compiler (`--fix-verify`, default on for `MaybeIncorrect`): run `vetra check` on the changed files; any new error rolls the file back.

## 5.3 Dirty tree and write protocol

`--fix` refuses a working tree with uncommitted changes in the target files unless `--allow-dirty` (`ERR_CLI_DIRTY_TREE_REFUSED`, `E1-923000011`, exit `2`), exactly as `vetra check --fix` and `vetra fmt` do. Files are written through a temp file in the same directory plus an atomic rename; a crash leaves either the old or the new text, never a mixture. `--diff` prints the unified diff and writes nothing.

## 5.4 Fix quality rules

- A fix never changes text outside its stated span except through the trivia rule of Section 2.3.
- A fix output must already be in canonical form for the lines it touches (it is produced from the CST and printed by the formatter's fragment printer), so `fmt --check` after `lint --fix` is clean.
- Deleting an item also deletes the docstring, attributes and the own-line comment block **immediately above it with no blank line between**; a blank line ends the block.

---

# 6. THE FORMATTER (`$std::lint::format`)

## 6.1 What the CLI already fixes

`vetra fmt` is specified by the CLI documents ([`../../cli/vetra-cli-architecture-and-commands.md`](../../cli/vetra-cli-architecture-and-commands.md) Section 3.3, [`../../platform/vdk/9-documentation-formatting-and-lint-tools.md`](../../platform/vdk/9-documentation-formatting-and-lint-tools.md) Section 3): canonical `$xxx` style with 4-space indent (`fmt.indent` must stay `4` for the canonical `$release` gate), semicolon and brace alignment, sorted `$import`/`$export` entries; idempotent (`fmt(fmt(x)) == fmt(x)`); `#` and `/? ?/` comments never reflowed; docstring bodies byte-identical; text inside `f"..."` braces untouched except white space around the expression; braces mandatory for all statement bodies (the formatter inserts them); deprecated spellings rewritten; `--check` exits `9` on a change (`1` if a file does not parse). The library below is the engine behind exactly those rules; **the style rules beyond that table are not collected in one convention document** (PENDING R6-VDK-17), so this section specifies the *mechanism* and lists only the open style parameters.

## 6.2 API

```vetra
$struct: FormatOptions {
    u8 indent;                       # 4; any other value makes the result non-canonical (reported)
    u32 max_width;                   # PENDING R13-LINT-06: proposed default 100; not fixed by any convention today
    str identity;                    # the fmt_ident to use; "" = the newest installed
    bool check_only;
    Option[Span] range;              # range formatting: the smallest enclosing statements are formatted, nothing else changes
}

$struct: FormatResult { str text; bool changed; str fmt_ident; $list[Diagnostic] diagnostics; }

$class: "Formatter" {
    $fn:"format"(&SourceFile f, FormatOptions o) -> Result[FormatResult, LintError];   # COMPUTE; ERR_LINT_FORMAT_PARSE_FAILED for an unparsable file
    $fn:"format_fragment"(&SyntaxTree t, SyntaxNode n, u32 indent_level) -> str;       # used by the autofix engine for edited nodes
    $fn:"identities"() -> $list[str];                                                  # installed frozen identities
    $fn:"self_check"(&SourceFile f, FormatOptions o) -> Result[void, LintError];       # idempotence + lossless-token check, used in CI and in debug builds
}
```

## 6.3 Algorithm

1. Parse into the CST (tolerant mode refuses: formatting a file with error nodes is `ERR_LINT_FORMAT_PARSE_FAILED`, never a best guess).
2. Build a **document tree** (Wadler/Lindig pretty-printer algebra: `text`, `line`, `softline`, `group`, `indent`, `fill`) from the CST. Comments and docstrings are `verbatim` atoms: attached to their token by the trivia rule of Section 2.3, never reflowed.
3. Lay out with the greedy fits-or-break rule of the algebra against `max_width`.
4. **Safety checks** before returning: (a) the sequence of non-trivia tokens is unchanged except for the documented rewrites (inserted braces and semicolons, rewritten deprecated spellings, sorted import entries); (b) every comment and docstring byte appears exactly once, in the same relative order; (c) `format(output) == output`. A failed check is `ERR_LINT_FORMAT_NOT_IDEMPOTENT` or `ERR_LINT_FORMAT_LOSSY` and the original text is returned untouched.

Directive proposal (R13-LINT-07): `# fmt: off` ... `# fmt: on` regions are copied verbatim (black/rustfmt `skip` parity). Because DCVBF round-trip level 1 (`canonical`) is defined as `fmt(original)`, a file with `fmt: off` regions is formatted by the same rule and the verbatim regions are part of `fmt(original)`; the recovery layout delta stays correct.

## 6.4 Relation to `fmt_ident` (R10-DCV-02)

The recoverable-bytecode set can claim the round-trip levels `canonical` and `byte_identical` only if the canonical formatter is a **frozen, versioned function**: back-conversion recomputes `fmt(source_text)` and compares hashes ([`../../platform/dcvbf/4-round-trip-fidelity-levels.md`](../../platform/dcvbf/4-round-trip-fidelity-levels.md)). The identity itself, its value grammar and its conformance suite are **owned by the DCVBF set** (PENDING R10-DCV-02, CLI id R9-CLI-17). This library does not decide them; it fixes the *library-side obligations* so that whichever identity is chosen can be honoured:

| Obligation | Rule |
| :--- | :--- |
| frozen output | an identity names output rules that **never change**; a change of any layout rule is a new identity, never a patch |
| multiple identities installed | `Formatter.identities()` lists them; `vetra fmt --ident=<fmt_ident>` selects; an unknown identity is the existing `ERR_DCV_FORMATTER_MISMATCH` (exit `1`), not a new code here |
| conformance suite | per identity: a corpus with expected outputs, a differential test between identities that shows exactly which rules differ, idempotence and lossless-token properties over the whole corpus |
| identity in outputs | `FormatResult.fmt_ident` and the key `fmt_ident` in every `--json` record (CLI id R9-CLI-17) |
| options that affect output | every option that changes bytes (`max_width`, preview rules) is part of the identity; `indent` is fixed at `4` in every canonical identity |
| no upgrade on read | decompilation (`vetra dcvbf`) uses the identity recorded in the module, never "the newest" |

A proposal for the identity value (not a decision, to be confirmed by the DCVBF owner): `<name>-<spec_rev>-<rules_hash8>` where `rules_hash8` is the first 8 hex digits of BLAKE3 over the canonical text of the style table of the identity (R13-LINT-08).

## 6.5 Open style parameters

| Parameter | State |
| :--- | :--- |
| `max_width` | not defined by any convention (proposal 100): R13-LINT-06 |
| trailing commas in multi-line lists | not defined: proposal "always when broken" (stable diffs) |
| operator break position | not defined: proposal "before the operator" for `\|>` pipelines, "after" otherwise |
| blank lines between items | proposal: one between functions, two between top-level groups, none inside `$import:` blocks |
| `$import`/`$export` sort key | defined as "sorted"; the exact collation (byte order of the path) is to be fixed in the same document |
| comment alignment of trailing `#` | not reflowed (normative); alignment of consecutive trailing comments is an open style choice |

---

# 7. TYPE-CHECK SESSIONS (`$std::lint::check`)

## 7.1 What this is and is not

Vetra's type checker **is** the compiler's `typeck`/`borrowck` queries; there is no separate "type-checker tool" and no mode ladder like pyright's `off/basic/standard/strict` or mypy's `--strict`: types are always checked, and strictness is expressed through lint groups and the two `vetra check` flags `--strict-phase0` and `--strict-stmac`. What the library adds is a **session API** for long-lived tools:

```vetra
$struct: CheckOptions { bool strict_phase_zero; bool strict_stmac; u32 max_errors; bool include_lint_scope_types; }

$struct: CheckStats { u32 files_total; u32 files_rechecked; u32 functions_rechecked; u64 elapsed_ns; u32 cache_hits; u32 cache_misses; }

$class: "CheckSession" {
    $fn:"open"(&ProjectSnapshot p, CheckOptions o) -> $handle[Result[CheckSession, LintError]];
    $fn:"update_file"(str path, str text, u32 version) -> CheckStats;                    # COMPUTE for an open document: invalidates exactly the changed function bodies (Section 7.2)
    $fn:"close_file"(str path) -> void;                                                    # falls back to the on-disk text
    $fn:"diagnostics"(str path) -> $list[Diagnostic];                                      # cached; computed lazily for the requested file first
    $fn:"check_all"() -> $handle[Result[CheckStats, LintError]];                           # ASYNC: every module, per-function parallelism
    $fn:"type_at"(str path, u32 byte_offset) -> Option[TypeInfo];                          # hover
    $fn:"explain_type"(str path, Span s) -> str;                                           # how the type was inferred (the unification trail), for `--explain-type`
    $fn:"definition"(str path, u32 byte_offset) -> Option[Span];
    $fn:"references"(str path, u32 byte_offset) -> $list[Span];
    $fn:"snapshot"() -> CheckSnapshot;                                                     # immutable view for concurrent readers
}
```

## 7.2 Incrementality and caching

The granularity is the compiler's (VDK 3 Section 9): the type check of a **function body** depends on its own text and the **signatures** of what it calls. Editing a body re-checks that function only; editing a signature re-checks its callers' type checks; generic functions are checked per instantiation only when instantiated (their declaration is checked once against its bounds).

| Item | Rule |
| :--- | :--- |
| key | `typeck(def_id, body_hash, signature_hashes_of_callees, edition, profile_hash)` |
| store | the local content-addressed store of the compiler (`target/.cache/`, ECC protected); a lint run and a compile run **share** entries |
| session memory | an LRU of module snapshots bounded by `check.max_memory` (default `512 MiB`); eviction never drops an open document |
| invariant | a cold and a warm session return **identical** diagnostics (the cache never changes results; the same invariant the compiler states for artifacts) |
| corruption | a failed digest is a miss (`ERR_COMP_CACHE_CORRUPT` logged at warning level), then recomputed |
| no cascades | functions whose declaration has error nodes are skipped, and uses of a symbol whose declaration failed are not reported (the compiler's recovery rule) |

## 7.3 Diagnostics and baselines for the type checker

Diagnostics are `Diagnostic` values with registry codes (`E0382` use after move, `E0502`, `E1042` implicit narrowing, `E3800..E3819` generics, ...): the checker defines **no new code**. For gradual adoption of stricter settings in a large tree, `CheckSession` honours the same baseline file as the linter (Section 3.4): errors recorded in the baseline are reported as `baselined`. Baselining *compile errors* is only allowed for diagnostics the project sets to `deny` through lints; **a hard compile error can never be baselined** (a baselined error would make the build output differ from the source). This is the one deliberate departure from pyright's baseline, which also covers errors.

## 7.4 Suggestions

`CheckSession.suggest_annotations(path) -> $list[Fix]` proposes explicit type tags on bindings whose type is inferred from a **complex** initializer, using `HasPlaceholders` or `MaybeIncorrect` applicability (never silent). It parallels `pyrefly infer` and `monkeytype`-style tools but works from the static inference result; it is optional and lives behind the `suggest` feature.

---

# 8. IMPORT ARCHITECTURE (`$std::lint::arch`)

## 8.1 The import graph

```vetra
$enum: EdgeKind : u8 { Static = 0, Lazy = 1, Dynamic = 2, Conditional = 3, TypeOnly = 4 }

$struct: ImportEdge {
    str from_module;                 # "pkg::dir::file"
    str to_module;
    EdgeKind kind;                   # `$import:`/`at ... get` = Static; `$lazy` = Lazy; `$dynamic` = Dynamic (target may be a pattern); `$if`-gated = Conditional
    Span site;                       # the import statement
    bool reexported;                 # appears in the importer's `$export`
}

$class: "ImportGraph" {
    $fn:"build"(&ProjectSnapshot p) -> ImportGraph;                                    # from resolved import statements (never from text search)
    $fn:"modules"() -> $list[str];
    $fn:"edges_from"(str module, Option[$list[EdgeKind]] kinds) -> $list[ImportEdge];
    $fn:"sccs"(Option[$list[EdgeKind]] kinds) -> $list[$list[str]];                    # Tarjan, O(V+E)
    $fn:"shortest_chain"(str from, str to, Option[$list[EdgeKind]] kinds) -> Option[$list[ImportEdge]];   # BFS: the report "a -> b -> c"
    $fn:"reachable"(str from) -> $list[str];
    $fn:"package_graph"() -> ImportGraph;                                              # collapse modules to packages
}
```

The compiler already rejects *static* cycles between modules (`ERR_MOD_003`, with the shortest cycle and every module of the SCC, [`../../conventions/imports-and-exports.md`](../../conventions/imports-and-exports.md) Section 1.4). The architecture checker covers what that rule does not: cycles that exist **only through `$lazy`, `$dynamic` or `$if`-gated edges** (legal for the compiler, still a design smell), cycles between *packages or directories* (coarser than modules), and **declared policies** (layers, forbidden edges, independence).

## 8.2 Contracts

A contract is declared in configuration (Section 11) and checked on the graph. Four kinds, matching the surveyed import-linter set, plus one Vetra-specific:

| Kind | Meaning | Violation |
| :--- | :--- | :--- |
| `layers` | an ordered list of containers (highest first); a module may import from the same or lower layers only; optional `independent: true` per layer makes sibling modules of one layer unable to import each other; `exhaustive: true` requires every module of the container to belong to a layer | `layer_violation` with the shortest chain from the importing to the imported module (direct or indirect, as import-linter does) |
| `forbidden` | `source` modules must not import `forbidden` modules (direct, or indirect with `indirect: true`); `except_via` lists allowed intermediaries | `forbidden_import` |
| `independence` | the listed modules may not import each other, directly or indirectly | `independence_violation` |
| `acyclic` | no cycle among the members at the chosen granularity (`module`, `directory`, `package`) for the chosen `kinds` | `acyclic_violation` |
| `std_tier` (Vetra) | a package of std tier `core` may not import `devtools`, `backend`, `ml-dl`; the tier order follows the std domain layout of the scaffolding document | `layer_violation` (generated layers from the std layout) |

```vetra
$struct: Contract {
    str name;
    ContractKind kind;               # Layers | Forbidden | Independence | Acyclic | StdTier
    $list[str] containers;           # module path prefixes or globs
    $list[$list[str]] layers;        # Layers: each inner list is one layer
    $list[str] sources;              # Forbidden
    $list[str] forbidden;            # Forbidden
    bool indirect;
    $list[EdgeKind] kinds;           # default [Static]; add Lazy and Dynamic to be strict
    $list[IgnoredImport] ignore_imports;
    bool exhaustive;
}
$struct: IgnoredImport { str from_pattern; str to_pattern; str reason; Option[str] expires; }   # expires = "2027-03-01": after that date the ignore is itself a finding

$struct: ContractReport { str contract; bool kept; $list[Violation] violations; }
$struct: Violation { str from_module; str to_module; $list[ImportEdge] chain; Span primary_site; }

$class: "ArchChecker" {
    $fn:"check"(&ImportGraph g, &$list[Contract] contracts) -> $list[ContractReport];   # COMPUTE
    $fn:"validate"(&$list[Contract] contracts) -> Result[void, LintError];              # ERR_LINT_CONTRACT_INVALID: unknown container, layer listed twice, ...
}
```

## 8.3 Algorithms

- **layers**: for each import edge `a -> b` (or each reachable pair when indirect), a violation exists when `layer(a) < layer(b)` in the top-to-bottom order. Indirect checking runs one BFS per module of a lower layer over the subgraph of the container, which is `O(V*(V+E))` worst case and made practical by condensing SCCs first.
- **forbidden with `indirect`**: BFS from every source module, pruned at modules in `except_via`; the shortest chain found is reported (one per distinct `(from, to)` pair).
- **acyclic**: Tarjan on the graph collapsed to the chosen granularity; every SCC larger than one member (or a self edge) is reported with one shortest cycle inside it.
- **ignore_imports with `expires`**: past the date the entry is reported as a finding (`unused_suppression`, id `UNUSED-L08`) and ignored no longer.

Contracts are checked only when the project **declares** them (`lint.architecture.contracts`); with none declared, the architecture group is silent.

## 8.4 Output

Each violation is a `Diagnostic` whose primary span is the import statement of the *first edge* of the chain, with one secondary label per further edge (`imports ... here`), so editors can jump along the path.

---

# 9. DEAD-CODE DETECTION (`$std::lint::dead`)

## 9.1 Three scopes, three mechanisms

| Scope | Question | Mechanism | Rules |
| :--- | :--- | :--- | :--- |
| inside one function or file | an unused binding, import, label, assignment, an unreachable statement | name resolution of one module (`Names` tier) | `UNUSED-L01..L05`, `FLOW-L01` |
| across the workspace | a function, type, constant, field, variant, state, export that nothing references | item graph plus reachability from roots (this section) | `DEAD-L01..L07`, `L09`, `FLOW-L09` |
| across the manifest | a package or feature that nothing uses | imports against `registrar.pkg.yml` (Section 10) | `DEP-L01..L05`, `DEAD-L10` |

Runtime evidence (coverage) never *proves* dead code: it proves what ran in the runs that were observed. The library can **ingest** coverage and profile data as extra evidence (Section 9.6) but never deletes on it alone; the surveyed tooling's claim that coverage "proves which lines are never reached" is corrected in Section 19.

## 9.2 Item graph and roots

```vetra
$enum: ItemKind : u8 { Fn = 0, Struct = 1, Cls = 2, Enum = 3, Variant = 4, Field = 5, Const = 6, Trait = 7, TraitImpl = 8, Method = 9, StmacState = 10, Alias = 11, Decorator = 12, Import = 13, Export = 14, Feature = 15 }

$struct: Item { u32 id; ItemKind kind; str path; Span decl; Visibility visibility; $list[str] attributes; bool is_root; }

$struct: DeadFinding {
    u32 item_id;
    str lint_name;                   # unused_function, ...
    u8 confidence;                   # 0..100, Section 9.4
    $list[str] reasons;              # human-readable evidence, e.g. "name appears as a string literal at pkg::x line 41"
    $list[u32] cascade;              # items that become unused once this one is deleted (transitive)
    bool test_only;
}

$class: "DeadCodeAnalysis" {
    $fn:"build"(&ProjectSnapshot p, DeadOptions o) -> $handle[Result[DeadCodeAnalysis, LintError]];   # ASYNC: resolves every module, builds the graph
    $fn:"findings"(u8 min_confidence) -> $list[DeadFinding];
    $fn:"explain_alive"(u32 item_id) -> $list[Item];             # the shortest root-to-item path: "why is this considered used?"
    $fn:"make_allowlist"(u8 min_confidence) -> str;               # YAML for `lint.dead_code.keep`, Section 9.5
    $fn:"plan_deletion"(&$list[DeadFinding] chosen) -> DeletionPlan;
}

$struct: DeadOptions {
    ClosedWorld world;               # Library | Application | Auto
    $list[str] extra_roots;          # item paths
    bool all_features;               # analyse under the union of feature/target configurations (default true)
    Option[str] coverage_file;       # evidence only
}
$enum: ClosedWorld : u8 { Library = 0, Application = 1, Auto = 2 }
```

**Roots** (reachable by definition): the entry of every `$bin` target (`$main`); the `$export` surface of every `$lib` target when `world` is `Library` (a library's public API is used by someone else), but **not** for a binary-only package (`Application`), where an unreferenced export is `DEAD-L06`; test, bench, fuzz, kat and verify items in the test profile only (a function used only there is `used_only_in_tests`, never silently alive and never silently dead); items with `@used`, `@no_mangle`, `@link_name` or declared in `$extern` blocks (the foreign side may call them); `$drop` implementations of a reachable type; trait impls whose trait and self type are both reachable; `$stmac` start states and every state reachable by a transition edge; `$export` entries consumed by another workspace member; and `@cfg(...)` items, analysed in the union of configurations (an item is unused only if it is unused in **every** configuration of `all_features`).

## 9.3 Reachability

Mark-and-sweep over the item graph. Edges come from the **resolved** references of the semantic view (Section 2.7), so a call to `a::run` does not keep `b::run` alive. Additional edges: an `impl` item references its trait and type; a field access references the field; a struct literal references the type and every named field; an enum match arm references its variant; a `$@ D` decorator application references the decorator item; a `$stmac` transition references its target state; a generic instantiation references the generic definition. Unresolved names inside error nodes add no edges but **taint** their enclosing item (marked alive, reported as `analysis_incomplete`), so a half-edited file never produces deletion advice.

## 9.4 Confidence

Static analysis cannot see dynamic use. Instead of one boolean, every finding carries a confidence `0..100` computed from risk factors, in the manner of the surveyed vulture (`60..100`) but derived from facts rather than item kind alone:

| Confidence | Conditions (all must hold) |
| :-: | :--- |
| `100` | private or `$pub(pkg)` item; no inbound edge in any configuration; its name appears in no string literal of the package; the package contains no `$dynamic` import, no `$inptreval`/`$inptrexec` with a non-constant argument, no `$lang` foreign bridge and no reflection by name |
| `90` | as above, but the item is an unreferenced `$export` of an `Application` package (closed world) |
| `80` | the item's name occurs as a string literal somewhere in the package (possible lookup by name: registry keys, hook names, route names) |
| `70` | the package uses `$dynamic`/`$inptreval`/a foreign bridge with non-constant input, or the item has a decorator that is a registration pattern (the decorator body stores its argument in a table) |
| `60` | the item implements a trait method with callers outside the workspace, or is a variant/field of a type crossing a serialization boundary (`@derive(serialize)`-class attributes) |
| `<60` | never reported by default (`--min-confidence=0` lists them) |

The default threshold is `80`. **Deletion by `--fix` requires `100`** and `MaybeIncorrect` applicability (so `--fix=all`); lower confidence is advice only.

## 9.5 Entry-point awareness, allowlists, ignores

| Mechanism | Form | Notes |
| :--- | :--- | :--- |
| attribute | `@used` | the existing (PENDING) attribute of [`../../conventions/directives-and-build-profiles.md`](../../conventions/directives-and-build-profiles.md) Section 2.5: "retain this symbol"; also makes the item a root |
| lint attribute | `@warn.allow(unused_function)` on an item or module | silences without declaring it a root (its callees may still be reported) |
| allowlist | `lint.dead_code.keep` in config: item path globs (`pkg::handlers::*`), name regexes (`^on_`), attribute names (`$@ Route`), decorator names | generated by `vetra lint --make-allowlist` as **YAML data**, not a source file; every entry carries a `reason` and an optional `expires` |
| decorator patterns | `lint.dead_code.keep_decorated: ["$@ Route", "$@ Task"]` | any item carrying one of these decorators is a root |
| closed/open world | `lint.dead_code.world: library | application | auto` | `auto` = `Application` when the package has `$bin` targets and no `$lib` |
| test code | `lint.dead_code.tests: roots | exclude` | `roots` (default): test items are roots **and** reported `used_only_in_tests` for helpers they alone use |

## 9.6 Coverage and profile evidence (optional)

`DeadOptions.coverage_file` accepts a line/function coverage report or a `.vprof` profile. A finding with confidence `<100` whose item executed in the supplied run is **dropped** (evidence of use); a finding whose item did **not** run is annotated `not executed in the supplied run` but its confidence is **not raised** (absence of execution is not proof). This is the correct use of coverage the survey recommended incorrectly.

## 9.7 Commented-out code (`DEAD-L08`)

Token-level, in the manner of ruff `ERA001` and `eradicate`, but using the real lexer and the resilient parser instead of heuristics on text:

1. take each maximal run of consecutive `#` comment lines that are not docstrings and not a `# safety:`/`# lint:`/`# fmt:`/`# compat:` directive;
2. strip the leading `# ` (one space) and join the lines;
3. try `Parser.parse_expr`/statement parsing on the joined text with the resilient parser; **candidate** when the result has no error nodes and contains at least one statement whose first token is a `$` keyword, an assignment `<-`, a call expression with parentheses, or a `}`/`{` pair;
4. reject candidates matching prose patterns (ends with `.` and has more than five space-separated plain words; contains a `:` followed by a plain word and no code token; is a URL or email);
5. a candidate in a docstring or in a `$test` fixture block is exempt.

The fix deletes the comment run (`MaybeIncorrect`, never `MachineApplicable`): a commented example may be intentional. Block comments `/? ... ?/` use the same test on their content.

## 9.8 Safe deletion protocol

`plan_deletion` + `apply_fixes` implement a transaction:

1. **Order**: delete in reverse dependency order and recompute to a fixpoint; the `cascade` list of each finding previews what else becomes dead (`delete f` makes `g` unused makes `K` unused). The CLI prints the cascade and asks for `--cascade` to include it.
2. **Never auto-delete**: exported items of a `Library` package, roots, `@used`, items with confidence `<100`, items inside `@cfg` branches not analysed in every configuration, items whose declaration contains error nodes.
3. **Take along**: the docstring, attributes, own-line comment block above (Section 5.4), and the item's now-unused imports (handled by the next autofix pass).
4. **Verify**: re-parse, re-resolve, and run `vetra check` on the workspace subset affected; any new error rolls the whole transaction back (`ERR_LINT_FIX_BREAKS_PARSE`, or the compile error itself if it is a resolution failure).
5. **Preview**: `--diff` first; `--fix=all` plus `--allow-dirty` rules of Section 5.3 apply.
6. **Report test-only**: items reachable only from tests are reported, not deleted.

## 9.9 Dynamic-use caveats (normative list)

Static dead-code analysis has false positives wherever a name is used without being written as a reference. Vetra's sources of such use, all of which the analysis accounts for as shown in Section 9.4: `$dynamic` imports; `$inptreval`/`$inptrexec` text; lookup by string (`$hooks` registration by hook name, plugin and route registries, `get_by_name`-style APIs); foreign callers through `$extern`, `@no_mangle`, FFI callbacks and `$lang` bridges; serialization (`@derive`-class attributes that read all fields; variants reached by decoding a number); decorators that register their argument; `$stmac` transitions selected by data; build-time code generation (`$comptime`, templates) that emits references; and `@cfg` configurations the analysis was not told about. The consequence for users: a clean report at confidence `100` is trustworthy; a finding below `100` is a question, not an order.

---

# 10. PACKAGE DEPENDENCY ANALYSIS (`$std::lint::deps`)

Input: the manifest `registrar.pkg.yml` (keys `$dependencies`, `$dev_dependencies`, `$build_dependencies`, `$features`, `$targets`, per-dependency `package` rename, `optional`, `target` and `public`; [`../../conventions/modules-and-package-manager.md`](../../conventions/modules-and-package-manager.md) Section 1.2) and the resolved import edges of Section 8.1.

```vetra
$enum: DepSection : u8 { Normal = 0, Dev = 1, Build = 2 }
$enum: DepFindingKind : u8 { Unused = 0, Missing = 1, Transitive = 2, Misplaced = 3, DuplicateVersions = 4, UnusedOptional = 5, UnusedFeature = 6 }

$struct: DepFinding { DepFindingKind kind; str package; DepSection declared_in; $list[Span] import_sites; str note; }

$class: "DepsAnalysis" {
    $fn:"analyse"(&ProjectSnapshot p) -> $handle[Result[$list[DepFinding], LintError]];
    $fn:"usage_map"() -> $map[str, $list[Span]];            # package -> every import site that resolves into it
}
```

| Finding | Computation |
| :--- | :--- |
| `Unused` (`DEP-L01`) | a declared package (after `package` rename resolution) with **no resolved import edge** from any target that may use its section: `Normal` -> `$lib`/`$bin` sources; `Dev` -> tests, benches, examples, fuzz; `Build` -> build-script modules. Optional dependencies that no feature enables are `UnusedOptional` |
| `Missing` (`DEP-L02`) | an import that resolves to a package absent from the manifest (the strict resolver rejects it already; reported for loose workspace tooling) |
| `Transitive` (`DEP-L03`) | an import resolves to a package that is in `pkg.lock` but not declared by this package; meaningful only while the resolver permits it (R13-LINT-09) |
| `Misplaced` (`DEP-L04`) | `Normal` declared but used only from test-like targets, or `Dev` declared but used from library/binary sources |
| `DuplicateVersions` (`DEP-L05`) | the resolved graph contains two majors of one package |
| `UnusedFeature` (`DEAD-L10`) | a manifest feature never named by `@cfg(feature = ..)`, never forwarded to a dependency, not in `default` |

Exemptions: a dependency whose only use is a **side-effect-free "plugin by presence"** pattern must be declared in `lint.deps.keep: [{package, reason}]`; `$links` packages (native libraries) are never `Unused` without a note; the standard library is never a manifest dependency. This analysis is **per package**; `vetra pkg audit` (advisories, licences) is a different tool and is not duplicated here.

---

# 11. CONFIGURATION AND PER-PROJECT RULE SETS

## 11.1 Where configuration lives

Reused layering (CLI document Section 6.2): built-in defaults < `$VETRA_HOME/config.yml` < `<workspace>/.vetra/config.yml` < `registrar.pkg.yml` (`$lints`, `$profiles`) < `VETRA_*` env < flags. Map keys merge key-wise; lists replace; `+key:` appends. An unknown key in `.vetra/config.yml` is the existing warning `W_CLI_UNKNOWN_CONFIG`; an unknown **rule name** is `ERR_LINT_UNKNOWN_RULE` (a typo must never silently disable a check).

## 11.2 Keys

Existing: `lint.level.<rule>`, `fmt.indent`, `term.color`. Proposed additions (R13-LINT-10):

| Key | Type | Default | Meaning |
| :--- | :--- | :--- | :--- |
| `lint.set` | `recommended\|strict\|all\|minimal` | `recommended` | named rule set (below) |
| `lint.select` / `lint.ignore` | list of rule ids, names or groups | `[]` | additive selection and removal on top of the set |
| `lint.preview` | bool | `false` | enable `preview` rules |
| `lint.overrides` | list of `{paths: [glob], level: {rule: level}, select, ignore}` | `[]` | per-path rule changes (tests, generated code, vendored code) |
| `lint.thresholds.<name>` | integers | Section 4.5 | `cyclomatic`, `cognitive`, `arguments`, `function_lines`, `nesting`, `file_lines` |
| `lint.secret_name_regex` | regex | Section 4.4 | `SAFE-L03` |
| `lint.dead_code.world`, `.keep`, `.keep_decorated`, `.tests`, `.min_confidence` | see Section 9.5 | `auto`, `[]`, `[]`, `roots`, `80` | |
| `lint.deps.keep` | list of `{package, reason}` | `[]` | Section 10 |
| `lint.architecture.contracts` | list of `Contract` records | `[]` | Section 8 |
| `lint.baseline.file` | path | none | Section 3.4 |
| `lint.output.format` | `human\|short\|json\|sarif\|github\|gitlab\|junit` | `human` | default sink (`--message-format` overrides) |
| `lint.cache.dir` | path | `target/.cache/lint` | result cache keyed by `(file_hash, rule_set_hash, tool_version)` |
| `fmt.max_width` | `u32` | proposal `100` | R13-LINT-06 |
| `check.max_memory` | size | `512MiB` | Section 7.2 |

**Rule sets**: `minimal` = `correctness` at `deny` only; `recommended` = every group at its registry default (`pedantic`, `complexity`, `dead_code`'s `unused_export`/`used_only_in_tests` stay `allow`); `strict` = `recommended` plus `pedantic` at `warn` and `complexity` at `warn` with default thresholds; `all` = every rule at `warn` except those marked `preview` (the set that finds the most; used by migration reports, not CI).

## 11.3 Example (`.vetra/config.yml`)

```yaml
lint:
  set: recommended
  select: [complexity]
  ignore: [typo_identifier]
  level:
    unsafe_pointer_cast: deny
  thresholds:
    cyclomatic: 12
    function_lines: 120
  overrides:
    - paths: ["tests/**", "benches/**"]
      level: { unused_function: allow, cyclomatic_complexity: allow }
    - paths: ["vendor/**"]
      ignore: [all]
  dead_code:
    world: auto
    min_confidence: 80
    keep:
      - { path: "pkg::handlers::*", reason: "registered by name in routes.yml" }
    keep_decorated: ["$@ Route"]
  architecture:
    contracts:
      - name: "layers of the service"
        kind: layers
        layers: [["svc::api"], ["svc::domain"], ["svc::storage"]]
        exhaustive: true
      - name: "domain never talks to the web layer"
        kind: forbidden
        sources: ["svc::domain"]
        forbidden: ["svc::api"]
        indirect: true
        kinds: [static, lazy, dynamic]
  baseline:
    file: .vetra/lint-baseline.json
```

---

# 12. OUTPUT FORMATS

All sinks are pure functions of `Diagnostic` (Section 3.4 of the registry, `std-devtools` Section 2.1): output never depends on terminal state. `--message-format` selects one; `--json` equals `--message-format=json`, `--sarif` equals `--message-format=sarif`.

| Format | Shape | Notes |
| :--- | :--- | :--- |
| `human` | `render_ansi`: `warning[L_UNUSED_IMPORTS]: ...`, ` --> path:line:col`, gutter, source line, carets, `= help:`, fixes as diff hunks | colours per `NO_COLOR`/`term.color`; width from the terminal; source lines highlighted by [`std-syntax-highlighting-library.md`](std-syntax-highlighting-library.md) when colour is on |
| `short` | `path:line:col: level: [rule_id] message` | one line per diagnostic, grep-friendly (gcc style) |
| `json` | JSON Lines, one object per diagnostic: `code`, `rule_id`, `lint_name`, `level`, `message`, `primary_span` (`file`, byte `start`/`end`, `line`, `col`), `labels`, `notes`, `help`, `suggestions` (`applicability`, `edits`), `fingerprint`, `doc_url`, `fmt_ident` for `fmt`, `exit_origin` per the CLI document | stable key order; the registry dump `vetrac print diagnostic-codes --format=json` is the schema source |
| `sarif` | SARIF 2.1.0 via `batch_to_sarif`: one `run` per tool; `rules[]` from `RuleMeta` (`helpUri` = `doc_url`, `defaultConfiguration.level` from the effective default, `properties.tags` = group); `results[]` with `ruleId`, `level`, `message`, `locations`, `relatedLocations` (the chain of an architecture violation), `partialFingerprints` (`fingerprint`), `fixes[]` (from `Fix`: `artifactChanges[].replacements[].deletedRegion` + `insertedContent`), `suppressions[]` for `@warn.allow`/baseline matches (`kind: inSource` or `external`), `baselineState` when a baseline is given | merge with `SarifReportAggregator.merge_runs`; level mapping Error/Warning/Info/Hint as in the devtools table |
| `github` | workflow commands, one per diagnostic: `::error file=<path>,line=<l>,endLine=<l2>,col=<c>,endColumn=<c2>,title=<rule_id> <lint_name>::<message>` (`warning`, `notice` for lower levels) | escape in the message `%` -> `%25`, CR -> `%0D`, LF -> `%0A`; in properties additionally `:` -> `%3A`, `,` -> `%2C`; the platform shows a bounded number of annotations per step and per job (documented limits of the platform, to be re-verified when this sink is implemented), so the sink prints the **summary line first** and caps annotations at `lint.output.github_max` (default `10` per level), the rest only in the log |
| `gitlab` | GitLab Code Quality JSON: `description`, `check_name` (rule id), `fingerprint`, `severity` (`info`, `minor`, `major`, `critical`, `blocker` from the level), `location.path`, `location.lines.begin` | |
| `junit` | one `testsuite` per rule family, one `testcase` per file, `failure` per diagnostic | for CI dashboards that only read JUnit |

Exit statuses (reused): `vetra lint` `0`, `1` (a `deny`-level finding or a compile error), `9` (`--deny-warnings` and something fired); `vetra fmt --check` `0`, `9`, `1` if a file does not parse; `vetra check` `0`, `1`, `2`. A baselined finding does not influence the status.

---

# 13. LANGUAGE-SERVER HOOKS

**State**: no `vetra lsp` command and no language-server feature set is defined ([`../../platform/vdk/11-development-workflow-and-editor-integration.md`](../../platform/vdk/11-development-workflow-and-editor-integration.md); R6-VDK-13). The only designed bridge is `$std::devtools::core::LspDiagnosticBridge` (initialize, didOpen/didChange/didSave, publishDiagnostics, shutdown). This section defines the **hooks this library offers** to whatever server R6-VDK-13 specifies; it does not define the server.

| LSP feature | Hook | Notes |
| :--- | :--- | :--- |
| `textDocument/publishDiagnostics` (push) | `LintRun.run_on_text` + `CheckSession.diagnostics` | the lint tier is chosen by cost: `Token`/`Syntax` rules on every keystroke (debounced), `Names`/`Types` after the check session settles, `Project` rules on save |
| `textDocument/diagnostic`, `workspace/diagnostic` (pull, 3.17) | `CheckSession.diagnostics(path)`; `resultId` = the file's `content_hash` plus rule-set hash | an unchanged `resultId` returns `unchanged` |
| diagnostic tags | `Unnecessary (1)` for `unused_*`, `unreachable_code`, `commented_out_code`; `Deprecated (2)` for `deprecated` group uses | the editor fades dead code without a custom protocol |
| `codeDescription.href` | `Diagnostic.doc_url` | rule documentation |
| `textDocument/codeAction` | `LspDiagnosticBridge.code_actions` from `Fix`: `quickfix` for each fix of the diagnostics in range, `isPreferred` for `MachineApplicable`; `source.fixAll.vetra` runs the autofix engine on the file (Safe only); `source.organizeImports` runs the import part of the formatter | `MaybeIncorrect` fixes appear without `isPreferred` and with a warning in the title |
| `textDocument/formatting`, `rangeFormatting` | `Formatter.format` with `FormatOptions.range` | on type: `onTypeFormatting` triggers on `}` and `;` only |
| `textDocument/semanticTokens/*` | the highlighter's semantic layer | [`std-syntax-highlighting-library.md`](std-syntax-highlighting-library.md) Section 7 |
| `textDocument/hover`, `definition`, `references` | `CheckSession.type_at`, `definition`, `references` | thin wrappers over the compiler queries |
| `window/workDoneProgress` | `LintRun` progress events | for whole-workspace runs |

Concurrency rule: every handler reads an immutable `CheckSnapshot`; an edit creates a new snapshot and cancels superseded work (`$cancel` token, [`../../conventions/language-keywords-and-state-machines-reference.md`](../../conventions/language-keywords-and-state-machines-reference.md) deadline/cancel propagation); a response computed against a stale snapshot is dropped, never sent.

---

# 14. PERFORMANCE TARGETS (design targets, not measured)

These are **targets to be validated by the benchmarks of Section 18**; nothing here was measured on a built implementation (none exists). They are expressed relative to the compiler front-end target of the compilation engine (>= 1 M lines per second per core, [`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Section 16.6).

| Operation | Target (single core, 3 GHz class, warm cache) |
| :--- | :--- |
| tolerant lex | within 1.5x of the compiler lexer on the same file |
| parse to CST (full) | >= 0.7 M lines/s |
| all `Token`+`Syntax` rules fused, default set | >= 0.5 M lines/s (one walk, rules dispatched by node kind) |
| `Names`-scope rules | >= 0.25 M lines/s |
| `LintRun` on an unchanged workspace (all files cached) | <= 50 ms per 1000 files (hash compare only) |
| incremental reparse after a one-line edit | <= 1 ms for a 5000-line file (damage window rule of 2.6) |
| `CheckSession.update_file` + diagnostics for the edited function | <= 5 ms warm (cached callee signatures) |
| formatter | >= 0.5 M lines/s; range formatting of one statement <= 1 ms |
| dead-code analysis, 1 M-line workspace | <= 10 s cold (resolution dominates), <= 1 s with a warm resolution cache |
| architecture contracts on a 10 000-module graph | <= 1 s (SCC condensation first) |
| memory | <= 64 bytes of CST per token on average; arena nodes `u32`-indexed |

Parallelism: files are independent for per-file rules; the scaling target is >= 80 percent efficiency up to 16 cores for `Syntax`-tier runs. Rule fusion (Section 3.1) is the largest single factor: N rules cost one walk plus N cheap dispatches, not N walks.

---

# 15. EXPORT DECLARATIONS (`$export`)

```vetra
$export: {
    $obj: {
        SourceIndex, Lexer, Parser, SyntaxTree, SyntaxQuery, TreeEditor,
        LintRun, LintContext, Formatter, CheckSession,
        ImportGraph, ArchChecker, DeadCodeAnalysis, DepsAnalysis
    };
    $struct: {
        SourceFile, Span, LineCol, TextEdit, Token, LexResult, SyntaxNode, ParseResult,
        Capture, QueryMatch, RuleMeta, LintOptions, LintSummary, BaselineEntry, Fix,
        FormatOptions, FormatResult, CheckOptions, CheckStats,
        ImportEdge, Contract, IgnoredImport, ContractReport, Violation,
        Item, DeadFinding, DeadOptions, DepFinding
    };
    $enum: {
        PositionEncoding, LexMode, TokenKind, Walk, WalkControl,
        RuleScope, Level, Applicability, FixClass,
        EdgeKind, ContractKind, ItemKind, ClosedWorld, DepSection, DepFindingKind,
        LintError
    };
    $trait: { Rule }
}
```

The library registers into the `$default` prelude **lazily** (it is a tool library, not a runtime one): `at $env:$path::$default <- "std.lint" get .` or a selective form such as `get { "LintRun", "Formatter" }`.

---

# 16. ERRORS: `LintError` (`E14500..E14529`) AND REUSED CODES

New codes, in the registry style: one `@error_band` enum, symbolic names (the `ERR_LINT_*` spelling), absolute mode, registered in [`../../conventions/error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) Section 8.12 (core-std overflow band `E14000..E14999`, slot `E14500..E14529`; 18 variants used, width 30).

```vetra
@error_band("E14500..E14529")
$enum: LintError : u16 {
    ERR_LINT_CONFIG_INVALID            = 14500,
    ERR_LINT_UNKNOWN_RULE              = 14501,
    ERR_LINT_FORBID_OVERRIDE           = 14502,
    ERR_LINT_QUERY_INVALID             = 14503,
    ERR_LINT_FIX_CONFLICT              = 14504,
    ERR_LINT_FIX_BREAKS_PARSE          = 14505,
    ERR_LINT_FIX_NOT_CONVERGED         = 14506,
    ERR_LINT_BASELINE_INVALID          = 14507,
    ERR_LINT_CONTRACT_INVALID          = 14508,
    ERR_LINT_PROJECT_INCOMPLETE        = 14509,
    ERR_LINT_FORMAT_PARSE_FAILED       = 14510,
    ERR_LINT_FORMAT_NOT_IDEMPOTENT     = 14511,
    ERR_LINT_FORMAT_LOSSY              = 14512,
    ERR_LINT_OUTPUT_UNSUPPORTED        = 14513,
    ERR_LINT_SESSION_STALE             = 14514,
    ERR_LINT_POSITION_OUT_OF_RANGE     = 14515,
    ERR_LINT_RULE_PANICKED             = 14516,
    ERR_LINT_MANIFEST_INVALID          = 14517
}
```

| Variant | Trigger |
| :--- | :--- |
| `ERR_LINT_CONFIG_INVALID` | a `lint.*` key has the wrong type, an unknown level, a malformed override glob |
| `ERR_LINT_UNKNOWN_RULE` | a rule id, lint name, tag or group in configuration, flags or an attribute does not exist (never silently ignored) |
| `ERR_LINT_FORBID_OVERRIDE` | `--allow`/`--warn` or a config entry tries to lower a `forbid` |
| `ERR_LINT_QUERY_INVALID` | a `SyntaxQuery` names an unknown node kind, field or predicate |
| `ERR_LINT_FIX_CONFLICT` | `TreeEditor.finish` found overlapping edits; the autofix engine reports a fix still conflicting after all passes |
| `ERR_LINT_FIX_BREAKS_PARSE` | a fix set produced new error nodes or changed non-edited tokens; the file was rolled back |
| `ERR_LINT_FIX_NOT_CONVERGED` | fixes were still being produced after `max_passes` |
| `ERR_LINT_BASELINE_INVALID` | the baseline file does not parse or has an unknown version |
| `ERR_LINT_CONTRACT_INVALID` | a declared contract is malformed (unknown container, layer listed twice, empty set) |
| `ERR_LINT_PROJECT_INCOMPLETE` | a `Project`-scope rule ran on a workspace whose resolution is incomplete (an unresolved import); partial results are returned, flagged |
| `ERR_LINT_FORMAT_PARSE_FAILED` | `Formatter.format` on a file with error nodes |
| `ERR_LINT_FORMAT_NOT_IDEMPOTENT` | `format(format(x)) != format(x)` (a formatter bug: the original text is returned) |
| `ERR_LINT_FORMAT_LOSSY` | a comment, docstring or non-trivia token would be lost or reordered |
| `ERR_LINT_OUTPUT_UNSUPPORTED` | an unknown `--message-format` or a sink that cannot represent a field |
| `ERR_LINT_SESSION_STALE` | an editor request carries an older document version than the session holds |
| `ERR_LINT_POSITION_OUT_OF_RANGE` | a position or offset lies past the end of the file or inside a UTF-8 sequence |
| `ERR_LINT_RULE_PANICKED` | a rule panicked; the panic is contained, the rule is disabled for the rest of the run and reported (never aborts the run) |
| `ERR_LINT_MANIFEST_INVALID` | `registrar.pkg.yml` could not be read for dependency analysis |

**Reused, not redefined**: lexical `E0812`, `E0813`, `E0816`..`E0818`; audits `E0811`, `E0814`, `E4001`, `ERR_MOD_501`, `WARN_MOD_401`, `ERR_MOD_003`; borrow and type errors `E0382`, `E0502`, `E1042`; `ERR_CLI_DIRTY_TREE_REFUSED` (`E1-923000011`); `ERR_DCV_FORMATTER_MISMATCH`; `ERR_COMP_CACHE_CORRUPT`; `W_CLI_UNKNOWN_CONFIG`. Lint findings themselves are **not errors**: they carry no numeric code (rule id, lint name and tag only).

---

# 17. PARITY AND MIGRATION TABLES

## 17.1 Linters and formatters

| Source | Concept | Vetra |
| :--- | :--- | :--- |
| ruff `check` | rule families `E`, `F`, `B`, `UP`, `SIM`, `S`, `C90`, `PERF`, `RUF`, `ERA`, `PIE`, `I` selected by prefix | `lint.select` by group and id; families map to groups (`F` -> `style`/`correctness`, `B` -> `suspicious`/`correctness`, `S` -> `unsafe`, `C90` -> `complexity`, `PERF` -> `perf`, `ERA` -> `dead_code`, `I` -> formatter) |
| ruff default rule set | `E4`, `E7`, `E9`, `F` (not "all of E and F") | `lint.set: recommended` |
| ruff `--fix`, safe vs unsafe fixes | `--unsafe-fixes` | `--fix` (`MachineApplicable`) and `--fix=all` (`MaybeIncorrect`) |
| ruff per-file-ignores | `[tool.ruff.lint.per-file-ignores]` | `lint.overrides[].paths` |
| ruff `# noqa: CODE`, `# ruff: noqa` | line and file suppression, `RUF100` unused noqa | `# lint: allow(rule)` (proposed), `unused_suppression` |
| ruff `format`, black | opinionated formatter, `--check`, `# fmt: off` | `vetra fmt` / `Formatter`, `--check` exit `9`, `# fmt: off` (proposed) |
| flake8 and plugins | pycodestyle + pyflakes + plugins | no plugin API in the first version: rules are compiled into the library; third-party rules via `$trait Rule` packages is R13-LINT-11 |
| pylint | cross-file semantic checks, duplicate-code detection, `C0301` line length, design checks | `Names`/`Types`/`Project` scopes; duplicate-code detection is **not** in the catalog (R13-LINT-12); line length is the formatter's |
| bandit | `B1xx`..`B7xx` security checks | `SAFE-L01..L07` (small, precise subset) |
| radon, xenon, mccabe | cyclomatic number, maintainability index | `CPLX-L01..L06`; no maintainability index (opinion metric) |
| typos, codespell | misspelling tables | `typo_identifier` (table-based, `pedantic`) |
| eradicate, ERA001 | commented-out code | `commented_out_code`, token+parser based |
| isort, ruff `I` | import sorting | formatter sorts `$import`/`$export`; no lint |
| pyupgrade, ruff `UP` | modernise syntax | `deprecated` group and the formatter's rewrite of deprecated spellings (`E0811`); edition migration via `future_incompat` |

## 17.2 Type checkers, AST libraries

| Source | Concept | Vetra |
| :--- | :--- | :--- |
| mypy, pyright, pyrefly, ty | separate type-checker tools, `--strict`, modes, `--baseline` (pyright/basedpyright), `pyrefly infer`, incremental IDE checks | `CheckSession` over the compiler's queries; no modes; baselines for lints only (hard errors never baselined); `suggest_annotations`; incremental by function |
| `mypy --python-version`, `pyrefly init` config migration | configuration import | not applicable (single language and toolchain) |
| `ast` | parse tree, positions in UTF-8 bytes, comments dropped | `SyntaxTree.to_ast()`, byte spans, comments kept in the CST |
| `tokenize` | token stream with comments | `Lexer.lex` with trivia |
| LibCST | lossless CST, codemods, trivia | `SyntaxTree`, `TreeEditor`, trivia rule |
| tree-sitter | incremental, error-tolerant parser, queries | `Parser.reparse`, resilient parse, `SyntaxQuery` |
| parso | error-recovering parser for editors | the tolerant lexer and resilient parser |
| astroid (pylint) | inference over a re-implemented AST | not needed: the compiler's resolution is the model |

## 17.3 Dead code, dependencies, architecture, other languages

| Source | Concept | Vetra |
| :--- | :--- | :--- |
| vulture | name-based unused code, confidence `60..100`, `--min-confidence`, `--make-whitelist` | path-exact reachability, fact-based confidence, `lint.dead_code.keep`, `--make-allowlist` (YAML) |
| deadcode (`DCxx` rules, `--fix`, `--dry`) | AST based, auto-removal | `DEAD-L*`, `--fix=all`, `--diff`, cascade and verify protocol |
| skylos | interactive pruning | the CLI selects findings by id; an interactive picker belongs to the TUI ([`../devtools/base/std-devtools-tui-library.md`](../devtools/base/std-devtools-tui-library.md)) |
| deptry (`DEP001`..`DEP005`) | missing, unused, transitive, misplaced dependencies | `DEP-L01..L05` |
| import-linter | contracts: `layers`, `forbidden`, `independence`, acyclic | `ArchChecker`, same four kinds plus `std_tier`; `ignore_imports` with `expires` |
| clippy | lint groups `correctness`, `style`, `perf`, `suspicious`, `pedantic`, `restriction`, `nursery`, `cargo` | the registry's groups (same names); `restriction` -> opt-in `pedantic` rules; `nursery` -> `preview`; `cargo` -> `DEP-*` |
| rustc lints `dead_code`, `unused_imports`, `unreachable_pub` | per-crate | `UNUSED-L02`, `DEAD-L01..L06`, `DEAD-L06` |
| `cargo-udeps`, `cargo-machete` | unused crate dependencies | `DEP-L01` |
| golangci-lint | aggregator of linters, `new-from-rev`, `nolint`, presets | one tool; `lint.set`, baseline, `# lint: allow` |
| `go vet`, staticcheck | correctness checks | `correctness` and `suspicious` groups |
| ESLint `--fix`, `--max-warnings` | fixes, thresholds | `--fix`, `--deny-warnings` |
| clang-tidy, cppcheck | checks with fix-its | the same data model: `FixItSuggestion` with applicability |

---

# 18. TEST PLAN

| Area | Test | Pass criterion |
| :--- | :--- | :--- |
| tolerant lexer | totality over a fuzz corpus of arbitrary UTF-8 | `sum(token.len + trivia.len) == text.len`; never an exception |
| tolerant lexer | differential against the implemented bootstrap lexer (`lx_unit`) over every `*.vtra` in the repository and the conformance corpora | identical kinds, offsets, lengths for every accepted file |
| lexer restart | `lex_range` from `state_at(k)` for random `k` | equals the slice of the full lex |
| CST | `tree.text() == source` for every corpus file and every truncation of it | byte equal |
| parser | resilient parse of every prefix of every corpus file | returns a tree; error nodes localised to the damaged item |
| incremental | random edits then `reparse` versus fresh parse | equal trees (kind, span, hash) |
| query | golden queries per node kind; a query naming a missing kind fails at compile time | as stated |
| rules | one positive and one negative case per rule id (the rule-coverage table: every id has a test) | diagnostics equal the golden; primary span exact |
| level lattice | `forbid` immunity at attribute, config, flag level; `--cap-lints` only affects dependency code; `warnings` pseudo-group | per Section 3.3 |
| suppression | `@warn.expect` unfulfilled; `# lint: allow` unused; baseline survives an unrelated insertion above the finding | as stated |
| autofix | every `MachineApplicable` fix: apply, re-parse, `vetra check`, idempotent second pass | no new diagnostics; second pass is a no-op |
| autofix | overlapping fixes; rollback on a deliberately broken fix | `ERR_LINT_FIX_CONFLICT` / `ERR_LINT_FIX_BREAKS_PARSE`; file untouched |
| dirty tree | `--fix` on a dirty tree | `ERR_CLI_DIRTY_TREE_REFUSED`, exit `2` |
| formatter | idempotence, lossless tokens, comment and docstring bytes over the corpus; `--check` exit `9` on a seeded diff | as stated |
| formatter identity | two installed identities; `--ident` selection; unknown identity | `ERR_DCV_FORMATTER_MISMATCH` |
| check session | edit a body then a signature; count re-checked functions | body: 1; signature: callers only; cold equals warm |
| architecture | layers, forbidden (direct, indirect), independence, acyclic through a `$lazy` edge, expired ignore | violations and chains exactly as the fixtures |
| dead code | precision fixtures: same method name on two types; string-literal reference; `@cfg` branch; trait impl; `$stmac` state; decorator registry; test-only helper | confidences as the table of 9.4 |
| dead code | deletion cascade and rollback fixtures | whole transaction reverted on a new error |
| commented-out code | prose versus code comment corpus (200 each) | zero code-comment misses in the code set, false-positive rate on the prose set reported |
| dependencies | a manifest with each of the five findings | exactly the expected findings |
| outputs | SARIF validated against the 2.1.0 schema; GitHub escaping table; JSON key stability | as stated |
| determinism | two runs with 1 and 16 jobs | byte-identical output |
| performance | the benchmarks below against Section 14 | reported; regression gate through `--baseline` of [`../../engines/testing-and-benchmarking.md`](../../engines/testing-and-benchmarking.md) |
| repository | the sh/awk `lint_names.sh` keeps running in the repository checks until `NAME-L13` and the path rules are ported | exit `0` on the tree |

```vetra
$test: "fix_removes_unused_import_and_second_pass_is_noop" {
    $var: str src <- "at $env:$path::$default <- \"std.io\" get { \"println\", \"eprintln\" }\n$fn:\"main\"() { println(\"hi\"); }\n";
    $var: LintSummary first <- LintRun::run_on_text("main.vtra", src, &RuleSelection::recommended());
    assert_eq(first.warnings, 1u32);                                   # unused `eprintln`
    $var: str fixed <- apply_safe_fixes(src, &first.diagnostics).unwrap();
    $var: LintSummary second <- LintRun::run_on_text("main.vtra", fixed, &RuleSelection::recommended());
    assert_eq(second.warnings, 0u32);
    assert_eq(apply_safe_fixes(fixed, &second.diagnostics).unwrap(), fixed);
}

$test: "tolerant_lexer_is_total_on_broken_input" {
    $var: SourceFile f <- SourceFile::from_text("broken.vtra", "$fn:\"f\"(int32 x) { $var: str s <- \"unterminated\n /? open comment");
    $var: LexResult r <- Lexer::lex(&f, LexMode::Tolerant);
    $var: u64 total <- 0u64;
    for (t in r.tokens) { total += t.len as u64; }
    for (t in r.trivia) { total += t.len as u64; }
    assert_eq(total, f.text.len() as u64);
}

$bench: "fused_syntax_rules_walk"(iterations: 20, warmup: 3) {
    $var: SourceFile f <- load_corpus_file("large_module.vtra");
    for (i in 0..100u32) { black_box(LintRun::run_on_text(f.path, f.text, &RuleSelection::recommended())); }
}
```

---

# 19. CORRECTIONS TO THE SOURCE SURVEY

The survey this library was modelled on is a saved assistant conversation about Python tooling. It was read critically; items checked on the development host used Python's own `ast`, `tokenize`, `timeit`, `cProfile`, `tracemalloc` (no packages installed). Items that depend on the external state of a third-party tool in 2026 could not be verified offline and are marked.

| Claim in the survey | Finding |
| :--- | :--- |
| "flake3" | does not exist; the tool is flake8 (the survey itself says "often mistakenly called flake3") |
| ruff "only enables basic E and F rules" by default | imprecise: the default selection is `E4`, `E7`, `E9` and all of `F`; the stylistic `E` rules that overlap a formatter are off |
| ruff replaces pylint and bandit | partial: ruff reimplements a **subset** of pylint's rules (`PL*`) and of bandit's (`S*`); cross-file attribute inference and duplicate-code detection are not reproduced |
| `ruff check --select F401,F841,ERA --fix .` is a safe cleanup | `ERA001` fixes (deleting comments) and some `F841` fixes (removing an assignment can drop a side effect) are classed **unsafe** by ruff and are not applied by plain `--fix`; Vetra's `MachineApplicable`/`MaybeIncorrect` split states this per rule |
| pyrefly "v1.0+", Google's default checker replacing pytype, "1.8 million lines per second"; ty "cutting-edge" | time-sensitive status and vendor throughput claims; **not verifiable offline**; not used as facts here |
| skylos "Rust-backed, tree-sitter, Rust core" | doubtful; not verifiable offline; treated as an unverified detail and not relied on |
| vulture "confidence 60%-100%" | consistent with its documented behaviour; **name-based matching** (any attribute with the same name counts as a use) is the missing caveat, and the reason Vetra resolves paths |
| deptry codes DEP001 (missing), DEP002 (unused), DEP003 (transitive) | correct, incomplete: DEP004 (misplaced development dependency) and DEP005 (standard-library module declared as a dependency) also exist |
| coverage.py "proves which lines/functions are never reached" | wrong: coverage shows what executed in the observed runs; unexecuted is **not** proof of dead (Section 9.6) |
| old profilers (`cProfile`, `memory_profiler`) "slow code down by 10x to 1,000x" | exaggerated for `cProfile`: measured on this host (CPython 3.14): about 1.1x for a loop-only function and about 6x for a call-dominated recursive function; `tracemalloc` with one frame about 7x on an allocation-heavy loop (details in [`std-profiling-and-inspection-library.md`](std-profiling-and-inspection-library.md)) |
| VS Code colours with "tree-sitter or TextMate" first, PyCharm with the same two-layer LSP pipeline | wrong in two places: VS Code's first layer is a **TextMate grammar** (regular expressions, not tree-sitter); PyCharm uses its own lexers and PSI analysis, not an LSP server (see [`std-syntax-highlighting-library.md`](std-syntax-highlighting-library.md)) |
| `readonly` as a semantic token **type** | wrong: LSP defines `readonly` as a token **modifier**; `decorator` is a type |
| `python -m rich file.py --line-numbers` | not a syntax-highlighting command: the module `rich.syntax` provides it (`python -m rich.syntax file.py`); `python -m rich` runs a demo |
| Spyder uses QScintilla | doubtful (Spyder's editor uses its own highlighters); not relied on |
| the tree-sitter example prints `string -> f"Hello, {name}" (bytes 38..54)` | the offsets are wrong for the source as shown: recomputed on the host, the literal occupies bytes 41..57 (the other captured offsets, 5..10, 11..15, 17..20, 25..28, are correct) |
| Python 3.13 added "basic built-in REPL colorization" | imprecise: 3.13 colours prompts and tracebacks; syntax highlighting of the input line arrived in 3.14 (confirmed on this host: the new REPL's `gen_colors` yields `keyword`, `definition`, `op` spans) |

---

# 20. PENDING CONVENTIONS (`R13-LINT-nn`)

| Id | Subject | State |
| :--- | :--- | :--- |
| `R13-LINT-01` | three new lint groups `dead_code`, `architecture`, `complexity` and their default levels | proposed; owner: the diagnostics registry |
| `R13-LINT-02` | numeric-free lint names and ids for the lints the CLI document describes only in prose (`non_exhaustive_switch`, `unreachable_state`, `yield_outside_routine`, `par_for_mut_capture`, `select_without_exit`, `irrefutable_if_let`, `missing_tier_hint`, `unused_state`, `unused_suppression`) | names proposed here |
| `R13-LINT-03` | the `NodeKind` numbering of the CST equals the node-kind registry of DCVBF (`R10-DCV-01`) | depends on `R10-DCV-01` |
| `R13-LINT-04` | the line-level directive `# lint: allow(rule) reason: ...` | proposed |
| `R13-LINT-05` | baseline file format and fingerprint definition (Section 3.4) | proposed |
| `R13-LINT-06` | formatter `max_width` (proposal `100`) and the open style parameters of Section 6.5 | blocked on `R6-VDK-17` |
| `R13-LINT-07` | `# fmt: off` / `# fmt: on` regions and their interaction with DCVBF level 1 | proposed |
| `R13-LINT-08` | value grammar of `fmt_ident` (proposal `<name>-<spec_rev>-<rules_hash8>`) | owner `R10-DCV-02`; this item only records the proposal |
| `R13-LINT-09` | whether the resolver permits importing a transitive dependency (makes `DEP-L03` meaningful or void) | to be decided with the package-manager owner |
| `R13-LINT-10` | the configuration keys of Section 11.2, the CLI flags `--make-allowlist`, `--write-baseline`, `--prune-baseline`, `--fix=all` synonyms, `--min-confidence`, `--message-format=github\|gitlab\|junit` | proposed; the CLI documents are linked, not edited |
| `R13-LINT-11` | a third-party rule API (`$trait Rule` implemented by installed packages), sandboxing and rule versioning | not designed |
| `R13-LINT-12` | duplicate-code detection (token n-gram hashing across files) | not designed |
| `R13-LINT-13` | colour-vision and contrast checks of rule output colours are the highlighter's concern (cross-reference to `R13-HL-nn`) | cross-reference only |
| `R13-LINT-14` | whether `vetra lint --package-deps` is a separate subcommand or part of `vetra pkg` | to be decided with the CLI owner |

Cross-links: [`../../conventions/error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) · [`../../conventions/naming-and-identifiers.md`](../../conventions/naming-and-identifiers.md) · [`../../conventions/directives-and-build-profiles.md`](../../conventions/directives-and-build-profiles.md) · [`../../conventions/modules-and-package-manager.md`](../../conventions/modules-and-package-manager.md) · [`../../cli/vetra-cli-architecture-and-commands.md`](../../cli/vetra-cli-architecture-and-commands.md) · [`../../platform/vdk/9-documentation-formatting-and-lint-tools.md`](../../platform/vdk/9-documentation-formatting-and-lint-tools.md) · [`../../platform/vdk/3-compiler-pipeline-and-bytecode-generation.md`](../../platform/vdk/3-compiler-pipeline-and-bytecode-generation.md) · [`../../platform/dcvbf/4-round-trip-fidelity-levels.md`](../../platform/dcvbf/4-round-trip-fidelity-levels.md) · [`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) · [`../devtools/base/std-devtools-library.md`](../devtools/base/std-devtools-library.md) · [`std-regex-library.md`](std-regex-library.md) · [`std-hooks-library.md`](std-hooks-library.md) · [`std-higher-order-functions-library.md`](std-higher-order-functions-library.md) · [`std-future-typing-annotations-library.md`](std-future-typing-annotations-library.md).


## Additional source libraries: code quality (add-only mapping rows)

Libraries of the same function that were not yet named in this document. Each maps to the existing public names of this module family; no new module is created.

| Source library | What it does | Vetra equivalent |
| :--- | :--- | :--- |
| `prettier` | source formatter for web languages | formatting entry of the lint and analysis module (formatter interface); language specific rules not built |
| `biome` | formatter and linter for web languages | lint rules interface of the lint and analysis module |
| `typescript-eslint` | lint rules for typed JavaScript | same lint rules interface; type aware rules need the compiler services |
