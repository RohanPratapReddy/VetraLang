# CSV, TSV, DSV & FIXED-WIDTH TABULAR FILES LIBRARY ($std:$file:csv)

- **NOTE**: This specification defines the complete, exhaustive **CSV, TSV, DSV & Fixed-Width Tabular File Handling Standard Library** (`$std:$file:csv`, `$default` scope), supporting `.csv`, `.tsv`, `.dsv`, and `.fwf` formats with zero-copy AVX-512/SVE2 SIMD boundary indexing, RFC 4180 dialect negotiation, schema inference & struct serde, multi-GB parallel range splitting, CSV formula-injection neutralization, and atomic file commit via `$std::fs`. For full Pandas-compatible `DataFrame`/`Series` manipulation and `$std::dataframe::io::read_csv` / `DataFrame.to_csv` pipelines, see [`std-dataframe-library.md`](../db/std-dataframe-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

| Sub-Namespace | Formats & Responsibility | Hardware / `$vmem` Affinity |
| :--- | :--- | :--- |
| **`$std:$file:csv::dialect`** | Python `csv` Dialect parity (`excel`, `excel_tab`, `unix_dialect`, `Sniffer`, `DialectRegistry`, `QUOTE_*`), FWF column specs, BOM/EOL | Compile-time / `$vmem.$tier0_cache` |
| **`$std:$file:csv::reader`** | Streaming `CsvReader`, `DictReader`, `TsvReader`, `FixedWidthReader`, zero-copy `CsvRecordRef`, parallel mmap splitter | `$vmem.$tier0_cache` + `$tier2_dram` |
| **`$std:$file:csv::writer`** | Buffered `CsvWriter`, `DictWriter`, `TsvWriter`, `FixedWidthWriter`, `writerow`/`writerows`, atomic swap, formula sanitizer | `$vmem.$tier2_dram` -> `$tier5_storage` |
| **`$std:$file:csv::serde`** | Typed `$trait: CsvDeserialize` / `CsvSerialize`, auto schema inference (`SchemaInfer`, `infer_csv_schema`) | Stack / Zero-alloc field borrows |

---

# 2. DIALECTS, QUOTING MODES, REGISTRY & SNIFFER (`$std:$file:csv::dialect`)

Full parity with Python's `csv` module (`Dialect`, `excel`, `excel_tab`, `unix_dialect`, `Sniffer`, `register_dialect`, `unregister_dialect`, `get_dialect`, `list_dialects`, `field_size_limit`, `QUOTE_*` flags, `Error`) extended with Vetra's `RaggedPolicy`, `BomKind`, and formula-injection protection:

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
    FixedWidthFwf = 8    # Byte/rune column offsets without delimiter
}

$enum: QuotingMode : uint8 {
    QuoteMinimal    = 0, # QUOTE_MINIMAL (quote only fields with delimiter, quotechar, or lineterminator)
    QuoteAll        = 1, # QUOTE_ALL (quote every emitted field)
    QuoteNonNumeric = 2, # QUOTE_NONNUMERIC (quote non-numeric fields; parse unquoted as float64)
    QuoteNone       = 3, # QUOTE_NONE (never quote; escapechar required on special chars)
    QuoteStrings    = 4, # QUOTE_STRINGS (Python 3.12+: always quote string fields, preserve None as unquoted)
    QuoteNotNull    = 5  # QUOTE_NOTNULL (Python 3.12+: quote all non-None values, empty unquoted for None)
}

$enum: RaggedPolicy : uint8 {
    RejectError   = 0,   # Strict RFC column count enforcement (csv.Dialect.strict = true)
    PadNullEmpty  = 1,   # Pad short rows with empty/restval slice
    TruncateExtra = 2,   # Trim trailing cells beyond header count (or collect into restkey)
    CaptureBadRow = 3    # Route malformed rows to ErrorSink without halting stream
}

$enum: BomKind : uint8 { None = 0, Utf8Bom = 1, Utf16LeBom = 2, Utf16BeBom = 3 }

$struct: CsvError {
    $field: uint64 line_num;
    $field: Option[usize] column_idx;
    $field: String message;
}

$struct: CsvDialect {
    $field: uint8 delimiter;
    $field: uint8 quote_char;
    $field: Option[uint8] escape_char;
    $field: bool double_quote_escape;            # Python dialect.doublequote
    $field: bool skip_initial_space;             # Python dialect.skipinitialspace
    $field: String line_terminator;              # Python dialect.lineterminator ("\r\n" or "\n")
    $field: QuotingMode quoting;                 # Python dialect.quoting
    $field: bool strict;                         # Python dialect.strict (raise CsvError on bad CSV input)
    $field: bool has_header;
    $field: bool trim_whitespace;
    $field: bool neutralize_formula_injection;   # Prefixes leading '=', '+', '-', '@', '\t', '\r' with "'" on export
    $field: RaggedPolicy ragged_policy;
    $field: Option[uint8] comment_prefix;

    $fn:"preset"(CsvPreset p) -> CsvDialect;
    $fn:"sniff_from_sample"(const &[uint8] sample_bytes) -> Result[CsvDialect, FileFormatError];
}

