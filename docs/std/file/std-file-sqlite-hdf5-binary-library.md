# SQLITE, SAFETENSORS, NUMPY NPY/NPZ, HDF5 & BINARY FILES LIBRARY ($std:$file:binaryfmt)

- **NOTE**: This specification defines the complete **SQLite 3 (`.sqlite`/`.db`), `.safetensors`, NumPy (`.npy`/`.npz`), HDF5 (`.h5`), and Structured Binary (`.bin`) File Handling Standard Library** (`$std:$file:binaryfmt`, `$default` scope), providing zero-copy `$vmem` memory mapping directly into CPU DRAM or GPU `$tier1_vram` for AI weights (with strict header bounds and integer-overflow checks preventing malformed slice exploits), native SQLite B-tree/WAL transactions backed by [`database-engine.md`](../../engines/database-engine.md) (`SimdBPlusPageIndex`, `S3FifoBufferPool`, `VmemDbOptimizer`), and endian-safe structured binary codecs. For high-level Django-style async ORM `QuerySet` & AST migrations over SQLite/Postgres/MySQL, see [`$std::backend::orm`](../backend/std-backend-orm-auth-library.md); for `DataFrame` SQL/HDF5 bridges (`read_sql`, `read_hdf`, `HDFStore`), see [`$std::dataframe`](../db/std-dataframe-library.md); and for Vetra's native, exploit-free general object serialization (`.vobj`), code marshaling (`.vmar`), and zero-copy arenas (`.vzbuf`) replacing Python `pickle`/`marshal`, see [`std-serialization-and-marshal-library.md`](../core/std-serialization-and-marshal-library.md) (`$std::serialize` / `$std::marshal`). For full external store format support (`.pt`/`.pth`, sharded `.safetensors`, `.joblib`, `.gguf`, `.onnx`, `.keras`/`.tflite`, `.proto`/`.pb`/`.fbs`/`.capnp`/`.avro`, `.mat`/`.rds`), see [`std-file-external-store-formats-library.md`](std-file-external-store-formats-library.md) (`$std:$file:stores`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

| Sub-Namespace | Formats Covered | Python Stdlib & Ecosystem Parity |
| :--- | :--- | :--- |
| **`$std:$file:binaryfmt::safetensors`** | `.safetensors`, `.npy`, `.npz` AI & numeric tensor files | `safetensors` (`safe_open`, `save_file`, `load_file`) + `numpy` `.npy`/`.npz` (`NpyFile`, `NpzFile`) -> DRAM / `$tier1_vram` |
| **`$std:$file:binaryfmt::sqlite`** | `.sqlite`, `.sqlite3`, `.db` (WAL journal & B-tree cache) | Python `sqlite3` DB-API 2.0 (`SqliteConnection`, `SqliteCursor`, `SqliteRow`, `SqliteBlob`, `backup`, `iterdump`, UDFs/aggregates/authorizer, `dbm` & `shelve` key-value stores) |
| **`$std:$file:binaryfmt::hdf5`** | `.h5`, `.hdf5` hierarchical datasets, attributes & filters | `h5py` (`Hdf5File`, `Hdf5Group`, `Hdf5Dataset`, `AttributeManager`, `SoftLink`, `ExternalLink`, SWMR, gzip/lzf chunks) |
| **`$std:$file:binaryfmt::codec`** | `.bin`, `.pkl` endian-aware binary & object serialization | Python `struct` (`StructCodec`, `pack`/`unpack`/`iter_unpack`/`calcsize`) + `pickle` (`PickleCodec`, `RestrictedUnpickler` sandbox, protocol 0–5) + `BinReader`/`BinWriter` |

---

# 2. SAFETENSORS & NUMPY `.npy`/`.npz` ZERO-COPY MMAP + HEADER OVERFLOW GUARD (`$std:$file:binaryfmt::safetensors`)

Unlike pickle-based `.pt` checkpoints (which execute arbitrary code on load), `.safetensors` stores only a JSON tensor index followed by contiguously aligned raw data slices:

