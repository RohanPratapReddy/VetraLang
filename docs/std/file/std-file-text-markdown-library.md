# PLAIN TEXT, LOG & MARKDOWN DOCUMENT FILES LIBRARY ($std:$file:textdoc)

- **NOTE**: This specification defines the complete **Plain Text, Log Tailer & CommonMark/GFM Markdown File Handling Standard Library** (`$std:$file:textdoc`, `$default` scope), covering `.txt`, `.log`, `.md`, `.mdx`, `.markdown`, and `.rst` files with charset/BOM detection, CRLF/LF normalization, rotation-aware live log tailing, CommonMark + GFM full AST parsing, YAML/TOML frontmatter extraction, HTML/ANSI rendering, TOC slug generation, and unified diffs.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

| Sub-Namespace | Formats & Capabilities | Python Stdlib & Ecosystem Parity |
| :--- | :--- | :--- |
| **`$std:$file:textdoc::text`** | `.txt`, `.log` buffered/mmap line readers, charset & BOM detection, CRLF/LF | Python `fileinput` (`FileInput`, `inplace`, multi-file iteration), `linecache`, `chardet`/`charset_normalizer` |
| **`$std:$file:textdoc::tail`** | Live `LogTailer` with inode-rotation detection & atomic line checkpoints | `$vmem.$tier0_cache` / checkpoint cursor |
| **`$std:$file:textdoc::markdown`** | `.md`, `.mdx`, `.markdown`, `.rst` CommonMark + GFM AST, Frontmatter, Tables | `markdown` / `markdown-it-py` / `mistune` AST + `docutils` `.rst` bridge |
| **`$std:$file:textdoc::diff`** | Myers / Patience diffs & fuzzy matching | Python `difflib` (`SequenceMatcher`, `Differ`, `HtmlDiff`, `unified_diff`, `context_diff`, `ndiff`, `restore`, `get_close_matches`) |

---

# 2. TEXT FILES, `fileinput`, `linecache` & LIVE LOG TAILER (`$std:$file:textdoc::text` & `tail`)

```vetra
$enum: LineEnding : uint8 { LfUnix = 0, CrLfWindows = 1, CrClassic = 2, PreserveOriginal = 3 }
$enum: TextCharset : uint8 { Utf8 = 0, Utf8Bom = 1, Utf16Le = 2, Utf16Be = 3, Ascii = 4, Latin1Iso8859 = 5, Windows1252 = 6 }

$struct: TextEncodingReport {
    $field: TextCharset charset;
    $field: String encoding_name;
    $field: LineEnding dominant_eol;
    $field: float32 confidence;
}

$cls: ($name <- "TextFile") {
    $static $method: "read_all_utf8"(str path) -> Result[String, FileFormatError];
    $static $method: "write_normalized"(str path, str content, LineEnding eol) -> Result[void, SystemError];
    $static $method: "detect_encoding"(str path) -> Result[TextEncodingReport, SystemError];   # chardet / charset_normalizer parity
    $static $method: "lines"(str path) -> Result[TextLineIter, SystemError];
    $static $method: "linecache_getline"(str filename, usize lineno) -> String;               # Python linecache.getline
    $static $method: "linecache_clearcache"() -> void;
}

$cls: ($name <- "FileInput") {                 # Python fileinput.FileInput parity
    $static $method: "open"(const &[str] files, bool inplace, Option[str] backup_ext, Option[str] encoding) -> Result[FileInput, SystemError];
    $method: "next_line"() -> Result[Option[String], IoFailure];
    $method: "filename"() -> String;
    $method: "lineno"() -> uint64;              # Cumulative line number across all files
    $method: "filelineno"() -> uint64;          # Line number in current file
    $method: "isfirstline"() -> bool;
    $method: "isstdin"() -> bool;
    $method: "nextfile"() -> void;
    $method: "close"() -> void;
}

$cls: ($name <- "LogTailer") {
    $static $method: "attach"(str log_path, bool start_at_end) -> Result[LogTailer, SystemError];
    $method: "poll_new_lines"(uint64 timeout_ms) -> Result[Vec[String], IoFailure];   # Detects file truncation/rotation automatically
}
```

