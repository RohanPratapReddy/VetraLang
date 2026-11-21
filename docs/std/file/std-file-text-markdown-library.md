# PLAIN TEXT, LOG & MARKDOWN DOCUMENT FILES LIBRARY ($std:$file:textdoc)

- **NOTE**: This specification defines the complete **Plain Text, Log Tailer & CommonMark/GFM Markdown File Handling Standard Library** (`$std:$file:textdoc`, `$default` scope), covering `.txt`, `.log`, `.md`, `.mdx`, `.markdown`, and `.rst` files with charset/BOM detection, newline normalization, rotation-aware live log tailing, log-line parsers (syslog, CLF, logfmt), CommonMark 0.31 + GFM full AST parsing and event streaming, YAML/TOML frontmatter extraction, HTML/ANSI/plain-text rendering, GitHub-compatible slug and TOC generation, `difflib`-parity matching and unified/context/ndiff output, patch application and three-way merge.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*` (E4001).
- **NOTE (execution model)**: Vetra is Hyper-Async. Execution classes: **`COMPUTE`** (pure CPU on in-memory data: parsing a `str`, rendering, diffing, slugging, wrapping, encoding detection on a buffer), **`ASYNC`** (returns `$handle[Result[T, E]]` and completes through `$intr`/`$intr_cycle`: every call that opens, reads, writes, tails or watches a file), **`SYNC-GATE`** (only the strict durability fence of `write_atomic`: `fsync` of file and parent directory). Methods below marked `ASYNC` are awaited at the call site in the same awaited-form used by [`std-db-library.md`](../db/std-db-library.md) section 8.1 (R2-F4-02); unmarked pure functions are `COMPUTE`.
- **NOTE (types)**: text is `str` (UTF-8, validated), bytes are `$buf[u8]`, sequences are `$list[T]`, unsigned integers are `u8..u64`/`usize`; fallible operations return `Result[T, TextMarkdownError]` (section 8). The pre-round-2 spellings `String`, `Vec[T]`, `uint8`, `Result[..., FileFormatError|SystemError|IoFailure]` are retired; underlying OS errors are wrapped in `ERR_TXT_IO`.

## Table of contents

1. Architecture, Sub-Namespace Layout & Upstream Parity Matrix
2. Text Files: Charsets, BOM, Newlines, Readers/Writers, `fileinput`, `linecache`, `textwrap`, Unicode Normalization
3. Live Log Tailer & Log-Line Parsers (syslog RFC 5424/3164, CLF, logfmt)
4. CommonMark / GFM Markdown: Feature Matrix, Options, AST, Event Stream, Renderers, Sanitizer, Slugs/TOC, Frontmatter, reStructuredText Bridge
5. `difflib` Matching, Diff Algorithms, Unified/Context/ndiff Output, Patch Apply & Three-Way Merge
6. Formal State Machine: Markdown & Log Streaming (`markdown_ast_streaming_fsm`)
7. Syntax-Highlighted Code Fences, Pipeline & Worked Examples
8. Error Taxonomy (`TextMarkdownError`)
9. Ownership, Thread-Safety, Complexity & Resource Limits
10. Edge Cases & Normative Behaviours
11. Security Notes
12. Conformance Examples, Tests & Benchmarks
13. Cross-Language Equivalence & Migration Map
14. `$export` Declarations
15. Cross-References

---

# 1. ARCHITECTURE, SUB-NAMESPACE LAYOUT & UPSTREAM PARITY MATRIX

| Sub-Namespace | Formats & Capabilities | Python Stdlib & Ecosystem Parity |
| :--- | :--- | :--- |
| **`$std:$file:textdoc::text`** | `.txt`, `.log` buffered/mmap line readers, charset & BOM detection, newline handling, `textwrap`, normalization, line index | Python `io.TextIOWrapper`, `fileinput` (`FileInput`, `inplace`, multi-file iteration), `linecache`, `textwrap`, `unicodedata.normalize`, `chardet`/`charset_normalizer` |
| **`$std:$file:textdoc::tail`** | Live `LogTailer` with inode-rotation detection & atomic line checkpoints; log-line parsers | `tail -F`, `watchdog`, `$vmem.$tier0_cache` checkpoint cursor |
| **`$std:$file:textdoc::markdown`** | `.md`, `.mdx`, `.markdown`, `.rst` CommonMark 0.31 + GFM AST, events, frontmatter, tables, alerts, footnotes, math | `markdown` / `markdown-it-py` / `mistune` AST + `docutils` `.rst` bridge; Rust `pulldown-cmark`; Java `commonmark-java`/`flexmark`; C `cmark-gfm` |
| **`$std:$file:textdoc::diff`** | Myers / Patience / Histogram diffs, fuzzy matching, patch, merge3 | Python `difflib` (`SequenceMatcher`, `Differ`, `HtmlDiff`, `unified_diff`, `context_diff`, `ndiff`, `restore`, `get_close_matches`, `IS_LINE_JUNK`, `IS_CHARACTER_JUNK`, `diff_bytes`), GNU `diff`/`patch`/`diff3`, Rust `similar` |

Not provided (N-A): Python's `mmap`-backed `fileinput` hooks (`hook_compressed`, `hook_encoded` are folded into `FileInput::open` options), docutils' full directive/role plugin system (only the subset in section 4.8), MDX's JSX/ESM execution (`.mdx` is parsed as Markdown with JSX blocks preserved as opaque `HtmlBlock` nodes and never executed), `cmark-gfm`'s C extension registry (extensions are the `MarkdownOptions` flags).

---

# 2. TEXT FILES

## 2.1 Charsets and BOM Handling

| BOM bytes | Meaning | Detected as |
| :--- | :--- | :--- |
| `EF BB BF` | UTF-8 BOM | `Utf8Bom` (stripped on read, optionally re-added on write) |
| `FF FE` | UTF-16 little-endian (when not followed by `00 00`) | `Utf16Le` |
| `FE FF` | UTF-16 big-endian | `Utf16Be` |
| `FF FE 00 00` | UTF-32 little-endian | `Utf32Le` |
| `00 00 FE FF` | UTF-32 big-endian | `Utf32Be` |
| none | heuristics: valid UTF-8 -> `Utf8`; NUL-byte pattern (`xx 00 xx 00`) -> UTF-16 guess; high bytes invalid as UTF-8 -> `Windows1252`/`Latin1Iso8859` by byte histogram | `confidence` in `[0, 1]` |

Decode error handlers (Python codecs parity), selected with `DecodeErrorMode`: `Strict` (error `ERR_TXT_INVALID_CHARSET` with byte offset), `Ignore`, `Replace` (U+FFFD), `BackslashReplace`, `SurrogateEscape` (maps undecodable bytes to a private reserved range so write-back is lossless; never leaks into `str` APIs, only into `TextLine::raw`), `XmlCharRefReplace`/`NameReplace` (encode side only). Other legacy charsets (Shift-JIS, GBK, Big5, EUC-KR, ISO-8859-x, Windows-125x, KOI8) are provided by [`std-encoding-library.md`](../core/std-encoding-library.md) and selected through `TextCharset::Named(str)`.

## 2.2 Newline Semantics

`universal_newlines` read mode treats `\n`, `\r\n` and `\r` as one line terminator and reports them as `\n` (Python `newline=None`); `raw` mode preserves exact bytes (Python `newline=""`). For *splitting a `str`* the boundary set of Python `str.splitlines()` applies when `unicode_breaks = true`: `\n`, `\r`, `\r\n`, `\v` (0x0B), `\f` (0x0C), 0x1C, 0x1D, 0x1E, 0x85, U+2028, U+2029; the default is the file-oriented set `\n`/`\r\n`/`\r` only. Writes with `LineEnding::PreserveOriginal` keep the per-line terminator recorded in `TextLine::eol`, so a round-trip of a mixed-EOL file is byte-exact.

## 2.3 API

```vetra
$enum: LineEnding : u8 { LfUnix = 0, CrLfWindows = 1, CrClassic = 2, PreserveOriginal = 3 }
$enum: TextCharset { Utf8, Utf8Bom, Utf16Le, Utf16Be, Utf32Le, Utf32Be, Ascii, Latin1Iso8859, Windows1252, Named(str) }
$enum: DecodeErrorMode : u8 { Strict = 0, Ignore = 1, Replace = 2, BackslashReplace = 3, SurrogateEscape = 4 }

$struct: TextEncodingReport {
    $field: TextCharset charset;
    $field: str encoding_name;
    $field: LineEnding dominant_eol;
    $field: bool mixed_eol;              # more than one terminator kind present
    $field: f32 confidence;
    $field: bool has_bom;
    $field: bool has_nul;                # binary-looking content
}

$struct: TextLine { $field: u64 number; $field: u64 byte_offset; $field: str text; $field: LineEnding eol; $field: Option[$buf[u8]] raw; }
$struct: TextReadOptions { $field: TextCharset charset; $field: DecodeErrorMode errors; $field: bool universal_newlines; $field: bool keep_eol; $field: usize max_line_bytes; $field: bool unicode_breaks; }