$cls: ($name <- "DialectRegistry") {
    $static $method: "register_dialect"(str name, CsvDialect dialect) -> Result[void, CsvError];
    $static $method: "unregister_dialect"(str name) -> Result[void, CsvError];
    $static $method: "get_dialect"(str name) -> Result[CsvDialect, CsvError];
    $static $method: "list_dialects"() -> Vec[String];
    $static $method: "field_size_limit"(Option[usize] new_limit) -> usize;  # Default 131072 bytes (128 KiB)
}

$cls: ($name <- "Sniffer") {
    $attr: preferred_delimiters: Vec[uint8];     # Default [',', '\t', ' ', ';', ':']
    $static $method: "new"() -> Sniffer;
    $method: "sniff"(str sample, Option[const &[uint8]] delimiters) -> Result[CsvDialect, CsvError];
    $method: "has_header"(str sample) -> Result[bool, CsvError];
}

$struct: FixedWidthColumn {
    $field: String name;
    $field: usize byte_start;
    $field: usize byte_len;
    $field: Option[uint8] pad_char;
    $field: bool align_right;
}
```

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

    $fn:"len"(&self) -> usize;
    $fn:"get_str"(&self, usize col_idx) -> Result[&'a str, OutOfRange];
    $fn:"get_parsed"[T: FromStr](&self, usize col_idx) -> Result[T, FileFormatError];
    $fn:"to_vec"(&self) -> Vec[String];
}

$cls: ($name <- "CsvReader") {
    $attr: dialect: CsvDialect;
    $attr: detected_bom: BomKind;
    $attr: headers: Vec[String];
    $attr: line_num: uint64;

    $static $method: "open"(str path, CsvDialect cfg) -> Result[CsvReader, SystemError];
    $static $method: "from_reader"[R: Reader](R stream, CsvDialect cfg) -> Result[CsvReader, FileFormatError];
    $static $method: "from_mmap"($ref(&$vmem) slice, CsvDialect cfg) -> Result[CsvReader, FileFormatError];
    $method: "headers"() -> &[String];
    $method: "next_record"() -> Result[Option[CsvRecordRef], FileFormatError];
    $method: "$iter"() -> CsvRecordIter;
    $method: "split_parallel_chunks"(usize num_workers) -> Vec[Range[uint64]];
    $method: "close"() -> void;
}

$cls: ($name <- "DictReader") {
    $attr: fieldnames: Option[Vec[String]];
    $attr: restkey: Option[String];
    $attr: restval: Option[String];
    $attr: dialect: CsvDialect;
    $attr: line_num: uint64;

    $static $method: "open"(str path, Option[Vec[String]] fieldnames, Option[String] restkey, Option[String] restval, CsvDialect cfg) -> Result[DictReader, SystemError];
    $method: "next_row"() -> Result[Option[Map[String, String]], FileFormatError];
    $method: "next_row_with_extra"() -> Result[Option[Map[String, CsvCellOrExtra]], FileFormatError];
    $method: "$iter"() -> DictRowIter;
    $method: "close"() -> void;
}

$cls: ($name <- "TsvReader"; $parent <- "CsvReader") {
    $static $method: "open_tsv"(str path, bool has_header) -> Result[TsvReader, SystemError];
}

$cls: ($name <- "CsvWriter") {
    $attr: dialect: CsvDialect;

    $static $method: "create"(str path, CsvDialect cfg) -> Result[CsvWriter, SystemError];
    $static $method: "from_writer"[W: Writer](W stream, CsvDialect cfg) -> CsvWriter;
    $method: "write_header"(const &[&str] cols) -> Result[void, IoFailure];
    $method: "write_record"(const &[&str] fields) -> Result[void, IoFailure];
    $method: "writerow"(const &[CsvCellValue] fields) -> Result[void, IoFailure];
    $method: "writerows"(const &[Vec[CsvCellValue]] rows) -> Result[usize, IoFailure];
    $method: "write_serialized"[T: CsvSerialize](const &T row) -> Result[void, FileFormatError];
    $method: "flush_atomic"() -> Result[void, SystemError];   # fsync + atomic rename
}

$cls: ($name <- "DictWriter") {
    $attr: fieldnames: Vec[String];
    $attr: restval: String;
    $attr: extrasaction: ExtrasAction;
    $attr: dialect: CsvDialect;

    $static $method: "create"(str path, Vec[String] fieldnames, String restval, ExtrasAction extrasaction, CsvDialect cfg) -> Result[DictWriter, SystemError];
    $method: "writeheader"() -> Result[void, IoFailure];
    $method: "writerow"(const &Map[String, CsvCellValue] rowdict) -> Result[void, FileFormatError];
    $method: "writerows"(const &[Map[String, CsvCellValue]] rowdicts) -> Result[usize, FileFormatError];
    $method: "flush_atomic"() -> Result[void, SystemError];
}
```

