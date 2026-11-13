# PARQUET, APACHE ARROW, FEATHER & ORC COLUMNAR FILES LIBRARY ($std:$file:columnar)

- **NOTE**: This specification defines the complete **Apache Parquet, Arrow IPC/Feather v2, and ORC Columnar Data File Library** (`$std:$file:columnar`, `$default` scope), providing zero-copy `$vmem` mmap `RecordBatch` ingestion, RowGroup/DataPage v2 metadata decoding, predicate pushdown & Min/Max statistics skipping, Bloom filter pruning, DICT/RLE/Delta codecs, Zstd/Snappy/LZ4 compression (`$std::compress`), and direct DMA projection into `$vmem.$tier1_vram` GPU tensors. For high-level Pandas-compatible `DataFrame`/`Series` analytics, Arrow-backed nullable DTypes, and `read_parquet` / `read_feather` / `read_orc`, see [`$std::dataframe`](../db/std-dataframe-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

| Sub-Namespace | Formats Covered | Python `pyarrow` Ecosystem Parity & `$vmem` Affinity |
| :--- | :--- | :--- |
| **`$std:$file:columnar::parquet`** | `.parquet` RowGroups, ColumnChunks, DataPage v2, Footer Thrift | `pyarrow.parquet` (`ParquetFile`, `ParquetWriter`, `ParquetDataset`, `FileMetaData`, `RowGroupMetaData`, `ColumnChunkMetaData`, `Statistics`, `read_table`, `write_table`, `write_to_dataset`, DNF `filters`) |
| **`$std:$file:columnar::arrow`** | `.arrow`, `.feather` zero-copy IPC & C Data Interface | `pyarrow` (`Schema`, `Field`, `DataType`, `RecordBatch`, `ArrowTable`, `ChunkedArray`, `MemoryPool`, `ipc` file/stream, `pyarrow.feather`) |
| **`$std:$file:columnar::orc`** | `.orc` Stripe/RowIndex columnar bridge | `pyarrow.orc` (`OrcFile`, `read`, `write`) |
| **`$std:$file:columnar::dataset`** | Partitioned Parquet/IPC/CSV datasets (`HivePartitioning`) | `pyarrow.dataset` (`DatasetScanner`, `PartitioningSpec`, `write_dataset`) + Min/Max & Split-Block Bloom filters |

---

# 2. `pyarrow`, `pyarrow.parquet`, `feather`, `orc` & `dataset` APIs (`$std:$file:columnar`)

```vetra
$enum: ArrowDataType : uint8 {
    Null = 0, Bool = 1, Int8 = 2, Int16 = 3, Int32 = 4, Int64 = 5,
    UInt8 = 6, UInt16 = 7, UInt32 = 8, UInt64 = 9,
    Float16 = 10, Float32 = 11, Float64 = 12,
    Utf8String = 13, LargeUtf8 = 14, Binary = 15, Date32 = 16, TimestampNs = 17,
    Decimal128 = 18, List = 19, Struct = 20, Dictionary = 21, Map = 22
}

$enum: ParquetCompression : uint8 { Uncompressed = 0, Snappy = 1, Zstd = 2, Lz4Raw = 3, Gzip = 4, Brotli = 5 }
$enum: PageEncoding : uint8 { Plain = 0, RleDictionary = 1, DeltaBinaryPacked = 2, ByteStreamSplit = 3 }
$enum: PartitionFlavor : uint8 { Directory = 0, Hive = 1 }

$struct: ArrowField {
    $field: String name;
    $field: ArrowDataType dtype;
    $field: bool nullable;
    $field: Map[String, String] metadata;
}

$struct: ArrowSchema {
    $field: Vec[ArrowField] fields;
    $field: Map[String, String] metadata;
    $fn:"field_by_name"(str name) -> Option[&ArrowField];
    $fn:"with_metadata"(Map[String, String] meta) -> ArrowSchema;
}

$struct: ParquetStatistics {
    $field: bool has_min_max;
    $field: uint64 null_count;
    $field: Option[uint64] distinct_count;
    $field: String min_repr;
    $field: String max_repr;
}

$struct: ColumnChunkMetaData {
    $field: String path_in_schema;
    $field: uint64 num_values;
    $field: ParquetCompression compression;
    $field: uint64 total_compressed_size;
    $field: uint64 total_uncompressed_size;
    $field: Option[ParquetStatistics] statistics;
}

$struct: RowGroupMetaData {
    $field: uint64 num_rows;
    $field: uint64 total_byte_size;
    $field: Vec[ColumnChunkMetaData] columns;
}

$struct: FileMetaData {
    $field: uint64 num_rows;
    $field: usize num_row_groups;
    $field: usize num_columns;
    $field: String created_by;
    $field: Vec[RowGroupMetaData] row_groups;
}

$struct: ColumnPredicate {
    $field: String col_name;
    $field: String op;               # "==", "!=", "<", "<=", ">", ">=", "IN"
    $field: String literal_value;
}

$cls: ($name <- "ArrowTable") {                # pyarrow.Table parity
    $attr: schema: ArrowSchema;
    $attr: num_rows: usize;
    $attr: num_columns: usize;

    $static $method: "from_batches"(ArrowSchema schema, const &[RecordBatch] batches) -> Result[ArrowTable, FileFormatError];
    $method: "select"(const &[str] column_names) -> Result[ArrowTable, FileFormatError];
    $method: "to_batches"(Option[usize] max_chunksize) -> Vec[RecordBatch];
    $method: "combine_chunks"() -> ArrowTable;
    $method: "slice"(usize offset, Option[usize] length) -> ArrowTable;
}

$cls: ($name <- "RecordBatch") {
    $attr: row_count: usize;
    $attr: col_count: usize;

    $method: "column_mmap"(str col_name) -> Result[$ref(&$vmem), OutOfRange];
    $method: "project_to_gpu_vram"(const &[str] cols, VmemTier dst_tier) -> Result[GpuTensorBatch, SystemError];
}

$cls: ($name <- "ParquetReader") {
    $static $method: "open_mmap"(str path) -> Result[ParquetReader, FileFormatError];
    $method: "schema"() -> &[ArrowField];
    $method: "metadata"() -> &FileMetaData;
    $method: "read_row_group"(usize row_group_idx, Option[const &[str]] cols) -> Result[ArrowTable, FileFormatError];
    $method: "read_all"() -> Result[ArrowTable, FileFormatError];
    $method: "with_column_projection"(mut &self, const &[str] col_names) -> mut &ParquetReader;
    $method: "with_row_group_filter"(mut &self, const &[ColumnPredicate] filters) -> mut &ParquetReader;
    $method: "next_batch"() -> Result[Option[RecordBatch], FileFormatError];
}

$cls: ($name <- "ParquetWriter") {
    $static $method: "create"(str path, const &[ArrowField] schema, ParquetCompression codec, usize row_group_rows) -> Result[ParquetWriter, SystemError];
    $method: "write_batch"(const &RecordBatch batch) -> Result[void, FileFormatError];
    $method: "write_table"(const &ArrowTable table, Option[usize] row_group_size) -> Result[void, FileFormatError];
    $method: "write_bloom_filters"(bool enable) -> void;
    $method: "close_with_footer"() -> Result[void, SystemError];
}

$cls: ($name <- "ArrowIpcFile") {              # pyarrow.ipc + feather + orc parity
    $static $method: "new_file"(str path, const &ArrowSchema schema) -> Result[ArrowIpcFile, SystemError];
    $static $method: "open_file"(str path) -> Result[ArrowIpcFile, FileFormatError];
    $static $method: "read_feather"(str path, Option[const &[str]] columns, bool memory_map) -> Result[ArrowTable, FileFormatError];
    $static $method: "write_feather"(const &ArrowTable table, str path, ParquetCompression compression) -> Result[void, SystemError];
    $static $method: "read_orc"(str path, Option[const &[str]] columns) -> Result[ArrowTable, FileFormatError];
    $static $method: "write_orc"(const &ArrowTable table, str path) -> Result[void, SystemError];
    $method: "num_record_batches"() -> usize;
    $method: "get_batch"(usize i) -> Result[RecordBatch, OutOfRange];
}

$cls: ($name <- "DatasetScanner") {            # pyarrow.dataset parity
    $static $method: "open_dataset"(str base_dir, PartitionFlavor partitioning, Option[ArrowSchema] schema) -> Result[DatasetScanner, FileFormatError];
    $method: "filter"(const &[ColumnPredicate] predicates) -> mut &DatasetScanner;
    $method: "project"(const &[str] columns) -> mut &DatasetScanner;
    $method: "to_table"() -> Result[ArrowTable, FileFormatError];
    $static $method: "write_to_dataset"(const &ArrowTable table, str root_path, const &[str] partition_cols, ParquetCompression codec) -> Result[void, SystemError];
}

$fn:"read_parquet_table"(str path, Option[const &[str]] columns, Option[const &[ColumnPredicate]] filters, bool memory_map) -> Result[ArrowTable, FileFormatError];
$fn:"write_parquet_table"(const &ArrowTable table, str path, ParquetCompression compression, Option[usize] row_group_size) -> Result[void, SystemError];
```

---

# 3. FORMAL STATE MACHINE: PARQUET ROW-GROUP PUSHDOWN SCANNER (`parquet_rowgroup_scan_fsm`)

- **Strict Invariant**: Every individual state MUST strictly be defined as an individual `$struct: $state_*`.

```vetra
$struct: $state_pq_footer_decoded { $id: 0; $name: "PQ_FOOTER_METADATA_PARSED"; $num_rowgroups: usize; }
$struct: $state_pq_stats_pruned   { $id: 1; $name: "PQ_ROWGROUP_STATS_PRUNED"; $skipped: bool; }
$struct: $state_pq_page_decoding  { $id: 2; $name: "PQ_ZSTD_RLE_PAGE_DECODING"; $rows_in_page: usize; }
$struct: $state_pq_batch_emitted  { $id: 3; $name: "PQ_RECORD_BATCH_READY"; }
$struct: $state_pq_eof_done       { $id: 4; $name: "PQ_ALL_ROWGROUPS_SCANNED"; }

$stmac: ($name <- "parquet_rowgroup_scan_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_pq_footer_decoded;

    $transition: ($from <- &$state_pq_footer_decoded, $to <- &$state_pq_stats_pruned, $guard <- (next_rg_selected == true)) {
        $current_state <- &$state_pq_stats_pruned;
    }
    $transition: ($from <- &$state_pq_stats_pruned, $to <- &$state_pq_page_decoding, $guard <- (min_max_and_bloom_match == true)) {
        $current_state <- &$state_pq_page_decoding;
    }
    $transition: ($from <- &$state_pq_stats_pruned, $to <- &$state_pq_eof_done, $guard <- (no_more_matching_rgs == true)) {
        $current_state <- &$state_pq_eof_done;
    }
    $transition: ($from <- &$state_pq_page_decoding, $to <- &$state_pq_batch_emitted, $guard <- (batch_assembled == true)) {
        $current_state <- &$state_pq_batch_emitted;
    }
    $transition: ($from <- &$state_pq_batch_emitted, $to <- &$state_pq_stats_pruned, $guard <- (continue_scan == true)) {
        $current_state <- &$state_pq_stats_pruned;
    }
}
```

---

# 4. EXPORT DECLARATIONS ($export)

```vetra
$export: {
    $enum:   { ArrowDataType, ParquetCompression, PageEncoding, PartitionFlavor },
    $struct: { ArrowField, ArrowSchema, ParquetStatistics, ColumnChunkMetaData, RowGroupMetaData, FileMetaData, ColumnPredicate, ArrowCDataInterface, $state_pq_footer_decoded, $state_pq_stats_pruned, $state_pq_page_decoding, $state_pq_batch_emitted, $state_pq_eof_done },
    $obj:    { ArrowTable, RecordBatch, ParquetReader, ParquetWriter, ArrowIpcFile, DatasetScanner },
    $fn:     { read_parquet_table, write_parquet_table },
    $stmac:  { parquet_rowgroup_scan_fsm }
}
```

---

# 5. ARROW C DATA INTERFACE (`ArrowArray` / `ArrowSchema`), GPU DMA PIPELINE & WORKED EXAMPLE

```vetra
$struct: $state_pq_vram_dma_projected {
    $id: 5;
    $name: "PQ_ARROW_BATCH_PROJECTED_TO_TIER1_VRAM";
    $device_id: uint32;
}

$struct: ArrowCDataInterface {
    $field: uint64 arrow_schema_ptr;
    $field: uint64 arrow_array_ptr;
    $fn:"export_zero_copy"(const &RecordBatch batch) -> ArrowCDataInterface;
}

$@Hod: "vmem_tier"($tier1_vram)
$fn: "scan_parquet_to_gpu_vram_pipeline"(str parquet_path, const &[str] cols, const &[ColumnPredicate] preds) -> Result[Option[RecordBatch], FileFormatError] {
    $pl: (serial, SIME) {
        $stage: "zonemap_and_bloom_rowgroup_pruning" {
            # Skip row groups whose min/max statistics or split-block Bloom filters exclude predicates
        }
        $stage: "simd_rle_bitpack_decode_and_vram_dma" {
            # Decode Zstd/RLE dictionary pages directly into pinned DMA buffers
        }
    }
    $var: ParquetReader reader <- ParquetReader::open_mmap(parquet_path)?;
    reader.with_column_projection(cols);
    reader.with_row_group_filter(preds);
    $ret reader.next_batch();
}

$fn: "entry_parquet_arrow_worked_example"() -> i32 {
    $var: ColumnPredicate pred <- ColumnPredicate { col_name: "latency_ms", op: "<=", literal_value: "15.0" };
    $var: Option[RecordBatch] batch <- scan_parquet_to_gpu_vram_pipeline("telemetry.parquet", ["req_id", "latency_ms"], [pred]).unwrap();
    $ret 0;
}
```

---

# 6. SUPPLEMENTAL REFERENCE: ERROR TAXONOMY, OWNERSHIP, EDGE CASES, CROSS-LANGUAGE MAP & TEST/BENCH GUIDANCE (`$std::$file::parquet`, `arrow`)

## 1. Error Taxonomy (`ParquetArrowError`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `ParquetArrowError` -> `@error_band("E8700..E8719")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E8700..E8719")
$enum: ParquetArrowError : u16 {
    InvalidMagic         = 8700,   # Missing PAR1 header/footer magic or Arrow IPC continuation marker
    ThriftFooterCorrupt  = 8701,   # Malformed Parquet Thrift FileMetaData or out-of-bounds page offset
    SchemaMismatch       = 8702,   # Partitioned dataset files have incompatible column types
    UnsupportedEncoding  = 8703,   # Unknown Parquet PageEncoding or compression codec
    ColumnNotFound       = 8704,   # Projected or predicate column missing from schema
    DictionaryOverflow   = 8705,   # Dictionary page exceeded max indices
    CDataInterfaceNull   = 8706    # Null release callback in imported ArrowArray / ArrowSchema
}
```

## 2. Ownership, Thread-Safety & Complexity

| Type / Class | Ownership & Memory Tier | Thread-Safety | Complexity | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `ArrowTable` / `RecordBatch` | Owns 64-byte aligned validity bitmaps + data buffers in `$vmem.$tier2_dram` / `$tier1_vram` | `Send + Sync` (immutable buffers; zero-copy slice) | O(1) slice/project; O(rows) filter | Compatible with Arrow C Data Interface (`ArrowArray`/`ArrowSchema`) |
| `ParquetReader` | Owns `mmap` or async range reader + decoded footer metadata | Row-group readers can run in parallel across `$routine` | Footer O(cols · row_groups); page decode O(bytes) | Predicate pushdown skips entire row groups via min/max + Bloom filters |
| `ParquetWriter` | Owns row-group staging buffers + dictionary encoders | `&mut self` | O(rows) | Default row-group size 128 MiB uncompressed / 1M rows |

## 3. Edge Cases & Normative Behaviors

| Case | Required Behavior |
| :--- | :--- |
| Empty Parquet file (0 row groups, valid schema) | `next_batch()` returns `Ok(None)`; `ArrowTable` has 0 rows and preserves full `ArrowSchema` |
| Null values in `min`/`max` statistics | `all_null_pages` handled accurately; `IS NULL` / `IS NOT NULL` predicates use `null_count` |
| Hive partitioning (`year=2026/month=11/part-0.parquet`) | `DatasetScanner` injects partition columns virtually without reading data pages when pruned |
| Arrow C Data Interface lifetime | `ArrowCDataInterface::export_zero_copy` increments refcount and sets `release` callback to drop when consumer finishes |

## 4. Cross-Language Equivalence Map

| Concept | Vetra (`$std::$file::parquet`, `arrow`) | C (`arrow-glib` / `nanoarrow`) | C++ (`Apache Arrow C++`) | Python (`pyarrow`) | Rust (`arrow` / `parquet`) | Java (`org.apache.arrow` / `parquet-mr`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Table / Batch | `ArrowTable`, `RecordBatch` | `GArrowTable` | `arrow::Table`, `RecordBatch` | `pyarrow.Table`, `RecordBatch` | `arrow::array::RecordBatch` | `VectorSchemaRoot` |
| Parquet R/W | `ParquetReader`, `ParquetWriter` | `GParquetArrowFileReader` | `parquet::arrow::FileReader` | `pyarrow.parquet` | `parquet::arrow::ArrowReader` | `ParquetReader` / `ParquetWriter` |
| C Data ABI | `ArrowCDataInterface` | `ArrowArray` / `ArrowSchema` | `arrow::ExportRecordBatch` | `pa.Array._export_to_c` | `arrow::ffi::FFI_ArrowArray` | `org.apache.arrow.c.Data` |

## 5. Test & Benchmark Guidance

```vetra
$test: "parquet_predicate_pushdown_prunes_rowgroups" {
    $var: ColumnPredicate pred <- ColumnPredicate { col_name: "id", op: ">", literal_value: "99999999" };
    $var: Option[RecordBatch] b <- scan_parquet_to_gpu_vram_pipeline("testdata/ids_1_to_1000.parquet", ["id"], [pred])?;
    assert_true(b.is_none());
}

$bench: "parquet_zstd_scan_10m_rows" {
    $var: ArrowTable _ <- read_parquet_table("testdata/events_10m.parquet", ["ts", "user_id"])?;
}
```