$cls: "TextFile" {
    $static $method: "read_all_utf8"(str path) -> $handle[Result[str, TextMarkdownError]];                       # ASYNC; strict, BOM stripped
    $static $method: "read_all"(str path, &TextReadOptions opts) -> $handle[Result[str, TextMarkdownError]];     # ASYNC
    $static $method: "read_bytes"(str path) -> $handle[Result[$buf[u8], TextMarkdownError]];                     # ASYNC
    $static $method: "write_normalized"(str path, str content, LineEnding eol) -> $handle[Result[$void, TextMarkdownError]];   # ASYNC
    $static $method: "write_atomic"(str path, str content, LineEnding eol, bool add_bom <- false) -> $handle[Result[$void, TextMarkdownError]];   # ASYNC + SYNC-GATE fsync(file) then rename then fsync(dir)
    $static $method: "append"(str path, str content, LineEnding eol) -> $handle[Result[u64, TextMarkdownError]];  # ASYNC, returns new size; O_APPEND atomic for writes <= PIPE_BUF-sized lines
    $static $method: "detect_encoding"(str path) -> $handle[Result[TextEncodingReport, TextMarkdownError]];       # ASYNC; samples first 64 KiB + last 4 KiB
    $static $method: "detect_encoding_bytes"(&$buf[u8] sample) -> TextEncodingReport;                             # COMPUTE; chardet / charset_normalizer parity
    $static $method: "decode"(&$buf[u8] bytes, TextCharset cs, DecodeErrorMode errors) -> Result[str, TextMarkdownError];   # COMPUTE
    $static $method: "encode"(str s, TextCharset cs, DecodeErrorMode errors) -> Result[$buf[u8], TextMarkdownError];       # COMPUTE
    $static $method: "lines"(str path, &TextReadOptions opts) -> $handle[Result[$stream[TextLine], TextMarkdownError]];    # ASYNC, O(line) memory; $stream per R2-G2-01
    $static $method: "split_lines"(str text, bool keep_eol, bool unicode_breaks) -> $list[str];                   # COMPUTE; str.splitlines()
    $static $method: "head"(str path, usize n) -> $handle[Result[$list[str], TextMarkdownError]];                  # ASYNC, reads only the needed prefix
    $static $method: "tail_lines"(str path, usize n) -> $handle[Result[$list[str], TextMarkdownError]];            # ASYNC, reads backwards in 4 KiB blocks
    $static $method: "count"(str path) -> $handle[Result[TextCounts, TextMarkdownError]];                          # ASYNC; lines / words / chars / bytes (wc parity)
    $static $method: "linecache_getline"(str filename, usize lineno) -> str;                                      # Python linecache.getline; "" when out of range (COMPUTE after cached load)
    $static $method: "linecache_getlines"(str filename) -> $handle[Result[$list[str], TextMarkdownError]];
    $static $method: "linecache_checkcache"(Option[str] filename <- None) -> void;                                # drops entries whose mtime/size changed
    $static $method: "linecache_clearcache"() -> void;
}
$struct: TextCounts { $field: u64 lines; $field: u64 words; $field: u64 chars; $field: u64 bytes; }
```

Memory: `read_all*` allocates `file_size` bytes on `$tier2_dram` (files above `text.mmap_threshold`, default 64 MiB, are `mmap`-ed read-only and decoded lazily; `str` results over the threshold are rope-backed so no second copy is made); `lines` keeps one `max_line_bytes` buffer (default 16 MiB; exceeding it yields `ERR_TXT_LINE_TOO_LONG` instead of unbounded growth).

## 2.4 `fileinput` Parity

```vetra
$struct: FileInputOptions {
    $field: bool inplace;               # redirect stdout into the file being read; backup via backup_ext
    $field: Option[str] backup_ext;     # e.g. ".bak"
    $field: Option[str] encoding;       # Python 3.10+ encoding=
    $field: DecodeErrorMode errors;
    $field: bool binary;                # mode "rb"
    $field: Option[str] decompress;     # "gz" | "bz2" | "xz" | "zst" (replaces fileinput.hook_compressed)
}

$cls: "FileInput" {                     # Python fileinput.FileInput parity
    $static $method: "open"(&$list[str] files, &FileInputOptions opts) -> $handle[Result[FileInput, TextMarkdownError]];     # ASYNC; empty list or "-" reads stdin
    $mtd:"next_line"() -> $handle[Result[Option[str], TextMarkdownError]];
    $mtd:"filename"() -> str;
    $mtd:"lineno"() -> u64;              # cumulative across all files
    $mtd:"filelineno"() -> u64;          # in the current file
    $mtd:"fileno"() -> i32;              # -1 before first line / after close
    $mtd:"isfirstline"() -> bool;
    $mtd:"isstdin"() -> bool;
    $mtd:"nextfile"() -> $handle[Result[$void, TextMarkdownError]];   # skip the rest of the current file
    $mtd:"write_back"(str line) -> $handle[Result[$void, TextMarkdownError]];   # inplace mode: replacement text for the line just read
    $mtd:"close"() -> $handle[Result[$void, TextMarkdownError]];
}
```

`inplace` semantics: the input file is renamed to `<name><backup_ext>` (or an unlinked temp name when no extension), a fresh file with the original mode is created, and `write_back` output goes to it; completion (`nextfile`/`close`) performs `write_atomic`-style fsync and rename; a failure mid-file restores the original, so a crash never leaves a half-rewritten file (stricter than CPython).

## 2.5 `textwrap`, Normalization, Line Index

```vetra
$enum: NormalForm : u8 { Nfc = 0, Nfd = 1, Nfkc = 2, Nfkd = 3 }

$struct: WrapOptions {
    $field: usize width;                     # default 70
    $field: str initial_indent; $field: str subsequent_indent;
    $field: bool expand_tabs;                # default true
    $field: usize tabsize;                   # default 8
    $field: bool replace_whitespace;         # default true
    $field: bool fix_sentence_endings;       # default false
    $field: bool break_long_words;           # default true
    $field: bool break_on_hyphens;           # default true
    $field: bool drop_whitespace;            # default true
    $field: Option[usize] max_lines;
    $field: str placeholder;                 # default " [...]"
    $field: bool east_asian_width;           # count wide chars as 2 columns (Vetra extension)
}

$fn:"text_wrap"(str text, &WrapOptions opts) -> $list[str];                 # textwrap.wrap
$fn:"text_fill"(str text, &WrapOptions opts) -> str;                         # textwrap.fill
$fn:"text_dedent"(str text) -> str;                                          # strips common leading whitespace; whitespace-only lines normalized
$fn:"text_indent"(str text, str prefix, Option[fn(str) -> bool] predicate <- None) -> str;
$fn:"text_shorten"(str text, usize width, str placeholder <- " [...]") -> str;
$fn:"text_normalize"(str text, NormalForm form) -> str;                      # unicodedata.normalize; COMPUTE
$fn:"text_is_normalized"(str text, NormalForm form) -> bool;
$fn:"text_casefold"(str text) -> str;                                        # full Unicode case folding (used for Markdown link labels)
$fn:"text_display_width"(str text, usize tabsize <- 4usize) -> usize;       # columns, tab stops, East Asian wide = 2, combining = 0

$struct: LineCol { $field: u64 line; $field: u64 column; }                    # 1-based line, 1-based column in Unicode scalar values
$cls: "LineIndex" {                                                         # byte offset <-> (line, column) for diagnostics
    $static $method: "build"(str text) -> LineIndex;                          # COMPUTE, O(n) once, then O(log lines) lookups
    $mtd:"line_col"(usize byte_offset) -> LineCol;
    $mtd:"offset"(LineCol lc) -> Option[usize];
    $mtd:"line_count"() -> u64;
    $mtd:"line_range"(u64 line) -> Option[(usize, usize)];
}
```

---

# 3. LIVE LOG TAILER & LOG-LINE PARSERS

## 3.1 `LogTailer`

Semantics mirror `tail -F` (follow by name, retry) with a checkpointable cursor: `follow = ByName` re-opens the path after rotation (rename + create, detected by a changed `(device, inode)` or a new file at the same path), `ByDescriptor` is `tail -f` (stays on the old inode). `copytruncate` rotation is detected when `size < cursor`. Rotated predecessors (`app.log.1`, `app.log.1.gz`) are drained to EOF **before** switching to the new file (no lost lines) when `drain_rotated = true`. Partial lines (no terminator yet) are held back until the terminator arrives or `partial_flush_ms` elapses. Notification uses inotify / kqueue / ReadDirectoryChangesW via `$intr` completions with a polling fallback (`poll_ms`) on network filesystems.

```vetra
$enum: TailFollow : u8 { ByName = 0, ByDescriptor = 1 }

$struct: TailOptions {
    $field: bool start_at_end;
    $field: TailFollow follow;
    $field: bool drain_rotated;
    $field: u64 partial_flush_ms;        # 0 = never emit partial lines
    $field: u64 poll_ms;                 # fallback poll interval
    $field: usize max_line_bytes;
    $field: TextCharset charset;
    $field: DecodeErrorMode errors;
}
$struct: TailCheckpoint { $field: u64 device; $field: u64 inode; $field: u64 offset; $field: u64 lines_emitted; $field: u64 first_line_hash; }   # first_line_hash = xxh3 of first 256 bytes: detects replaced file with recycled inode

$cls: "LogTailer" {
    $static $method: "attach"(str log_path, bool start_at_end) -> $handle[Result[LogTailer, TextMarkdownError]];                       # ASYNC
    $static $method: "attach_with"(str log_path, &TailOptions opts, Option[&TailCheckpoint] resume) -> $handle[Result[LogTailer, TextMarkdownError]];   # ASYNC
    $mtd:"poll_new_lines"(u64 timeout_ms) -> $handle[Result[$list[str], TextMarkdownError]];   # ASYNC; detects file truncation/rotation automatically; empty list on timeout
    $mtd:"next_line"() -> $handle[Result[str, TextMarkdownError]];                                 # ASYNC; completes when a line is available
    $mtd:"stream"() -> $stream[str];                                                               # $stream per R2-G2-01
    $mtd:"checkpoint"() -> TailCheckpoint;                                                             # COMPUTE; persist atomically by the caller
    $mtd:"rotations_seen"() -> u32;
    $mtd:"close"() -> $handle[Result[$void, TextMarkdownError]];
}
```

## 3.2 Log-Line Parsers

| Format | Grammar (summary) | Vetra type |
| :--- | :--- | :--- |
| RFC 5424 syslog | `<PRI>VERSION SP TIMESTAMP SP HOSTNAME SP APP-NAME SP PROCID SP MSGID SP STRUCTURED-DATA [SP MSG]`; `PRI = facility * 8 + severity` (e.g. `<34>` = facility 4 `auth`, severity 2 `crit`); timestamp RFC 3339; `-` is the nil value; SD elements `[id key="value" ...]` with `\"`, `\\`, `\]` escapes | `Syslog5424` |
| RFC 3164 (BSD) | `<PRI>Mmm dd hh:mm:ss HOST TAG[PID]: MSG` (no year, no zone) | `Syslog3164` |
| Apache/nginx CLF / combined | `host ident authuser [dd/Mon/yyyy:hh:mm:ss +zzzz] "METHOD path HTTP/v" status bytes` (combined adds `"referer" "user-agent"`); `-` for absent bytes | `AccessLogEntry` |
| logfmt | `key=value key2="quoted value" flag` (bare key = `true`) | `$dict[str, str]` |
| JSON Lines | one JSON object per line | delegated to [`std-file-json-jsonl-library.md`](std-file-json-jsonl-library.md) |