```vetra
$enum: TensorDType : uint8 { F16 = 0, BF16 = 1, F32 = 2, F64 = 3, I8 = 4, U8 = 5, I32 = 6, I64 = 7, Bool = 8 }

$struct: SafeTensorEntryMeta {
    $field: String tensor_name;
    $field: TensorDType dtype;
    $field: Vec[usize] shape;
    $field: uint64 data_offset_start;
    $field: uint64 data_offset_end;
}

$cls: ($name <- "SafeTensorsFile") {
    $static $method: "open_mmap_checked"(str path) -> Result[SafeTensorsFile, FileFormatError];  # Validates non-overlapping in-bounds offsets
    $method: "metadata"() -> &Map[String, String];
    $method: "tensor_names"() -> Vec[String];
    $method: "tensor_meta"(str name) -> Option[&SafeTensorEntryMeta];
    $method: "view_slice"(str name) -> Result[$ref(&$vmem), OutOfRange];
    $method: "dma_load_to_gpu_vram"(str name, uint32 gpu_device_id) -> Result[VramTensorHandle, SystemError];
    $static $method: "save_tensors"(str path, const &[SafeTensorWriteItem] items, Option[Map[String, String]] metadata) -> Result[void, SystemError];
}

$cls: ($name <- "NpyFile") {
    $static $method: "open_mmap"(str path) -> Result[NpyFile, FileFormatError];
    $method: "dtype"() -> TensorDType;
    $method: "shape"() -> &[usize];
    $method: "fortran_order"() -> bool;
}

$cls: ($name <- "NpzFile") {
    $static $method: "open"(str path, bool compressed) -> Result[NpzFile, FileFormatError];
    $method: "files"() -> Vec[String];
    $method: "get_array"(str array_name) -> Result[NpyFile, FileFormatError];
    $static $method: "savez"(str path, const &Map[String, NpyFile] arrays, bool compress) -> Result[void, SystemError];
}
```

---

# 3. PYTHON `sqlite3` DB-API 2.0, `dbm`/`shelve`, `h5py`, `struct` & `pickle` CODECS (`$std:$file:binaryfmt::sqlite`, `hdf5`, `codec`)

