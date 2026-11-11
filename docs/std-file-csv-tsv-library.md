# CSV, TSV, DSV & FIXED-WIDTH TABULAR FILES LIBRARY ($std:$file:csv)

- **NOTE**: This specification defines the complete, exhaustive **CSV, TSV, DSV & Fixed-Width Tabular File Handling Standard Library** (`$std:$file:csv`, `$default` scope), supporting `.csv`, `.tsv`, `.dsv`, and `.fwf` formats with zero-copy AVX-512/SVE2 SIMD boundary indexing, RFC 4180 dialect negotiation, schema inference & struct serde, multi-GB parallel range splitting, CSV formula-injection neutralization, and atomic file commit via `$std::fs`.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

| Sub-Namespace | Formats & Responsibility | Hardware / `$vmem` Affinity |
| :--- | :--- | :--- |
| **`$std:$file:csv::dialect`** | RFC 4180 / Excel / TSV / Pipe-DSV / FWF column slice specs, BOM & EOL detection | Compile-time / `$vmem.$tier0_cache` |
| **`$std:$file:csv::reader`** | Streaming `CsvReader`, `TsvReader`, zero-copy `CsvRecordRef`, parallel mmap splitter | `$vmem.$tier0_cache` + `$tier2_dram` |
| **`$std:$file:csv::writer`** | Buffered `CsvWriter`, `TsvWriter`, atomic swap, RFC quoting & formula-injection sanitizer | `$vmem.$tier2_dram` -> `$tier5_storage` |
| **`$std:$file:csv::serde`** | Typed `$trait: CsvDeserialize` / `CsvSerialize`, auto schema inference (`SchemaInfer`) | Stack / Zero-alloc field borrows |

---

# 2. DIALECTS, RAGGED-ROW POLICIES & FORMULA SANITIZATION (`$std:$file:csv::dialect`)

```vetra
$enum: CsvPreset : uint8 {
    Rfc4180Strict = 0,   # ',' delimiter, '"' quote, CRLF, uniform column count
    TsvTab        = 1,   # '\t' delimiter, optional raw/backslash escaping
    ExcelCsvBom   = 2,   # ',' delimiter + UTF-8 BOM (0xEF 0xBB 0xBF)
    PipeDelimited = 3,   # '|' delimiter
    SemicolonEu   = 4,   # ';' delimiter (European decimal locale)
    FixedWidthFwf = 5    # Byte/rune column offsets without delimiter
}

$enum: RaggedPolicy : uint8 {
    RejectError   = 0,   # Strict RFC column count enforcement
    PadNullEmpty  = 1,   # Pad short rows with empty slice
    TruncateExtra = 2,   # Trim trailing cells beyond header count
    CaptureBadRow = 3    # Route malformed rows to ErrorSink without halting stream
}

$enum: BomKind : uint8 { None = 0, Utf8Bom = 1, Utf16LeBom = 2, Utf16BeBom = 3 }

$struct: CsvDialect {
    $field: uint8 delimiter;
    $field: uint8 quote_char;
    $field: uint8 escape_char;
    $field: bool double_quote_escape;
    $field: bool has_header;
    $field: bool trim_whitespace;
    $field: bool neutralize_formula_injection;   # Prefixes leading '=', '+', '-', '@' with "'" on export
    $field: RaggedPolicy ragged_policy;
    $field: Option[uint8] comment_prefix;

    $fn:"preset"(CsvPreset p) -> CsvDialect;
    $fn:"sniff_from_sample"(const &[uint8] sample_bytes) -> Result[CsvDialect, FileFormatError];
}

$struct: FixedWidthColumn {
    $field: String name;
    $field: usize byte_start;
    $field: usize byte_len;
}
```

---

# 3. STREAMING SIMD READER, PARALLEL CHUNKER & WRITER (`$std:$file:csv::reader` & `writer`)

1. **Stage-1 SIMD Quote-Parity Prefix XOR**: Scans 64 bytes/cycle to compute inside-quote bitmasks so embedded delimiters and newlines inside `"quoted\nfield"` never cause false splits.
2. **Parallel Multi-GB Splitting**: Splits memory-mapped files along safe non-quoted newline boundaries across `$std::routines` worker pools for linear multi-core throughput.

```vetra
$struct: CsvRecordRef['a] {
    $field: uint64 row_index;
    $field: &'a [uint8] raw_line;
    $field: Vec[Range[usize]] field_spans;

    $fn:"len"(&self) -> usize;
    $fn:"get_str"(&self, usize col_idx) -> Result[&'a str, OutOfRange];
    $fn:"get_parsed"[T: FromStr](&self, usize col_idx) -> Result[T, FileFormatError];
}

$cls: ($name <- "CsvReader") {
    $attr: dialect: CsvDialect;
    $attr: detected_bom: BomKind;
    $attr: headers: Vec[String];

    $static $method: "open"(str path, CsvDialect cfg) -> Result[CsvReader, SystemError];
    $static $method: "from_mmap"($ref(&$vmem) slice, CsvDialect cfg) -> Result[CsvReader, FileFormatError];
    $method: "headers"() -> &[String];
    $method: "next_record"() -> Result[Option[CsvRecordRef], FileFormatError];
    $method: "split_parallel_chunks"(usize num_workers) -> Vec[Range[uint64]];
    $method: "close"() -> void;
}

$cls: ($name <- "TsvReader"; $parent <- "CsvReader") {
    $static $method: "open_tsv"(str path, bool has_header) -> Result[TsvReader, SystemError];
}

$cls: ($name <- "CsvWriter") {
    $attr: dialect: CsvDialect;

    $static $method: "create"(str path, CsvDialect cfg) -> Result[CsvWriter, SystemError];
    $method: "write_header"(const &[&str] cols) -> Result[void, IoFailure];
    $method: "write_record"(const &[&str] fields) -> Result[void, IoFailure];
    $method: "write_serialized"[T: CsvSerialize](const &T row) -> Result[void, FileFormatError];
    $method: "flush_atomic"() -> Result[void, SystemError];   # fsync + atomic rename
}
```

---

# 4. SCHEMA INFERENCE & TYPED STRUCT SERDE (`$std:$file:csv::serde`)

```vetra
$enum: InferredColType : uint8 { Null = 0, Bool = 1, Int64 = 2, Float64 = 3, IsoDate = 4, Utf8Text = 5 }

$struct: ColumnSchema {
    $field: String name;
    $field: InferredColType dtype;
    $field: bool nullable;
}

$trait: CsvDeserialize { $fn:"from_csv_record"(const &CsvRecordRef rec) -> Result[Self, FileFormatError]; }
$trait: CsvSerialize   { $fn:"to_csv_fields"(&self, mut &CsvWriter out) -> Result[void, FileFormatError]; }

$fn:"infer_csv_schema"(str path, CsvDialect cfg, usize sample_rows) -> Result[Vec[ColumnSchema], FileFormatError];
$fn:"sanitize_csv_cell"(str raw_cell) -> String;   # Neutralizes '=cmd', '+1', '-1', '@SUM' spreadsheet execution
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
    $enum:   { CsvPreset, RaggedPolicy, BomKind, InferredColType },
    $trait:  { CsvDeserialize, CsvSerialize },
    $struct: { CsvDialect, FixedWidthColumn, CsvRecordRef, ColumnSchema, $state_csv_init_bom, $state_csv_header_parsed, $state_csv_simd_scanning, $state_csv_bad_row_captured, $state_csv_eof_flushed },
    $obj:    { CsvReader, TsvReader, CsvWriter },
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