```vetra
$enum: SyslogFacility : u8 { Kern = 0, User = 1, Mail = 2, Daemon = 3, Auth = 4, Syslog = 5, Lpr = 6, News = 7, Uucp = 8, Cron = 9, AuthPriv = 10, Ftp = 11, Ntp = 12, Audit = 13, Alert = 14, Clock = 15, Local0 = 16, Local1 = 17, Local2 = 18, Local3 = 19, Local4 = 20, Local5 = 21, Local6 = 22, Local7 = 23 }
$enum: SyslogSeverity : u8 { Emergency = 0, Alert = 1, Critical = 2, Error = 3, Warning = 4, Notice = 5, Info = 6, Debug = 7 }

$struct: SdElement { $field: str id; $field: $list[(str, str)] params; }
$struct: Syslog5424 { $field: SyslogFacility facility; $field: SyslogSeverity severity; $field: u8 version; $field: Option[str] timestamp; $field: Option[str] hostname; $field: Option[str] app_name; $field: Option[str] proc_id; $field: Option[str] msg_id; $field: $list[SdElement] structured_data; $field: Option[str] message; }
$struct: Syslog3164 { $field: SyslogFacility facility; $field: SyslogSeverity severity; $field: str timestamp; $field: str hostname; $field: Option[str] tag; $field: Option[u32] pid; $field: str message; }
$struct: AccessLogEntry { $field: str host; $field: Option[str] ident; $field: Option[str] user; $field: str time_raw; $field: str method; $field: str path; $field: str protocol; $field: u16 status; $field: Option[u64] bytes; $field: Option[str] referer; $field: Option[str] user_agent; }

$cls: "LogLineParser" {
    $static $method: "parse_syslog5424"(str line) -> Result[Syslog5424, TextMarkdownError];       # COMPUTE; ERR_TXT_LOG_SYNTAX offset-annotated
    $static $method: "parse_syslog3164"(str line) -> Result[Syslog3164, TextMarkdownError];
    $static $method: "parse_access_log"(str line, bool combined) -> Result[AccessLogEntry, TextMarkdownError];
    $static $method: "parse_logfmt"(str line) -> Result[$dict[str, str], TextMarkdownError];
    $static $method: "format_logfmt"(&$list[(str, str)] pairs) -> str;                              # quotes values containing space, '=' or '"'; escapes '"' and '\'
    $static $method: "pri"(SyslogFacility f, SyslogSeverity s) -> u8;                              # f * 8 + s
}
```

---

# 4. COMMONMARK / GFM MARKDOWN

## 4.1 Feature Matrix (spec coverage)

| Area | Constructs (CommonMark 0.31.2 unless marked GFM/ext) | Vetra support |
| :--- | :--- | :--- |
| Leaf blocks | thematic break (`***`, `---`, `___`), ATX heading (1-6 `#`), setext heading (`===`, `---`), indented code (4 columns; tab stops of 4), fenced code (>= 3 backticks or tildes, info string; closing fence at least as long; backtick-fence info string may not contain a backtick), HTML blocks (7 start conditions), link reference definitions, paragraphs, blank lines | all |
| Container blocks | block quotes, list items, lists (bullet `-`/`+`/`*`; ordered up to 9 digits with `.` or `)`; tight vs loose; changing the bullet char starts a new list; ordered start number preserved) | all; max nesting `MarkdownOptions::max_nesting` (default 64) |
| HTML block kinds | 1 `<script|pre|textarea|style` ends at matching close tag; 2 `<!--` ends `-->`; 3 `<?` ends `?>`; 4 `<!` + letter ends `>`; 5 `<![CDATA[` ends `]]>`; 6 block-level tag names (ends at blank line); 7 any complete open/close tag alone on a line (cannot interrupt a paragraph) | all |
| Inlines | backslash escapes, entity and numeric character references (decimal 1-7 digits, hex 1-6 digits; 0 or > 0x10FFFF -> U+FFFD), code spans, emphasis/strong (left/right-flanking delimiter runs, "rule of 3": when one delimiter can open and close, the run lengths must not sum to a multiple of 3 unless both are multiples of 3), links, images, autolinks (`<scheme:...>`, scheme 2-32 chars; `<user@host>`), raw HTML, hard line break (2+ trailing spaces or backslash), soft line break | all |
| GFM | tables, task list items, strikethrough (`~~x~~`, also single `~x~`), extended autolinks (`www.`, `http(s)://`, bare emails, trailing-punctuation trimming), tagfilter (disallowed raw HTML: `title textarea style xmp iframe noembed noframes script plaintext`: `<` becomes `&lt;`) | `gfm_*` flags |
| GitHub extensions | alerts (`> [!NOTE]`, `TIP`, `IMPORTANT`, `WARNING`, `CAUTION`), footnotes (`[^id]` + definition), math (`$x$`, `$$x$$`, fenced `math`), heading IDs | flags `alerts`, `footnotes`, `math` |
| pulldown-cmark / markdown-it / flexmark extras | smart punctuation (curly quotes, en/em dash `--`/`---`, ellipsis), heading attributes `{#id .class}`, definition lists, superscript/subscript, wiki links `[[page]]`, YAML/TOML metadata blocks, `attr_list`, admonitions (`!!!`), abbreviations | flags; each is an *extension*, off by default except where noted |
| Reference links | label match: Unicode case fold + collapse internal whitespace; first definition wins | `text_casefold` |
| Not provided | Pandoc extensions (citations, raw attributes, fancy lists), MDX ESM/JSX evaluation, Python-Markdown `md_in_html` quirks | N-A |

## 4.2 Options and Presets

```vetra
$enum: MarkdownPreset : u8 { CommonMark = 0, Gfm = 1, Github = 2, Zero = 3 }    # Zero = no rules enabled (markdown-it "zero")

$struct: MarkdownOptions {
    $field: bool gfm_tables; $field: bool gfm_tasklists; $field: bool gfm_strikethrough; $field: bool gfm_autolink; $field: bool gfm_tagfilter;
    $field: bool alerts; $field: bool footnotes; $field: bool math; $field: bool smart_punctuation;
    $field: bool heading_attributes; $field: bool definition_lists; $field: bool superscript_subscript; $field: bool wikilinks;
    $field: bool yaml_frontmatter; $field: bool toml_frontmatter; $field: bool json_frontmatter;
    $field: bool unsafe_html;                 # false: raw HTML is escaped unless sanitized by policy
    $field: bool hard_breaks;                 # soft break rendered as <br /> (GitHub comment mode)
    $field: usize max_nesting;                # default 64
    $field: usize max_input_bytes;            # default 64 MiB
    $field: u8 tab_width;                     # default 4 (spec); other values are not CommonMark-conformant
    $field: Option[str] mdx_mode;             # "opaque_jsx": keep JSX/ESM blocks as HtmlBlock nodes
}

$cls: "MarkdownOptionsOps" {
    $static $method: "preset"(MarkdownPreset p) -> MarkdownOptions;           # Gfm = CommonMark + tables, tasklists, strikethrough, autolink, tagfilter
    $static $method: "validate"(&MarkdownOptions o) -> Result[$void, TextMarkdownError];   # ERR_TXT_INVALID_OPTION
}
```

## 4.3 AST

```vetra
$enum: FrontmatterKind : u8 { None = 0, YamlDash = 1, TomlPlus = 2, JsonObject = 3 }
$enum: CalloutKind : u8 { Note = 0, Tip = 1, Important = 2, Warning = 3, Caution = 4 }
$enum: ListKind : u8 { Bullet = 0, OrderedDot = 1, OrderedParen = 2 }
$enum: TableAlign : u8 { None = 0, Left = 1, Center = 2, Right = 3 }
$enum: HeadingStyle : u8 { Atx = 0, Setext = 1 }

$struct: SourceSpan { $field: usize start; $field: usize end; $field: u64 line; $field: u64 column; }   # byte offsets into the source, 1-based line/column

$enum: MarkdownNode {
    Document($list[MarkdownNode]),
    Heading(u8, str, str),                       # level 1..6, text, URL slug (legacy compact form, kept)
    HeadingFull(HeadingNode),                          # level, style, inlines, slug, explicit {#id .class}, span
    Paragraph($list[MarkdownNode]),
    CodeFence(str, str, SourceSpan),             # lang_tag, body, span (legacy compact form, kept)
    CodeIndented(str, SourceSpan),
    HtmlBlock(str, u8, SourceSpan),                 # raw html, start-condition kind 1..7
    ThematicBreak(SourceSpan),
    BlockQuote($list[MarkdownNode]),
    List(ListNode),
    ListItem($list[MarkdownNode]),
    Table($list[str], $list[$list[str]]),              # GFM headers + rows (legacy compact form, kept)
    TableFull(TableNode),                              # alignments + inline cells + spans
    TaskListItem(bool, str),                        # [x] / [ ] (legacy compact form, kept)
    CalloutAlert(CalloutKind, $list[MarkdownNode]),      # > [!NOTE] ...
    MathBlock(bool, str),                           # display=true $$...$$ or inline $...$
    FootnoteDefinition(str, $list[MarkdownNode]),
    DefinitionList($list[($list[MarkdownNode], $list[$list[MarkdownNode]])]),
    LinkRefDef(str, str, Option[str]),        # normalized label, destination, title
    Emphasis($list[MarkdownNode]),
    Strong($list[MarkdownNode]),
    Strikethrough($list[MarkdownNode]),
    CodeSpan(str),
    Link(str, str, Option[str]),              # text, destination, title (legacy compact form, kept)
    LinkFull(LinkNode),                                # inline children, dest, title, ref label, autolink flag
    Image(ImageNode),
    Autolink(str, bool),                            # url, is_email
    FootnoteRef(str),
    RawHtmlInline(str),
    Superscript($list[MarkdownNode]),
    Subscript($list[MarkdownNode]),
    WikiLink(str, Option[str]),                  # target, label
    SoftBreak,
    HardBreak,
    TextRun(str)
}

$struct: HeadingNode { $field: u8 level; $field: HeadingStyle style; $field: $list[MarkdownNode] inlines; $field: str slug; $field: Option[str] explicit_id; $field: $list[str] classes; $field: SourceSpan span; }
$struct: ListNode    { $field: ListKind kind; $field: Option[u32] start; $field: bool tight; $field: $list[MarkdownNode] items; }
$struct: TableNode   { $field: $list[TableAlign] aligns; $field: $list[$list[MarkdownNode]] header; $field: $list[$list[$list[MarkdownNode]]] rows; $field: SourceSpan span; }
$struct: LinkNode    { $field: $list[MarkdownNode] children; $field: str destination; $field: Option[str] title; $field: Option[str] ref_label; }
$struct: ImageNode   { $field: str alt; $field: str destination; $field: Option[str] title; }

$struct: TocEntry {
    $field: u8 level;
    $field: str title;
    $field: str anchor_slug;
    $field: u32 line_number;
}
```