---

# 4. SCHEMA INFERENCE, FIXED-WIDTH WRITER & TYPED STRUCT SERDE (`$std:$file:csv::serde`)

```vetra
$enum: InferredColType : uint8 { Null = 0, Bool = 1, Int64 = 2, Float64 = 3, IsoDate = 4, Utf8Text = 5 }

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

$trait: CsvDeserialize { $fn:"from_csv_record"(const &CsvRecordRef rec) -> Result[Self, FileFormatError]; }
$trait: CsvSerialize   { $fn:"to_csv_fields"(&self, mut &CsvWriter out) -> Result[void, FileFormatError]; }

$cls: ($name <- "FixedWidthWriter") {
    $attr: columns: Vec[FixedWidthColumn];
    $static $method: "create"(str path, Vec[FixedWidthColumn] cols) -> Result[FixedWidthWriter, SystemError];
    $method: "write_fwf_row"(const &[&str] fields) -> Result[void, FileFormatError];
    $method: "flush_atomic"() -> Result[void, SystemError];
}

$fn:"infer_csv_schema"(str path, CsvDialect cfg, usize sample_rows) -> Result[Vec[ColumnSchema], FileFormatError];
$fn:"sanitize_csv_cell"(str raw_cell) -> String;   # Neutralizes '=cmd', '+1', '-1', '@SUM', leading '\t'/'\r' spreadsheet execution
```

---

# 5. FORMAL STATE MACHINE: CSV STREAMING PARSER (`csv_streaming_parser_fsm`)

- **Strict Invariant**: Every individual state MUST strictly be defined as an individual `$struct: $state_*`.

```vetra
$struct: $state_csv_init_bom       { $id: 0; $name: "CSV_BOM_AND_DIALECT_DETECT"; }
$struct: $state_csv_header_parsed  { $id: 1; $name: "CSV_HEADER_INDEXED"; $col_count: usize; }
$struct: $state_csv_simd_scanning  { $id: 2; $name: "CSV_SIMD_QUOTE_DELIM_SCAN"; $row_num: uint64; }
$struct: $state_csv_bad_row_captured { $id: 3; $name: "CSV_RAGGED_ROW_SINKED"; }
$struct: $state_csv_eof_flushed    { $id: 4; $name: "CSV_EOF_COMPLETED"; }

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
    $transition: ($from <- &$state_csv_simd_scanning, $to <- &$state_csv_eof_flushed, $guard <- (eof_reached == true)) {
        $current_state <- &$state_csv_eof_flushed;
    }
}
```

---

# 6. EXPORT DECLARATIONS ($export)

```vetra
$export: {
    $enum:   { CsvPreset, QuotingMode, RaggedPolicy, BomKind, ExtrasAction, InferredColType, CsvCellValue },
    $trait:  { CsvDeserialize, CsvSerialize },
    $struct: { CsvError, CsvDialect, FixedWidthColumn, CsvRecordRef, ColumnSchema, $state_csv_init_bom, $state_csv_header_parsed, $state_csv_simd_scanning, $state_csv_bad_row_captured, $state_csv_eof_flushed },
    $obj:    { DialectRegistry, Sniffer, CsvReader, DictReader, TsvReader, CsvWriter, DictWriter, FixedWidthWriter },
    $fn:     { infer_csv_schema, sanitize_csv_cell },
    $stmac:  { csv_streaming_parser_fsm }
}
```

---

# 7. FIXED-WIDTH (`FWF`) PARSER, AVX-512 QUOTE-MASK PIPELINE & END-TO-END WORKED EXAMPLE

```vetra
$struct: $state_csv_parallel_chunk_merged {
    $id: 5;
    $name: "CSV_PARALLEL_WORKER_CHUNKS_MERGED";
    $total_rows: uint64;
}

$cls: ($name <- "FixedWidthReader") {
    $attr: columns: Vec[FixedWidthColumn];
    $static $method: "open"(str path, const &[FixedWidthColumn] cols) -> Result[FixedWidthReader, SystemError];
    $method: "next_fwf_row"() -> Result[Option[Vec[String]], FileFormatError];
}

$@Hod: "vmem_tier"($tier0_cache)
$fn: "scan_csv_avx512_quote_parity_pipeline"($ref(&$vmem) mmap_slice, CsvDialect dialect) -> Result[uint64, FileFormatError] {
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
    $var: CsvWriter writer <- CsvWriter::create("build/metrics.csv", cfg).unwrap();
    writer.write_header(["epoch", "loss", "formula_note"]).unwrap();
    writer.write_record(["1", "0.0234", &sanitize_csv_cell("=SUM(A1:B1)")]).unwrap();
    writer.flush_atomic().unwrap();
    $ret 0;
}
```