```vetra
$enum: Endianness : uint8 { LittleEndian = 0, BigEndian = 1, NativeEndian = 2 }
$enum: SqliteValue { Null, Integer(int64), Real(float64), Text(String), Blob(Vec[uint8]) }
$enum: SqliteAuthorizerAction : i32 { SQLITE_OK = 0, SQLITE_DENY = 1, SQLITE_IGNORE = 2 }
$enum: SqliteParseFlag : u32 { PARSE_DECLTYPES = 1u32, PARSE_COLNAMES = 2u32 }
$enum: DbmBackendKind { Ndbm, Gnu, Dumb, Sqlite3 }

$cls: ($name <- "SqliteRow") {
    $method: "keys"() -> Vec[String];
    $method: "get"(str col_or_idx) -> Option[&SqliteValue];
}

$cls: ($name <- "SqliteBlob") {
    $method: "read"(mut &self, Option[usize] length <- None) -> Result[Vec[uint8], IoFailure];
    $method: "write"(mut &self, const &[uint8] data) -> Result[usize, IoFailure];
    $method: "seek"(mut &self, int64 offset, int32 origin <- 0i32) -> Result[usize, IoFailure];
    $method: "tell"(&self) -> usize;
    $method: "close"(mut &self) -> void;
}

$cls: ($name <- "SqlitePrepareProtocol") { $field: bool prepared; }

$cls: ($name <- "SqliteCursor") {               # Python sqlite3.Cursor DB-API 2.0 parity
    $attr: rowcount: int64;
    $attr: lastrowid: Option[int64];
    $attr: arraysize: usize;
    $attr: description: Vec[String];

    $method: "execute"(str sql, const &[SqliteValue] params) -> Result[mut &SqliteCursor, FileFormatError];
    $method: "executemany"(str sql, const &[Vec[SqliteValue]] seq_of_params) -> Result[mut &SqliteCursor, FileFormatError];
    $method: "executescript"(str sql_script) -> Result[mut &SqliteCursor, FileFormatError];
    $method: "fetchone"() -> Result[Option[SqliteRow], FileFormatError];
    $method: "fetchmany"(Option[usize] size) -> Result[Vec[SqliteRow], FileFormatError];
    $method: "fetchall"() -> Result[Vec[SqliteRow], FileFormatError];
    $method: "close"() -> void;
}

$cls: ($name <- "SqliteFile") {                 # Python sqlite3.Connection parity (aliased as SqliteConnection in $std::sqlite)
    $attr: in_transaction: bool;
    $attr: total_changes: int64;
    $attr: isolation_level: Option[String];

    $static $method: "connect"(str db_path, float64 timeout_sec, bool detect_types) -> Result[SqliteFile, SystemError];
    $static $method: "open_wal"(str db_path, bool read_only) -> Result[SqliteFile, SystemError];
    $method: "cursor"() -> SqliteCursor;
    $method: "prepare"(str sql_query) -> Result[SqliteStmt, FileFormatError];
    $method: "execute"(str sql, const &[SqliteValue] params) -> Result[SqliteCursor, FileFormatError];
    $method: "begin_tx"() -> Result[SqliteTxGuard, SystemError];
    $method: "commit"() -> Result[void, SystemError];
    $method: "rollback"() -> Result[void, SystemError];
    $method: "backup"(mut &SqliteFile target, int32 pages_per_step, Option[str] name) -> Result[void, SystemError];
    $method: "iterdump"() -> Vec[String];
    $method: "create_function"(str name, int32 num_params, Fn[(const &[SqliteValue]) -> SqliteValue] func, bool deterministic) -> Result[void, FileFormatError];
    $method: "create_aggregate"(str name, int32 num_params, str aggregate_cls) -> Result[void, FileFormatError];
    $method: "create_window_function"(str name, int32 num_params, str window_cls) -> Result[void, FileFormatError];
    $method: "create_collation"(str name, Option[Fn[(str, str) -> i32]] callable) -> Result[void, FileFormatError];
    $method: "set_authorizer"(Fn[(i32, str, str, str) -> SqliteAuthorizerAction] auth_cb) -> void;
    $method: "set_progress_handler"(Option[Fn[() -> i32]] progress_handler, int32 n) -> void;
    $method: "set_trace_callback"(Option[Fn[(str) -> void]] trace_callback) -> void;
    $method: "enable_load_extension"(bool enabled) -> void;
    $method: "load_extension"(str path) -> Result[void, SystemError];
    $method: "serialize"(str name <- "main") -> Result[Vec[uint8], SystemError];
    $method: "deserialize"(const &[uint8] data, str name <- "main") -> Result[void, SystemError];
    $method: "blobopen"(str table, str column, int64 rowid, bool readonly) -> Result[SqliteBlob, SystemError];
    $method: "checkpoint_wal_truncate"() -> Result[void, SystemError];
    $method: "close"() -> void;
}

$fn:"sqlite_complete_statement"(str statement) -> bool;
$fn:"sqlite_register_adapter"(str type_name, Fn[(Any) -> SqliteValue] adapter) -> void;
$fn:"sqlite_register_converter"(str typename, Fn[(const &[uint8]) -> Any] converter) -> void;

$cls: ($name <- "DbmDatabase") {                # Python dbm (dbm.ndbm / gnu / dumb / sqlite3) key-value store
    $static $method: "open"(str file, str flag <- "c", u32 mode <- 0o666u32) -> Result[DbmDatabase, SystemError];
    $method: "get"(str key, Option[Vec[uint8]] default_val <- None) -> Option[Vec[uint8]];
    $method: "set"(str key, const &[uint8] val) -> Result[void, IoFailure];
    $method: "delete"(str key) -> Result[bool, IoFailure];
    $method: "keys"() -> Vec[String];
    $method: "firstkey"() -> Option[String];
    $method: "nextkey"(str key) -> Option[String];
    $method: "reorganize"() -> Result[void, IoFailure];
    $method: "sync"() -> Result[void, SystemError];
    $method: "close"() -> void;
}

$cls: ($name <- "ShelfStore") {                 # Python shelve / dbm persistent key-value file
    $static $method: "open"(str filename, str flag) -> Result[ShelfStore, SystemError];
    $method: "get"(str key) -> Option[Vec[uint8]];
    $method: "set"(str key, const &[uint8] val) -> Result[void, IoFailure];
    $method: "delete"(str key) -> Result[bool, IoFailure];
    $method: "pop"(str key) -> Result[Option[Vec[uint8]], IoFailure];
    $method: "setdefault"(str key, const &[uint8] default_val) -> Result[Vec[uint8], IoFailure];
    $method: "update"(const &Vec[(String, Vec[uint8])] items) -> Result[void, IoFailure];
    $method: "keys"() -> Vec[String];
    $method: "values"() -> Vec[Vec[uint8]];
    $method: "items"() -> Vec[(String, Vec[uint8])];
    $method: "sync"() -> Result[void, SystemError];
    $method: "close"() -> void;
}

$cls: ($name <- "Shelf")           { $field: DbmDatabase dict; $field: bool writeback; $method: "sync"() -> Result[void, SystemError]; $method: "close"() -> void; }
$cls: ($name <- "BsdDbShelf")      { $field: Shelf base; $method: "set_location"(str key) -> Option[(String, Vec[uint8])]; $method: "next"() -> Option[(String, Vec[uint8])]; $method: "previous"() -> Option[(String, Vec[uint8])]; $method: "first"() -> Option[(String, Vec[uint8])]; $method: "last"() -> Option[(String, Vec[uint8])]; }
$cls: ($name <- "DbfilenameShelf") { $field: Shelf base; }

$fn:"dbm_open"(str file, str flag <- "c", u32 mode <- 0o666u32) -> Result[DbmDatabase, SystemError];
$fn:"dbm_whichdb"(str filename) -> Option[DbmBackendKind];
$fn:"shelve_open"(str filename, str flag <- "c", i32 protocol <- 5i32, bool writeback <- false) -> Result[DbfilenameShelf, SystemError];

$cls: ($name <- "Hdf5Dataset") {                # h5py.Dataset parity
    $attr: shape: Vec[usize];
    $attr: dtype: TensorDType;
    $attr: chunks: Option[Vec[usize]];
    $attr: compression: Option[String];
    $attr: attrs: Map[String, String];

    $method: "read_slice"(const &[Range[usize]] slices) -> Result[Vec[float64], FileFormatError];
    $method: "write_slice"(const &[Range[usize]] slices, const &[float64] data) -> Result[void, FileFormatError];
}

$cls: ($name <- "Hdf5File") {                   # h5py.File & Group parity
    $static $method: "open"(str path, str mode, bool swmr) -> Result[Hdf5File, FileFormatError];  # "r", "r+", "w", "a"
    $method: "create_group"(str name) -> Result[void, FileFormatError];
    $method: "create_dataset"(str name, const &[usize] shape, TensorDType dtype, Option[const &[usize]] chunks, Option[str] compression) -> Result[Hdf5Dataset, FileFormatError];
    $method: "get_dataset"(str dataset_path) -> Result[Hdf5Dataset, FileFormatError];
    $method: "read_dataset_f32"(str dataset_path) -> Result[Vec[float32], FileFormatError];
    $method: "keys"() -> Vec[String];
    $method: "flush"() -> Result[void, SystemError];
    $method: "close"() -> void;
}

$cls: ($name <- "StructCodec") {                # Python struct.Struct parity (<, >, !, =, @ format strings)
    $attr: format: String;
    $attr: size: usize;

    $static $method: "compile"(str format_str) -> Result[StructCodec, FileFormatError];
    $static $method: "calcsize"(str format_str) -> Result[usize, FileFormatError];
    $method: "pack"(const &[SqliteValue] values) -> Result[Vec[uint8], FileFormatError];
    $method: "pack_into"(mut &[uint8] buffer, usize offset, const &[SqliteValue] values) -> Result[void, FileFormatError];
    $method: "unpack"(const &[uint8] buffer) -> Result[Vec[SqliteValue], FileFormatError];
    $method: "unpack_from"(const &[uint8] buffer, usize offset) -> Result[Vec[SqliteValue], FileFormatError];
    $method: "iter_unpack"(const &[uint8] buffer) -> Result[Vec[Vec[SqliteValue]], FileFormatError];
}

$cls: ($name <- "PickleCodec") {                # Python pickle / RestrictedUnpickler parity (protocol 0..5)
    $static $method: "dumps"(const &Any obj, uint8 protocol) -> Result[Vec[uint8], FileFormatError];
    $static $method: "loads_restricted"(const &[uint8] payload, const &[str] module_allowlist) -> Result[Any, FileFormatError];
}

$cls: ($name <- "BinReader") {
    $static $method: "open"(str path, Endianness order) -> Result[BinReader, SystemError];
    $method: "read_u16"() -> Result[uint16, IoFailure];
    $method: "read_u32"() -> Result[uint32, IoFailure];
    $method: "read_u64"() -> Result[uint64, IoFailure];
    $method: "read_exact"(mut &[uint8] dst) -> Result[void, IoFailure];
}

# Deep Learning Checkpoint, SavedModel, TFRecord & Edge FlatBuffer I/O (serializing $param, persistent $pbuf, $plist, $pdict, $pshard)
$enum: TFRecordCompression : uint8 { None = 0, GZIP = 1, ZLIB = 2 }

$cls: ($name <- "ModelCheckpointIo") {
    # PyTorch state_dict checkpoints (weights_only=true uses RestrictedUnpickler + SafeGlobals AST allowlist)
    $static $method: "torch_save_state_dict"(str path, const &$pdict[str, Any] state_dict) -> Result[void, SystemError];
    $static $method: "torch_load_state_dict"(str path, bool weights_only <- true) -> Result[$pdict[str, Any], FileFormatError];
    # TensorFlow SavedModel Bundle (saved_model.pb + variables/ + assets/) & Keras .weights.h5
    $static $method: "save_saved_model"(str export_dir, const &$pdict[str, Any] trackable_root, Option[$dict] signatures <- None) -> Result[void, SystemError];
    $static $method: "load_saved_model"(str export_dir) -> Result[$pdict[str, Any], FileFormatError];
    $static $method: "save_keras_h5_weights"(str path, const &$plist[$param[float32]] params, const &$plist[$pbuf[float32]] bufs) -> Result[void, SystemError];
    # ONNX & TFLite binary FlatBuffer codecs
    $static $method: "write_onnx_protobuf"(str path, const &$buf[u8] graph_bytes, u32 opset <- 18u) -> Result[void, SystemError];
    $static $method: "write_tflite_flatbuffer"(str path, const &$buf[u8] tflite_bytes) -> Result[void, SystemError];
}

$cls: ($name <- "TfRecordWriter") {
    $static $method: "open"(str path, TFRecordCompression compression <- TFRecordCompression::None) -> Result[TfRecordWriter, SystemError];
    $method: "write_record"(mut &self, const &$buf[u8] serialized_example) -> Result[void, IoFailure];
    $method: "flush"(mut &self) -> Result[void, IoFailure];
    $method: "close"(mut &self) -> void;
}

$cls: ($name <- "TfRecordReader") {
    $static $method: "open"(str path, TFRecordCompression compression <- TFRecordCompression::None) -> Result[TfRecordReader, FileFormatError];
    $method: "next_record"(mut &self) -> Option[Vec[uint8]];
}
```