---

# 3. COMMONMARK / GFM MARKDOWN AST, `difflib` MATCHING & RENDERING (`$std:$file:textdoc::markdown` & `diff`)

```vetra
$enum: FrontmatterKind : uint8 { None = 0, YamlDash = 1, TomlPlus = 2, JsonObject = 3 }
$enum: CalloutKind : uint8 { Note = 0, Tip = 1, Important = 2, Warning = 3, Caution = 4 }

$struct: DiffMatch { $field: usize a; $field: usize b; $field: usize size; }
$struct: DiffOpcode { $field: String tag; $field: usize i1; $field: usize i2; $field: usize j1; $field: usize j2; }

$enum: MarkdownNode {
    Document(Vec[MarkdownNode]),
    Heading(uint8, String, String),                  # level 1..6, text, URL slug
    Paragraph(Vec[MarkdownNode]),
    CodeFence(String, String, SourceSpan),           # lang_tag, body, span
    Table(Vec[String], Vec[Vec[String]]),            # GFM headers + rows
    TaskListItem(bool, String),                      # [x] / [ ]
    CalloutAlert(CalloutKind, Vec[MarkdownNode]),    # > [!NOTE] ...
    MathBlock(bool, String),                         # display=true $$...$$ or inline $...$
    Link(String, String, Option[String]),
    TextRun(String)
}

$struct: TocEntry {
    $field: uint8 level;
    $field: String title;
    $field: String anchor_slug;
    $field: uint32 line_number;
}

$cls: ($name <- "SequenceMatcher") {           # Python difflib.SequenceMatcher parity
    $static $method: "new"(const &[String] a, const &[String] b, bool autojunk) -> SequenceMatcher;
    $method: "ratio"() -> float64;
    $method: "quick_ratio"() -> float64;
    $method: "real_quick_ratio"() -> float64;
    $method: "get_matching_blocks"() -> Vec[DiffMatch];
    $method: "get_opcodes"() -> Vec[DiffOpcode];
    $method: "get_grouped_opcodes"(usize n_context) -> Vec[Vec[DiffOpcode]];
}

$cls: ($name <- "Differ") {                    # Python difflib.Differ & HtmlDiff parity
    $static $method: "compare"(const &[String] a, const &[String] b) -> Vec[String];
    $static $method: "restore"(const &[String] delta, uint8 which_1_or_2) -> Vec[String];
    $static $method: "html_diff_table"(const &[String] fromlines, const &[String] tolines, str fromdesc, str todesc, bool context, usize numlines) -> String;
}

$cls: ($name <- "MarkdownDocument") {
    $attr: frontmatter_kind: FrontmatterKind;
    $attr: frontmatter_raw: Option[String];
    $attr: ast_root: MarkdownNode;

    $static $method: "parse_file"(str path, bool enable_gfm) -> Result[MarkdownDocument, FileFormatError];
    $static $method: "parse_str"(str md_src, bool enable_gfm) -> Result[MarkdownDocument, FileFormatError];
    $method: "extract_toc"() -> Vec[TocEntry];
    $method: "render_html"(bool sanitize_xss) -> String;
    $method: "render_ansi_terminal"(uint16 max_cols) -> String;
    $method: "to_markdown_canonical"() -> String;
}

$fn:"compute_unified_diff"(str orig_label, str new_label, str orig_text, str new_text) -> String;
$fn:"unified_diff"(const &[String] a, const &[String] b, str fromfile, str tofile, usize n) -> Vec[String];
$fn:"context_diff"(const &[String] a, const &[String] b, str fromfile, str tofile, usize n) -> Vec[String];
$fn:"ndiff"(const &[String] a, const &[String] b) -> Vec[String];
$fn:"get_close_matches"(str word, const &[String] possibilities, usize n, float64 cutoff) -> Vec[String];
$fn:"apply_unified_patch"(str orig_text, str unified_patch) -> Result[String, FileFormatError];
```