(The compact legacy variants `Heading`, `CodeFence`, `Table`, `TaskListItem`, `Link` are retained for source compatibility; the parser emits the `*Full` forms when invoked through `parse_with_spans` (and the compact forms otherwise).)

## 4.4 Documents, Events and Rendering

```vetra
$enum: MarkdownTag { Paragraph, Heading(u8), BlockQuote, CodeBlock(Option[str]), List(Option[u32]), Item, FootnoteDefinition(str), Table, TableHead, TableRow, TableCell, Emphasis, Strong, Strikethrough, Link(str, Option[str]), Image(str, Option[str]), Alert(CalloutKind), DefinitionList, DefinitionTerm, DefinitionDetails }
$enum: MarkdownEvent { Start(MarkdownTag), End(MarkdownTag), Text(str), Code(str), Html(str), InlineHtml(str), FootnoteRef(str), SoftBreak, HardBreak, Rule, TaskListMarker(bool), InlineMath(str), DisplayMath(str) }

$cls: "MarkdownParser" {                         # pulldown-cmark-style pull parser: O(1) memory per event
    $static $method: "events"(str md_src, &MarkdownOptions opts) -> Result[$iter[MarkdownEvent], TextMarkdownError];      # COMPUTE; lazy
    $static $method: "events_with_offsets"(str md_src, &MarkdownOptions opts) -> Result[$iter[(MarkdownEvent, SourceSpan)], TextMarkdownError];
    $static $method: "push_html"(str md_src, &MarkdownOptions opts) -> Result[str, TextMarkdownError];                   # events -> HTML, no AST built (streaming renderer)
}

$cls: "MarkdownDocument" {
    $attr: frontmatter_kind: FrontmatterKind;
    $attr: frontmatter_raw: Option[str];
    $attr: ast_root: MarkdownNode;
    $attr: link_refs: $dict[str, (str, Option[str])];       # normalized label -> (dest, title)
    $attr: footnotes: $list[str];

    $static $method: "parse_file"(str path, bool enable_gfm) -> $handle[Result[MarkdownDocument, TextMarkdownError]];     # ASYNC
    $static $method: "parse_str"(str md_src, bool enable_gfm) -> Result[MarkdownDocument, TextMarkdownError];            # COMPUTE
    $static $method: "parse_with"(str md_src, &MarkdownOptions opts) -> Result[MarkdownDocument, TextMarkdownError];
    $static $method: "parse_with_spans"(str md_src, &MarkdownOptions opts) -> Result[MarkdownDocument, TextMarkdownError];
    $mtd:"extract_toc"() -> $list[TocEntry];
    $mtd:"extract_toc_range"(u8 min_level, u8 max_level) -> $list[TocEntry];
    $mtd:"render_toc_markdown"(u8 min_level <- 1u8, u8 max_level <- 6u8) -> str;
    $mtd:"render_html"(bool sanitize_xss) -> str;
    $mtd:"render_html_with"(&HtmlRenderOptions opts) -> str;
    $mtd:"render_ansi_terminal"(u16 max_cols) -> str;
    $mtd:"render_plaintext"() -> str;                       # strips markup; tables as tab-separated; code verbatim
    $mtd:"to_markdown_canonical"() -> str;                  # normalizing formatter (idempotent: format(format(x)) == format(x))
    $mtd:"walk"(fn(&MarkdownNode, u32 depth) -> bool visitor) -> void;      # pre-order; returning false skips children
    $mtd:"transform"(fn(MarkdownNode) -> MarkdownNode f) -> MarkdownDocument;   # post-order structural map
    $mtd:"links"() -> $list[LinkInfo];                         # every link/image/autolink with span
    $mtd:"unresolved_references"() -> $list[str];              # [text][label] with no definition
    $mtd:"word_count"() -> u64;
    $mtd:"find_heading"(str slug) -> Option[SourceSpan];
}
$struct: LinkInfo { $field: str destination; $field: Option[str] title; $field: bool is_image; $field: bool is_autolink; $field: SourceSpan span; }

$struct: HtmlRenderOptions {
    $field: bool sanitize;                   # default true
    $field: SanitizePolicy policy;
    $field: bool heading_ids;                # id="slug" on headings (github-slugger rules)
    $field: bool heading_anchor_links;       # <a class="anchor" href="#slug">
    $field: bool xhtml;                      # <br /> and <hr /> (CommonMark reference output) vs <br>/<hr>
    $field: bool source_positions;           # data-sourcepos="line:col-line:col"
    $field: bool highlight_code;             # emit class="language-<lang>" and, with a Highlighter, token spans
    $field: bool footnote_backrefs;
    $field: Option[str] base_url;            # resolves relative links/images
    $field: Option[str] link_rel;            # e.g. "noopener noreferrer nofollow"
}
```