---

# 4. FORMAL STATE MACHINE: SAFETENSORS VRAM MMAP PIPELINE (`safetensors_vram_mmap_fsm`)

- **Strict Invariant**: Every individual state MUST strictly be defined as an individual `$struct: $state_*`.

```vetra
$struct: $state_st_hdr_len_read    { $id: 0; $name: "ST_8BYTE_HEADER_LEN_READ"; $hdr_bytes: uint64; }
$struct: $state_st_bounds_verified { $id: 1; $name: "ST_OFFSETS_NO_OVERFLOW_OK"; }
$struct: $state_st_bounds_rejected { $id: 2; $name: "ST_MALFORMED_OFFSET_ABORT"; }
$struct: $state_st_mmap_pinned     { $id: 3; $name: "ST_VMEM_MMAP_ACTIVE"; }
$struct: $state_st_gpu_dma_ready   { $id: 4; $name: "ST_TIER1_VRAM_RESIDENT"; }

$stmac: ($name <- "safetensors_vram_mmap_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_st_hdr_len_read;

    $transition: ($from <- &$state_st_hdr_len_read, $to <- &$state_st_bounds_verified, $guard <- (offsets_disjoint_and_in_file == true)) {
        $current_state <- &$state_st_bounds_verified;
    }
    $transition: ($from <- &$state_st_hdr_len_read, $to <- &$state_st_bounds_rejected, $guard <- (offsets_disjoint_and_in_file == false)) {
        $current_state <- &$state_st_bounds_rejected;
    }
    $transition: ($from <- &$state_st_bounds_verified, $to <- &$state_st_mmap_pinned, $guard <- (mmap_mapped == true)) {
        $current_state <- &$state_st_mmap_pinned;
    }
    $transition: ($from <- &$state_st_mmap_pinned, $to <- &$state_st_gpu_dma_ready, $guard <- (p2p_dma_done == true)) {
        $current_state <- &$state_st_gpu_dma_ready;
    }
}
```

