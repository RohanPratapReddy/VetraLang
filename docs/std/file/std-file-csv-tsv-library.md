# CSV, TSV, DSV & FIXED-WIDTH TABULAR FILES LIBRARY ($std:$file:csv)

- **NOTE**: This specification defines the complete, exhaustive **CSV, TSV, DSV & Fixed-Width Tabular File Handling Standard Library** (`$std:$file:csv`, `$default` scope), supporting `.csv`, `.tsv`, `.dsv`, and `.fwf` formats with zero-copy AVX-512/SVE2 SIMD boundary indexing, RFC 4180 dialect negotiation, RFC 7111 fragment addressing, schema inference & struct serde, columnar batch decoding, multi-GB parallel range splitting, CSV formula-injection neutralization, and atomic file commit via `$std::fs`. For full Pandas-compatible `DataFrame`/`Series` manipulation and `$std::dataframe::io::read_csv` / `DataFrame.to_csv` pipelines, see [`std-dataframe-library.md`](../db/std-dataframe-library.md).
- **NOTE (execution model, Hyper-Async)**: scanning, field splitting, quote-parity SIMD indexing, type inference over an in-memory sample, number/date parsing and `sanitize_csv_cell` are `COMPUTE` (bounded CPU work on bytes already in memory; `$yield` once per 1 MiB scanned so a 50 GB `from_mmap` scan never starves `$tc`). Every call that reads or writes a file, pipe or socket (`open`, `next_record`/`next_batch` on file-backed readers, `flush_atomic`, `infer_csv_schema` on a path, `Sniffer::sniff_path`) is `ASYNC`: it returns `$handle[Result[T, CsvError]]`, completes via `$intr_cycle`, and read-ahead keeps two 4 MiB blocks in flight. In-memory forms (`from_bytes`, `from_mmap` over an already-resident `$vmem` slice, `CsvWriter::from_buffer`) are `COMPUTE` and are marked as such. The **only `SYNC-GATE`** is the strict durability fence of `flush_atomic(durable <- true)` (one `fdatasync`-class barrier before the atomic `rename`); everything else is async.
- **NOTE**: `$vmem` placement: the SIMD scan window and field-span table live in `$tier0_cache`/`$tier2_dram` (`4 MiB` blocks); a memory-mapped file is `$tier5_storage` with the active window faulted into `$tier2_dram`; the optional tier-3 spill (`$tier3_cxl`) is used only for multi-GB `CsvIndex` offset tables. Tier names are the canonical six of [`containers-and-constants.md`](../../conventions/containers-and-constants.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

## TABLE OF CONTENTS

1. [Architecture & sub-namespace layout](#1-architecture--sub-namespace-layout)
2. [Dialects, quoting modes, registry & sniffer](#2-dialects-quoting-modes-registry--sniffer-stdfilecsvdialect)
3. [Streaming SIMD reader, `DictReader`, `DictWriter`, writer](#3-streaming-simd-reader-dictreader-dictwriter--writer-stdfilecsvreader--writer)
4. [Schema inference, columnar batches, fixed-width, typed serde](#4-schema-inference-columnar-batches-fixed-width-writer--typed-struct-serde-stdfilecsvserde)
5. [Streaming parser state machine](#5-formal-state-machine-csv-streaming-parser-csv_streaming_parser_fsm)
6. [Grammar, SIMD algorithm, parallel splitting, random access](#6-grammar-simd-algorithm-parallel-splitting-and-random-access)
7. [Fixed-width parser, AVX-512 pipeline, worked examples](#7-fixed-width-fwf-parser-avx-512-quote-mask-pipeline--end-to-end-worked-examples)
8. [Errors (`CsvErrorKind`)](#8-errors-csverrorkind)
9. [Ownership, thread-safety, complexity, edge cases](#9-ownership-thread-safety-complexity--edge-cases)
10. [Cross-language mapping, tests & benchmarks](#10-cross-language-mapping-tests--benchmarks)
11. [`$export`](#11-export-declarations-export)

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

| Sub-Namespace | Formats & Responsibility | Hardware / `$vmem` Affinity |
| :--- | :--- | :--- |
| **`$std:$file:csv::dialect`** | Python `csv` Dialect parity (`excel`, `excel_tab`, `unix_dialect`, `Sniffer`, `DialectRegistry`, `QUOTE_*`), Apache Commons CSV `CSVFormat` presets, Rust `csv::ReaderBuilder` options, FWF column specs, BOM/EOL | Compile-time / `$vmem.$tier0_cache` |
| **`$std:$file:csv::reader`** | Streaming `CsvReader`, `DictReader`, `TsvReader`, `FixedWidthReader`, zero-copy `CsvRecordRef`, columnar `next_batch_async`, parallel mmap splitter, `CsvIndex` random access | `$vmem.$tier0_cache` + `$tier2_dram` |
| **`$std:$file:csv::writer`** | Buffered `CsvWriter`, `DictWriter`, `TsvWriter`, `FixedWidthWriter`, `writerow`/`writerows`, atomic swap, formula sanitizer | `$vmem.$tier2_dram` -> `$tier5_storage` |
| **`$std:$file:csv::serde`** | Typed `$trait: CsvDeserialize` / `CsvSerialize`, auto schema inference (`SchemaInfer`, `infer_csv_schema`), type conversion options | Stack / Zero-alloc field borrows |

---

# 2. DIALECTS, QUOTING MODES, REGISTRY & SNIFFER (`$std:$file:csv::dialect`)

Full parity with Python's `csv` module (`Dialect`, `excel`, `excel_tab`, `unix_dialect`, `Sniffer`, `register_dialect`, `unregister_dialect`, `get_dialect`, `list_dialects`, `field_size_limit`, `QUOTE_*` flags, `Error`) extended with Vetra's `RaggedPolicy`, `BomKind`, `BomPolicy`, comment/`sep=` handling, null-token configuration and formula-injection protection. Commons CSV `CSVFormat` presets and `csv::ReaderBuilder` knobs map onto `CsvDialect` fields (section 10).

```vetra
$enum: CsvPreset : uint8 {
    Rfc4180Strict = 0,   # ',' delimiter, '"' quote, CRLF, uniform column count (csv.excel / RFC 4180)
    Excel         = 1,   # Alias matching Python csv.excel (',' / '"' / doublequote=true / lineterminator="\r\n")
    ExcelTab      = 2,   # Alias matching Python csv.excel_tab ('\t' delimiter / Excel rules)
    UnixDialect   = 3,   # Alias matching Python csv.unix_dialect (',' / '"' / QUOTE_ALL / lineterminator="\n")
    TsvTab        = 4,   # '\t' delimiter, optional raw/backslash escaping
    ExcelCsvBom   = 5,   # ',' delimiter + UTF-8 BOM (0xEF 0xBB 0xBF)
    PipeDelimited = 6,   # '|' delimiter
    SemicolonEu   = 7,   # ';' delimiter (European decimal locale)
    FixedWidthFwf = 8,   # Byte/rune column offsets without delimiter
    PostgresCsv   = 9,   # COPY ... CSV: ',' / '"' / empty unquoted = NULL, quoted "" = empty string / LF
    PostgresText  = 10,  # COPY text: TAB, backslash escapes (\N null, \t \n \\), no quoting
    MysqlOutfile  = 11,  # SELECT ... INTO OUTFILE: TAB, backslash escape, \N null, LF
    MongoCsv      = 12,  # mongoexport --type=csv: ',' / '"' / doublequote, LF
    InformixUnload= 13   # '|' delimiter, backslash escape, LF
}

$enum: QuotingMode : uint8 {
    QuoteMinimal    = 0, # QUOTE_MINIMAL (quote only fields with delimiter, quotechar, or lineterminator)
    QuoteAll        = 1, # QUOTE_ALL (quote every emitted field)
    QuoteNonNumeric = 2, # QUOTE_NONNUMERIC (quote non-numeric fields; parse unquoted as float64)
    QuoteNone       = 3, # QUOTE_NONE (never quote; escapechar required on special chars)
    QuoteStrings    = 4, # QUOTE_STRINGS (Python 3.12+: always quote string fields, preserve None as unquoted)
    QuoteNotNull    = 5, # QUOTE_NOTNULL (Python 3.12+: quote all non-None values, empty unquoted for None)
    QuoteAllNonNull = 6  # Commons CSV QuoteMode.ALL_NON_NULL: quote everything except null
}

$enum: RaggedPolicy : uint8 {
    RejectError   = 0,   # Strict RFC column count enforcement (csv.Dialect.strict = true); raises RaggedRow
    PadNullEmpty  = 1,   # Pad short rows with empty/restval slice (csv `flexible` + DictReader restval)
    TruncateExtra = 2,   # Trim trailing cells beyond header count (or collect into restkey)
    CaptureBadRow = 3    # Route malformed rows to ErrorSink without halting stream
}

$enum: BomKind   : uint8 { None = 0, Utf8Bom = 1, Utf16LeBom = 2, Utf16BeBom = 3, Utf32LeBom = 4, Utf32BeBom = 5 }
$enum: BomPolicy : uint8 { AutoStrip = 0, Preserve = 1, Require = 2 }       # reader: strip detected BOM (default), keep it in the first field, or fail without one; writer: Require = always emit

$enum: TrimPolicy : uint8 { None = 0, Headers = 1, Fields = 2, All = 3 }    # Rust csv::Trim parity

$struct: CsvError {                              # location-carrying error value; `kind` is the registered code (section 8)
    $field: CsvErrorKind kind;
    $field: uint64 line_num;                     # 1-based physical line of the record start (Python reader.line_num is the last physical line read; we record the START and also `end_line`)
    $field: uint64 end_line;
    $field: uint64 byte_offset;
    $field: Option[usize] column_idx;
    $field: String message;
}

$struct: CsvDialect {
    $field: uint8 delimiter;
    $field: uint8 quote_char;
    $field: Option[uint8] escape_char;
    $field: bool double_quote_escape;            # Python dialect.doublequote
    $field: bool skip_initial_space;             # Python dialect.skipinitialspace
    $field: String line_terminator;              # Python dialect.lineterminator ("\r\n" or "\n"); reader accepts CR, LF and CRLF regardless
    $field: QuotingMode quoting;                 # Python dialect.quoting
    $field: bool strict;                         # Python dialect.strict (raise CsvError on bad CSV input)
    $field: bool has_header;
    $field: TrimPolicy trim;
    $field: bool trim_whitespace;                # legacy alias: true == TrimPolicy::All
    $field: bool neutralize_formula_injection;   # Prefixes leading '=', '+', '-', '@', '\t', '\r' with "'" on export (Text cells only, section 4.2)
    $field: RaggedPolicy ragged_policy;
    $field: Option[uint8] comment_prefix;        # lines starting with this byte are skipped (outside quotes)
    $field: Option[String] null_string;          # token read as NULL / written for Null (Commons CSV `withNullString`, Postgres "\N", default None = empty unquoted)
    $field: bool ignore_empty_lines;             # Commons CSV withIgnoreEmptyLines; default true
    $field: BomPolicy bom_policy;
    $field: bool skip_sep_hint;                  # honour Excel "sep=;" first line (consumed, delimiter taken from it)
    $field: uint32 skip_rows;                    # pandas skiprows / header offset
    $field: usize max_field_bytes;               # default 10 MiB (FieldTooLarge)
    $field: usize max_record_bytes;              # default 64 MiB
    $field: Option[String] encoding;             # "utf-8" default; "utf-16le", "latin-1", "windows-1252", ... via $std::encoding (transcoded on the fly)

    $fn:"preset"(CsvPreset p) -> CsvDialect;
    $fn:"validate"() -> Result[void, CsvError];                                   # InvalidDialect: delimiter == quote, delimiter in {CR, LF}, escape == delimiter
    $fn:"sniff_from_sample"(const &[uint8] sample_bytes) -> Result[CsvDialect, CsvError];   # COMPUTE
}

$cls: ($name <- "DialectRegistry") {
    $static $method: "register_dialect"(str name, CsvDialect dialect) -> Result[void, CsvError];
    $static $method: "unregister_dialect"(str name) -> Result[void, CsvError];
    $static $method: "get_dialect"(str name) -> Result[CsvDialect, CsvError];
    $static $method: "list_dialects"() -> Vec[String];
    $static $method: "field_size_limit"(Option[usize] new_limit) -> usize;  # Default 131072 bytes (128 KiB) for Python parity; CsvDialect.max_field_bytes overrides per reader
}

$cls: ($name <- "Sniffer") {
    $attr: preferred_delimiters: Vec[uint8];     # Default [',', '\t', ' ', ';', ':', '|']
    $static $method: "new"() -> Sniffer;
    $method: "sniff"(str sample, Option[const &[uint8]] delimiters) -> Result[CsvDialect, CsvError];     # COMPUTE; SniffFailed when ambiguous
    $method: "sniff_path"(str path, usize sample_bytes) -> $handle[Result[CsvDialect, CsvError]];       # ASYNC: reads the first sample_bytes (default 64 KiB)
    $method: "has_header"(str sample) -> Result[bool, CsvError];
}

$struct: FixedWidthColumn {
    $field: String name;
    $field: usize byte_start;
    $field: usize byte_len;
    $field: Option[uint8] pad_char;
    $field: bool align_right;
    $field: Option[InferredColType] dtype;        # optional typed decode
}
```

**Dialect parity rows.** Python `Dialect` attributes (`delimiter`, `quotechar`, `escapechar`, `doublequote`, `skipinitialspace`, `lineterminator`, `quoting`, `strict`) map one-to-one; `csv.Error` -> `CsvError`; `csv.field_size_limit` -> `DialectRegistry::field_size_limit`; `QUOTE_STRINGS`/`QUOTE_NOTNULL` (3.12) -> same names. Rust `ReaderBuilder` (`has_headers`, `delimiter`, `terminator`, `quote`, `quoting`, `escape`, `double_quote`, `comment`, `flexible`, `trim`, `buffer_capacity`, `ascii`) -> the matching fields (`flexible` = `RaggedPolicy::PadNullEmpty`, `ascii` = unit-separator delimiter `0x1F` + record separator `0x1E`). Commons CSV `CSVFormat.DEFAULT/EXCEL/INFORMIX_UNLOAD/MONGODB_CSV/MONGODB_TSV/MYSQL/ORACLE/POSTGRESQL_CSV/POSTGRESQL_TEXT/RFC4180/TDF` -> `CsvPreset` (`ORACLE` = `MysqlOutfile` with `\` escape and `null_string = "\\N"`; `TDF` = `TsvTab`).

---

# 3. STREAMING SIMD READER, `DictReader`, `DictWriter` & WRITER (`$std:$file:csv::reader` & `writer`)

1. **Stage-1 SIMD Quote-Parity Prefix XOR**: Scans 64 bytes/cycle to compute inside-quote bitmasks so embedded delimiters and newlines inside `"quoted\nfield"` never cause false splits.
2. **Parallel Multi-GB Splitting**: Splits memory-mapped files along safe non-quoted newline boundaries across `$std::routines` worker pools for linear multi-core throughput.
3. **Python `DictReader` / `DictWriter` Parity**: Dictionary row iteration with `fieldnames`, `restkey`, `restval`, `extrasaction` (`"raise"` / `"ignore"`), `writeheader()`, `writerow()`, and `writerows()`.

```vetra
$enum: ExtrasAction : uint8 { RaiseError = 0, IgnoreExtra = 1 }

$struct: CsvRecordRef['a] {
    $field: uint64 row_index;
    $field: uint64 line_num;
    $field: &'a [uint8] raw_line;
    $field: Vec[Range[usize]] field_spans;

    $fn:"len"() -> usize;
    $fn:"get_str"(usize col_idx) -> Result[&'a str, CsvError];                    # OutOfRange -> SchemaMismatch; invalid UTF-8 -> InvalidUtf8
    $fn:"get_bytes"(usize col_idx) -> Result[&'a [uint8], CsvError];
    $fn:"get_parsed"[T: FromStr](usize col_idx) -> Result[T, CsvError];           # DeserializeType
    $fn:"is_null"(usize col_idx) -> bool;                                         # honours dialect.null_string and quoted-vs-unquoted empty
    $fn:"to_vec"() -> Vec[String];
    $fn:"position"() -> CsvPosition;
}

$struct: CsvPosition { $field: uint64 byte; $field: uint64 line; $field: uint64 record; }   # Rust csv::Position parity

$cls: ($name <- "CsvReader") {
    $attr: dialect: CsvDialect;
    $attr: detected_bom: BomKind;
    $attr: headers: Vec[String];
    $attr: line_num: uint64;

    $static $method: "open"(str path, CsvDialect cfg) -> $handle[Result[CsvReader, CsvError]];                 # ASYNC
    $static $method: "from_reader"[R: Reader](R stream, CsvDialect cfg) -> $handle[Result[CsvReader, CsvError]];   # ASYNC
    $static $method: "from_bytes"(const &[uint8] data, CsvDialect cfg) -> Result[CsvReader, CsvError];          # COMPUTE, in-memory
    $static $method: "from_mmap"($ref(&$vmem) slice, CsvDialect cfg) -> Result[CsvReader, CsvError];            # COMPUTE; slice already mapped
    $method: "headers"() -> &[String];
    $method: "next_record"() -> $handle[Result[Option[CsvRecordRef], CsvError]];              # ASYNC on file-backed readers; completes inline (already-ready handle) when the block is resident
    $method: "next_record_resident"() -> Result[Option[CsvRecordRef], CsvError];              # COMPUTE: only for from_bytes/from_mmap, never touches I/O
    $method: "next_batch"(usize max_rows, Option[Vec[ColumnSchema]] schema) -> $handle[Result[Option[CsvBatch], CsvError]];   # columnar decode (section 4.1)
    $method: "$iter"() -> CsvRecordIter;
    $method: "split_parallel_chunks"(usize num_workers) -> Vec[Range[uint64]];                # COMPUTE after a bounded boundary-probing read
    $method: "seek"(CsvPosition pos) -> $handle[Result[void, CsvError]];                      # ASYNC; SeekUnsupported on non-seekable streams
    $method: "position"() -> CsvPosition;
    $method: "read_fragment"(str rfc7111_fragment) -> $handle[Result[CsvBatch, CsvError]];    # "row=5-7", "col=2", "cell=3,2-5,4" (section 6.4)
    $method: "close"() -> void;
}

$cls: ($name <- "DictReader") {
    $attr: fieldnames: Option[Vec[String]];
    $attr: restkey: Option[String];
    $attr: restval: Option[String];
    $attr: dialect: CsvDialect;
    $attr: line_num: uint64;

    $static $method: "open"(str path, Option[Vec[String]] fieldnames, Option[String] restkey, Option[String] restval, CsvDialect cfg) -> $handle[Result[DictReader, CsvError]];
    $method: "next_row"() -> $handle[Result[Option[Map[String, String]], CsvError]];
    $method: "next_row_with_extra"() -> $handle[Result[Option[Map[String, CsvCellOrExtra]], CsvError]];
    $method: "$iter"() -> DictRowIter;
    $method: "close"() -> void;
}

$enum: CsvCellOrExtra { Cell(String), Extra(Vec[String]) }                 # extra cells go under restkey

$cls: ($name <- "TsvReader"; $parent <- "CsvReader") {
    $static $method: "open_tsv"(str path, bool has_header) -> $handle[Result[TsvReader, CsvError]];
}

$cls: ($name <- "CsvWriter") {
    $attr: dialect: CsvDialect;

    $static $method: "create"(str path, CsvDialect cfg) -> $handle[Result[CsvWriter, CsvError]];                // ASYNC: opens staging temp file
    $static $method: "from_writer"[W: Writer](W stream, CsvDialect cfg) -> CsvWriter;
    $static $method: "from_buffer"(CsvDialect cfg) -> CsvWriter;                                                 # COMPUTE: in-memory, `into_bytes()`
    $method: "write_header"(const &[&str] cols) -> Result[void, CsvError];                    # COMPUTE: appends to the buffer; flushes are async (below)
    $method: "write_record"(const &[&str] fields) -> Result[void, CsvError];
    $method: "writerow"(const &[CsvCellValue] fields) -> Result[void, CsvError];
    $method: "writerows"(const &[Vec[CsvCellValue]] rows) -> Result[usize, CsvError];
    $method: "write_serialized"[T: CsvSerialize](const &T row) -> Result[void, CsvError];
    $method: "flush"() -> $handle[Result[void, CsvError]];                                    # ASYNC: drains the buffer (>= 64 KiB is flushed automatically in the background)
    $method: "flush_atomic"(bool durable) -> $handle[Result[void, CsvError]];                 # ASYNC: flush + rename; durable == true adds the SYNC-GATE fdatasync fence
    $method: "into_bytes"() -> Vec[uint8];
    $method: "rows_written"() -> uint64;
}

$cls: ($name <- "DictWriter") {
    $attr: fieldnames: Vec[String];
    $attr: restval: String;
    $attr: extrasaction: ExtrasAction;
    $attr: dialect: CsvDialect;

    $static $method: "create"(str path, Vec[String] fieldnames, String restval, ExtrasAction extrasaction, CsvDialect cfg) -> $handle[Result[DictWriter, CsvError]];
    $method: "writeheader"() -> Result[void, CsvError];
    $method: "writerow"(const &Map[String, CsvCellValue] rowdict) -> Result[void, CsvError];     # HeaderMismatch when extrasaction == RaiseError and a key is not in fieldnames
    $method: "writerows"(const &[Map[String, CsvCellValue]] rowdicts) -> Result[usize, CsvError];
    $method: "flush_atomic"(bool durable) -> $handle[Result[void, CsvError]];
}
```

The writer is staged: bytes accumulate in a `$tier2_dram` buffer, each `>= 64 KiB` block is handed to the async I/O plane; the destination file is written under a temporary name in the same directory and renamed on `flush_atomic`. A dropped `CsvWriter` that was not flushed discards the temp file (no partial output), and the drop of an un-awaited `flush_atomic` handle cancels it with `Cancelled`.

**Quoting rules on write (normative):** `QuoteMinimal` quotes a field iff it contains the delimiter, the quote char, CR, LF, or starts/ends with a space when `skip_initial_space` is set, or is the empty string in a single-column record (so the line is not blank); embedded quote chars are doubled (`double_quote_escape == true`) or prefixed by `escape_char`; `QuoteNone` with a field that needs quoting and no `escape_char` -> `InvalidEscape`.

---

# 4. SCHEMA INFERENCE, COLUMNAR BATCHES, FIXED-WIDTH WRITER & TYPED STRUCT SERDE (`$std:$file:csv::serde`)

## 4.1 Types, inference and columnar decoding

```vetra
$enum: InferredColType : uint8 { Null = 0, Bool = 1, Int64 = 2, Float64 = 3, IsoDate = 4, Utf8Text = 5, Timestamp = 6, Decimal128 = 7, Int128 = 8 }

$enum: CsvCellValue {
    Null,
    Bool(bool),
    Int(int64),
    Float(float64),
    Text(String)
}

$struct: ColumnSchema {
    $field: String name;
    $field: InferredColType dtype;
    $field: bool nullable;
}

$struct: ConvertOptions {                        # pandas read_csv / Arrow ConvertOptions parity
    $field: Vec[String] null_values;             # default ["", "NA", "N/A", "NULL", "null", "NaN", "nan", "#N/A", "<NA>", "None"]
    $field: Vec[String] true_values;             # default ["true", "True", "TRUE", "1"]  (1/0 only for explicit Bool columns)
    $field: Vec[String] false_values;            # default ["false", "False", "FALSE", "0"]
    $field: uint8 decimal_point;                 # '.' default; ',' for SemicolonEu
    $field: Option[uint8] thousands_sep;         # e.g. ',' or '_' ; stripped before parsing numbers
    $field: Vec[String] timestamp_formats;       # strptime-style, tried in order after RFC 3339 / ISO 8601
    $field: Option[Vec[uint8]] usecols;          # column projection by index (skips parsing of others)
    $field: Option[usize] nrows;
    $field: bool strip_leading_zeros;            # false: "007" stays Utf8Text (identifier heuristic); true: parsed as Int64 7
    $field: bool int_overflow_to_float;          # false: i64 overflow -> Int128 / Utf8Text per policy; true: widen to Float64 (pandas)
}

$struct: CsvBatch {                              # columnar chunk, Arrow-layout: validity bitmap + typed buffer / offsets + data
    $field: Vec[ColumnSchema] schema;
    $field: usize num_rows;
    $field: Vec[CsvColumn] columns;
}

$enum: CsvColumn {
    Bool(Vec[bool], Vec[uint8]),                 # values, validity bitmap
    Int64(Vec[int64], Vec[uint8]),
    Float64(Vec[float64], Vec[uint8]),
    Utf8(Vec[uint32], Vec[uint8], Vec[uint8]),   # offsets, data, validity
    Date32(Vec[int32], Vec[uint8]),
    TimestampMicros(Vec[int64], Vec[uint8])
}

$trait: CsvDeserialize { $fn:"from_csv_record"(const &CsvRecordRef rec) -> Result[Self, CsvError]; }
$trait: CsvSerialize   { $fn:"to_csv_fields"(mut &CsvWriter out) -> Result[void, CsvError]; }

$cls: ($name <- "FixedWidthWriter") {
    $attr: columns: Vec[FixedWidthColumn];
    $static $method: "create"(str path, Vec[FixedWidthColumn] cols) -> $handle[Result[FixedWidthWriter, CsvError]];
    $method: "write_fwf_row"(const &[&str] fields) -> Result[void, CsvError];                 # FixedWidthOverflow when a value is longer than byte_len
    $method: "flush_atomic"(bool durable) -> $handle[Result[void, CsvError]];
}

$fn:"infer_csv_schema"(str path, CsvDialect cfg, usize sample_rows) -> $handle[Result[Vec[ColumnSchema], CsvError]];     # ASYNC (reads the sample), inference itself is COMPUTE
$fn:"infer_schema_from_bytes"(const &[uint8] sample, CsvDialect cfg, usize sample_rows, &ConvertOptions opts) -> Result[Vec[ColumnSchema], CsvError];   # COMPUTE
$fn:"sanitize_csv_cell_ex"(str raw_cell, bool numeric_exempt) -> String;   # numeric_exempt leaves plain-number Text cells unchanged
$fn:"sanitize_csv_cell"(str raw_cell) -> String;   # Neutralizes '=cmd', '+1', '-1', '@SUM', leading '\t'/'\r' spreadsheet execution
```

**Type inference algorithm (deterministic).** Over the first `sample_rows` (default 10 000) rows, per column keep the lattice position `Null < Bool < Int64 < Int128 < Float64 < Decimal128 < Timestamp/IsoDate < Utf8Text`; a value moves the column up the lattice only: tokens in `null_values` leave it unchanged (and set `nullable`), `true_values`/`false_values` give `Bool` only if **all** non-null values are in those sets, an integer literal `[+-]?[0-9]+` that fits `i64` is `Int64`, one that fits `i128` is `Int128` (or `Float64` with `int_overflow_to_float`), `[+-]?([0-9]*\.[0-9]+|[0-9]+\.?)([eE][+-]?[0-9]+)?|inf|nan` is `Float64`, `YYYY-MM-DD` with a valid calendar date is `IsoDate`, RFC 3339 / ISO 8601 date-times or a `timestamp_formats` match are `Timestamp`. Leading zeros (`007`) keep the column `Utf8Text` (identifier heuristic) unless `ConvertOptions.strip_leading_zeros` is true. Inference is order-independent and the same for any `sample_rows` that includes the first row where each column changes type; a later contradicting value in the full read raises `DeserializeType`/`SchemaMismatch` under `strict`, or widens the column to `Utf8Text` when `RaggedPolicy::CaptureBadRow` is active.

## 4.2 Formula-injection neutralization (`sanitize_csv_cell`)

OWASP CSV-injection rule: a **text** cell that begins with `=`, `+`, `-`, `@`, TAB (`0x09`) or CR (`0x0D`) is prefixed with a single quote `'` and the field is quoted on output. `CsvCellValue::Int`/`Float`/`Bool` values are never altered (a negative number is written as `-5` and does not execute); `Text("-5")` *is* altered unless the call passes `numeric_exempt <- true` (`sanitize_csv_cell_ex(raw, numeric_exempt)`), which leaves cells that parse as plain numbers (`[+-]?[0-9.]+`) alone. The dialect flag `neutralize_formula_injection` applies the function to every `Text` cell and to header cells automatically. The transformation is **lossy by design** (the `'` is not removed on read; use `CsvReader` option `strip_neutralizing_quote <- true` to undo it for round-trips that you know were produced by this library).

---

# 5. FORMAL STATE MACHINE: CSV STREAMING PARSER (`csv_streaming_parser_fsm`)

- **Strict Invariant**: Every individual state MUST strictly be defined as an individual `$struct: $state_*`.

```vetra
$struct: $state_csv_init_bom       { $id: 0; $name: "CSV_BOM_AND_DIALECT_DETECT"; }
$struct: $state_csv_header_parsed  { $id: 1; $name: "CSV_HEADER_INDEXED"; $col_count: usize; }
$struct: $state_csv_simd_scanning  { $id: 2; $name: "CSV_SIMD_QUOTE_DELIM_SCAN"; $row_num: uint64; }
$struct: $state_csv_bad_row_captured { $id: 3; $name: "CSV_RAGGED_ROW_SINKED"; }
$struct: $state_csv_eof_flushed    { $id: 4; $name: "CSV_EOF_COMPLETED"; }
$struct: $state_csv_parallel_chunk_merged {
    $id: 5;
    $name: "CSV_PARALLEL_WORKER_CHUNKS_MERGED";
    $total_rows: uint64;
}
$struct: $state_csv_failed { $id: 6; $name: "CSV_FATAL_ERROR"; $kind: CsvErrorKind; }

$stmac: ($name <- "csv_streaming_parser_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_csv_init_bom;

    $transition: ($from <- &$state_csv_init_bom, $to <- &$state_csv_header_parsed, $guard <- (header_loaded == true)) {
        $current_state <- &$state_csv_header_parsed;
    }
    $transition: ($from <- &$state_csv_header_parsed, $to <- &$state_csv_simd_scanning, $guard <- (buffer_mapped == true)) {
        $current_state <- &$state_csv_simd_scanning;
    }
    $transition: ($from <- &$state_csv_simd_scanning, $to <- &$state_csv_bad_row_captured, $guard <- (ragged_policy_capture == true)) {
        $current_state <- &$state_csv_bad_row_captured;
    }
    $transition: ($from <- &$state_csv_bad_row_captured, $to <- &$state_csv_simd_scanning, $guard <- (resume_next_line == true)) {
        $current_state <- &$state_csv_simd_scanning;
    }
    $transition: ($from <- &$state_csv_simd_scanning, $to <- &$state_csv_parallel_chunk_merged, $guard <- (parallel_chunks_done == true)) {
        $current_state <- &$state_csv_parallel_chunk_merged;
    }
    $transition: ($from <- &$state_csv_parallel_chunk_merged, $to <- &$state_csv_eof_flushed, $guard <- (eof_reached == true)) {
        $current_state <- &$state_csv_eof_flushed;
    }
    $transition: ($from <- &$state_csv_simd_scanning, $to <- &$state_csv_eof_flushed, $guard <- (eof_reached == true)) {
        $current_state <- &$state_csv_eof_flushed;
    }
    $transition: ($from <- &$state_csv_simd_scanning, $to <- &$state_csv_failed, $guard <- (fatal_error == true)) {
        $current_state <- &$state_csv_failed;
    }
}
```

The *record-level* sub-machine inside `$state_csv_simd_scanning` (RFC 4180 field recognition) is a three-state DFA, implemented branch-free over the quote bitmask rather than as `$stmac` states: `FIELD_START -> UNQUOTED` (any byte except delimiter/quote/EOL), `FIELD_START -> QUOTED` (quote), `QUOTED -> QUOTE_IN_QUOTED` (quote seen), `QUOTE_IN_QUOTED -> QUOTED` (second quote = literal quote when `double_quote_escape`), `QUOTE_IN_QUOTED -> field end` (delimiter/EOL), anything else after a closing quote is `UnexpectedQuote` under `strict` (lenient mode appends it as literal text, Python behaviour).

---

# 6. GRAMMAR, SIMD ALGORITHM, PARALLEL SPLITTING AND RANDOM ACCESS

## 6.1 Grammar (RFC 4180 plus accepted extensions)

```text
file       = [header NL] record *(NL record) [NL]
record     = field *(delimiter field)
field      = escaped / non-escaped
escaped    = quote *(TEXTDATA / delimiter / CR / LF / quote quote) quote
non-escaped= *TEXTDATA
NL         = CRLF / LF / CR            ; reader accepts all three; writer emits dialect.line_terminator
```

Accepted extensions on read: bare LF/CR record separators, a final record without trailing newline, quote chars inside unquoted fields (kept literally unless `strict`), `escape_char` before any char, `comment_prefix` lines, Excel `sep=X` line, UTF-8/16/32 BOMs, ragged rows per `RaggedPolicy`. An unquoted empty field and a quoted `""` are distinguishable (`is_null` true only for the former when `null_string` is `None`) which matters for PostgreSQL CSV and `QUOTE_NOTNULL`.

## 6.2 SIMD indexing (simdjson-style, two stages)

Stage 1 processes 64-byte blocks: compare against the delimiter, quote, CR and LF (AVX-512BW `vpcmpeqb` into 64-bit masks; AVX2 as 2x32; NEON via `vceqq_u8` + narrowing shifts; SVE2 `MATCH`), compute the in-quote mask as the **prefix XOR of the quote mask** (`clmul(quote_mask, 0xFFFF...FF)` with `VPCLMULQDQ`/`PMULL`), carrying the parity bit between blocks; structural positions = `(delim | lf | cr) & ~in_quote`, extracted with `tzcnt`/`blsr` into the `field_spans` index. Escape handling uses a backslash-run odd/even trick only when `escape_char` is set. Stage 2 (field materialization) is lazy: `CsvRecordRef` stores spans only; unescaping `""` -> `"` happens at `get_str` into a per-reader scratch buffer. Design throughput: 2-3 GB/s/core for plain data on x86-64 AVX-512, 1.2 GB/s on AVX2, 1 GB/s on ARM NEON (scalar fallback 250 MB/s); rows are never allocated individually.

## 6.3 Parallel splitting

`split_parallel_chunks(n)` cuts the file at `n-1` provisional offsets (multiples of `len/n`) and for each offset runs a **speculative start**: parse forward from the offset under both hypotheses (offset is outside quotes / inside quotes) until a record terminator is reached in which both hypotheses agree on a following newline *and* the first hypothesis yields a column count equal to the header's for 3 consecutive records; the first consistent hypothesis wins (probability of ambiguity falls below 2^-60 on real data; if no decision after 1 MiB the splitter falls back to a single sequential chunk, `RaggedRow`-free). Each worker decodes its byte range independently into a `CsvBatch` stream; the merge step concatenates batches in range order (`$state_csv_parallel_chunk_merged`). Row indices are renumbered by exclusive prefix sum of per-chunk row counts. Multi-line quoted fields crossing chunk boundaries are therefore always owned by the chunk that contains their opening quote.

## 6.4 Random access and RFC 7111 fragments

```vetra
$cls: ($name <- "CsvIndex") {
    $static $method: "build"(str path, CsvDialect cfg, uint32 stride_rows) -> $handle[Result[CsvIndex, CsvError]];   # ASYNC single pass; stores one offset per stride_rows rows (default 1024) + total rows
    $method: "row_count"() -> uint64;
    $method: "position_of_row"(uint64 row) -> CsvPosition;
    $method: "save"(str idx_path) -> $handle[Result[void, CsvError]];                                              # sidecar `.vcsvx`: header with file size + mtime + CRC of first 64 KiB
    $static $method: "load"(str idx_path, str csv_path) -> $handle[Result[CsvIndex, CsvError]];                    # IndexStale when the csv changed
}
```

`CsvReader::read_fragment` implements RFC 7111: `row=5` (single), `row=5-7` (range), `row=5-*` (open), `col=2-4`, `cell=3,2-5,4` (rectangle, 1-based, header counts as row 1); `*` means to the end; an out-of-range row is clamped for ranges and an error (`SchemaMismatch`) for a single reference, per the RFC.

---

# 7. FIXED-WIDTH (`FWF`) PARSER, AVX-512 QUOTE-MASK PIPELINE & END-TO-END WORKED EXAMPLES

```vetra
$cls: ($name <- "FixedWidthReader") {
    $attr: columns: Vec[FixedWidthColumn];
    $static $method: "open"(str path, const &[FixedWidthColumn] cols) -> $handle[Result[FixedWidthReader, CsvError]];
    $static $method: "infer_from_sample"(const &[uint8] sample) -> Result[Vec[FixedWidthColumn], CsvError];       # pandas read_fwf colspecs="infer": columns = runs of non-blank positions common to the sample rows
    $method: "next_fwf_row"() -> $handle[Result[Option[Vec[String]], CsvError]];
}

# vmem tier placement: $tier0_cache (decorator form removed; not defined by conventions, R2-D5-02)
$fn: "scan_csv_avx512_quote_parity_pipeline"($ref(&$vmem) mmap_slice, CsvDialect dialect) -> Result[uint64, CsvError] {
    $pl: (serial, SIME) {
        $stage: "prefix_xor_clmul_quote_mask" {
            # Compute carry-less multiplication prefix-XOR quote parity over 64-byte ZMM blocks
        }
        $stage: "extract_unquoted_delimiters_and_lf" {
            # Mask out commas/newlines inside quotes and materialize field span offsets
        }
    }
    $ret Ok(0u64);
}

$fn: "entry_csv_tsv_worked_example"() -> i32 {
    $var: CsvDialect cfg <- CsvDialect::preset(CsvPreset::Rfc4180Strict);
    $var: CsvWriter writer <- CsvWriter::from_buffer(cfg);
    writer.write_header(["epoch", "loss", "formula_note"]).unwrap();
    writer.write_record(["1", "0.0234", &sanitize_csv_cell("=SUM(A1:B1)")]).unwrap();
    $ret 0;
}
```

## 7.1 Streaming a multi-GB file in parallel and aggregating (ASYNC)

```vetra
$async $fn:"sum_column"(str path, str column) -> Result[float64, CsvError] {
    $var: CsvDialect cfg <- CsvDialect::preset(CsvPreset::Rfc4180Strict);
    $var: Vec[ColumnSchema] schema <- infer_csv_schema(path, cfg, 10_000usize).await?;
    $var: usize ci <- schema.iter().position($lambda(c): c.name == column).ok_or(CsvError::schema_mismatch(column))?;
    $var: CsvReader r <- CsvReader::open(path, cfg).await?;
    $var: float64 total <- 0.0;
    $while true {
        $var: Option[CsvBatch] b <- r.next_batch(65_536usize, Some(schema.clone())).await?;
        $match b {
            None => { $break; }
            Some(batch) => {
                $match &batch.columns[ci] {
                    CsvColumn::Float64(v, valid) => { total += simd_sum_masked(v, valid); }
                    CsvColumn::Int64(v, valid)   => { total += simd_sum_masked_i64_as_f64(v, valid); }
                    _ => { $ret Err(CsvError::schema_mismatch(column)); }
                }
            }
        }
    }
    $ret Ok(total);
}
```

## 7.2 Typed serde with a `$struct`

```vetra
$struct: Trade { $field: String symbol; $field: float64 price; $field: uint32 qty; $field: Option[String] note; }

$impl: CsvDeserialize for Trade {
    $fn:"from_csv_record"(rec: const &CsvRecordRef) -> Result[Trade, CsvError] {
        $ret Ok(Trade {
            symbol: rec.get_str(0usize)?.to_string(),
            price:  rec.get_parsed[float64](1usize)?,
            qty:    rec.get_parsed[uint32](2usize)?,
            note:   if rec.is_null(3usize) { None } else { Some(rec.get_str(3usize)?.to_string()) }
        });
    }
}
```

> **PENDING CONVENTION (R2-F2-02)**: serde-style derive attributes (`@csv_serde`, `@csv_rename`, `@csv_skip`, `@csv_default`, `@csv_with`) are not defined in `conventions/oop-and-meta-programming.md`; proposed as ordinary `@attr` declarations expanded by the `$template` AST machinery.

Derive-like automatic implementations are produced by the `@csv_serde` attribute (field order = declaration order; `@csv_rename("px")` per field; `@csv_skip`; `@csv_default`; `@csv_with("module::fn")` custom converter) - gap R2-F2-02 (attribute names are proposals; the conventions define no `serde`-style derive family).

---

# 8. ERRORS (`CsvErrorKind`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `CsvErrorKind` -> `@error_band("E8620..E8639")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E8620..E8639")
$enum: CsvErrorKind : u16 {
    InvalidUtf8         = 8620,   # ERR_CSV_INVALID_UTF8: Non-UTF-8 byte sequence in strict UTF-8 mode
    UnterminatedQuote   = 8621,   # ERR_CSV_UNTERMINATED_QUOTE: EOF reached inside an open quoted field
    RaggedRow           = 8622,   # ERR_CSV_RAGGED_ROW: Field count != header column count under RaggedPolicy::RejectError
    FieldTooLarge       = 8623,   # ERR_CSV_FIELD_TOO_LARGE: Single field exceeds max_field_bytes (default 10 MiB)
    SniffFailed         = 8624,   # ERR_CSV_SNIFF_FAILED: Sniffer could not unambiguously detect delimiter/quotechar
    DeserializeType     = 8625,   # ERR_CSV_DESERIALIZE_TYPE: CsvDeserialize field failed integer/float/date conversion
    UnexpectedQuote     = 8626,   # ERR_CSV_UNEXPECTED_QUOTE: stray character after a closing quote / quote inside an unquoted field under strict
    InvalidEscape       = 8627,   # ERR_CSV_INVALID_ESCAPE: escape char at EOF, or QuoteNone field needing escaping without escape_char
    HeaderMismatch      = 8628,   # ERR_CSV_HEADER_MISMATCH: DictWriter extra key (RaiseError) or missing required header
    DuplicateHeader     = 8629,   # ERR_CSV_DUPLICATE_HEADER: duplicate column names when DictReader/ColumnSchema needs unique names
    InvalidDialect      = 8630,   # ERR_CSV_INVALID_DIALECT: delimiter == quote, delimiter is CR/LF, escape == delimiter
    FixedWidthOverflow  = 8631,   # ERR_CSV_FIXED_WIDTH_OVERFLOW: value longer than its fixed-width column
    EncodingUnsupported = 8632,   # ERR_CSV_ENCODING_UNSUPPORTED: dialect.encoding unknown or lossy conversion in strict mode
    NumberOutOfRange    = 8633,   # ERR_CSV_NUMBER_OUT_OF_RANGE: integer/decimal does not fit the declared column type
    SchemaMismatch      = 8634,   # ERR_CSV_SCHEMA_MISMATCH: column missing/out of range, or value contradicts the declared schema
    Cancelled           = 8635,   # ERR_CSV_CANCELLED: async handle dropped; staged temp file removed
    SeekUnsupported     = 8636,   # ERR_CSV_SEEK_UNSUPPORTED: seek/split requested on a non-seekable stream
    IndexStale          = 8637,   # ERR_CSV_INDEX_STALE: `.vcsvx` sidecar does not match the CSV (size/mtime/CRC)
    RowLimitExceeded    = 8638,   # ERR_CSV_ROW_LIMIT_EXCEEDED: max_record_bytes or nrows guard tripped in strict mode
    BomConflict         = 8639    # ERR_CSV_BOM_CONFLICT: BomPolicy::Require without a BOM, or BOM contradicts dialect.encoding
}
```

File-system failures (`ENOENT`, `EACCES`, `ENOSPC`, ...) are `FsErrorKind` values of [`std-fs-library.md`](../core/std-fs-library.md) carried in `CsvError` via `$cause`; the 20 codes of this band are format-level only. The earlier undefined return types `FileFormatError`, `SystemError`, `IoFailure`, `OutOfRange` are replaced by `CsvError`.

---

# 9. OWNERSHIP, THREAD-SAFETY, COMPLEXITY & EDGE CASES

| Type / Class | Ownership & Memory | Thread-Safety | Complexity | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `CsvReader` / `DictReader` | Owns mmap/buffered reader + scratch line buffer; `CsvRecordRef` borrows into scratch until next `next_record()` | mutating operations (single cursor) | O(bytes) via SIMD quote-parity scan | Zero-allocation per-row iteration with `CsvRecordRef`; 2 x 4 MiB read-ahead |
| `CsvWriter` / `DictWriter` | Owns temp-file + buffered writer; `flush_atomic()` fsyncs (when durable) & renames | mutating operations | O(bytes) | Writes `.tmp` then atomic `rename` |
| `CsvIndex` | Owns offset table (`8 B * rows/stride`) | `Send + Sync` immutable | build O(bytes); lookup O(1) | tier-3 spill above 10^9 rows |
| `DialectRegistry` | Global thread-safe registry (`RwLock`) | `Send + Sync` | O(1) lookup | Built-in presets: `Rfc4180Strict`, `Excel`, `ExcelTab`, `Unix`, ... |
| `CsvBatch` | Owns columnar buffers in `$tier2_dram` | `Send` (moved to consumers) | O(rows * cols) | validity bitmap 1 bit/row/col |

| Case | Required Behavior |
| :--- | :--- |
| UTF-8 BOM (`\xEF\xBB\xBF`) | Stripped automatically when `BomPolicy::AutoStrip`; preserved when `BomPolicy::Preserve`; `Require` fails with `BomConflict` if absent. UTF-16/32 BOMs trigger transcoding to UTF-8 |
| Formula injection (`=`, `+`, `-`, `@`, `\t`, `\r` prefix) | `sanitize_csv_cell` prepends `'` and quotes the field when `neutralize_formula_injection` is true (section 4.2) |
| Empty file vs header-only file | Empty file yields 0 rows (`infer_csv_schema` returns empty schema); header-only yields 0 data rows and `headers()` populated |
| `RaggedPolicy` | `RejectError` fails on mismatched column count; `PadNullEmpty` pads short rows; `TruncateExtra` trims; `CaptureBadRow` routes to sink |
| Embedded `\r\n` inside quotes | Preserved as part of field value; never treated as record separator |
| Trailing delimiter `a,b,` | three fields, last empty (not null unless `null_string` is empty-quoted) |
| Final record without newline | accepted; writer always terminates every record including the last |
| Blank line | skipped when `ignore_empty_lines` (default); a blank line in a one-column CSV is a record with an empty field only when quoted (`""`) |
| Duplicate header names | `DictReader`: last wins with a warning event unless `unique_headers <- true` (then `DuplicateHeader`); positional `CsvReader` unaffected; pandas-style `a`, `a.1`, `a.2` via `dedupe_headers <- true` |
| Field over `max_field_bytes` | `FieldTooLarge` at the first byte over the limit (no unbounded buffering) |
| 64-bit overflow integer in inference sample | per `ConvertOptions.int_overflow_to_float`, else `Int128`/`Utf8Text` |
| Locale numbers (`1.234,56`) | with `decimal_point <- ','` and `thousands_sep <- '.'`: parsed as 1234.56; ambiguous `1,234` under default settings stays text |
| Non-seekable stream with `split_parallel_chunks` | `SeekUnsupported`; use `next_batch` sequentially |
| Cancelled handle during write | `Cancelled`; temp file removed; destination untouched |
| Mixed line terminators | accepted on read; `line_num` counts CRLF as one line |
| Writing a `Text` containing the delimiter/quote/newline | quoted and escaped per mode; `QuoteNone` without escape -> `InvalidEscape` |

---

# 10. CROSS-LANGUAGE MAPPING, TESTS & BENCHMARKS

| Concept | Vetra (`$std::$file::csv`) | C (`libcsv`) | C++ (`fast-cpp-csv-parser`) | Python (`csv`, `pandas`) | Rust (`csv` crate) | Java (`Apache Commons CSV`, OpenCSV) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Reader / DictReader | `CsvReader`, `DictReader` | `csv_parse` | `io::CSVReader` | `csv.reader`, `csv.DictReader`, `pandas.read_csv` | `csv::Reader` | `CSVParser`, `CSVReader` |
| Writer / DictWriter | `CsvWriter`, `DictWriter` | `csv_fwrite` | Custom | `csv.writer`, `csv.DictWriter`, `DataFrame.to_csv` | `csv::Writer` | `CSVPrinter`, `CSVWriter` |
| Dialect sniffer | `Sniffer`, `CsvDialect` | N/A | N/A | `csv.Sniffer`, `csv.Dialect` | `csv_sniffer` | `CSVFormat` presets |
| Builder options | `CsvDialect` fields | `csv_set_delim` | template args | `csv.register_dialect` | `ReaderBuilder`/`WriterBuilder` | `CSVFormat.builder()` |
| Typed rows | `CsvDeserialize`/`CsvSerialize`, `@csv_serde` | N/A | N/A | `dataclasses` + `DictReader` | `serde::Deserialize` | OpenCSV `CsvToBean`, `@CsvBindByName` |
| Columnar decode | `next_batch` -> `CsvBatch` | N/A | N/A | `pyarrow.csv.read_csv`, `pandas` | `arrow-csv` | Arrow Java CSV |
| Random access | `CsvIndex`, `seek`, `read_fragment` | N/A | N/A | `pandas` `skiprows/nrows/chunksize` | `csv-index::RandomAccessSimple`, `Reader::seek` | none |
| Fixed width | `FixedWidthReader`/`Writer` | N/A | N/A | `pandas.read_fwf` | `fixed-width` crate | `univocity FixedWidthParser` |
| Schema inference | `infer_csv_schema` | N/A | N/A | `pandas` dtype inference, `pyarrow` | `arrow-csv::Format::infer_schema` | `Univocity` |
| Not provided | N-A: Python `csv.reader` object protocol quirks (`reader.dialect` mutation after creation), pandas `engine="python"` regex separators (use `FixedWidthReader` or a regex pre-split via `$std::regex`), `skipfooter`, Excel binary `.xls` (see [`std-file-excel-library.md`](std-file-excel-library.md)), Java `BOM`-handling stream classes (handled by `BomPolicy`), CSVW JSON-LD metadata processing | | | | | |

```vetra
$test: "csv_formula_sanitization_and_rfc4180" {
    assert_eq(sanitize_csv_cell("=CMD()"), "'=CMD()");
    assert_eq(sanitize_csv_cell("normal"), "normal");
    assert_eq(sanitize_csv_cell("\t=1"), "'\t=1");
    assert_eq(sanitize_csv_cell_ex("-5", true), "-5");
}

$test: "quoted_multiline_and_doubled_quotes" {
    $var: CsvReader r <- CsvReader::from_bytes(b"a,b\r\n\"x\r\ny\",\"he said \"\"hi\"\"\"\r\n", CsvDialect::preset(CsvPreset::Rfc4180Strict))?;
    $var: CsvRecordRef rec <- r.next_record_resident()?.unwrap();
    assert_eq(rec.get_str(0usize)?, "x\r\ny");
    assert_eq(rec.get_str(1usize)?, "he said \"hi\"");
    assert_true(r.next_record_resident()?.is_none());
}

$test: "ragged_policies" {
    $var: CsvDialect d <- CsvDialect::preset(CsvPreset::Rfc4180Strict);
    d.ragged_policy <- RaggedPolicy::RejectError;
    $var: CsvReader r <- CsvReader::from_bytes(b"a,b\n1\n", d)?;
    assert_eq(r.next_record_resident().unwrap_err().kind, CsvErrorKind::RaggedRow);
}

$test: "null_vs_empty_quoted" {
    $var: CsvReader r <- CsvReader::from_bytes(b"a,b\n,\"\"\n", CsvDialect::preset(CsvPreset::PostgresCsv))?;
    $var: CsvRecordRef rec <- r.next_record_resident()?.unwrap();
    assert_true(rec.is_null(0usize));
    assert_true(!rec.is_null(1usize));
}

$test: "inference_lattice" {
    $var: Vec[ColumnSchema] s <- infer_schema_from_bytes(b"i,f,d,t\n1,1.5,2024-02-29,x\n2,3,2024-03-01,y\n,4e2,2024-03-02,\n", CsvDialect::preset(CsvPreset::Rfc4180Strict), 100usize, &ConvertOptions::default())?;
    assert_eq(s[0].dtype, InferredColType::Int64);
    assert_true(s[0].nullable);
    assert_eq(s[1].dtype, InferredColType::Float64);
    assert_eq(s[2].dtype, InferredColType::IsoDate);
    assert_eq(s[3].dtype, InferredColType::Utf8Text);
}

$test: "parallel_split_matches_sequential" {
    $var: Vec[uint8] big <- make_quoted_multiline_csv(200_000usize);
    $var: uint64 seq <- count_rows_sequential(&big)?;
    $var: uint64 par <- count_rows_parallel(&big, 8usize)?;
    assert_eq(seq, par);
}

$bench: "csv_simd_parse_1m_rows" {
    $var: CsvDialect cfg <- CsvDialect::preset(CsvPreset::Rfc4180Strict);
    $var: CsvReader r <- CsvReader::open("testdata/1m_rows.csv", cfg).await?;
    $while r.next_record().await?.is_some() {}
}

$bench: "csv_columnar_batch_64k_rows" {
    $measure: [ "mb_per_s", "rows_per_s" ];
    $var: CsvReader r <- CsvReader::open("testdata/1m_rows.csv", CsvDialect::preset(CsvPreset::Rfc4180Strict)).await?;
    black_box(r.next_batch(65_536usize, None).await?);
}
```

Validation corpora: the `csv-spectrum` suite (empty fields, escaped quotes, newlines, UTF-8, quotes with newlines, JSON in fields), the Python `test_csv.py` dialect matrix, Commons CSV's `CSVFormat` tests and the Rust `csv` crate's property tests as `$test` loops; differential fuzzing (`$fuzz`) of `CsvReader::from_bytes` against the scalar reference parser (identical record/field boundaries for every input and every dialect), run on both AVX-512 and the scalar fallback to guard the SIMD paths.

---

# 11. `$export` DECLARATIONS (`$export`)

```vetra
$export: {
    $enum:   { CsvPreset, QuotingMode, RaggedPolicy, BomKind, BomPolicy, TrimPolicy, ExtrasAction, InferredColType, CsvCellValue, CsvCellOrExtra, CsvColumn, CsvErrorKind },
    $trait:  { CsvDeserialize, CsvSerialize },
    $struct: { CsvError, CsvDialect, FixedWidthColumn, CsvRecordRef, CsvPosition, ColumnSchema, ConvertOptions, CsvBatch,
               $state_csv_init_bom, $state_csv_header_parsed, $state_csv_simd_scanning, $state_csv_bad_row_captured,
               $state_csv_eof_flushed, $state_csv_parallel_chunk_merged, $state_csv_failed },
    $obj:    { DialectRegistry, Sniffer, CsvReader, DictReader, TsvReader, CsvWriter, DictWriter, FixedWidthReader, FixedWidthWriter, CsvIndex },
    $fn:     { infer_csv_schema, infer_schema_from_bytes, sanitize_csv_cell, sanitize_csv_cell_ex },
    $stmac:  { csv_streaming_parser_fsm }
}
```

## Value container mapping

Storage format: the unified value container (docs/conventions/unified-value-container-format.md section 15), never used for in-memory values. Tier one `csv_to_container` / `csv_from_container` wraps the image unchanged and checks its sha256 on decode (ERR_VALUE_CONTAINER_INVALID_VALUE on mismatch).

| Stored | Domain and subtype |
| :--- | :--- |
| Whole image bytes (unchanged) | byte run, domain scalar subtype byte |
| Image content hash | address, content hash (sha256 and length) |
| Schema name "csv_table_image", version one, kind "csv_text_image" | text, uint |
| Table (header names, row count, cell lengths, cell bytes) | struct record; per column text name, uint run of lengths, byte run (csv_table_to_container) |

Remaining: typed int and float columns as dense runs (CsvIntCell, CsvFloatCell); the dialect is not stored.