Rendering contract (CommonMark reference output): block elements are separated by `\n`; `<pre><code class="language-x">` for fenced code with info string `x` (first word of the info string); soft break = `\n`; hard break = `<br />\n`; loose list items wrap content in `<p>`; empty `href` allowed. All text is HTML-escaped for `& < > "` (and `'` is left alone in text). URLs are percent-encoded per the reference implementation (`normalize_uri`: non-ASCII UTF-8 bytes `%XX`, `\` becomes `%5C`, existing `%XX` kept).

## 4.5 Sanitizer

```vetra
$struct: SanitizePolicy {
    $field: $list[str] allowed_tags;         # default: a abbr b blockquote br code dd del details div dl dt em h1-h6 hr i img input kbd li ol p pre q s samp small span strike strong sub summary sup table tbody td tfoot th thead tr tt u ul
    $field: $list[(str, $list[str])] allowed_attrs;     # per tag: a: href title; img: src alt title width height; input: type checked disabled; * : class id lang dir
    $field: $list[str] allowed_url_schemes;  # default: http https mailto tel ftp; relative URLs allowed
    $field: bool allow_data_images;          # data:image/png|jpeg|gif|webp only; never data:text/html, data:image/svg+xml
    $field: bool strip_comments;             # default true
    $field: bool escape_disallowed;          # true: <script> becomes &lt;script&gt; (GFM tagfilter style); false: drop element and its text
    $field: bool force_rel_nofollow_on_external;
}
$cls: "HtmlSanitizer" {
    $static $method: "default_policy"() -> SanitizePolicy;
    $static $method: "strict_policy"() -> SanitizePolicy;                       # no raw HTML at all, no images from other origins
    $static $method: "sanitize"(str html, &SanitizePolicy policy) -> Result[str, TextMarkdownError];   # COMPUTE; HTML5 tokenizer based, never regex based
}
```

The sanitizer tokenizes with the HTML5 tokenization rules (so `<scr<script>ipt>`, unclosed tags, `<svg><script>`, nested `<math>`/`<svg>` namespaces, `&#x6A;avascript:` obfuscation, whitespace/control characters inside `javascript:` schemes, mixed-case `JaVaScRiPt:` are all handled by decoding references and stripping ASCII whitespace/controls from the scheme before matching) and **re-serializes** from tokens; it never edits the input string in place.

## 4.6 Slugs, TOC and Frontmatter

GitHub-compatible slug algorithm (`github-slugger`): lower-case the heading's *text content* (inline markup stripped), remove every character that is not a letter, number, `_`, `-` or space (Unicode-aware, emoji removed), replace each space with `-` (no collapsing), and de-duplicate within a document by appending `-1`, `-2`, ... to later occurrences (the first keeps the bare slug). Example: headings `Intro`, `Intro`, `Intro` yield `intro`, `intro-1`, `intro-2`; `Hello, World!` yields `hello-world`; `C++ & Rust` yields `c--rust`. An explicit `{#custom-id}` (when `heading_attributes`) overrides the slug and is itself de-duplicated.

```vetra
$struct: SlugTable { $field: $dict[str, u32] seen; }
$cls: "Slugger" {
    $static $method: "new"() -> SlugTable;
    $static $method: "slug"(&mut SlugTable table, str heading_text) -> str;         # stateful: appends -N on duplicates
    $static $method: "slug_once"(str heading_text) -> str;                          # stateless
    $static $method: "reset"(&mut SlugTable table) -> void;
}

$struct: Frontmatter { $field: FrontmatterKind kind; $field: str raw; $field: str body_without_frontmatter; $field: SourceSpan span; }
$cls: "FrontmatterParser" {
    $static $method: "split"(str source) -> Result[Option[Frontmatter], TextMarkdownError];       # COMPUTE; --- ... --- (YAML), +++ ... +++ (TOML), { ... } on first line (JSON); closing fence required: ERR_TXT_FRONTMATTER_SYNTAX
    $static $method: "join"(&Frontmatter fm, str body) -> str;
}
```

Frontmatter rules: the opening fence must be the very first bytes of the document after an optional BOM; the YAML fence is `---` followed only by trailing whitespace, closed by `---` or `...` on its own line; TOML uses `+++`; a JSON object frontmatter ends where the first top-level `}` closes. The payload is returned raw: parsing it is delegated to [`std-file-yaml-toml-ini-library.md`](std-file-yaml-toml-ini-library.md) / [`std-file-json-jsonl-library.md`](std-file-json-jsonl-library.md) (this library never evaluates YAML tags).

## 4.7 reStructuredText Bridge

```vetra
$cls: "RstDocument" {
    $static $method: "parse_str"(str src) -> Result[MarkdownDocument, TextMarkdownError];              # COMPUTE; docutils *subset* mapped onto MarkdownNode
    $static $method: "parse_file"(str path) -> $handle[Result[MarkdownDocument, TextMarkdownError]];   # ASYNC
}
```

Supported subset: section titles (underline/overline adornments, level assigned by first-seen adornment order), paragraphs, bullet (`-`, `*`, `+`) and enumerated lists (`1.`, `#.`, `(a)`), definition lists, literal blocks (`::`), line blocks (`|`), block quotes (indentation), `..` comments, hyperlink targets and references (`` `text <url>`_ ``), inline roles `:emphasis:`/`*x*`, `**strong**`, ```literal```, directives `note`/`warning`/`tip`/`important`/`caution` (mapped to `CalloutAlert`), `code-block`/`code`/`sourcecode` (mapped to `CodeFence`), `image`, `toctree` (kept as opaque), simple and grid tables. Unknown directives become `HtmlBlock("<!-- rst:directive name -->")` and are reported in `unresolved_references`; syntax errors return `ERR_TXT_RST_SYNTAX` with line numbers.

---

# 5. `difflib` MATCHING, DIFF ALGORITHMS, OUTPUT FORMATS, PATCH & MERGE

## 5.1 Matching

`SequenceMatcher` finds the longest contiguous matching block (`find_longest_match`) then recurses left and right (Ratcliff/Obershelp "gestalt" pattern matching). `ratio() = 2 * M / T` with `M` matched elements and `T` total elements of both sequences; `SequenceMatcher(None, "abcd", "bcde").ratio() == 0.75` (matched block `bcd`, `2*3/8`). `quick_ratio` and `real_quick_ratio` are upper bounds computed from multiset intersection and lengths. **Autojunk**: for sequences of 200 or more items, an element appearing in more than 1% of positions (`n/100 + 1`) is "popular" and ignored as a match anchor (it can still extend a match); `autojunk = false` disables this. `isjunk` marks elements that are never anchors. `get_close_matches(word, possibilities, n = 3, cutoff = 0.6)` returns the best `n` by ratio at or above cutoff, best first (`get_close_matches("appel", ["ape", "apple", "peach", "puppy"])` is `["apple", "ape"]`).

## 5.2 Algorithms

| `DiffAlgorithm` | Properties | Use |
| :--- | :--- | :--- |
| `Myers` | O(ND) time, O(N) space with linear-space refinement; minimal edit script | default for `unified_diff` |
| `Patience` | anchors on lines unique to both sides (longest increasing subsequence), then recurses; yields readable diffs for code moves | `git diff --patience` parity |
| `Histogram` | patience variant that picks the lowest-frequency common line; falls back to Myers when every line occurs > 64 times | `git diff --histogram` parity |
| `Ratcliff` | the `difflib.SequenceMatcher` algorithm (not minimal) | Python-compatible opcodes |

```vetra
$enum: DiffAlgorithm : u8 { Myers = 0, Patience = 1, Histogram = 2, Ratcliff = 3 }
$enum: OpTag : u8 { Equal = 0, Replace = 1, Delete = 2, Insert = 3 }

$struct: DiffMatch { $field: usize a; $field: usize b; $field: usize size; }
$struct: DiffOpcode { $field: str tag; $field: usize i1; $field: usize i2; $field: usize j1; $field: usize j2; }   # tag: "equal" | "replace" | "delete" | "insert"
$struct: DiffOptions { $field: DiffAlgorithm algorithm; $field: bool ignore_whitespace; $field: bool ignore_case; $field: bool ignore_blank_lines; $field: usize context; $field: Option[u64] deadline_ms; }

$cls: "SequenceMatcher" {                       # Python difflib.SequenceMatcher parity
    $static $method: "new"(&$list[str] a, &$list[str] b, bool autojunk) -> SequenceMatcher;
    $static $method: "with_junk"(&$list[str] a, &$list[str] b, Option[fn(&str) -> bool] isjunk, bool autojunk) -> SequenceMatcher;
    $mtd:"set_seqs"(&$list[str] a, &$list[str] b) -> void;
    $mtd:"set_seq1"(&$list[str] a) -> void;
    $mtd:"set_seq2"(&$list[str] b) -> void;                  # caches the b2j index: reuse for 1 b against many a
    $mtd:"find_longest_match"(usize alo, usize ahi, usize blo, usize bhi) -> DiffMatch;
    $mtd:"ratio"() -> f64;
    $mtd:"quick_ratio"() -> f64;
    $mtd:"real_quick_ratio"() -> f64;
    $mtd:"get_matching_blocks"() -> $list[DiffMatch];                 # ends with the (len(a), len(b), 0) sentinel
    $mtd:"get_opcodes"() -> $list[DiffOpcode];
    $mtd:"get_grouped_opcodes"(usize n_context) -> $list[$list[DiffOpcode]];
}

$cls: "Differ" {                    # Python difflib.Differ & HtmlDiff parity
    $static $method: "compare"(&$list[str] a, &$list[str] b) -> $list[str];                 # lines prefixed "- ", "+ ", "  ", "? " (intraline hints)
    $static $method: "restore"(&$list[str] delta, u8 which_1_or_2) -> $list[str];
    $static $method: "html_diff_table"(&$list[str] fromlines, &$list[str] tolines, str fromdesc, str todesc, bool context, usize numlines) -> str;
    $static $method: "html_diff_file"(&$list[str] fromlines, &$list[str] tolines, str fromdesc, str todesc, bool context, usize numlines, usize tabsize <- 8usize, usize wrapcolumn <- 0usize) -> str;   # HtmlDiff.make_file
}

$fn:"is_line_junk"(str line) -> bool;                  # IS_LINE_JUNK: blank or a lone '#'
$fn:"is_character_junk"(char ch) -> bool;              # IS_CHARACTER_JUNK: space or tab
$fn:"diff_lines"(&$list[str] a, &$list[str] b, &DiffOptions opts) -> $list[DiffOpcode];
$fn:"diff_words"(str a, str b) -> $list[DiffOpcode];     # Unicode word-boundary tokens (UAX #29)
$fn:"diff_chars"(str a, str b) -> $list[DiffOpcode];     # grapheme clusters (UAX #29)
$fn:"diff_bytes"(&$buf[u8] a, &$buf[u8] b, &$list[u8] ignored <- []) -> $list[DiffOpcode];   # difflib.diff_bytes analogue over byte lines
```

## 5.3 Output Formats

`unified_diff` follows GNU unified format: `--- fromfile[<TAB>fromdate]`, `+++ tofile[<TAB>todate]`, then hunks `@@ -l,s +l,s @@` where a range of length 1 prints `l` alone and an empty range prints the start as the line *before* (`-0,0` for an empty file); lines are prefixed by ` `, `-`, `+`; `\ No newline at end of file` marks a missing final newline. `context_diff` uses `*** from` / `--- to`, `***************`, `*** l,s ****` and `--- l,s ----` with `! ` for changed lines. `ndiff` emits `Differ` output.

```vetra
$fn:"compute_unified_diff"(str orig_label, str new_label, str orig_text, str new_text) -> str;
$fn:"unified_diff"(&$list[str] a, &$list[str] b, str fromfile, str tofile, usize n) -> $list[str];
$fn:"unified_diff_with"(&$list[str] a, &$list[str] b, str fromfile, str tofile, str fromdate, str todate, usize n, &DiffOptions opts) -> $list[str];
$fn:"context_diff"(&$list[str] a, &$list[str] b, str fromfile, str tofile, usize n) -> $list[str];
$fn:"ndiff"(&$list[str] a, &$list[str] b) -> $list[str];
$fn:"get_close_matches"(str word, &$list[str] possibilities, usize n, f64 cutoff) -> $list[str];
```

## 5.4 Patch and Merge

```vetra
$struct: PatchHunk { $field: usize old_start; $field: usize old_len; $field: usize new_start; $field: usize new_len; $field: $list[str] lines; }
$struct: FilePatch { $field: str old_path; $field: str new_path; $field: $list[PatchHunk] hunks; $field: bool is_new_file; $field: bool is_deleted; $field: bool no_newline_old; $field: bool no_newline_new; }
$struct: ApplyOptions { $field: u8 fuzz; $field: bool reverse; $field: bool ignore_whitespace; $field: i32 strip; }    # fuzz = context lines allowed to mismatch (patch -F, default 2)
$struct: ApplyReport { $field: str result; $field: $list[(usize, i64)] applied_hunks; $field: $list[usize] rejected_hunks; }   # (hunk index, offset applied at)

$struct: Merge3Result { $field: str merged; $field: u32 conflicts; }
$enum: ConflictStyle : u8 { Merge = 0, Diff3 = 1 }

$cls: "PatchTool" {
    $static $method: "parse"(str unified_patch) -> Result[$list[FilePatch], TextMarkdownError];                       # COMPUTE; ERR_TXT_PATCH_MALFORMED on bad hunk header/counts
    $static $method: "apply"(str orig_text, &FilePatch patch, &ApplyOptions opts) -> Result[ApplyReport, TextMarkdownError];
    $static $method: "merge3"(str base, str ours, str theirs, ConflictStyle style, str ours_label <- "ours", str theirs_label <- "theirs") -> Merge3Result;   # diff3; markers <<<<<<< / ||||||| / ======= / >>>>>>>
}
$fn:"apply_unified_patch"(str orig_text, str unified_patch) -> Result[str, TextMarkdownError];     # strict (fuzz = 0); ERR_TXT_PATCH_HUNK_MISMATCH on any context mismatch
```

Apply rules: hunks are located by exact context first, then by searching up to `max_offset` (default 1000 lines) both directions for a unique match, then with `fuzz` leading/trailing context lines dropped (as GNU `patch`); trailing-newline flags are honoured; rejects are reported, never silently dropped; `strict` `apply_unified_patch` returns `ERR_TXT_PATCH_HUNK_MISMATCH` on the first failing hunk and leaves the input untouched (pure function). `merge3` marks conflicts only where both sides changed the same base region differently; identical changes on both sides merge cleanly.

---

# 6. FORMAL STATE MACHINE: MARKDOWN & LOG STREAMING (`markdown_ast_streaming_fsm`)

- **Strict Invariant**: Every individual state MUST strictly be defined as an individual `$struct: $state_*`.

```vetra
$struct: $state_txt_bom_normalized  { $id: 0; $name: "TXT_BOM_EOL_NORMALIZED"; }
$struct: $state_md_frontmatter_read { $id: 1; $name: "MD_FRONTMATTER_EXTRACTED"; }
$struct: $state_md_block_scanning   { $id: 2; $name: "MD_BLOCK_LEXER_ACTIVE"; $fence_open: bool; }
$struct: $state_md_inline_resolved  { $id: 3; $name: "MD_GFM_INLINE_RESOLVED"; }
$struct: $state_md_ast_ready        { $id: 4; $name: "MD_AST_AND_TOC_READY"; }
$struct: $state_md_xss_sanitized_emitted {
    $id: 5;
    $name: "MD_HTML_XSS_SANITIZED_AND_RENDERED";
    $toc_headings: usize;
}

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
    $transition: ($from <- &$state_md_ast_ready, $to <- &$state_md_xss_sanitized_emitted, $guard <- (html_rendered_and_sanitized == true)) {
        $current_state <- &$state_md_xss_sanitized_emitted;
    }
}
```

The two-pass structure matches CommonMark's reference parser: pass 1 (block structure) consumes lines and collects link reference definitions; pass 2 (inline parsing) runs per leaf block with the delimiter-stack algorithm for emphasis and the bracket stack for links/images. The tailer's FSM is the small cycle `Attached -> Following -> RotationDetected -> Draining -> Following` described in section 3.1 and carried by `LogTailer` internal states (not exported).

---

# 7. SYNTAX-HIGHLIGHTED CODE FENCES, PIPELINE & WORKED EXAMPLES

```vetra
# vmem tier placement: $tier2_dram (decorator form removed; not defined by conventions, R2-D5-02)
$fn: "compile_gfm_markdown_pipeline"(str md_source) -> Result[(str, $list[TocEntry]), TextMarkdownError] {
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
    $var: $list[TocEntry] toc <- doc.extract_toc();
    $var: str html <- doc.render_html(true);
    $ret 0;
}
```

Worked example 1: static-site page build (frontmatter, TOC, sanitized HTML with heading anchors, link check):

```vetra
$struct: BuiltPage { $field: str title; $field: str html; $field: $list[TocEntry] toc; $field: $list[str] broken_refs; }

$async $fn:"build_page"(str path) -> Result[BuiltPage, TextMarkdownError] {
    $var: str src <- TextFile::read_all_utf8(path).await?;
    $var: Option[Frontmatter] fm <- FrontmatterParser::split(&src)?;
    $var: str body <- fm.as_ref().map($lambda(f): f.body_without_frontmatter.clone()).unwrap_or(src.clone());
    $var: MarkdownOptions opts <- MarkdownOptionsOps::preset(MarkdownPreset::Github);
    opts.footnotes <- true;
    $var: MarkdownDocument doc <- MarkdownDocument::parse_with(&body, &opts)?;
    $var: HtmlRenderOptions ro <- HtmlRenderOptions {
        sanitize: true, policy: HtmlSanitizer::default_policy(), heading_ids: true, heading_anchor_links: true,
        xhtml: true, source_positions: false, highlight_code: true, footnote_backrefs: true,
        base_url: Some("/docs/"), link_rel: Some("noopener noreferrer")
    };
    $var: $list[TocEntry] toc <- doc.extract_toc_range(2u8, 3u8);
    $ret Ok(BuiltPage { title: toc.first().map($lambda(t): t.title.clone()).unwrap_or(""), html: doc.render_html_with(&ro), toc: toc, broken_refs: doc.unresolved_references() });
}
```

Worked example 2: rotation-safe log shipper with checkpoint (lines delivered at least once, order preserved across rotation):

```vetra
$async $fn:"ship_logs"(str log_path, str ckpt_path, fn(&$list[str]) -> $handle[Result[$void, TextMarkdownError]] sink) -> Result[$void, TextMarkdownError] {
    $var: Option[TailCheckpoint] resume <- load_checkpoint(&ckpt_path);                 # caller-defined, tiny file
    $var: TailOptions o <- TailOptions { start_at_end: false, follow: TailFollow::ByName, drain_rotated: true,
                                         partial_flush_ms: 2000u64, poll_ms: 1000u64, max_line_bytes: 1_048_576usize,
                                         charset: TextCharset::Utf8, errors: DecodeErrorMode::Replace };
    $var: LogTailer t <- LogTailer::attach_with(&log_path, &o, resume.as_ref()).await?;
    $loop {
        $var: $list[str] batch <- t.poll_new_lines(5_000u64).await?;
        $if (batch.len() > 0usize) {
            sink(&batch).await?;                                  # deliver first ...
            TextFile::write_atomic(&ckpt_path, &encode_checkpoint(&t.checkpoint()), LineEnding::LfUnix, false).await?;   # ... then persist the cursor
        }
    }
}
```

Worked example 3: fuzzy "did you mean" and a reviewable diff:

```vetra
$fn:"suggest_command"(str typed, &$list[str] known) -> Option[str] {
    $ret get_close_matches(typed, known, 1usize, 0.6f64).first().cloned();
}

$fn:"review_diff"(str old_text, str new_text) -> str {
    $var: $list[str] a <- TextFile::split_lines(&old_text, true, false);
    $var: $list[str] b <- TextFile::split_lines(&new_text, true, false);
    $var: DiffOptions o <- DiffOptions { algorithm: DiffAlgorithm::Patience, ignore_whitespace: false, ignore_case: false, ignore_blank_lines: false, context: 3usize, deadline_ms: Some(200u64) };
    $ret unified_diff_with(&a, &b, "a/doc.md", "b/doc.md", "", "", 3usize, &o).join("");
}
```

---

# 8. ERROR TAXONOMY (`TextMarkdownError`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `TextMarkdownError` -> `@error_band("E8680..E8699")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start (absolute discriminants); band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8. The band is now 15 of 20 used (`E8695`-`E8699` free). The first four variants were previously spelled `InvalidCharset`, `FrontmatterSyntax`, `PatchHunkMismatch`, `NestingLimit`; codes and meanings are unchanged.

```vetra
@error_band("E8680..E8699")
$enum: TextMarkdownError : u16 {
    ERR_TXT_INVALID_CHARSET     = 8680,   # Malformed UTF-8/UTF-16 byte sequence under strict decoding (byte offset attached)
    ERR_TXT_FRONTMATTER_SYNTAX  = 8681,   # Unclosed YAML/TOML/JSON frontmatter fence ('---' / '+++' / '{')
    ERR_TXT_PATCH_HUNK_MISMATCH = 8682,   # apply_unified_patch context lines do not match target file
    ERR_TXT_NESTING_LIMIT       = 8683,   # Markdown blockquote/list nesting > max_nesting (default 64)
    ERR_TXT_IO                  = 8684,   # wrapped OS error (open/read/write/rename/fsync); cause attached
    ERR_TXT_UNSUPPORTED_ENCODING = 8685,  # named charset not available in std-encoding
    ERR_TXT_PATCH_MALFORMED     = 8686,   # unified/context diff text cannot be parsed (bad hunk header or counts)
    ERR_TXT_LINE_TOO_LONG       = 8687,   # a line exceeded max_line_bytes (reader/tailer)
    ERR_TXT_TAIL_TARGET_GONE    = 8688,   # followed file vanished and did not reappear within the retry window
    ERR_TXT_INVALID_OPTION      = 8689,   # contradictory MarkdownOptions / WrapOptions / TailOptions
    ERR_TXT_RST_SYNTAX          = 8690,   # reStructuredText structure error (line attached)
    ERR_TXT_LIMIT_EXCEEDED      = 8691,   # input larger than max_input_bytes or diff deadline exceeded
    ERR_TXT_LOG_SYNTAX          = 8692,   # syslog/CLF/logfmt line does not match its grammar (offset attached)
    ERR_TXT_RANGE_INVALID       = 8693,   # LineIndex / opcode range outside the text
    ERR_TXT_UNSAFE_URL_SCHEME   = 8694    # strict sanitizer policy rejected a link scheme (javascript:, vbscript:, data:text/html)
}
```

---

# 9. OWNERSHIP, THREAD-SAFETY, COMPLEXITY & RESOURCE LIMITS

| Type / Class | Ownership & Memory | Thread-Safety | Complexity | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `TextFile` / `FileInput` / `LogTailer` | Owns OS file handle + line buffer; closes on `$drop` | mutating operations; the static functions are `Send + Sync` | O(bytes) | `LogTailer` detects inode rotation (`logrotate`) and `copytruncate` |
| `LineIndex` | Owns a sorted `$list[usize]` of line starts | `Send + Sync` (immutable) | build O(n), lookup O(log lines) | shared by diagnostics and the Markdown source positions |
| `SequenceMatcher` / `Differ` | Owns line/token slices + b2j index / Myers or Patience DP state | read-only operations after `set_seqs` | Ratcliff O(n^2) worst, O(n) typical; Myers O(ND); Patience O(N log N) | `get_close_matches` caches `seq2`, O(P * ratio) for P possibilities |
| `MarkdownParser` (events) | O(nesting) state, no AST | mutating iterator | linear in input | streaming renderer needs O(block) memory |
| `MarkdownDocument` | Owns arena-allocated CommonMark/GFM AST | `Send + Sync` (immutable read) | Parse O(bytes) linear-time; render O(nodes) | No quadratic backtracking on pathological inputs |
| `HtmlSanitizer` | no retained state | `Send + Sync` | O(bytes) | allocation = output size |

Resource limits (all configurable, defaults shown): `max_input_bytes` 64 MiB, `max_nesting` 64, `max_line_bytes` 16 MiB, link reference definitions per document 100 000, footnotes 10 000, emphasis delimiter stack 100 000 entries (beyond it delimiters degrade to literal text, as `cmark` does), diff `deadline_ms` unbounded by default but `review`-style helpers use 200 ms and fall back to a non-minimal greedy script.

---

# 10. EDGE CASES & NORMATIVE BEHAVIOURS

| Case | Required Behavior |
| :--- | :--- |
| CRLF vs LF (`LineEnding`) | `TextFile` normalizes `\r\n` -> `\n` by default (`universal_newlines`); `raw` mode preserves exact bytes; a lone `\r` is a terminator in universal mode and ordinary data in raw mode |
| BOM + `write_normalized` | BOM is written only when `add_bom`/`Utf8Bom` is explicit; UTF-16/32 writes always include the BOM unless the charset is the BE/LE-explicit form |
| Invalid UTF-8 under `Strict` | `ERR_TXT_INVALID_CHARSET` with the first bad byte offset; `Replace` substitutes U+FFFD per maximal subpart (W3C/Unicode "maximal subpart" practice) |
| XSS in Markdown raw HTML (`render_html(sanitize=true)`) | Strips `<script>`, `<iframe>`, `on*` event attributes, and `javascript:` / `vbscript:` / `data:text/html` URIs; also `<svg>`/`<math>` script contexts and `style` attributes with `expression()`/`url(javascript:)` |
| Pathological `***...` or `[[[...` Markdown | Linear-time delimiter stack with `max_nesting = 64` cap (immune to ReDoS / O(n^2) blowup); a 1 MiB run of `[` renders as literal text in < 50 ms |
| `LogTailer` file truncation | Detects `file_size < cursor` and resets cursor to `0` automatically; emits a `rotation` event |
| Tailer on a recycled inode | `first_line_hash` mismatch forces a rescan from 0 instead of resuming at a stale offset |
| Setext vs thematic break | `Foo\n---` is an `h2`; `---` after a blank line is a thematic break; `Foo\n- - -` is a paragraph then a thematic break |
| Tabs in lists/code | tab stops of 4 columns; `->foo` code blocks keep the tab's remaining columns as spaces inside the code text |
| Reference labels | `[Foo]` matches `[foo]: /url` and `[F  oo]` (case fold, internal whitespace collapse); label content over 999 characters is not a label |
| Emphasis rule of 3 | `foo***bar**` style ambiguities resolved per spec 6.2 (`<strong>`/`<em>` nesting follows the reference implementation) |
| Heading slug collisions | `# A`, `## A`, `### A` -> `a`, `a-1`, `a-2`; an explicit `{#a-1}` earlier in the doc is reserved before auto slugs are assigned |
| `unified_diff` of identical inputs | yields no lines (empty `Vec`), not an empty header |
| Diff of inputs without final newline | last line carries `\ No newline at end of file`; patch apply preserves absence of newline |
| `get_close_matches` with `n = 0` | `ERR_TXT_INVALID_OPTION` (Python raises `ValueError`) |
| Autolink trailing punctuation (GFM) | trailing `?!.,:*_~` and an unmatched trailing `)` are excluded from the URL; `&entity;` suffixes excluded |
| Markdown in `.mdx` | JSX blocks (lines starting with `<Component` or `import`/`export`) are `HtmlBlock` kind 7 nodes and are re-emitted verbatim by `to_markdown_canonical` |

---

# 11. SECURITY NOTES

- **HTML output is untrusted by default**: `render_html` sanitizes unless `sanitize_xss = false` *and* `MarkdownOptions::unsafe_html = true` both hold (two explicit opt-ins); untrusted input must never use that combination. The GFM tagfilter alone is not a sanitizer and is documented as such.
- **URL schemes**: allow-list (`http`, `https`, `mailto`, `tel`, `ftp`) after entity decoding and stripping ASCII whitespace/controls; `javascript:`, `vbscript:`, `data:` (except allowed images) are rejected; relative URLs are resolved against `base_url` without letting `//host` or `\\host` escape it.
- **Algorithmic complexity**: parser, delimiter processing, link resolution and the sanitizer are linear-time; `SequenceMatcher` is O(n^2) worst case, so untrusted-input callers must pass `deadline_ms` or use `Myers` with a size cap (`diff_lines` rejects `N * M` above `diff.max_cells`, default 4e8, with `ERR_TXT_LIMIT_EXCEEDED`).
- **Billion-laughs-style inputs**: footnote and reference expansion is bounded (reference definitions can be referenced many times but the output size cap `max_output_bytes` = 16x input applies).
- **Path handling**: `FileInput::open`, `PatchTool::apply` with `strip` reject `..` components and absolute targets in patch headers unless `allow_outside_root` is set; `write_atomic` writes the temp file in the destination directory with mode `0600` then adjusts to the original mode before the rename.
- **Log injection**: `LogLineParser::format_logfmt` escapes `"`, `\` and newlines; tailer-emitted lines never contain terminators, so downstream line-oriented sinks cannot be split by a crafted log entry.
- **Terminal escape injection**: `render_ansi_terminal` strips C0/C1 control characters and ESC from *content* (it emits only its own SGR sequences), so a Markdown file cannot move the cursor or retitle the terminal.
- **Encoding oracle**: detection results are advisory (`confidence`); security decisions (e.g. rejecting UTF-7 or overlong UTF-8) use `Strict` decoding, which rejects overlong sequences, surrogates (U+D800-DFFF) and code points above U+10FFFF.

---

# 12. CONFORMANCE EXAMPLES, TESTS & BENCHMARKS

Expected outputs of the CommonMark/GFM reference implementations (spec examples used as `$test` oracles):

| Markdown | Expected HTML |
| :--- | :--- |
| `# foo` | `<h1>foo</h1>` |
| `Foo` / `---` (setext) | `<h2>Foo</h2>` |
| `*foo*` / `**foo**` | `<p><em>foo</em></p>` / `<p><strong>foo</strong></p>` |
| `- a` `- b` | `<ul>\n<li>a</li>\n<li>b</li>\n</ul>` |
| `    code` (4-space indent) | `<pre><code>code\n</code></pre>` |
| fenced block `` ``` `` / `x` / `` ``` `` | `<pre><code>x\n</code></pre>` |
| `[a](/u "t")` | `<p><a href="/u" title="t">a</a></p>` |
| `***` | `<hr />` |
| `foo` + two trailing spaces + newline + `bar` | `<p>foo<br />\nbar</p>` |
| GFM `~~Hi~~` | `<p><del>Hi</del></p>` |
| GFM `- [x] foo` | `<ul>\n<li><input checked="" disabled="" type="checkbox" /> foo</li>\n</ul>` |
| GFM table `\| a \| b \|` / `\|---\|---\|` / `\| 1 \| 2 \|` | `<table>\n<thead>\n<tr>\n<th>a</th>\n<th>b</th>\n</tr>\n</thead>\n<tbody>\n<tr>\n<td>1</td>\n<td>2</td>\n</tr>\n</tbody>\n</table>` |

Required corpora: the CommonMark spec examples (`spec.txt` 0.31.2, 652 examples), the GFM spec examples, `cmark` pathological-input suite, markdown-it fixtures, Project "markdown-it-py" spec tests, OWASP XSS filter evasion cheat sheet vectors for the sanitizer, CPython `Lib/test/test_difflib.py` and `test_fileinput.py`/`test_textwrap.py` vectors, GNU patch/diff3 test corpora, RFC 5424 section 6.5 example messages.

```vetra
$test: "markdown_xss_sanitizer_strips_script" {
    $var: MarkdownDocument doc <- MarkdownDocument::parse_str("Hello <script>alert(1)</script>", true)?;
    $var: str html <- doc.render_html(true);
    assert_false(html.contains("<script>"));
}

$test: "markdown_obfuscated_javascript_url_is_neutralized" {
    $var: MarkdownDocument doc <- MarkdownDocument::parse_str("[x](jav&#x09;ascript:alert(1))\n\n[y](&#106;avascript:alert(1))", true)?;
    $var: str html <- doc.render_html(true);
    assert_false(html.to_lowercase().contains("javascript:"));
}

$test: "commonmark_reference_outputs" {
    assert_eq(MarkdownParser::push_html("# foo\n", &MarkdownOptionsOps::preset(MarkdownPreset::CommonMark))?, "<h1>foo</h1>\n");
    assert_eq(MarkdownParser::push_html("*foo*\n", &MarkdownOptionsOps::preset(MarkdownPreset::CommonMark))?, "<p><em>foo</em></p>\n");
    assert_eq(MarkdownParser::push_html("***\n", &MarkdownOptionsOps::preset(MarkdownPreset::CommonMark))?, "<hr />\n");
    assert_eq(MarkdownParser::push_html("~~Hi~~\n", &MarkdownOptionsOps::preset(MarkdownPreset::Gfm))?, "<p><del>Hi[/del]</p>\n");
}

$test: "slugger_dedup_and_punctuation" {
    $var: SlugTable t <- Slugger::new();
    assert_eq(Slugger::slug(&mut t, "Intro"), "intro");
    assert_eq(Slugger::slug(&mut t, "Intro"), "intro-1");
    assert_eq(Slugger::slug(&mut t, "Intro"), "intro-2");
    assert_eq(Slugger::slug_once("Hello, World!"), "hello-world");
    assert_eq(Slugger::slug_once("C++ & Rust"), "c--rust");
}

$test: "nesting_limit_is_enforced_linear" {
    $var: str deep <- ">".repeat(100usize) + " x";
    assert_eq(MarkdownDocument::parse_str(&deep, true).unwrap_err(), TextMarkdownError::ERR_TXT_NESTING_LIMIT);
}

$test: "frontmatter_unclosed_is_error" {
    assert_eq(FrontmatterParser::split("---\ntitle: x\nbody\n").unwrap_err(), TextMarkdownError::ERR_TXT_FRONTMATTER_SYNTAX);
}

$test: "difflib_ratio_and_close_matches" {
    $var: SequenceMatcher sm <- SequenceMatcher::new(&["a", "b", "c", "d"], &["b", "c", "d", "e"], false);
    assert_eq(sm.ratio(), 0.75f64);
    assert_eq(get_close_matches("appel", &["ape", "apple", "peach", "puppy"], 3usize, 0.6f64), ["apple", "ape"]);
}

$test: "unified_diff_header_and_hunk" {
    $var: $list[str] out <- unified_diff(&["a\n", "b\n", "c\n"], &["a\n", "B\n", "c\n"], "x", "y", 3usize);
    assert_eq(out.join(""), "--- x\n+++ y\n@@ -1,3 +1,3 @@\n a\n-b\n+B\n c\n");
}

$test: "patch_roundtrip_strict_and_reverse" {
    $var: str a <- "one\ntwo\nthree\n";
    $var: str b <- "one\nTWO\nthree\nfour\n";
    $var: str patch <- compute_unified_diff("a", "b", &a, &b);
    assert_eq(apply_unified_patch(&a, &patch)?, b);
    $var: $list[FilePatch] fps <- PatchTool::parse(&patch)?;
    $var: ApplyOptions rev <- ApplyOptions { fuzz: 0u8, reverse: true, ignore_whitespace: false, strip: 0I32 };
    assert_eq(PatchTool::apply(&b, &fps[0], &rev)?.result, a);
}

$test: "syslog5424_pri_and_fields" {
    $var: Syslog5424 m <- LogLineParser::parse_syslog5424("<34>1 2003-10-11T22:14:15.003Z mymachine.example.com su - ID47 - 'su root' failed")?;
    assert_eq(m.facility, SyslogFacility::Auth);
    assert_eq(m.severity, SyslogSeverity::Critical);
    assert_eq(m.app_name, Some("su"));
    assert_eq(LogLineParser::pri(SyslogFacility::Auth, SyslogSeverity::Critical), 34u8);
}

$test: "text_split_lines_keeps_mixed_eol" {
    $var: $list[str] ls <- TextFile::split_lines("a\r\nb\nc\r", true, false);
    assert_eq(ls, ["a\r\n", "b\n", "c\r"]);
    assert_eq(TextFile::split_lines("a\x0bb\u2028c", false, true), ["a", "b", "c"]);     # unicode_breaks: VT and U+2028 split
    assert_eq(TextFile::split_lines("a\x0bb", false, false), ["a\x0bb"]);
}

$bench: "gfm_markdown_parse_100kib" {
    $var: str md <- "# Heading\n\n- item\n".repeat(4000usize);
    $var: (str _, $list[TocEntry] _) <-- compile_gfm_markdown_pipeline(&md)?;
}

$bench: "markdown_event_stream_1mib"(iterations: 200, warmup: 10) {
    $measure: [ "mib_per_s", "peak_rss_kib" ];
    $var: u64 n <- 0u64;
    $for ev in MarkdownParser::events(&bench_md_1mib, &MarkdownOptionsOps::preset(MarkdownPreset::Gfm))? { n <- n + 1u64; }
    black_box(n);
}

$bench: "myers_diff_10k_lines_1pct_changed"(iterations: 50, warmup: 5) {
    $measure: [ "ms_per_diff" ];
    black_box(diff_lines(&bench_a, &bench_b, &DiffOptions { algorithm: DiffAlgorithm::Myers, ignore_whitespace: false, ignore_case: false, ignore_blank_lines: false, context: 3usize, deadline_ms: None }));
}
```

Platform notes: text scanning uses SIMD (SSE4.2 `pcmpestri`/AVX2/AVX-512 `vpcmpeqb`, ARM NEON/SVE2) for `\n` search, UTF-8 validation (Lemire/Keiser algorithm) and the Markdown special-character skip loop; results are byte-identical to the scalar implementation. No GPU path exists (latency-bound, branchy). Tailing uses inotify (Linux), kqueue (BSD/macOS), ReadDirectoryChangesW (Windows) with polling fallback.

---

# 13. CROSS-LANGUAGE EQUIVALENCE & MIGRATION MAP

| Concept | Vetra (`$std::$file::text`, `markdown`) | C (`cmark-gfm`) | C++ (`md4c`) | Python (`difflib` / `fileinput` / `markdown-it-py`) | Rust (`pulldown-cmark` / `similar`) | Java (`commonmark-java` / `java-diff-utils`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Diff / Similarity | `SequenceMatcher`, `unified_diff` | `libxdiff` | `dtl` | `difflib.SequenceMatcher` | `similar::TextDiff` | `DiffUtils.diff` |
| GFM Markdown | `MarkdownDocument` | `cmark_parse_document` | `md_parse` | `markdown_it.MarkdownIt` | `pulldown_cmark::Parser` | `Parser.builder()` |
| Event stream | `MarkdownParser::events` | `cmark_iter` | `MD_PARSER` callbacks | `MarkdownIt.parse` tokens | `Parser` iterator of `Event` | `Visitor` |
| Options/extensions | `MarkdownOptions` | `cmark_parser_attach_syntax_extension` | `MD_FLAG_*` | `MarkdownIt("gfm-like")`, plugins | `Options::ENABLE_*` | `Extension` list |
| HTML sanitizer | `HtmlSanitizer` | external (`ammonia` N/A) | external | `bleach` / `nh3` | `ammonia` | OWASP `PolicyFactory` |
| Slugs | `Slugger` | `cmark` none | none | `markdown.extensions.toc.slugify` | `pulldown-cmark` heading attrs | `HeadingAnchorExtension` |
| Frontmatter | `FrontmatterParser` | none | none | `python-frontmatter` | `gray_matter` | `YamlFrontMatterExtension` |
| Multi-file stream | `FileInput` | `fopen` loop | `std::ifstream` | `fileinput.input` | `BufRead` chain | `SequenceInputStream` |
| Wrapping | `text_wrap`, `text_dedent` | none | none | `textwrap` | `textwrap` crate | Apache Commons `WordUtils.wrap` |
| Normalization | `text_normalize` | ICU `unorm2` | ICU | `unicodedata.normalize` | `unicode-normalization` | `java.text.Normalizer` |
| Charset detection | `detect_encoding` | `uchardet`, ICU `ucsdet` | same | `chardet` / `charset_normalizer` | `chardetng` | ICU4J `CharsetDetector` |
| Patch / merge | `PatchTool`, `merge3` | `patch(1)`, `diff3(1)` | same | `unidiff`, `merge3` pkg | `diffy` | `java-diff-utils` `DiffUtils.patch` |
| Log tail | `LogTailer` | `tail -F` | `inotify` loops | `watchdog` + loop | `notify` crate | `Tailer` (Commons IO) |
| Syslog parsing | `LogLineParser` | `libfastjson`/rsyslog | - | `syslog-rfc5424-parser` | `syslog_loose` | `Syslog4j` |

Migration notes: Python `open(path, newline="")` -> `TextReadOptions { universal_newlines: false }`; `str.splitlines()` -> `TextFile::split_lines(.., unicode_breaks = true)`; `markdown.markdown(text, extensions=["extra","toc"])` -> `MarkdownOptions { gfm_tables, footnotes, definition_lists, heading_attributes }` + `extract_toc`; Python-Markdown `nl2br` -> `hard_breaks = true`; `difflib.unified_diff(a, b, lineterm="")` -> pass lines without terminators (set `keep_eol = false`) and join with `"\n"`; `fileinput.input(inplace=True)` -> `FileInputOptions { inplace: true }` with `write_back`; `bleach.clean` -> `HtmlSanitizer::sanitize`; `pulldown_cmark::html::push_html` -> `MarkdownParser::push_html`.

---

# 14. `$export` DECLARATIONS

```vetra
$export: {
    $enum:   { LineEnding, TextCharset, DecodeErrorMode, NormalForm, TailFollow, SyslogFacility, SyslogSeverity,
               MarkdownPreset, FrontmatterKind, CalloutKind, ListKind, TableAlign, HeadingStyle, MarkdownNode, MarkdownTag, MarkdownEvent,
               DiffAlgorithm, OpTag, ConflictStyle, TextMarkdownError },
    $struct: { TextEncodingReport, TextLine, TextReadOptions, TextCounts, FileInputOptions, WrapOptions, LineCol,
               TailOptions, TailCheckpoint, SdElement, Syslog5424, Syslog3164, AccessLogEntry,
               MarkdownOptions, SourceSpan, HeadingNode, ListNode, TableNode, LinkNode, ImageNode, TocEntry, LinkInfo, HtmlRenderOptions, SanitizePolicy,
               SlugTable, Frontmatter, DiffMatch, DiffOpcode, DiffOptions, PatchHunk, FilePatch, ApplyOptions, ApplyReport, Merge3Result, BuiltPage,
               $state_txt_bom_normalized, $state_md_frontmatter_read, $state_md_block_scanning, $state_md_inline_resolved, $state_md_ast_ready, $state_md_xss_sanitized_emitted },
    $obj:    { TextFile, FileInput, LineIndex, LogTailer, LogLineParser, MarkdownOptionsOps, MarkdownParser, MarkdownDocument, HtmlSanitizer, Slugger, FrontmatterParser, RstDocument, SequenceMatcher, Differ, PatchTool },
    $fn:     { text_wrap, text_fill, text_dedent, text_indent, text_shorten, text_normalize, text_is_normalized, text_casefold, text_display_width,
               is_line_junk, is_character_junk, diff_lines, diff_words, diff_chars, diff_bytes,
               compute_unified_diff, unified_diff, unified_diff_with, context_diff, ndiff, get_close_matches, apply_unified_patch,
               compile_gfm_markdown_pipeline, build_page, ship_logs, suggest_command, review_diff },
    $stmac:  { markdown_ast_streaming_fsm }
}
```

---

# 15. CROSS-REFERENCES

- [`std-file-yaml-toml-ini-library.md`](std-file-yaml-toml-ini-library.md) - frontmatter payload parsing (YAML/TOML); [`std-file-json-jsonl-library.md`](std-file-json-jsonl-library.md) - JSON frontmatter and JSON Lines logs.
- [`std-file-xml-html-library.md`](std-file-xml-html-library.md) - HTML5 tokenizer/DOM used by the sanitizer; [`std-encoding-library.md`](../core/std-encoding-library.md) - legacy charsets, percent-encoding, entities.
- [`std-regex-library.md`](../core/std-regex-library.md) - linear-time regex engine (no backtracking) for search/replace helpers; [`std-fs-library.md`](../core/std-fs-library.md) - file watchers, atomic rename, mmap.
- [`std-strings-and-format-library.md`](../core/std-strings-and-format-library.md) - `str` APIs and Unicode tables; [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) section 8.

## Value container mapping

Storage format: the unified value container (docs/conventions/unified-value-container-format.md section 15), never used for in-memory values. Tier one `md_to_container` / `md_from_container` wraps the image unchanged and checks its sha256 on decode (ERR_VALUE_CONTAINER_INVALID_VALUE on mismatch).

| Stored | Domain and subtype |
| :--- | :--- |
| Whole image bytes (unchanged) | byte run, domain scalar subtype byte |
| Image content hash | address, content hash (sha256 and length) |
| Schema name "markdown_text_image", version one, kind "markdown_document_image" | text, uint |

Remaining: node tree as struct (tier two).