---

# 8. SUPPLEMENTAL REFERENCE: ERROR TAXONOMY, OWNERSHIP, EDGE CASES, CROSS-LANGUAGE MAP & TEST/BENCH GUIDANCE (`$std::$file::csv`)

## 1. Error Taxonomy (`CsvErrorKind`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `CsvErrorKind` -> `@error_band("E8620..E8639")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E8620..E8639")
$enum: CsvErrorKind : u16 {
    InvalidUtf8         = 8620,   # Non-UTF-8 byte sequence in strict UTF-8 mode
    UnterminatedQuote   = 8621,   # EOF reached inside an open quoted field
    RaggedRow           = 8622,   # Field count != header column count under RaggedPolicy::StrictError
    FieldTooLarge       = 8623,   # Single field exceeds max_field_bytes (default 10 MiB)
    SniffFailed         = 8624,   # Sniffer could not unambiguously detect delimiter/quotechar
    DeserializeType     = 8625    # CsvDeserialize field failed integer/float/date conversion
}
```

## 2. Ownership, Thread-Safety & Complexity

| Type / Class | Ownership & Memory | Thread-Safety | Complexity | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `CsvReader` / `DictReader` | Owns mmap/buffered reader + scratch line buffer; `CsvRecordRef` borrows into scratch until next `next_row()` | `&mut self` (single cursor) | O(bytes) via SIMD quote-parity scan | Zero-allocation per-row iteration with `CsvRecordRef` |
| `CsvWriter` / `DictWriter` | Owns temp-file + buffered writer; `flush_atomic()` fsyncs & renames | `&mut self` | O(bytes) | Writes `.tmp` then atomic `rename` |
| `DialectRegistry` | Global thread-safe registry (`RwLock`) | `Send + Sync` | O(1) lookup | Built-in presets: `Rfc4180Strict`, `Excel`, `ExcelTab`, `Unix` |

## 3. Edge Cases & Normative Behaviors

| Case | Required Behavior |
| :--- | :--- |
| UTF-8 BOM (`\xEF\xBB\xBF`) | Stripped automatically when `BomKind::AutoStrip`; preserved when `BomKind::Preserve` |
| Formula injection (`=`, `+`, `-`, `@`, `\t`, `\r` prefix) | `sanitize_csv_cell` prepends `'` and quotes field when `ExcelSafe` mode is active |
| Empty file vs header-only file | Empty file yields 0 rows (`infer_csv_schema` returns empty schema); header-only yields 0 data rows |
| `RaggedPolicy` | `StrictError` fails on mismatched column count; `PadNull` pads short rows; `CaptureBadRow` routes to sink |
| Embedded `\r\n` inside quotes | Preserved as part of field value; never treated as record separator |

## 4. Cross-Language Equivalence Map

| Concept | Vetra (`$std::$file::csv`) | C (`libcsv`) | C++ (`fast-cpp-csv-parser`) | Python (`csv`) | Rust (`csv` crate) | Java (`Apache Commons CSV`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Reader / DictReader | `CsvReader`, `DictReader` | `csv_parse` | `io::CSVReader` | `csv.reader`, `csv.DictReader` | `csv::Reader` | `CSVParser` |
| Writer / DictWriter | `CsvWriter`, `DictWriter` | `csv_fwrite` | Custom | `csv.writer`, `csv.DictWriter` | `csv::Writer` | `CSVPrinter` |
| Dialect sniffer | `Sniffer`, `CsvDialect` | N/A | N/A | `csv.Sniffer`, `csv.Dialect` | `csv_sniffer` | `CSVFormat` |

## 5. Test & Benchmark Guidance

```vetra
$test: "csv_formula_sanitization_and_rfc4180" {
    assert_eq(sanitize_csv_cell("=CMD()"), "'=CMD()");
    assert_eq(sanitize_csv_cell("normal"), "normal");
}

$bench: "csv_simd_parse_1m_rows" {
    $var: CsvDialect cfg <- CsvDialect::preset(CsvPreset::Rfc4180Strict);
    $var: CsvReader r <- CsvReader::open("testdata/1m_rows.csv", cfg)?;
    while (r.next_record()?.is_some()) {}
}
```
