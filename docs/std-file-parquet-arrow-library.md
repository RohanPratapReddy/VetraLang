# PARQUET, APACHE ARROW, FEATHER & ORC COLUMNAR FILES LIBRARY ($std:$file:columnar)

- **NOTE**: This specification defines the complete **Apache Parquet, Arrow IPC/Feather v2, and ORC Columnar Data File Library** (`$std:$file:columnar`, `$default` scope), providing zero-copy `$vmem` mmap `RecordBatch` ingestion, RowGroup/DataPage v2 metadata decoding, predicate pushdown & Min/Max statistics skipping, Bloom filter pruning, DICT/RLE/Delta codecs, Zstd/Snappy/LZ4 compression (`$std::compress`), and direct DMA projection into `$vmem.$tier1_vram` GPU tensors.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

| Sub-Namespace | Formats Covered | Hardware / `$vmem` Affinity |
| :--- | :--- | :--- |
| **`$std:$file:columnar::parquet`** | `.parquet` RowGroups, ColumnChunks, DataPage v2, Footer Thrift metadata | `$vmem.$tier5_storage` -> `$tier2_dram` |
| **`$std:$file:columnar::arrow`** | `.arrow`, `.feather` zero-copy IPC RecordBatch & Arrow C Data Interface (`ArrowArray`/`ArrowSchema`) | `$vmem.$tier2_dram` / `$tier1_vram` |
| **`$std:$file:columnar::orc`** | `.orc` Stripe/RowIndex columnar bridge | `$vmem.$tier2_dram` |
| **`$std:$file:columnar::pushdown`** | Column projection, Min/Max ZoneMap stats pruning & Split-Block Bloom filters | `$vmem.$tier0_cache` / SIMD |

---

# 2. SCHEMA, ZERO-COPY `RecordBatch` & PREDICATE PUSHDOWN (`$std:$file:columnar`)

```vetra
$enum: ArrowDataType : uint8 {
    Null = 0, Bool = 1, Int32 = 2, Int64 = 3, Float32 = 4, Float64 = 5,
    Utf8String = 6, Binary = 7, TimestampNs = 8, Decimal128 = 9, List = 10, Struct = 11
}

$enum: ParquetCompression : uint8 { Uncompressed = 0, Snappy = 1, Zstd = 2, Lz4Raw = 3, Gzip = 4 }
$enum: PageEncoding : uint8 { Plain = 0, RleDictionary = 1, DeltaBinaryPacked = 2, ByteStreamSplit = 3 }

$struct: ArrowField {
    $field: String name;
    $field: ArrowDataType dtype;
    $field: bool nullable;
}

$struct: ColumnPredicate {
    $field: String col_name;
    $field: String op;               # "==", "!=", "<", "<=", ">", ">=", "IN"
    $field: String literal_value;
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
    $method: "with_column_projection"(mut &self, const &[str] col_names) -> mut &ParquetReader;
    $method: "with_row_group_filter"(mut &self, const &[ColumnPredicate] filters) -> mut &ParquetReader;
    $method: "next_batch"() -> Result[Option[RecordBatch], FileFormatError];
}

$cls: ($name <- "ParquetWriter") {
    $static $method: "create"(str path, const &[ArrowField] schema, ParquetCompression codec, usize row_group_rows) -> Result[ParquetWriter, SystemError];
    $method: "write_batch"(const &RecordBatch batch) -> Result[void, FileFormatError];
    $method: "write_bloom_filters"(bool enable) -> void;
    $method: "close_with_footer"() -> Result[void, SystemError];
}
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
    $enum:   { ArrowDataType, ParquetCompression, PageEncoding },
    $struct: { ArrowField, ColumnPredicate, $state_pq_footer_decoded, $state_pq_stats_pruned, $state_pq_page_decoding, $state_pq_batch_emitted, $state_pq_eof_done },
    $obj:    { RecordBatch, ParquetReader, ParquetWriter },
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