---

# 4. FORMAL STATE MACHINE: MARKDOWN & LOG STREAMING (`markdown_ast_streaming_fsm`)

- **Strict Invariant**: Every individual state MUST strictly be defined as an individual `$struct: $state_*`.

```vetra
$struct: $state_txt_bom_normalized  { $id: 0; $name: "TXT_BOM_EOL_NORMALIZED"; }
$struct: $state_md_frontmatter_read { $id: 1; $name: "MD_FRONTMATTER_EXTRACTED"; }
$struct: $state_md_block_scanning   { $id: 2; $name: "MD_BLOCK_LEXER_ACTIVE"; $fence_open: bool; }
$struct: $state_md_inline_resolved  { $id: 3; $name: "MD_GFM_INLINE_RESOLVED"; }
$struct: $state_md_ast_ready        { $id: 4; $name: "MD_AST_AND_TOC_READY"; }

$stmac: ($name <- "markdown_ast_streaming_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_txt_bom_normalized;

    $transition: ($from <- &$state_txt_bom_normalized, $to <- &$state_md_frontmatter_read, $guard <- (frontmatter_scanned == true)) {
        $current_state <- &$state_md_frontmatter_read;
    }
    $transition: ($from <- &$state_md_frontmatter_read, $to <- &$state_md_block_scanning, $guard <- (block_pass_started == true)) {
        $current_state <- &$state_md_block_scanning;
    }
    $transition: ($from <- &$state_md_block_scanning, $to <- &$state_md_inline_resolved, $guard <- (eof_blocks_closed == true)) {
        $current_state <- &$state_md_inline_resolved;
    }
    $transition: ($from <- &$state_md_inline_resolved, $to <- &$state_md_ast_ready, $guard <- (links_and_slugs_built == true)) {
        $current_state <- &$state_md_ast_ready;
    }
}
```

---

# 5. EXPORT DECLARATIONS ($export)

```vetra
$export: {
    $enum:   { LineEnding, TextCharset, FrontmatterKind, CalloutKind, MarkdownNode },
    $struct: { TextEncodingReport, DiffMatch, DiffOpcode, TocEntry, $state_txt_bom_normalized, $state_md_frontmatter_read, $state_md_block_scanning, $state_md_inline_resolved, $state_md_ast_ready },
    $obj:    { TextFile, FileInput, LogTailer, SequenceMatcher, Differ, MarkdownDocument },
    $fn:     { compute_unified_diff, unified_diff, context_diff, ndiff, get_close_matches, apply_unified_patch },
    $stmac:  { markdown_ast_streaming_fsm }
}
```

---

# 6. SYNTAX-HIGHLIGHTED CODE FENCES, PATIENCE DIFF PIPELINE & WORKED EXAMPLE

```vetra
$struct: $state_md_xss_sanitized_emitted {
    $id: 5;
    $name: "MD_HTML_XSS_SANITIZED_AND_RENDERED";
    $toc_headings: usize;
}

# vmem tier placement: $tier2_dram (decorator form removed; not defined by conventions, R2-D5-02)
$fn: "compile_gfm_markdown_pipeline"(str md_source) -> Result[(String, Vec[TocEntry]), FileFormatError] {
    $pl: (serial, SISE) {
        $stage: "block_and_inline_commonmark_parse" {
            # Parse frontmatter, GFM tables, alerts, math blocks, and heading slugs
        }
        $stage: "sanitize_and_render_html" {
            # Strip disallowed script/on* attributes and emit clean HTML5
        }
    }
    $var: MarkdownDocument doc <- MarkdownDocument::parse_str(md_source, true)?;
    $ret Ok((doc.render_html(true), doc.extract_toc()));
}

$fn: "entry_text_markdown_worked_example"() -> i32 {
    $var: MarkdownDocument doc <- MarkdownDocument::parse_str("# Title\n\n> [!NOTE]\n> Fast GFM parser.\n", true).unwrap();
    $var: Vec[TocEntry] toc <- doc.extract_toc();
    $var: String html <- doc.render_html(true);
    $ret 0;
}
```