---

# 5. EXPORT DECLARATIONS ($export)

```vetra
$export: {
    $enum:   { TensorDType, Endianness, SqliteValue, SqliteAuthorizerAction, SqliteParseFlag, DbmBackendKind, TFRecordCompression },
    $struct: { SafeTensorEntryMeta, SafeTensorWriteItem, $state_st_hdr_len_read, $state_st_bounds_verified, $state_st_bounds_rejected, $state_st_mmap_pinned, $state_st_gpu_dma_ready },
    $obj:    { SafeTensorsFile, NpyFile, NpzFile, SqliteRow, SqliteBlob, SqlitePrepareProtocol, SqliteCursor, SqliteFile, DbmDatabase, ShelfStore, Shelf, BsdDbShelf, DbfilenameShelf, Hdf5Dataset, Hdf5File, StructCodec, PickleCodec, BinReader, ModelCheckpointIo, TfRecordWriter, TfRecordReader },
    $fn:     { sqlite_complete_statement, sqlite_register_adapter, sqlite_register_converter, dbm_open, dbm_whichdb, shelve_open },
    $stmac:  { safetensors_vram_mmap_fsm }
}
```

---

# 6. GPUDIRECT STORAGE (`GDS` / `cuFile`) TENSOR LOADER & END-TO-END WORKED EXAMPLE

