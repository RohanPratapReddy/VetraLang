# PARQUET, APACHE ARROW, FEATHER & ORC COLUMNAR FILES LIBRARY ($std:$file:columnar)

- **NOTE**: This specification defines the complete **Apache Parquet, Arrow IPC/Feather v2, and ORC Columnar Data File Library** (`$std:$file:columnar`, `$default` scope), providing zero-copy `$vmem` mmap `RecordBatch` ingestion, RowGroup/DataPage v2 metadata decoding, predicate pushdown & Min/Max statistics skipping, page-index and Bloom filter pruning, DICT/RLE/Delta/ByteStreamSplit codecs, Zstd/Snappy/LZ4/Brotli/Gzip compression (`$std::compress`), modular Parquet encryption, the Arrow C Data/Stream interfaces, and direct DMA projection into `$vmem.$tier1_vram` GPU tensors. For high-level Pandas-compatible `DataFrame`/`Series` analytics, Arrow-backed nullable DTypes, and `read_parquet` / `read_feather` / `read_orc`, see [`$std::dataframe`](../db/std-dataframe-library.md).
- **NOTE (execution model)**: Vetra is Hyper-Async. **All file/object-store I/O is `ASYNC`**: opening, footer reads, range reads of column chunks, `next_batch`, writes and `close` return `$handle[Result[T, ParquetArrowError]]` and complete via `$intr`/`$intr_cycle` (mmap page faults on `$tier5_storage` are resolved by the async fault path, never by blocking a thread). Decoding an already-resident page, evaluating statistics against predicates, RLE/bit-packing, dictionary lookups, and constructing/slicing `RecordBatch`es are `COMPUTE` (pure local). There are **no SYNC-GATEs** in this library; `RecordBatch.project_to_gpu_vram` is `ASYNC` (DMA completion interrupt).
- **NOTE (memory tiers)**: Arrow buffers are 64-byte aligned and live in `$tier2_dram` by default; GPU-projected columns in `$tier1_vram`; memory-mapped files on `$tier5_storage`; page caches may use `$tier3_cxl` / `$tier4_zram`; `$tier0_cache` holds Huffman/dictionary hot tables. Tier aliases follow [`containers-and-constants.md`](../../conventions/containers-and-constants.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.

## Table of contents

1. Architecture & sub-namespace layout
2. `pyarrow`, `pyarrow.parquet`, `feather`, `orc` & `dataset` APIs (types, schema, table, reader/writer, IPC, ORC, dataset, encryption)
3. Parquet row-group pushdown state machine
4. Export declarations
5. Arrow C Data Interface, GPU DMA pipeline & worked examples
6. Format reference (Parquet physical/logical types, encodings, codecs, page index, Bloom filter, Arrow IPC, ORC)
7. Error taxonomy, ownership, edge cases, cross-language map, tests & benchmarks

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

| Sub-Namespace | Formats Covered | Python `pyarrow` Ecosystem Parity & `$vmem` Affinity |
| :--- | :--- | :--- |
| **`$std:$file:columnar::parquet`** | `.parquet` RowGroups, ColumnChunks, DataPage v1/v2, Footer Thrift, page index, Bloom filters, modular encryption | `pyarrow.parquet` (`ParquetFile`, `ParquetWriter`, `ParquetDataset`, `FileMetaData`, `RowGroupMetaData`, `ColumnChunkMetaData`, `Statistics`, `write_metadata`, `read_schema`), Rust `parquet`, Java `parquet-mr`, C++ `parquet::arrow` |
| **`$std:$file:columnar::arrow`** | `.arrow`, `.feather` (Arrow IPC file), Arrow IPC stream, C Data / C Stream interfaces | `pyarrow` (`Schema`, `Field`, `DataType`, `RecordBatch`, `ArrowTable`, `ChunkedArray`, `MemoryPool`, `ipc` file/stream, `pyarrow.feather`, `compute` subset) |
| **`$std:$file:columnar::orc`** | `.orc` Stripe/RowIndex columnar bridge | `pyarrow.orc` (`OrcFile`, `read`, `write`) |
| **`$std:$file:columnar::dataset`** | Partitioned Parquet/IPC/CSV datasets (`HivePartitioning`) | `pyarrow.dataset` (`DatasetScanner`, `PartitioningSpec`, `write_dataset`) + Min/Max & Split-Block Bloom filters |

Related documents: dataframe analytics in [`../db/std-dataframe-library.md`](../db/std-dataframe-library.md); byte compression codecs in [`../core/std-compress-library.md`](../core/std-compress-library.md); other file formats in this folder ([`std-file-json-jsonl-library.md`](std-file-json-jsonl-library.md), [`std-file-csv-tsv-library.md`](std-file-csv-tsv-library.md), [`std-file-sqlite-hdf5-binary-library.md`](std-file-sqlite-hdf5-binary-library.md)); GPU tensors in the ML/DL data-loader library ([`../ml-dl/std-deep-learning-library.md`](../ml-dl/std-deep-learning-library.md)).

---

# 2. `pyarrow`, `pyarrow.parquet`, `feather`, `orc` & `dataset` APIs (`$std:$file:columnar`)

## 2.1 Types, schema and statistics

```vetra
$enum: ArrowDataType : u8 {
    Null = 0, Bool = 1, Int8 = 2, Int16 = 3, Int32 = 4, Int64 = 5,
    UInt8 = 6, UInt16 = 7, UInt32 = 8, UInt64 = 9,
    Float16 = 10, Float32 = 11, Float64 = 12,
    Utf8String = 13, LargeUtf8 = 14, Binary = 15, Date32 = 16, TimestampNs = 17,
    Decimal128 = 18, List = 19, Struct = 20, Dictionary = 21, Map = 22,
    # --- added (Arrow columnar spec 1.4 type list) ---
    LargeBinary = 23, FixedSizeBinary = 24, Utf8View = 25, BinaryView = 26,
    Date64 = 27, Time32 = 28, Time64 = 29, TimestampS = 30, TimestampMs = 31, TimestampUs = 32,
    Duration = 33, IntervalMonthDayNano = 34, IntervalYearMonth = 35, IntervalDayTime = 36,
    Decimal256 = 37, Decimal32 = 38, Decimal64 = 39,
    LargeList = 40, ListView = 41, LargeListView = 42, FixedSizeList = 43,
    SparseUnion = 44, DenseUnion = 45, RunEndEncoded = 46, Extension = 47
}

$enum: ParquetCompression : u8 { Uncompressed = 0, Snappy = 1, Zstd = 2, Lz4Raw = 3, Gzip = 4, Brotli = 5, Lzo = 6, Lz4Hadoop = 7 }   # Lz4Hadoop = legacy codec 5 (read-only)
$enum: PageEncoding : u8 { Plain = 0, RleDictionary = 1, DeltaBinaryPacked = 2, ByteStreamSplit = 3,
                           Rle = 4, DeltaLengthByteArray = 5, DeltaByteArray = 6, PlainDictionary = 7, BitPacked = 8 }   # PlainDictionary and BitPacked are deprecated (read-only)
$enum: PartitionFlavor : u8 { Directory = 0, Hive = 1, Filename = 2, KafkaStyle = 3 }
$enum: ParquetPhysicalType : u8 { Boolean = 0, Int32 = 1, Int64 = 2, Int96 = 3, Float = 4, Double = 5, ByteArray = 6, FixedLenByteArray = 7 }   # Int96 = legacy nanosecond timestamp, read-only
$enum: ParquetVersion : u8 { V1_0 = 0, V2_4 = 1, V2_6 = 2 }                      # writer format version (V2_6 default: adds nanosecond timestamps, uint logical types)
$enum: ColumnOrder : u8 { TypeDefined = 0, Undefined = 1 }
$enum: IpcCompression : u8 { None = 0, Lz4Frame = 1, Zstd = 2 }                  # Arrow IPC body-buffer compression
$enum: OrcCompression : u8 { None = 0, Zlib = 1, Snappy = 2, Lzo = 3, Lz4 = 4, Zstd = 5 }
$enum: TimeUnit : u8 { Second = 0, Millisecond = 1, Microsecond = 2, Nanosecond = 3 }

$struct: ArrowField {
    $field: string name;
    $field: ArrowDataType dtype;
    $field: bool nullable;
    $field: $dict[string, string] metadata;
    $field: Option[$list[ArrowField]] children;              # List/Struct/Map/Union members
    $field: Option[TimeUnit] unit;                           # Timestamp/Time/Duration
    $field: Option[string] timezone;                         # Timestamp: IANA name or "+HH:MM"
    $field: Option[(u8, i8)] decimal_precision_scale;        # Decimal*
    $field: Option[i32] fixed_size;                          # FixedSizeBinary / FixedSizeList
    $field: Option[Box[ArrowField]] dictionary_value;        # Dictionary: value type
    $field: Option[ArrowDataType] dictionary_index;          # Dictionary: index type (Int8..UInt64)
}

$struct: ArrowSchema {
    $field: $list[ArrowField] fields;
    $field: $dict[string, string] metadata;
    $fn:"field_by_name"(&str name) -> Option[&ArrowField];
    $fn:"with_metadata"($dict[string, string] meta) -> ArrowSchema;
    $fn:"merge"(&ArrowSchema other) -> Result[ArrowSchema, ParquetArrowError];                       # ERR_PARQUET_ARROW_SCHEMA_MISMATCH on incompatible types; widening int32->int64 allowed with unify_numeric
    $fn:"to_ipc_bytes"() -> $buf[u8];                                                                   # flatbuffer Schema message
    $static $fn:"from_ipc_bytes"(&$buf[u8] bytes) -> Result[ArrowSchema, ParquetArrowError];
}

$struct: ParquetStatistics {
    $field: bool has_min_max;
    $field: u64 null_count;
    $field: Option[u64] distinct_count;
    $field: string min_repr;
    $field: string max_repr;
    $field: bool min_exact;                                  # false when the writer truncated byte-array bounds (page index / stats truncation, default 64 B)
    $field: bool max_exact;
}

$struct: ColumnChunkMetaData {
    $field: string path_in_schema;
    $field: u64 num_values;
    $field: ParquetCompression compression;
    $field: u64 total_compressed_size;
    $field: u64 total_uncompressed_size;
    $field: Option[ParquetStatistics] statistics;
    $field: ParquetPhysicalType physical_type;
    $field: $list[PageEncoding] encodings;
    $field: u64 data_page_offset;
    $field: Option[u64] dictionary_page_offset;
    $field: Option[u64] bloom_filter_offset;
    $field: Option[u32] bloom_filter_length;
    $field: Option[u64] column_index_offset;
    $field: Option[u64] offset_index_offset;
    $field: bool encrypted;
}

$struct: RowGroupMetaData {
    $field: u64 num_rows;
    $field: u64 total_byte_size;
    $field: $list[ColumnChunkMetaData] columns;
    $field: Option[$list[SortingColumn]] sorting_columns;
    $field: u64 file_offset;
}
$struct: SortingColumn { i32 column_idx; bool descending; bool nulls_first; }

$struct: FileMetaData {
    $field: u64 num_rows;
    $field: usize num_row_groups;
    $field: usize num_columns;
    $field: string created_by;                               # e.g. "vetra-parquet version 1.0.0"
    $field: $list[RowGroupMetaData] row_groups;
    $field: ParquetVersion version;
    $field: $dict[string, string] key_value_metadata;        # includes "ARROW:schema" (base64 IPC schema) for lossless Arrow round trip
    $field: u32 footer_length;
    $field: bool footer_encrypted;
}

$struct: ColumnPredicate {
    $field: string col_name;
    $field: string op;               # "==", "!=", "<", "<=", ">", ">=", "IN", "NOT IN", "IS NULL", "IS NOT NULL", "STARTS WITH"
    $field: string literal_value;
}
```

## 2.2 `ArrowTable` / `RecordBatch`

```vetra
$class: "ArrowTable" {                # pyarrow.Table parity (COMPUTE; zero-copy where possible)
    $attr: ArrowSchema schema;
    $attr: usize num_rows;
    $attr: usize num_columns;

    $static $fn:"from_batches"(ArrowSchema schema, &$list[RecordBatch] batches) -> Result[ArrowTable, ParquetArrowError];
    $static $fn:"from_columns"(ArrowSchema schema, $list[ChunkedArray] cols) -> Result[ArrowTable, ParquetArrowError];
    $fn:"select"(&$list[string] column_names) -> Result[ArrowTable, ParquetArrowError];                 # O(1), shares buffers
    $fn:"drop_columns"(&$list[string] names) -> Result[ArrowTable, ParquetArrowError];
    $fn:"rename_columns"(&$list[string] names) -> Result[ArrowTable, ParquetArrowError];
    $fn:"append_column"(ArrowField f, ChunkedArray c) -> Result[ArrowTable, ParquetArrowError];
    $fn:"to_batches"(Option[usize] max_chunksize) -> $list[RecordBatch];
    $fn:"combine_chunks"() -> ArrowTable;                                                                  # concatenates chunks (allocates)
    $fn:"slice"(usize offset, Option[usize] length) -> ArrowTable;                                       # O(1)
    $fn:"column"(&str name) -> Result[ChunkedArray, ParquetArrowError];                                  # ERR_PARQUET_ARROW_COLUMN_NOT_FOUND
    $fn:"filter"(&BooleanMask mask) -> Result[ArrowTable, ParquetArrowError];                            # O(rows)
    $fn:"take"(&$buf[u64] indices) -> Result[ArrowTable, ParquetArrowError];
    $fn:"sort_by"(&$list[(string, bool)] keys) -> Result[ArrowTable, ParquetArrowError];                 # (column, ascending)
    $fn:"cast"(&ArrowSchema target, bool safe <- true) -> Result[ArrowTable, ParquetArrowError];         # safe = overflow/precision loss fails (ERR_PARQUET_ARROW_CAST_OVERFLOW)
    $fn:"nbytes"() -> u64;
    $fn:"validate"(bool full <- false) -> Result[$void, ParquetArrowError];                              # offsets monotone, validity length, dictionary indices in range, UTF-8 validity (full)
    $fn:"equals"(&ArrowTable other, bool check_metadata <- false) -> bool;
}
$class: "ChunkedArray" { $fn:"num_chunks"() -> usize; $fn:"len"() -> usize; $fn:"null_count"() -> u64; $fn:"chunk"(usize i) -> &ArrowArrayRef; }

$class: "RecordBatch" {
    $attr: usize row_count;
    $attr: usize col_count;

    $fn:"column_mmap"(&str col_name) -> Result[$ref(&$vmem), ParquetArrowError];                          # COMPUTE: zero-copy view of the data buffer
    $fn:"project_to_gpu_vram"(&$list[string] cols, VmemTier dst_tier) -> $handle[Result[GpuTensorBatch, ParquetArrowError]];   # ASYNC: pinned DMA, completion via $intr; ERR_PARQUET_ARROW_UNSUPPORTED_GPU_TYPE for variable-width/nested columns
    $fn:"slice"(usize offset, usize length) -> RecordBatch;
    $fn:"schema"() -> &ArrowSchema;
}
$enum: VmemTier : u8 { Tier0Cache = 0, Tier1Vram = 1, Tier2Dram = 2, Tier3Cxl = 3, Tier4Zram = 4, Tier5Storage = 5 }   # the six canonical tiers
```

Memory layout (normative): validity bitmap LSB-first, 1 = valid, absent when `null_count == 0`; variable-width types use `i32` (or `i64` for `Large*`) offsets with `offsets[0] == 0` and monotone non-decreasing; `Utf8View`/`BinaryView` use 16-byte views (4-byte length, inline up to 12 bytes, else 4-byte prefix + buffer index + offset); `Dictionary` = index array + dictionary values; `RunEndEncoded` = run ends (`i16/i32/i64`) + values; all buffers padded to 8 bytes and aligned to 64 bytes for SIMD. Execution class: `COMPUTE` except `project_to_gpu_vram` (`ASYNC`). Thread-safety: immutable buffers are `Send + Sync`; builders are mutating.

## 2.3 Parquet reader and writer

```vetra
$struct: ParquetReadOptions {
    Option[$list[string]] columns;
    Option[$list[ColumnPredicate]] filters;
    bool use_page_index        <- true;          # ColumnIndex/OffsetIndex page skipping
    bool use_bloom_filters     <- true;
    bool memory_map            <- true;
    usize batch_size           <- 65536usize;
    Option[Shared[FileDecryptionProperties]] decryption;
    bool coerce_int96_timestamps <- true;        # INT96 -> Timestamp(ns)
    bool read_dictionary_as_dictionary <- false; # keep DICTIONARY arrays for BYTE_ARRAY columns
    usize prefetch_row_groups  <- 2usize;        # async read-ahead depth
    usize max_footer_bytes     <- 268435456usize;# 256 MiB footer cap (metadata bomb guard)
}
$struct: ParquetWriteOptions {
    ParquetCompression codec   <- ParquetCompression::Zstd;
    Option[i32] compression_level;               # zstd 1..22 (default 3), gzip 1..9, brotli 0..11
    usize row_group_rows       <- 1048576usize;
    u64 row_group_bytes        <- 134217728u64;  # 128 MiB uncompressed
    u64 data_page_bytes        <- 1048576u64;    # 1 MiB
    bool data_page_v2          <- true;
    ParquetVersion version     <- ParquetVersion::V2_6;
    bool dictionary_enabled    <- true;
    u64 dictionary_page_bytes  <- 1048576u64;    # fall back to PLAIN when exceeded
    bool write_statistics      <- true;
    usize statistics_truncate_bytes <- 64usize;
    bool write_page_index      <- true;
    bool write_bloom_filter    <- false;
    f64 bloom_filter_fpp       <- 0.05;
    bool delta_encoding_for_ints <- false;       # DELTA_BINARY_PACKED instead of PLAIN/dictionary
    bool byte_stream_split_floats <- false;      # BYTE_STREAM_SPLIT for float/double
    Option[$list[SortingColumn]] sorting_columns;
    Option[Shared[FileEncryptionProperties]] encryption;
    bool store_arrow_schema    <- true;
    string created_by          <- "vetra-parquet version 1.0.0";
}

$class: "ParquetReader" {
    $static $fn:"open_mmap"(&str path) -> $handle[Result[ParquetReader, ParquetArrowError]];                     # ASYNC: reads trailer (8 B) then footer
    $static $fn:"open"(&str path, ParquetReadOptions opts) -> $handle[Result[ParquetReader, ParquetArrowError]];
    $static $fn:"open_stream"[S: AsyncRangeRead](S source, u64 size, ParquetReadOptions opts) -> $handle[Result[ParquetReader, ParquetArrowError]];   # object stores / HTTP range reads
    $fn:"schema"() -> &$list[ArrowField];
    $fn:"arrow_schema"() -> &ArrowSchema;
    $fn:"metadata"() -> &FileMetaData;
    $fn:"read_row_group"(usize row_group_idx, Option[&$list[string]] cols) -> $handle[Result[ArrowTable, ParquetArrowError]];   # ASYNC
    $fn:"read_all"() -> $handle[Result[ArrowTable, ParquetArrowError]];
    $fn:"with_column_projection"(&$list[string] col_names) -> &$cslf;                    # COMPUTE (builder)
    $fn:"with_row_group_filter"(&$list[ColumnPredicate] filters) -> &$cslf;
    $fn:"with_row_selection"(RowSelection sel) -> &$cslf;
    $fn:"next_batch"() -> $handle[Result[Option[RecordBatch], ParquetArrowError]];                      # ASYNC
    $fn:"read_bloom_filter"(usize row_group, &str column) -> $handle[Result[Option[BloomFilter], ParquetArrowError]];
    $fn:"read_column_index"(usize row_group, &str column) -> $handle[Result[Option[ColumnIndex], ParquetArrowError]];
    $fn:"selected_row_groups"() -> $list[usize];                                                            # after pruning, COMPUTE
}
$struct: RowSelection { $list[(u64, bool)] runs; }                                                               # (length, select) runs, like parquet-rs RowSelection
$struct: ColumnIndex { $list[bool] null_pages; $list[$buf[u8]] min_values; $list[$buf[u8]] max_values; BoundaryOrder order; Option[$list[i64]] null_counts; }
$enum: BoundaryOrder : u8 { Unordered = 0, Ascending = 1, Descending = 2 }

$class: "ParquetWriter" {
    $static $fn:"create"(&str path, &$list[ArrowField] schema, ParquetCompression codec, usize row_group_rows) -> $handle[Result[ParquetWriter, ParquetArrowError]];   # ASYNC (open + reserve)
    $static $fn:"create_with"(&str path, &ArrowSchema schema, ParquetWriteOptions opts) -> $handle[Result[ParquetWriter, ParquetArrowError]];
    $fn:"write_batch"(&RecordBatch batch) -> $handle[Result[$void, ParquetArrowError]];               # ASYNC: encode off-thread, flush a row group when row_group_rows/bytes reached
    $fn:"write_table"(&ArrowTable table, Option[usize] row_group_size) -> $handle[Result[$void, ParquetArrowError]];
    $fn:"write_bloom_filters"(bool enable) -> void;                                                  # COMPUTE (option flag)
    $fn:"flush_row_group"() -> $handle[Result[$void, ParquetArrowError]];
    $fn:"close_with_footer"() -> $handle[Result[FileMetaData, ParquetArrowError]];                     # ASYNC: page indexes, bloom filters, footer, trailer "PAR1"; strict durability fence per write option (fsync)
    $fn:"bytes_written"() -> u64;
}
```

Reader pipeline: footer read (last `min(64 KiB, size)` bytes in one range read, second read if `footer_length` is larger) -> schema decode -> **row-group pruning** (statistics, then Bloom filters for `==`/`IN`) -> **page pruning** (ColumnIndex/OffsetIndex produce a `RowSelection`) -> column-chunk range reads (coalesced when gaps < 1 MiB, `prefetch_row_groups` ahead) -> page decode (decompress, decode levels, decode values) -> assemble `RecordBatch`. Writer pipeline: buffer rows -> dictionary-encode per column chunk (fall back to PLAIN when the dictionary page exceeds `dictionary_page_bytes`) -> split into data pages -> compress -> emit column chunk -> after the last row group write ColumnIndex/OffsetIndex/Bloom filters -> footer.

## 2.4 Arrow IPC / Feather v2 / ORC

```vetra
$class: "ArrowIpcFile" {               # pyarrow.ipc + feather + orc parity
    $static $fn:"new_file"(&str path, &ArrowSchema schema) -> $handle[Result[ArrowIpcFile, ParquetArrowError]];
    $static $fn:"open_file"(&str path) -> $handle[Result[ArrowIpcFile, ParquetArrowError]];                       # ASYNC: footer lookup via trailing "ARROW1" magic
    $static $fn:"read_feather"(&str path, Option[&$list[string]] columns, bool memory_map) -> $handle[Result[ArrowTable, ParquetArrowError]];
    $static $fn:"write_feather"(&ArrowTable table, &str path, ParquetCompression compression) -> $handle[Result[$void, ParquetArrowError]];   # compression = Uncompressed/Lz4Raw(-> LZ4_FRAME)/Zstd only
    $static $fn:"read_orc"(&str path, Option[&$list[string]] columns) -> $handle[Result[ArrowTable, ParquetArrowError]];
    $static $fn:"write_orc"(&ArrowTable table, &str path) -> $handle[Result[$void, ParquetArrowError]];
    $static $fn:"write_orc_with"(&ArrowTable table, &str path, OrcWriteOptions opts) -> $handle[Result[$void, ParquetArrowError]];
    $fn:"num_record_batches"() -> usize;
    $fn:"get_batch"(usize i) -> $handle[Result[RecordBatch, ParquetArrowError]];                          # ASYNC; zero-copy over mmap when uncompressed
    $fn:"write_batch"(&RecordBatch b) -> $handle[Result[$void, ParquetArrowError]];
    $fn:"finish"() -> $handle[Result[$void, ParquetArrowError]];                                       # footer + "ARROW1"
}
$struct: OrcWriteOptions { OrcCompression codec; u64 stripe_bytes; u32 row_index_stride; bool bloom_filter; Option[$list[string]] bloom_columns; }

$class: "ArrowStreamReader" {          # Arrow IPC *stream* format (no footer; sequential, network friendly)
    $static $fn:"open"[S: AsyncRead](S source) -> $handle[Result[ArrowStreamReader, ParquetArrowError]];
    $fn:"next_batch"() -> $handle[Result[Option[RecordBatch], ParquetArrowError]];                     # None at EOS marker (continuation 0xFFFFFFFF + length 0)
    $fn:"schema"() -> &ArrowSchema;
}
$class: "ArrowStreamWriter" {
    $static $fn:"create"[S: AsyncWrite](S sink, &ArrowSchema schema, IpcWriteOptions opts) -> $handle[Result[ArrowStreamWriter, ParquetArrowError]];
    $fn:"write_batch"(&RecordBatch b) -> $handle[Result[$void, ParquetArrowError]];
    $fn:"finish"() -> $handle[Result[$void, ParquetArrowError]];
}
$struct: IpcWriteOptions { IpcCompression compression; u8 alignment <- 64u8; bool emit_dictionary_deltas <- false; }
```

## 2.5 Dataset API

```vetra
$class: "DatasetScanner" {             # pyarrow.dataset parity
    $static $fn:"open_dataset"(&str base_dir, PartitionFlavor partitioning, Option[ArrowSchema] schema) -> $handle[Result[DatasetScanner, ParquetArrowError]];   # ASYNC: directory walk + footer sampling
    $fn:"filter"(&$list[ColumnPredicate] predicates) -> &$cslf;
    $fn:"project"(&$list[string] columns) -> &$cslf;
    $fn:"fragments"() -> $list[DatasetFragment];                                                           # COMPUTE after open; partition-pruned
    $fn:"to_table"() -> $handle[Result[ArrowTable, ParquetArrowError]];
    $fn:"scan_batches"(usize batch_size) -> $handle[Result[BatchStream, ParquetArrowError]];             # ASYNC stream with readahead (fragment_readahead = 4 default)
    $fn:"count_rows"() -> $handle[Result[u64, ParquetArrowError]];                                          # answered from footer row counts when no filter
    $static $fn:"write_to_dataset"(&ArrowTable table, &str root_path, &$list[string] partition_cols, ParquetCompression codec) -> $handle[Result[$void, ParquetArrowError]];
    $static $fn:"write_dataset"(&ArrowTable table, &str root_path, DatasetWriteOptions opts) -> $handle[Result[$list[string], ParquetArrowError]];   # returns written file paths
}
$struct: DatasetFragment { string path; $dict[string, string] partition_values; Option[u64] num_rows; }
$struct: DatasetWriteOptions { PartitionFlavor partitioning; $list[string] partition_cols; ParquetWriteOptions parquet; u64 max_rows_per_file; u64 max_rows_per_group; string basename_template; bool existing_data_behavior_overwrite; }

$fn:"read_parquet_table"(&str path, Option[&$list[string]] columns, Option[&$list[ColumnPredicate]] filters, bool memory_map) -> $handle[Result[ArrowTable, ParquetArrowError]];
$fn:"write_parquet_table"(&ArrowTable table, &str path, ParquetCompression compression, Option[usize] row_group_size) -> $handle[Result[$void, ParquetArrowError]];
$fn:"read_parquet_schema"(&str path) -> $handle[Result[ArrowSchema, ParquetArrowError]];
$fn:"write_metadata_file"(&ArrowSchema schema, &str path, &$list[FileMetaData] collected) -> $handle[Result[$void, ParquetArrowError]];   # _metadata / _common_metadata summary files
```

## 2.6 Modular encryption

```vetra
$enum: ParquetCipher : u8 { AesGcmV1 = 0, AesGcmCtrV1 = 1 }          # GCM authenticates everything; GCM_CTR authenticates only metadata modules
$struct: FileEncryptionProperties {
    Zeroizing[$buf[u8]] footer_key;
    Option[$buf[u8]] footer_key_metadata;
    bool plaintext_footer       <- false;           # true: footer readable (legacy readers) + signature
    ParquetCipher algorithm     <- ParquetCipher::AesGcmV1;
    $dict[string, ColumnEncryption] column_keys;    # per-column keys; unlisted columns follow uniform_encryption
    bool uniform_encryption     <- true;
    Option[$buf[u8]] aad_prefix;
    bool store_aad_prefix       <- false;
}
$struct: ColumnEncryption { Zeroizing[$buf[u8]] key; Option[$buf[u8]] key_metadata; }
$struct: FileDecryptionProperties { Shared[$dyn KeyRetriever] retriever; Option[$buf[u8]] aad_prefix; bool check_plaintext_footer_integrity; }
$trait: KeyRetriever { $fn:"retrieve_key"(&$buf[u8] key_metadata) -> $handle[Result[Zeroizing[$buf[u8]], ParquetArrowError]]; }   # ASYNC: KMS / HSM unwrap (see std-crypto-library.md enclave)
```

Keys are `Zeroizing` (secret tier rules from [`../crypto/std-crypto-library.md`](../crypto/std-crypto-library.md)); module AAD = file AAD prefix ‖ file unique id ‖ module type ‖ row-group ordinal ‖ column ordinal ‖ page ordinal; magic is `PARE` for encrypted-footer files. Wrong/missing key surfaces as `ERR_PARQUET_ARROW_DECRYPTION_FAILED` and never partially decodes.

---

# 3. FORMAL STATE MACHINE: PARQUET ROW-GROUP PUSHDOWN SCANNER (`parquet_rowgroup_scan_fsm`)

- **Strict Invariant**: Every individual state MUST strictly be defined as an individual `$struct: $state_*`.

```vetra
$struct: $state_pq_footer_decoded { $id: 0; $name: "PQ_FOOTER_METADATA_PARSED"; $num_rowgroups: usize; }
$struct: $state_pq_stats_pruned   { $id: 1; $name: "PQ_ROWGROUP_STATS_PRUNED"; $skipped: bool; }
$struct: $state_pq_page_decoding  { $id: 2; $name: "PQ_ZSTD_RLE_PAGE_DECODING"; $rows_in_page: usize; }
$struct: $state_pq_batch_emitted  { $id: 3; $name: "PQ_RECORD_BATCH_READY"; }
$struct: $state_pq_eof_done       { $id: 4; $name: "PQ_ALL_ROWGROUPS_SCANNED"; }
$struct: $state_pq_vram_dma_projected {
    $id: 5;
    $name: "PQ_ARROW_BATCH_PROJECTED_TO_TIER1_VRAM";
    $device_id: u32;
}
$struct: $state_pq_page_pruned    { $id: 6; $name: "PQ_PAGE_INDEX_PRUNED"; $pages_skipped: u32; }

$stmac: ($name <- "parquet_rowgroup_scan_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_pq_footer_decoded;

    $transition: ($from <- &$state_pq_footer_decoded, $to <- &$state_pq_stats_pruned, $guard <- (next_rg_selected == true)) {
        $current_state <- &$state_pq_stats_pruned;
    }
    $transition: ($from <- &$state_pq_stats_pruned, $to <- &$state_pq_page_pruned, $guard <- (min_max_and_bloom_match == true)) {
        $current_state <- &$state_pq_page_pruned;
    }
    $transition: ($from <- &$state_pq_page_pruned, $to <- &$state_pq_page_decoding, $guard <- (selection_not_empty == true)) {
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
    $transition: ($from <- &$state_pq_batch_emitted, $to <- &$state_pq_vram_dma_projected, $guard <- (gpu_projection_requested == true)) {
        $current_state <- &$state_pq_vram_dma_projected;
    }
    $transition: ($from <- &$state_pq_vram_dma_projected, $to <- &$state_pq_stats_pruned, $guard <- (dma_complete == true)) {
        $current_state <- &$state_pq_stats_pruned;
    }
}
```

---

# 4. EXPORT DECLARATIONS ($export)

```vetra
$export: {
    $enum:   { ArrowDataType, ParquetCompression, PageEncoding, PartitionFlavor, ParquetPhysicalType, ParquetVersion, ColumnOrder, IpcCompression, OrcCompression,
               TimeUnit, VmemTier, BoundaryOrder, ParquetCipher, ParquetArrowError },
    $struct: { ArrowField, ArrowSchema, ParquetStatistics, ColumnChunkMetaData, RowGroupMetaData, SortingColumn, FileMetaData, ColumnPredicate,
               ParquetReadOptions, ParquetWriteOptions, RowSelection, ColumnIndex, OrcWriteOptions, IpcWriteOptions, DatasetFragment, DatasetWriteOptions,
               FileEncryptionProperties, ColumnEncryption, FileDecryptionProperties, BloomFilter, ArrowCDataInterface, ArrowCStreamInterface,
               $state_pq_footer_decoded, $state_pq_stats_pruned, $state_pq_page_decoding, $state_pq_batch_emitted, $state_pq_eof_done,
               $state_pq_vram_dma_projected, $state_pq_page_pruned },
    $obj:    { ArrowTable, ChunkedArray, RecordBatch, ParquetReader, ParquetWriter, ArrowIpcFile, ArrowStreamReader, ArrowStreamWriter, DatasetScanner },
    $trait:  { KeyRetriever },
    $fn:     { read_parquet_table, write_parquet_table, read_parquet_schema, write_metadata_file, import_from_c, scan_parquet_to_gpu_vram_pipeline },
    $stmac:  { parquet_rowgroup_scan_fsm }
}
```

---

# 5. ARROW C DATA INTERFACE (`ArrowArray` / `ArrowSchema`), GPU DMA PIPELINE & WORKED EXAMPLES

## 5.1 C Data / C Stream interface

```vetra
$struct: ArrowCDataInterface {
    $field: u64 arrow_schema_ptr;       # struct ArrowSchema* { format, name, metadata, flags, n_children, children, dictionary, release, private_data }
    $field: u64 arrow_array_ptr;        # struct ArrowArray*  { length, null_count, offset, n_buffers, n_children, buffers, children, dictionary, release, private_data }
    $fn:"export_zero_copy"(&RecordBatch batch) -> ArrowCDataInterface;                                           # COMPUTE; refcount++ and release callback installed
}
$struct: ArrowCStreamInterface {
    $field: u64 arrow_array_stream_ptr; # struct ArrowArrayStream { get_schema, get_next, get_last_error, release, private_data }
    $static $fn:"export_reader"(Shared[ParquetReader] r) -> ArrowCStreamInterface;                               # consumer pulls get_next() -> bridged to next_batch (ASYNC internally)
}
$fn:"import_from_c"(ArrowCDataInterface iface) -> Result[RecordBatch, ParquetArrowError];                       # COMPUTE; ERR_PARQUET_ARROW_C_DATA_INTERFACE_NULL when release == NULL; takes ownership and calls release on drop
```

Rules (Arrow C data interface specification): the producer-supplied `release` callback is called exactly once by the consumer; a released struct has `release == NULL`; `format` strings (`"i"`=int32, `"l"`=int64, `"u"`=utf8, `"U"`=large utf8, `"z"`=binary, `"tsn:UTC"`=timestamp ns UTC, `"d:19,4"`=decimal128(19,4), `"+l"`=list, `"+s"`=struct, `"+m"`=map, `"+ud:..."`/`"+us:..."`=dense/sparse union, `"+r"`=run-end encoded, `"vu"`=utf8 view) map 1:1 to `ArrowDataType`; imported buffers are validated (`n_buffers` per type, offsets monotone) before wrapping.

## 5.2 GPU DMA pipeline

```vetra
# vmem tier placement: $tier1_vram (decorator form removed; not defined by conventions, R2-D5-02)
$async $fn: "scan_parquet_to_gpu_vram_pipeline"(&str parquet_path, &$list[string] cols, &$list[ColumnPredicate] preds) -> Result[Option[RecordBatch], ParquetArrowError] {
    $var: ParquetReader reader <- $await ParquetReader::open_mmap(parquet_path)?;
    # zonemap_and_bloom_rowgroup_pruning: skip row groups whose min/max statistics or split-block Bloom filters exclude predicates
    reader.with_column_projection(cols);
    reader.with_row_group_filter(preds);
    # simd_rle_bitpack_decode_and_vram_dma: decode Zstd/RLE dictionary pages directly into pinned DMA buffers
    $ret $await reader.next_batch();
}
```

> The `$pl: (serial, SIME) { $stage: ... }` skeleton of the previous draft is replaced by the explicit `$await` sequence; the multi-stage pipeline form needs the conventions' `$pl: ($name <- ...; $threading <- SIME)` header with stage functions, which the reader's internal decode pipeline uses (`$name <- "parquet_decode_pl"`) but which is not part of the public API.

```vetra
$struct: BloomFilter { $field: u32 num_blocks; $field: $buf[u8] bits;
    $static $fn:"with_ndv_fpp"(u64 ndv, f64 fpp) -> BloomFilter;      # COMPUTE
    $fn:"insert_hash"(u64 xxh64_hash) -> void;
    $fn:"check_hash"(u64 xxh64_hash) -> bool; }
$class: "RleHybrid" { $static $fn:"encode"(&$list[u32] v, u8 bit_width) -> $buf[u8];
                      $static $fn:"decode"(&$buf[u8] b, u8 bit_width, usize count) -> Result[$list[u32], ParquetArrowError]; }
```

## 5.3 Worked example — predicate scan to GPU

```vetra
$async $fn: "entry_parquet_arrow_worked_example"() -> i32 {
    $var: ColumnPredicate pred <- ColumnPredicate { col_name: "latency_ms", op: "<=", literal_value: "15.0" };
    $var: Option[RecordBatch] batch <- $await scan_parquet_to_gpu_vram_pipeline("telemetry.parquet", ["req_id", "latency_ms"], [pred]).unwrap();
    $ret 0;
}
```

## 5.4 Worked example — write a partitioned, Zstd-compressed, Bloom-filtered dataset and read it back with pruning

```vetra
at $env:$path::$default <- "std.file.columnar" get { "ArrowTable", "ParquetWriteOptions", "ParquetCompression", "DatasetScanner", "DatasetWriteOptions", "PartitionFlavor", "ColumnPredicate" }

$async $fn:"events_roundtrip"(ArrowTable events) -> Result[u64, ParquetArrowError] {
    $var: ParquetWriteOptions po <- ParquetWriteOptions {
        codec: ParquetCompression::Zstd, compression_level: Some(5I32),
        row_group_rows: 500_000usize, write_bloom_filter: true, bloom_filter_fpp: 0.01,
        sorting_columns: Some([SortingColumn { column_idx: 0I32, descending: false, nulls_first: false }])
    };
    $var: $list[string] files <- $await DatasetScanner::write_dataset(&events, "out/events",
        DatasetWriteOptions { partitioning: PartitionFlavor::Hive, partition_cols: ["year", "month"], parquet: po,
                              max_rows_per_file: 5_000_000u64, max_rows_per_group: 500_000u64,
                              basename_template: "part-{i}.parquet", existing_data_behavior_overwrite: false })?;
    $var: DatasetScanner ds <- $await DatasetScanner::open_dataset("out/events", PartitionFlavor::Hive, None)?;
    ds.filter([ColumnPredicate { col_name: "year", op: "==", literal_value: "2026" },
               ColumnPredicate { col_name: "user_id", op: "==", literal_value: "42" }]);   # partition pruning + bloom pruning
    $ret $await ds.count_rows()?;
}
```

## 5.5 Worked example — Arrow IPC stream over a socket

```vetra
$async $fn:"stream_batches"(TcpStream sock, ArrowSchema schema, $list[RecordBatch] batches) -> Result[$void, ParquetArrowError] {
    $var: ArrowStreamWriter w <- $await ArrowStreamWriter::create(sock, &schema, IpcWriteOptions { compression: IpcCompression::Zstd, alignment: 64u8 })?;
    $for: b in batches { $await w.write_batch(&b)?; }
    $await w.finish()?;
    $ret Ok(());
}
```

---

# 6. FORMAT REFERENCE (normative parser/writer behaviour)

## 6.1 Parquet file layout and types

File = `"PAR1"` (4 B) ‖ row groups (each: column chunks -> pages) ‖ [ColumnIndex/OffsetIndex/Bloom filters] ‖ `FileMetaData` (Thrift compact protocol) ‖ footer length (`u32` little-endian) ‖ `"PAR1"` (or `"PARE"` for an encrypted footer). Page types: `DATA_PAGE` (v1), `DATA_PAGE_V2`, `DICTIONARY_PAGE`, `INDEX_PAGE` (unused). In data page v1 levels are RLE-prefixed with a 4-byte length and compressed together with values; in v2 levels are stored uncompressed before the (optionally compressed) values with explicit byte lengths and `num_nulls`, `num_rows`.

| Physical type | Logical annotations handled | Arrow mapping |
| :--- | :--- | :--- |
| `BOOLEAN` | - | `Bool` (bit-packed LSB-first) |
| `INT32` | `INT(8/16/32, signed/unsigned)`, `DATE`, `TIME(MILLIS)`, `DECIMAL(p<=9)` | `Int8..UInt32`, `Date32`, `Time32`, `Decimal32/128` |
| `INT64` | `INT(64)`, `TIMESTAMP(MILLIS/MICROS/NANOS, isAdjustedToUTC)`, `TIME(MICROS/NANOS)`, `DECIMAL(p<=18)` | `Int64/UInt64`, `Timestamp*`, `Time64`, `Decimal64/128` |
| `INT96` (deprecated) | Impala/Hive nanosecond timestamp (8 B nanos-of-day + 4 B Julian day) | `TimestampNs` when `coerce_int96_timestamps` |
| `FLOAT` / `DOUBLE` | `FLOAT16` (as `FIXED_LEN_BYTE_ARRAY(2)`) | `Float32/64/16` |
| `BYTE_ARRAY` | `STRING`/`UTF8`, `ENUM`, `JSON`, `BSON`, `DECIMAL`, `VARIANT` (struct of metadata+value) | `Utf8String`/`LargeUtf8`/`Utf8View`, `Binary`, `Decimal*` |
| `FIXED_LEN_BYTE_ARRAY(n)` | `UUID` (16), `DECIMAL`, `INTERVAL`(12), `FLOAT16` | `FixedSizeBinary`, `Decimal*` |
| nested | `LIST` (3-level `list/element`), `MAP` (`key_value`), struct groups; Dremel repetition/definition levels | `List`, `Map`, `Struct` |

Definition level max = number of optional/repeated ancestors; repetition level max = number of repeated ancestors; levels are RLE/bit-packed hybrid with bit width `ceil(log2(max+1))`.

## 6.2 Encodings

| Encoding | Wire format | Used for |
| :--- | :--- | :--- |
| `PLAIN` | little-endian fixed width; `BYTE_ARRAY` = `u32 len ‖ bytes`; booleans bit-packed | fallback, floats |
| `RLE_DICTIONARY` (`PLAIN_DICTIONARY` legacy) | dictionary page (PLAIN values) + data page with `u8 bit_width` followed by RLE/bit-packed hybrid of indices | low-cardinality columns; default writer choice |
| `RLE` | hybrid: run header = ULEB128; `LSB = 0` -> RLE run of `header >> 1` repeats (value in `ceil(bit_width/8)` bytes); `LSB = 1` -> `header >> 1` groups of 8 bit-packed values | levels, booleans, indices |
| `DELTA_BINARY_PACKED` | header `block_size` (multiple of 128), `miniblocks_per_block` (block_size/miniblocks multiple of 32), `total_value_count`, first value (zigzag ULEB128); per block min-delta (zigzag), one bit-width byte per miniblock, bit-packed deltas | sorted ints, timestamps |
| `DELTA_LENGTH_BYTE_ARRAY` | delta-packed lengths ‖ concatenated bytes | strings |
| `DELTA_BYTE_ARRAY` | delta-packed prefix lengths ‖ DELTA_LENGTH suffixes (front coding) | sorted strings, URLs |
| `BYTE_STREAM_SPLIT` | byte `k` of every value stored contiguously (K streams) | float/double (improves Zstd ratio 10–40 %) |

Decoders are SIMD (AVX2/AVX-512/NEON) for bit-unpacking widths 1..32 and 64; hybrid runs avoid per-value branches. All decoding of a resident page is `COMPUTE`.

## 6.3 Compression codecs

| Codec | Parquet id | Notes |
| :--- | :--- | :--- |
| `UNCOMPRESSED` | 0 | |
| `SNAPPY` | 1 | raw block format (no frame) |
| `GZIP` | 2 | RFC 1952 gzip members |
| `LZO` | 3 | read-only legacy |
| `BROTLI` | 4 | quality 0..11 |
| `LZ4` | 5 | Hadoop-framed legacy (block prefix of two big-endian u32); read-only, auto-detect against raw LZ4 |
| `ZSTD` | 6 | default; level 3 default, long-distance matching off |
| `LZ4_RAW` | 7 | raw LZ4 block |

Decompressed size is read from page headers and checked against `total_uncompressed_size` and against a hard cap of 2 GiB per page (decompression-bomb guard) before allocating.

## 6.4 Page index and Split-Block Bloom filter

`ColumnIndex` (per column chunk: per-page min/max/null_pages/null_counts + `BoundaryOrder`) and `OffsetIndex` (per-page file offset, compressed size, first row index) let a predicate select pages: for ascending-ordered columns a binary search yields the page range; otherwise each page's min/max is tested. The resulting `RowSelection` is intersected across columns, and only the needed pages are range-read.

Split-Block Bloom filter (SBBF): array of 256-bit (32-byte) blocks; the 64-bit hash (xxHash64 of the PLAIN-encoded value, seed 0) selects a block via `((hash >> 32) * num_blocks) >> 32`, then sets/tests 8 bits, one per 32-bit word using the odd salts `0x47b6137b, 0x44974d91, 0x8824ad5b, 0xa2b7289d, 0x705495c7, 0x2df1424b, 0x9efc4947, 0x5c6bfb31`: `bit_i = (word_hash * salt_i) >> 27`. Sizing: `bits ≈ -n * ln(p) / (ln 2)^2` rounded up to a power-of-two number of blocks (default `fpp = 0.05`, 8 bits/value ≈ 1 byte/value; `fpp = 0.01` ≈ 1.5 bytes/value). Filter bytes live behind a `BloomFilterHeader` (`numBytes`, algorithm `BLOCK`, hash `XXHASH`, compression `UNCOMPRESSED`).

## 6.5 Arrow IPC and Feather v2

Encapsulated message = continuation `0xFFFFFFFF` (4 B) ‖ metadata length (`i32`, padded so the body starts 8-byte aligned) ‖ flatbuffer `Message` (Schema | DictionaryBatch | RecordBatch | Tensor | SparseTensor) ‖ body (buffers each padded to 8 B; 64 B alignment recommended). File format = `"ARROW1\0\0"` (8 B) ‖ stream messages ‖ EOS marker ‖ footer flatbuffer (schema, dictionary and record-batch block locations) ‖ footer length (`i32`) ‖ `"ARROW1"`. Feather v2 is exactly the Arrow IPC file format (Feather v1 is read-only and detected by `"FEA1"`). Buffer compression (when `IpcWriteOptions.compression != None`): each buffer is prefixed with `i64` uncompressed length (`-1` = stored uncompressed). Dictionary batches replace or delta-extend dictionaries by id; delta dictionaries are only produced with `emit_dictionary_deltas`.

## 6.6 ORC

File = `"ORC"` ‖ stripes (index streams + data streams + stripe footer) ‖ file footer (protobuf: types, stripes, statistics) ‖ postscript (compression kind, footer length, magic) ‖ 1-byte postscript length. Column streams: `PRESENT` (null bitmap, byte-RLE), `DATA`, `LENGTH`, `DICTIONARY_DATA`, `SECONDARY`, `ROW_INDEX` (positions + statistics every `row_index_stride = 10000` rows), `BLOOM_FILTER_UTF8`. Integer RLE v2 sub-encodings: SHORT_REPEAT, DIRECT, PATCHED_BASE, DELTA. Mapping: ORC `STRUCT`/`LIST`/`MAP`/`UNION`/`TIMESTAMP`/`TIMESTAMP_INSTANT`/`DECIMAL`/`CHAR`/`VARCHAR` -> Arrow equivalents; ACID delta files are N-A (table-format layer).

## 6.7 Upstream triage notes

Not provided: table formats (Delta Lake, Apache Iceberg, Hudi, Lance) are transaction-log/manifest layers over these files and belong to a table-format library; Arrow Flight / Flight SQL (RPC) belongs to the net/backend docs (it consumes `ArrowStreamWriter` batches); Arrow `compute` kernels beyond `filter`/`take`/`sort_by`/`cast` are in `$std::dataframe`; Gandiva/Acero query engines are out of scope; Java `VectorSchemaRoot` off-heap allocators map to `MemoryPool` tiers; Python `pyarrow.plasma` (removed upstream) and `pyarrow.hdfs` are not provided (use `open_stream` with an object-store source).

---

# 7. ERROR TAXONOMY, OWNERSHIP, EDGE CASES, CROSS-LANGUAGE MAP & TEST/BENCH GUIDANCE (`$std::$file::parquet`, `arrow`)

## 7.1 Error Taxonomy (`ParquetArrowError`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `ParquetArrowError` -> `@error_band("E8700..E8719")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E8700..E8719")
$enum: ParquetArrowError : u16 {
    ERR_PARQUET_ARROW_INVALID_MAGIC          = 8700,   # Missing PAR1 header/footer magic or Arrow IPC continuation marker
    ERR_PARQUET_ARROW_THRIFT_FOOTER_CORRUPT  = 8701,   # Malformed Parquet Thrift FileMetaData or out-of-bounds page offset
    ERR_PARQUET_ARROW_SCHEMA_MISMATCH        = 8702,   # Partitioned dataset files have incompatible column types
    ERR_PARQUET_ARROW_UNSUPPORTED_ENCODING   = 8703,   # Unknown Parquet PageEncoding or compression codec
    ERR_PARQUET_ARROW_COLUMN_NOT_FOUND       = 8704,   # Projected or predicate column missing from schema
    ERR_PARQUET_ARROW_DICTIONARY_OVERFLOW    = 8705,   # Dictionary page exceeded max indices
    ERR_PARQUET_ARROW_C_DATA_INTERFACE_NULL  = 8706,   # Null release callback in imported ArrowArray / ArrowSchema
    ERR_PARQUET_ARROW_DECRYPTION_FAILED      = 8707,   # wrong/missing key, AAD mismatch, GCM tag failure (never partial output)
    ERR_PARQUET_ARROW_DECOMPRESSION_FAILED   = 8708,   # codec error or size mismatch/over cap (zip-bomb guard)
    ERR_PARQUET_ARROW_FOOTER_TOO_LARGE       = 8709,   # footer_length > max_footer_bytes
    ERR_PARQUET_ARROW_CAST_OVERFLOW          = 8710,   # safe cast lost data (int overflow, decimal precision, timestamp unit)
    ERR_PARQUET_ARROW_INVALID_ARRAY          = 8711,   # validate() failure: non-monotone offsets, bad validity length, dictionary index out of range, invalid UTF-8
    ERR_PARQUET_ARROW_LEVEL_DECODE_FAILED    = 8712,   # repetition/definition levels inconsistent with num_values
    ERR_PARQUET_ARROW_UNSUPPORTED_GPU_TYPE   = 8713,   # project_to_gpu_vram on variable-width / nested column
    ERR_PARQUET_ARROW_PREDICATE_TYPE_ERROR   = 8714,   # literal not convertible to column type
    ERR_PARQUET_ARROW_ROW_GROUP_OUT_OF_RANGE = 8715,   # row group / batch index beyond count
    ERR_PARQUET_ARROW_WRITE_SCHEMA_MISMATCH  = 8716,   # batch schema differs from writer schema
    ERR_PARQUET_ARROW_IO                     = 8717,   # wrapped async I/O error (cause attached)
    ERR_PARQUET_ARROW_IPC_METADATA_INVALID   = 8718,   # flatbuffer verification failed
    ERR_PARQUET_ARROW_CANCELLED              = 8719    # async scan/write cancelled; partial file removed on write
}
```

## 7.2 Ownership, Thread-Safety & Complexity

| Type / Class | Ownership & Memory Tier | Thread-Safety | Complexity | Exec class | Notes |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `ArrowTable` / `RecordBatch` | Owns 64-byte aligned validity bitmaps + data buffers in `$vmem.$tier2_dram` / `$tier1_vram` | `Send + Sync` (immutable buffers; zero-copy slice) | O(1) slice/project; O(rows) filter | COMPUTE | Compatible with Arrow C Data Interface (`ArrowArray`/`ArrowSchema`) |
| `ParquetReader` | Owns `mmap` or async range reader + decoded footer metadata | Row-group readers can run in parallel across `$routine` | Footer O(cols · row_groups); page decode O(bytes) | ASYNC (I/O) / COMPUTE (decode) | Predicate pushdown skips entire row groups via min/max + Bloom filters, then pages via page index |
| `ParquetWriter` | Owns row-group staging buffers + dictionary encoders | mutating operations | O(rows) | ASYNC | Default row-group size 128 MiB uncompressed / 1M rows |
| `ArrowIpcFile` / `ArrowStreamReader` | mmap or stream buffer; body buffers zero-copy when uncompressed | mutating operations for streams; file reads by batch index are concurrent-safe | O(batch bytes) | ASYNC | decompression allocates |
| `DatasetScanner` | fragment list + per-fragment readers | scan methods are read-only and concurrent; builders are mutating | O(fragments) planning | ASYNC | `fragment_readahead` bounded by memory budget |
| `FileEncryptionProperties` | `Zeroizing` keys | `Send + Sync` | O(1) | COMPUTE | KMS unwrap via `KeyRetriever` ASYNC |

## 7.3 Edge Cases & Normative Behaviors

| Case | Required Behavior |
| :--- | :--- |
| Empty Parquet file (0 row groups, valid schema) | `next_batch()` returns `Ok(None)`; `ArrowTable` has 0 rows and preserves full `ArrowSchema` |
| Null values in `min`/`max` statistics | `all_null_pages` handled accurately; `IS NULL` / `IS NOT NULL` predicates use `null_count` |
| Hive partitioning (`year=2026/month=11/part-0.parquet`) | `DatasetScanner` injects partition columns virtually without reading data pages when pruned |
| Arrow C Data Interface lifetime | `ArrowCDataInterface::export_zero_copy` increments refcount and sets `release` callback to drop when consumer finishes |
| Truncated byte-array statistics (`min_exact = false`) | pruning uses the truncated lower bound as a valid lower bound and the incremented prefix as upper bound; `==` predicates may not prune but never wrongly skip |
| Float statistics with NaN | NaN is excluded from min/max; row groups containing NaN are never pruned for predicates that NaN could satisfy (`!=`, `NOT IN`); `-0.0`/`+0.0` bounds normalised |
| Unsigned columns (`UInt32` stored as `INT32`) | statistics compared with the unsigned sort order from the logical type, never signed |
| `ColumnOrder::Undefined` (legacy writers e.g. parquet-mr < 1.10 for strings) | min/max statistics ignored for pruning |
| Schema evolution across dataset files | `unify_numeric` widening and added nullable columns (null-filled); removed columns null-filled; incompatible -> `ERR_PARQUET_ARROW_SCHEMA_MISMATCH` |
| Predicate literal type mismatch | `ERR_PARQUET_ARROW_PREDICATE_TYPE_ERROR` before any I/O |
| Footer larger than 256 MiB | `ERR_PARQUET_ARROW_FOOTER_TOO_LARGE` |
| Writer crash mid-file | file has no trailing `PAR1`; readers fail `ERR_PARQUET_ARROW_INVALID_MAGIC`; writer writes to `path.tmp-<id>` then atomically renames on `close_with_footer` |
| Concurrent scans of the same mmap | safe; pages shared read-only; `ParquetReader` builders are mutating operations |
| Async cancellation during write | temp file removed, destination untouched |

## 7.4 Cross-Language Equivalence Map

| Concept | Vetra (`$std::$file::parquet`, `arrow`) | C (`arrow-glib` / `nanoarrow`) | C++ (`Apache Arrow C++`) | Python (`pyarrow`) | Rust (`arrow` / `parquet`) | Java (`org.apache.arrow` / `parquet-mr`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Table / Batch | `ArrowTable`, `RecordBatch` | `GArrowTable` | `arrow::Table`, `RecordBatch` | `pyarrow.Table`, `RecordBatch` | `arrow::array::RecordBatch` | `VectorSchemaRoot` |
| Parquet R/W | `ParquetReader`, `ParquetWriter` | `GParquetArrowFileReader` | `parquet::arrow::FileReader` | `pyarrow.parquet` | `parquet::arrow::ArrowReader` | `ParquetReader` / `ParquetWriter` |
| Row selection / page index | `RowSelection`, `ColumnIndex` | - | `parquet::RowRanges` | `pq.read_table(filters=)` (row-group level) | `RowSelection` | `ColumnIndexFilter` |
| Bloom filter | `BloomFilter`, `write_bloom_filter` | - | `parquet::BlockSplitBloomFilter` | `write_table(bloom_filter_options=)` | `Sbbf` | `BloomFilterReader` |
| Encryption | `FileEncryptionProperties` | - | `parquet::FileEncryptionProperties` | `pq.encryption` | `FileEncryptionProperties` | `FileEncryptionProperties` |
| IPC / Feather | `ArrowIpcFile`, `ArrowStreamReader` | `ArrowIpcReader` (nanoarrow-ipc) | `ipc::RecordBatchFileReader` | `pyarrow.ipc`, `feather` | `arrow_ipc::reader::FileReader` | `ArrowFileReader` |
| C Data ABI | `ArrowCDataInterface`, `ArrowCStreamInterface` | `ArrowArray` / `ArrowSchema` / `ArrowArrayStream` | `arrow::ExportRecordBatch` | `pa.Array._export_to_c` | `arrow::ffi::FFI_ArrowArray` | `org.apache.arrow.c.Data` |
| Dataset | `DatasetScanner` | - | `arrow::dataset` | `pyarrow.dataset` | `datafusion` ListingTable (3rd party) | `arrow-dataset` |
| ORC | `read_orc`/`write_orc` | - | `arrow::adapters::orc` | `pyarrow.orc` | `orc-rust` | `orc-core` |

## 7.5 Test & Benchmark Guidance

```vetra
$test: "parquet_predicate_pushdown_prunes_rowgroups" {
    $var: ColumnPredicate pred <- ColumnPredicate { col_name: "id", op: ">", literal_value: "99999999" };
    $var: Option[RecordBatch] b <- $await scan_parquet_to_gpu_vram_pipeline("testdata/ids_1_to_1000.parquet", ["id"], [pred])?;
    assert_true(b.is_none());
}

$test: "parquet_magic_and_footer_trailer" {
    $var: $buf[u8] bytes <- $await write_parquet_to_bytes(&small_table(), ParquetCompression::Uncompressed)?;
    assert_eq(&bytes[0..4], b"PAR1");
    assert_eq(&bytes[bytes.len() - 4..], b"PAR1");
    $var: u32 footer_len <- u32::from_le_bytes(&bytes[bytes.len() - 8..bytes.len() - 4]);
    assert_true((footer_len as usize) + 12 <= bytes.len());
}

$test: "sbbf_has_no_false_negatives_and_bounded_fpp" {
    $var: BloomFilter f <- BloomFilter::with_ndv_fpp(100_000u64, 0.01);
    $for: i in 0u64..100_000u64 { f.insert_hash(xxh64(&i.to_le_bytes(), 0u64)); }
    $for: i in 0u64..100_000u64 { assert_true(f.check_hash(xxh64(&i.to_le_bytes(), 0u64))); }
    $var: u32 fp <- 0u32;
    $for: i in 1_000_000u64..1_100_000u64 { if (f.check_hash(xxh64(&i.to_le_bytes(), 0u64))) { fp += 1u32; } }
    assert_true(fp < 2000u32);                        # < 2 % measured against a 1 % design target
}

$test: "rle_hybrid_roundtrip_levels" {
    $var: $list[u32] levels <- [0u32, 0u32, 0u32, 0u32, 1u32, 1u32, 0u32, 1u32, 1u32, 1u32];
    $var: $buf[u8] enc <- RleHybrid::encode(&levels, 1u8);
    assert_eq(RleHybrid::decode(&enc, 1u8, levels.len())?, levels);
}

$test: "arrow_c_data_roundtrip_zero_copy" {
    $var: RecordBatch rb <- make_int64_batch(1000usize);
    $var: ArrowCDataInterface c <- ArrowCDataInterface::export_zero_copy(&rb);
    $var: RecordBatch back <- import_from_c(c)?;
    assert_true(back.column_mmap("x")?.same_address(rb.column_mmap("x")?));
}

$bench: "parquet_zstd_scan_10m_rows" {
    $var: ArrowTable _ <- $await read_parquet_table("testdata/events_10m.parquet", ["ts", "user_id"], None, true)?;
}

$bench: "parquet_bitunpack_w12_1m"(iterations: 500, warmup: 20) {
    black_box(RleHybrid::decode(&bench_enc_w12, 12u8, 1_000_000usize));
}
```

## 7.6 Migration table

| Source | Vetra |
| :--- | :--- |
| Python `pq.read_table(p, columns=c, filters=f)` | `$await read_parquet_table(p, Some(c), Some(f), true)?` |
| Python `pq.write_table(t, p, compression="zstd", row_group_size=n)` | `$await write_parquet_table(&t, p, ParquetCompression::Zstd, Some(n))?` |
| Python `pq.ParquetFile(p).metadata` | `$await ParquetReader::open_mmap(p)?` then `.metadata()` |
| Python `feather.read_feather(p)` | `$await ArrowIpcFile::read_feather(p, None, true)?` |
| Python `ds.dataset(d, partitioning="hive").to_table(filter=...)` | `DatasetScanner::open_dataset` + `.filter(...)` + `.to_table()` |
| Rust `ParquetRecordBatchReaderBuilder::try_new(file)?.with_row_selection(sel)` | `ParquetReader::open` + `.with_row_selection(sel)` |
| Rust `ArrowWriter::try_new(file, schema, Some(props))` | `ParquetWriter::create_with(path, &schema, opts)` |
| Java `ParquetFileReader.open(...)` | `ParquetReader::open` |
| C++ `parquet::arrow::OpenFile(...)` | `ParquetReader::open` |
| C `ArrowArrayStream` consumer | `ArrowCStreamInterface::export_reader` |

- **See also `.vgr`**: the graph and tree storage format [`std-graphs-vgr-format.md`](../graphs/std-graphs-vgr-format.md) uses the same column codec idea (frame of reference, delta, run length, dictionary per column) for struct node and edge payloads.


## Additional source libraries: columnar lakehouse (add-only mapping rows)

Libraries of the same function that were not yet named in this document. Each maps to the existing public names of this module family; no new module is created.

| Source library | What it does | Vetra equivalent |
| :--- | :--- | :--- |
| `fastparquet` | reads and writes parquet | parquet module readers and writers |

## Value container mapping

The container is the storage value format only (`docs/conventions/unified-value-container-format.md` section 15); external formats keep their bytes and are wrapped. Part `parquet_arrow_container`.

| Value | Container form | Status |
| :--- | :--- | :--- |
| Parquet or Arrow file image | byte run plus content hash address | Tier one, `pa_image_*` |
| Decoded integer columns | dense runs, scalar domain 0 subtype 2 (64 bit signed), column major | Tier two, `pa_columns_*`; validity bitmaps, text and float columns remain |