---

# 7. SUPPLEMENTAL REFERENCE: ERROR TAXONOMY, OWNERSHIP, EDGE CASES, CROSS-LANGUAGE MAP & TEST/BENCH GUIDANCE (`$std::$file::text`, `markdown`)

## 1. Error Taxonomy (`TextMarkdownError`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `TextMarkdownError` -> `@error_band("E8680..E8699")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E8680..E8699")
$enum: TextMarkdownError : u16 {
    InvalidCharset      = 8680,   # Malformed UTF-8/UTF-16 byte sequence under strict decoding
    FrontmatterSyntax   = 8681,   # Unclosed YAML/TOML frontmatter fence ('---' / '+++')
    PatchHunkMismatch   = 8682,   # apply_unified_patch context lines do not match target file
    NestingLimit        = 8683    # Markdown blockquote/list nesting > max_nesting (default 64)
}
```

## 2. Ownership, Thread-Safety & Complexity

| Type / Class | Ownership & Memory | Thread-Safety | Complexity | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `TextFile` / `LogTailer` | Owns OS file handle + line buffer; closes on `$drop` | `&mut self` | O(bytes) | `LogTailer` detects inode rotation (`logrotate`) |
| `SequenceMatcher` / `Differ` | Owns line/token slices + Myers/Patience DP state | `&self` after `set_seqs` | O(N·D) Myers / O(N log N) Patience | `get_close_matches` uses Gestalt ratio |
| `MarkdownDocument` | Owns arena-allocated CommonMark/GFM AST | `Send + Sync` (immutable read) | Parse O(bytes) linear-time; render O(nodes) | No quadratic backtracking on pathological inputs |

## 3. Edge Cases & Normative Behaviors

| Case | Required Behavior |
| :--- | :--- |
| CRLF vs LF (`LineEnding`) | `TextFile` normalizes `\r\n` -> `\n` by default (`universal_newlines`); `raw` mode preserves exact bytes |
| XSS in Markdown raw HTML (`render_html(sanitize=true)`) | Strips `<script>`, `<iframe>`, `on*` event attributes, and `javascript:` / `data:text/html` URIs |
| Pathological `***...` or `[[[...` Markdown | Linear-time delimiter stack with `max_nesting = 64` cap (immune to ReDoS / O(n²) blowup) |
| `LogTailer` file truncation | Detects `file_size < cursor` and resets cursor to `0` automatically |

## 4. Cross-Language Equivalence Map

| Concept | Vetra (`$std::$file::text`, `markdown`) | C (`cmark-gfm`) | C++ (`md4c`) | Python (`difflib` / `fileinput` / `markdown-it-py`) | Rust (`pulldown-cmark` / `similar`) | Java (`commonmark-java` / `java-diff-utils`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Diff / Similarity | `SequenceMatcher`, `unified_diff` | `libxdiff` | `dtl` | `difflib.SequenceMatcher` | `similar::TextDiff` | `DiffUtils.diff` |
| GFM Markdown | `MarkdownDocument` | `cmark_parse_document` | `md_parse` | `markdown_it.MarkdownIt` | `pulldown_cmark::Parser` | `Parser.builder()` |
| Multi-file stream | `FileInput` | `fopen` loop | `std::ifstream` | `fileinput.input` | `BufRead` chain | `SequenceInputStream` |

## 5. Test & Benchmark Guidance

```vetra
$test: "markdown_xss_sanitizer_strips_script" {
    $var: MarkdownDocument doc <- MarkdownDocument::parse_str("Hello <script>alert(1)</script>", true)?;
    $var: String html <- doc.render_html(true);
    assert_false(html.contains("<script>"));
}

$bench: "gfm_markdown_parse_100kib" {
    $var: String md <- "# Heading\n\n- item\n".repeat(4000usize);
    $var: (String _, Vec[TocEntry] _) <-- compile_gfm_markdown_pipeline(&md)?;
}
```