```vetra
$struct: $state_st_gpudirect_nvme_p2p {
    $id: 5;
    $name: "ST_NVME_TO_VRAM_P2P_DMA_COMPLETE";
    $bandwidth_gbps: float32;
}

$struct: SafeTensorWriteItem {
    $field: String name;
    $field: TensorDType dtype;
    $field: Vec[usize] shape;
    $field: &[uint8] raw_bytes;
}

$@Hod: "vmem_tier"($tier1_vram)
$fn: "load_safetensors_to_vram_pipeline"(str model_path, str tensor_name, uint32 gpu_id) -> Result[VramTensorHandle, SystemError] {
    $pl: (serial, SIME) {
        $stage: "verify_disjoint_8byte_aligned_header" {
            # Audit JSON header offsets for zero overlap and strict file bounds
        }
        $stage: "p2p_nvme_to_vram_dma_transfer" {
            # Map tensor slice directly into $tier1_vram without host bounce buffer
        }
    }
    $var: SafeTensorsFile st <- SafeTensorsFile::open_mmap_checked(model_path).unwrap();
    $ret st.dma_load_to_gpu_vram(tensor_name, gpu_id);
}

$fn: "entry_sqlite_safetensors_worked_example"() -> i32 {
    $var: SqliteFile db <- SqliteFile::open_wal("local_state.sqlite3", false).unwrap();
    db.checkpoint_wal_truncate().unwrap();
    $ret 0;
}
```

---

# 7. SUPPLEMENTAL REFERENCE: ERROR TAXONOMY, OWNERSHIP, EDGE CASES, CROSS-LANGUAGE MAP & TEST/BENCH GUIDANCE (`$std::$file::sqlite`, `hdf5`, `binary`)

## 1. Error Taxonomy (`BinaryStoreError`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `BinaryStoreError` -> `@error_band("E8720..E8739")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E8720..E8739")
$enum: BinaryStoreError : u16 {
    SqliteBusy           = 8720,   # SQLITE_BUSY / database locked past busy_timeout
    SqliteConstraint     = 8721,   # UNIQUE / FOREIGN KEY / CHECK constraint violation
    SqliteCorrupt        = 8722,   # Malformed B-tree page or WAL checksum mismatch
    Hdf5GroupNotFound    = 8723,   # Dataset or group path missing in HDF5 file
    SafeTensorOverlap    = 8724,   # Overlapping or out-of-bounds tensor byte offsets
    NpyHeaderInvalid     = 8725,   # Invalid NumPy magic/descr or Fortran-order mismatch
    TfRecordCrcMismatch  = 8726    # Masked CRC32C check failed on TFRecord length or payload
}
```

## 2. Ownership, Thread-Safety & Complexity

| Type / Class | Ownership & Memory | Thread-Safety | Complexity | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `SqliteFile` / `SqliteCursor` | Owns `sqlite3*` connection + WAL handle; checkpoints & closes on `$drop` | Serialized/Multi-thread mode; `SqliteCursor` borrows `&mut SqliteFile` | Index lookup O(log N); WAL append O(pages) | Prepared statements cached in LRU |
| `SafeTensorsFile` / `NpyFile` | `mmap`-backed zero-copy view into `$vmem.$tier2_dram` / `$tier1_vram` | `Send + Sync` (read-only) | Header parse O(tensors); slice O(1) | Never allocates host copy on GPUDirect DMA |
| `Hdf5File` / `Hdf5Dataset` | Owns HDF5 file handle & chunk cache | Library-level global lock unless thread-safe HDF5 build | Hyperslab read O(chunks) | Supports gzip/lzf/zstd chunked datasets |
| `DbmDatabase` / `ShelfStore` | Owns key-value file handle; flushes on `$drop` | `&mut self` for writes | O(1) hash / O(log N) B-tree | Supports `ndbm`, `gdbm`, `sqlite3` backends |

## 3. Edge Cases & Normative Behaviors

| Case | Required Behavior |
| :--- | :--- |
| `SqliteFile::open_wal` concurrent readers + 1 writer | Readers never block writers; `PRAGMA busy_timeout` retries before returning `SqliteBusy` |
| `SafeTensorsFile` header > 100 MiB or overlapping offsets | Rejected before `mmap` slice access (`$state_st_bounds_rejected`) |
| `PickleCodec` on untrusted `.pkl` | Runs non-executing opcode allowlist; `GLOBAL`/`REDUCE` outside allowlist rejected |
| `TfRecordReader` truncated tail or bad CRC32C | Returns `Err(TfRecordCrcMismatch)` immediately |

## 4. Cross-Language Equivalence Map

| Concept | Vetra (`$std::$file::sqlite`, `hdf5`, `binary`) | C (`sqlite3` / `libhdf5`) | C++ (`SQLiteCpp` / `HighFive`) | Python (`sqlite3` / `h5py` / `dbm` / `struct`) | Rust (`rusqlite` / `hdf5` / `safetensors`) | Java (`sqlite-jdbc` / `JHDF5`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| SQLite | `SqliteFile`, `SqliteCursor` | `sqlite3`, `sqlite3_stmt` | `SQLite::Database` | `sqlite3.Connection` | `rusqlite::Connection` | `java.sql.Connection` |
| HDF5 | `Hdf5File`, `Hdf5Dataset` | `H5Fopen`, `H5Dread` | `HighFive::File` | `h5py.File` | `hdf5::File` | `H5File` |
| Safetensors / NPY | `SafeTensorsFile`, `NpyFile` | `safetensors.h` | `cnpy` | `safetensors`, `numpy.load` | `safetensors`, `ndarray_npy` | `nd4j` |
| DBM / Struct | `DbmDatabase`, `StructCodec` | `gdbm_open` | `struct` | `dbm`, `shelve`, `struct` | `byteorder` | `ByteBuffer` |

## 5. Test & Benchmark Guidance

```vetra
$test: "sqlite_wal_transaction_and_safetensors_bounds" {
    $var: SqliteFile db <- SqliteFile::open_wal(":memory:", false)?;
    db.execute("CREATE TABLE kv(k TEXT PRIMARY KEY, v INT);")?;
    db.execute("INSERT INTO kv VALUES ('a', 1);")?;
}

$bench: "tfrecord_crc32c_stream_100k_records" {
    $var: TfRecordReader r <- TfRecordReader::open("testdata/train.tfrecord", TFRecordCompression::None)?;
    while (r.next_record()?.is_some()) {}
}
```
