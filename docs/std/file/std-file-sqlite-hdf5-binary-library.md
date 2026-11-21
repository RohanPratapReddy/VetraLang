# SQLITE, SAFETENSORS, NUMPY NPY/NPZ, HDF5 & BINARY FILES LIBRARY ($std:$file:binaryfmt)

- **NOTE**: This specification defines the complete **SQLite 3 (`.sqlite`/`.db`), `.safetensors`, NumPy (`.npy`/`.npz`), HDF5 (`.h5`), TFRecord, and Structured Binary (`.bin`) File Handling Standard Library** (`$std:$file:binaryfmt`, `$default` scope), providing zero-copy `$vmem` memory mapping directly into CPU DRAM or GPU `$tier1_vram` for AI weights (with strict header bounds and integer-overflow checks preventing malformed slice exploits), native SQLite B-tree/WAL transactions backed by [`database-engine.md`](../../engines/database-engine.md) (`SimdBPlusPageIndex`, `S3FifoBufferPool`, `VmemDbOptimizer`), and endian-safe structured binary codecs. For high-level Django-style async ORM `QuerySet` & AST migrations over SQLite/Postgres/MySQL, see [`$std::backend::orm`](../backend/std-backend-orm-auth-library.md); for `DataFrame` SQL/HDF5 bridges (`read_sql`, `read_hdf`, `HDFStore`), see [`$std::dataframe`](../db/std-dataframe-library.md); and for Vetra's native, exploit-free general object serialization (`.vobj`), code marshaling (`.vmar`), and zero-copy arenas (`.vzbuf`) replacing Python `pickle`/`marshal`, see [`std-serialization-and-marshal-library.md`](../core/std-serialization-and-marshal-library.md) (`$std::serialize` / `$std::marshal`). For full external store format support (`.pt`/`.pth`, sharded `.safetensors`, `.joblib`, `.gguf`, `.onnx`, `.keras`/`.tflite`, `.proto`/`.pb`/`.fbs`/`.capnp`/`.avro`, `.mat`/`.rds`), see [`std-file-external-store-formats-library.md`](std-file-external-store-formats-library.md) (`$std:$file:stores`).
- **NOTE (execution model, Hyper-Async)**: every call that reads or writes a file, a device or the GPU is `ASYNC` and returns `$handle[Result[T, BinaryStoreError]]`; completion arrives via `$intr_cycle`. Pure in-memory work - header parsing/validation of an already-resident buffer, struct pack/unpack, `.npy`/safetensors/HDF5 *metadata* decoding from a mapped slice, TFRecord CRC computation, SQLite statements against already-cached pages that complete without I/O - is `COMPUTE` and never parks (`$yield` every 64 KiB processed). SQLite statements execute on the connection's **DB lane** (a single-writer `$routine`; `execute`/`fetch*` are `ASYNC`, `step()` itself never blocks the caller's lane). The **only `SYNC-GATE`s** are (a) the strict durability fence of a commit (`SqliteDurability::Strict`/`PRAGMA synchronous = FULL|EXTRA`: one `fdatasync`-class barrier after the WAL frame/commit record is written) and (b) the page-table commit that makes a mapped tensor range visible to a GPU (`dma_load_to_gpu_vram` completion fence is async; the final TLB/IOMMU map is the gate). Everything else is async.
- **NOTE**: `$vmem` tiers use the canonical six names: file contents are `$tier5_storage` (mmap), the host-resident window and SQLite page cache are `$tier2_dram`, an optional CXL spill is `$tier3_cxl`, GPU-resident weights are `$tier1_vram`, hot header/index structures are `$tier0_cache`.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

## TABLE OF CONTENTS

1. [Architecture & sub-namespace layout](#1-architecture--sub-namespace-layout)
2. [Safetensors & NumPy `.npy`/`.npz`](#2-safetensors--numpy-npynpz-zero-copy-mmap--header-overflow-guard-stdfilebinaryfmtsafetensors)
3. [SQLite DB-API 2.0, `dbm`/`shelve`, HDF5, `struct`, `pickle`, binary readers/writers, TFRecord](#3-python-sqlite3-db-api-20-dbmshelve-h5py-struct--pickle-codecs-stdfilebinaryfmtsqlite-hdf5-codec)
4. [Safetensors VRAM pipeline state machine](#4-formal-state-machine-safetensors-vram-mmap-pipeline-safetensors_vram_mmap_fsm)
5. [SQLite details: open flags, pragmas, WAL, limits, extensions](#5-sqlite-details-open-flags-pragmas-wal-checkpoints-limits-extensions)
6. [HDF5 details: file format, datatypes, filters, links, SWMR, VDS](#6-hdf5-details-file-format-datatypes-filters-links-swmr-vds)
7. [Binary formats reference: `.npy`, safetensors, TFRecord, struct format chars, varints](#7-binary-formats-reference)
8. [GPUDirect Storage loader and worked examples](#8-gpudirect-storage-gds--cufile-tensor-loader--end-to-end-worked-examples)
9. [Errors (`BinaryStoreError`)](#9-errors-binarystoreerror)
10. [Ownership, thread-safety, edge cases](#10-ownership-thread-safety-complexity--edge-cases)
11. [Cross-language mapping, tests & benchmarks](#11-cross-language-mapping-tests--benchmarks)
12. [`$export`](#12-export-declarations-export)

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

| Sub-Namespace | Formats Covered | Python Stdlib & Ecosystem Parity |
| :--- | :--- | :--- |
| **`$std:$file:binaryfmt::safetensors`** | `.safetensors`, `.npy`, `.npz` AI & numeric tensor files | `safetensors` (`safe_open`, `save_file`, `load_file`) + `numpy` `.npy`/`.npz` (`NpyFile`, `NpzFile`, `lib.format.open_memmap`) -> DRAM / `$tier1_vram` |
| **`$std:$file:binaryfmt::sqlite`** | `.sqlite`, `.sqlite3`, `.db` (WAL journal & B-tree cache) | Python `sqlite3` DB-API 2.0 (`SqliteConnection`, `SqliteCursor`, `SqliteRow`, `SqliteBlob`, `backup`, `iterdump`, UDFs/aggregates/authorizer, `dbm` & `shelve` key-value stores), C `sqlite3_*` API, `rusqlite`, `sqlite-jdbc` |
| **`$std:$file:binaryfmt::hdf5`** | `.h5`, `.hdf5` hierarchical datasets, attributes & filters | `h5py` (`Hdf5File`, `Hdf5Group`, `Hdf5Dataset`, `AttributeManager`, `SoftLink`, `ExternalLink`, SWMR, gzip/lzf chunks, virtual datasets), C `H5*` API |
| **`$std:$file:binaryfmt::codec`** | `.bin`, `.pkl` endian-aware binary & object serialization, TFRecord | Python `struct` (`StructCodec`, `pack`/`unpack`/`iter_unpack`/`calcsize`) + `pickle` (`PickleCodec`, `RestrictedUnpickler` sandbox, protocol 0-5) + `BinReader`/`BinWriter` + `tf.io.TFRecordWriter` |

---

# 2. SAFETENSORS & NUMPY `.npy`/`.npz` ZERO-COPY MMAP + HEADER OVERFLOW GUARD (`$std:$file:binaryfmt::safetensors`)

Unlike pickle-based `.pt` checkpoints (which execute arbitrary code on load), `.safetensors` stores only a JSON tensor index followed by contiguously aligned raw data slices:

```vetra
$enum: TensorDType : uint8 {
    F16 = 0, BF16 = 1, F32 = 2, F64 = 3, I8 = 4, U8 = 5, I32 = 6, I64 = 7, Bool = 8,
    I16 = 9, U16 = 10, U32 = 11, U64 = 12, F8E5M2 = 13, F8E4M3 = 14
}

$struct: SafeTensorEntryMeta {
    $field: String tensor_name;
    $field: TensorDType dtype;
    $field: Vec[usize] shape;
    $field: uint64 data_offset_start;
    $field: uint64 data_offset_end;
}

$struct: VramTensorHandle {
    $field: uint32 gpu_device_id;
    $field: uint64 device_ptr;
    $field: uint64 byte_len;
    $field: TensorDType dtype;
    $field: Vec[usize] shape;
}

$struct: SafeTensorWriteItem {
    $field: String name;
    $field: TensorDType dtype;
    $field: Vec[usize] shape;
    $field: &[uint8] raw_bytes;
}

$cls: ($name <- "SafeTensorsFile") {
    $static $method: "open_mmap_checked"(str path) -> $handle[Result[SafeTensorsFile, BinaryStoreError]];   # ASYNC: validates header, non-overlapping in-bounds offsets
    $static $method: "from_bytes"(const &[uint8] buffer) -> Result[SafeTensorsFile, BinaryStoreError];       # COMPUTE: in-memory image, same validation
    $method: "metadata"() -> &Map[String, String];                                                          # the `__metadata__` string map
    $method: "tensor_names"() -> Vec[String];
    $method: "tensor_meta"(str name) -> Option[&SafeTensorEntryMeta];
    $method: "view_slice"(str name) -> Result[$ref(&$vmem), BinaryStoreError];                              # COMPUTE: zero-copy view; BoundsExceeded if the file shrank
    $method: "view_rows"(str name, Range[usize] rows) -> Result[$ref(&$vmem), BinaryStoreError];            # first-axis slice of a row-major tensor (lazy partial load)
    $method: "dma_load_to_gpu_vram"(str name, uint32 gpu_device_id) -> $handle[Result[VramTensorHandle, BinaryStoreError]];
    $method: "prefetch"(const &[str] names) -> $handle[Result[void, BinaryStoreError]];                     # madvise(WILLNEED)-class hint into $tier2_dram
    $static $method: "save_tensors"(str path, const &[SafeTensorWriteItem] items, Option[Map[String, String]] metadata) -> $handle[Result[void, BinaryStoreError]];   # writes `.tmp` + atomic rename
    $static $method: "serialize"(const &[SafeTensorWriteItem] items, Option[Map[String, String]] metadata) -> Result[Vec[uint8], BinaryStoreError];             # COMPUTE: in-memory bytes
}

$cls: ($name <- "NpyFile") {
    $static $method: "open_mmap"(str path) -> $handle[Result[NpyFile, BinaryStoreError]];
    $static $method: "from_bytes"(const &[uint8] buffer) -> Result[NpyFile, BinaryStoreError];
    $method: "dtype"() -> TensorDType;
    $method: "descr"() -> String;                       # numpy descr string such as "<f8"
    $method: "shape"() -> &[usize];
    $method: "fortran_order"() -> bool;
    $method: "version"() -> (uint8, uint8);             # (1,0), (2,0) or (3,0)
    $method: "data"() -> $ref(&$vmem);                  # raw payload view after the header
    $static $method: "save"(str path, TensorDType dtype, const &[usize] shape, const &[uint8] raw, bool fortran_order) -> $handle[Result[void, BinaryStoreError]];
}

$cls: ($name <- "NpzFile") {
    $static $method: "open"(str path, bool compressed) -> $handle[Result[NpzFile, BinaryStoreError]];
    $method: "files"() -> Vec[String];
    $method: "get_array"(str array_name) -> $handle[Result[NpyFile, BinaryStoreError]];                     # name with or without ".npy"
    $static $method: "savez"(str path, const &Map[String, NpyFile] arrays, bool compress) -> $handle[Result[void, BinaryStoreError]];
}
```

**Safetensors validation rules (all enforced before any tensor byte is exposed; failure -> `SafeTensorHeaderInvalid` or `SafeTensorOverlap`):**

1. File length `>= 8`; the first 8 bytes are `N`, a little-endian `u64`; `N <= 100 000 000` (100 MB cap) and `8 + N <= file length` with checked 64-bit addition.
2. The next `N` bytes are strict UTF-8 JSON (no duplicate keys, no `NaN`/comments); the root is an object whose only non-tensor key is `__metadata__` (an object of string -> string).
3. Each tensor entry has exactly `dtype` (one of `BOOL U8 I8 F8_E5M2 F8_E4M3 I16 U16 F16 BF16 I32 U32 F32 F64 I64 U64`), `shape` (array of non-negative integers) and `data_offsets` `[begin, end]` with `begin <= end`.
4. `end - begin == prod(shape) * dtype_size` computed with overflow-checked multiplication (`shape` containing a `0` yields an empty range).
5. Sorted by `begin`, the ranges must be **contiguous and non-overlapping**: the first begins at 0, each next begins where the previous ended, and the last ends at `file length - 8 - N` (no holes, no trailing bytes).
6. Offsets are relative to the first byte after the header; every tensor view start is therefore at `8 + N + begin`. The header SHOULD be space-padded so `8 + N` is a multiple of 8; the writer pads to 8 (reader accepts any `N`, and `view_slice` returns an unaligned-view flag when `(8 + N + begin) % align_of(dtype) != 0`, in which case typed access copies).

NumPy `.npy` rules are in section 7.1; an `.npy` whose dtype is `O` (Python object, pickle payload) is rejected with `UnsafeObjectRejected` (equivalent of `allow_pickle=False`, the default and only mode).

---

# 3. PYTHON `sqlite3` DB-API 2.0, `dbm`/`shelve`, `h5py`, `struct` & `pickle` CODECS (`$std:$file:binaryfmt::sqlite`, `hdf5`, `codec`)

```vetra
$enum: Endianness : uint8 { LittleEndian = 0, BigEndian = 1, NativeEndian = 2 }
$enum: SqliteValue { Null, Integer(int64), Real(float64), Text(String), Blob(Vec[uint8]) }
$enum: SqliteAuthorizerAction : i32 { SQLITE_OK = 0, SQLITE_DENY = 1, SQLITE_IGNORE = 2 }
$enum: SqliteParseFlag : u32 { PARSE_DECLTYPES = 1u32, PARSE_COLNAMES = 2u32 }
$enum: DbmBackendKind { Ndbm, Gnu, Dumb, Sqlite3 }
$enum: SqliteDurability : uint8 { Off = 0, Normal = 1, Full = 2, Strict = 3 }     # PRAGMA synchronous OFF/NORMAL/FULL/EXTRA; Full and Strict end commits with the SYNC-GATE durability fence
$enum: SqliteJournalMode : uint8 { Delete = 0, Truncate = 1, Persist = 2, Memory = 3, Wal = 4, Off = 5 }
$enum: SqliteCheckpointMode : uint8 { Passive = 0, Full = 1, Restart = 2, Truncate = 3 }
$enum: SqliteTxMode : uint8 { Deferred = 0, Immediate = 1, Exclusive = 2 }

$struct: SqliteOpenOptions {                  # sqlite3_open_v2 flags + Python connect() arguments
    $field: bool read_only;                   # SQLITE_OPEN_READONLY
    $field: bool create;                      # SQLITE_OPEN_CREATE (default true for read_write)
    $field: bool uri;                         # SQLITE_OPEN_URI: `file:path?mode=ro&cache=shared&immutable=1`
    $field: bool no_follow;                   # SQLITE_OPEN_NOFOLLOW
    $field: bool shared_cache;                # SQLITE_OPEN_SHAREDCACHE (discouraged)
    $field: float64 timeout_sec;              # busy timeout, default 5.0
    $field: bool detect_types;
    $field: Option[String] isolation_level;   # "" (legacy deferred), "DEFERRED", "IMMEDIATE", "EXCLUSIVE", None = autocommit
    $field: Option[bool] autocommit;          # Python 3.12 `autocommit` attribute (PEP 249 compliant mode)
    $field: bool check_same_thread;           # Vetra: the connection is bound to its DB lane; cross-routine use is serialized, never racy
    $field: usize cached_statements;          # default 128 LRU prepared statements
    $field: SqliteJournalMode journal_mode;   # default Wal for file DBs
    $field: SqliteDurability durability;      # default Full
    $field: bool foreign_keys;                # PRAGMA foreign_keys = ON by default (deviates from SQLite default OFF; documented)
    $field: bool defensive;                   # SQLITE_DBCONFIG_DEFENSIVE: forbids writes to shadow tables / corrupt-by-SQL pragmas; default true
}

$cls: ($name <- "SqliteRow") {
    $method: "keys"() -> Vec[String];
    $method: "get"(str col_or_idx) -> Option[&SqliteValue];
    $method: "get_index"(usize idx) -> Option[&SqliteValue];
    $method: "len"() -> usize;
}

$cls: ($name <- "SqliteBlob") {
    $method: "read"(Option[usize] length <- None) -> $handle[Result[Vec[uint8], BinaryStoreError]];
    $method: "write"(const &[uint8] data) -> $handle[Result[usize, BinaryStoreError]];            # cannot change blob size (SQLite incremental blob I/O)
    $method: "seek"(int64 offset, int32 origin <- 0I32) -> Result[usize, BinaryStoreError];
    $method: "tell"() -> usize;
    $method: "len"() -> usize;
    $method: "close"() -> void;
}

$cls: ($name <- "SqlitePrepareProtocol") { $field: bool prepared; }

$cls: ($name <- "SqliteStmt") {                  # prepared statement (sqlite3_stmt*), cached per connection
    $method: "sql"() -> String;
    $method: "param_count"() -> usize;
    $method: "param_names"() -> Vec[Option[String]];
    $method: "column_names"() -> Vec[String];
    $method: "readonly"() -> bool;                # sqlite3_stmt_readonly
    $method: "explain"() -> Vec[String];          # EXPLAIN QUERY PLAN rows
}

$cls: ($name <- "SqliteTxGuard") {               # RAII transaction: rollback on $drop unless committed
    $method: "commit"() -> $handle[Result[void, BinaryStoreError]];
    $method: "rollback"() -> $handle[Result[void, BinaryStoreError]];
    $method: "savepoint"(str name) -> $handle[Result[void, BinaryStoreError]];
    $method: "release"(str name) -> $handle[Result[void, BinaryStoreError]];
    $method: "rollback_to"(str name) -> $handle[Result[void, BinaryStoreError]];
}

$cls: ($name <- "SqliteCursor") {               # Python sqlite3.Cursor DB-API 2.0 parity
    $attr: rowcount: int64;
    $attr: lastrowid: Option[int64];
    $attr: arraysize: usize;
    $attr: description: Vec[String];

    $method: "execute"(str sql, const &[SqliteValue] params) -> $handle[Result[&mut SqliteCursor, BinaryStoreError]];
    $method: "execute_named"(str sql, const &Map[String, SqliteValue] params) -> $handle[Result[&mut SqliteCursor, BinaryStoreError]];   # :name / @name / $name placeholders
    $method: "executemany"(str sql, const &[Vec[SqliteValue]] seq_of_params) -> $handle[Result[&mut SqliteCursor, BinaryStoreError]];     # one transaction, one prepared statement
    $method: "executescript"(str sql_script) -> $handle[Result[&mut SqliteCursor, BinaryStoreError]];
    $method: "fetchone"() -> $handle[Result[Option[SqliteRow], BinaryStoreError]];
    $method: "fetchmany"(Option[usize] size) -> $handle[Result[Vec[SqliteRow], BinaryStoreError]];
    $method: "fetchall"() -> $handle[Result[Vec[SqliteRow], BinaryStoreError]];
    $method: "close"() -> void;
}

$cls: ($name <- "SqliteFile") {                 # Python sqlite3.Connection parity (aliased as SqliteConnection in $std::sqlite)
    $attr: in_transaction: bool;
    $attr: total_changes: int64;
    $attr: isolation_level: Option[String];

    $static $method: "connect"(str db_path, SqliteOpenOptions opts) -> $handle[Result[SqliteFile, BinaryStoreError]];
    $static $method: "open_wal"(str db_path, bool read_only) -> $handle[Result[SqliteFile, BinaryStoreError]];     # convenience: Wal journal + Full durability
    $static $method: "open_memory"() -> $handle[Result[SqliteFile, BinaryStoreError]];                              # ":memory:" (tier-2 pages)
    $method: "cursor"() -> SqliteCursor;
    $method: "prepare"(str sql_query) -> Result[SqliteStmt, BinaryStoreError];                                      # COMPUTE: parse + plan; SqliteMisuse on syntax error
    $method: "execute"(str sql, const &[SqliteValue] params) -> $handle[Result[SqliteCursor, BinaryStoreError]];
    $method: "executemany"(str sql, const &[Vec[SqliteValue]] seq) -> $handle[Result[SqliteCursor, BinaryStoreError]];
    $method: "executescript"(str sql_script) -> $handle[Result[SqliteCursor, BinaryStoreError]];
    $method: "begin_tx"(SqliteTxMode mode) -> $handle[Result[SqliteTxGuard, BinaryStoreError]];
    $method: "commit"() -> $handle[Result[void, BinaryStoreError]];
    $method: "rollback"() -> $handle[Result[void, BinaryStoreError]];
    $method: "interrupt"() -> void;                                                                                 # sqlite3_interrupt; COMPUTE flag set; running statement ends with SqliteInterrupted
    $method: "backup"(&mut SqliteFile target, int32 pages_per_step, Option[str] name) -> $handle[Result[void, BinaryStoreError]];   # online backup API, yields between steps
    $method: "iterdump"() -> Vec[String];
    $method: "create_function"(str name, int32 num_params, Fn(const &[SqliteValue]) -> SqliteValue func, bool deterministic) -> Result[void, BinaryStoreError];
    $method: "create_aggregate"(str name, int32 num_params, str aggregate_cls) -> Result[void, BinaryStoreError];
    $method: "create_window_function"(str name, int32 num_params, str window_cls) -> Result[void, BinaryStoreError];
    $method: "create_collation"(str name, Option[Fn(str, str) -> i32] callable) -> Result[void, BinaryStoreError];
    $method: "set_authorizer"(Fn(i32, str, str, str) -> SqliteAuthorizerAction auth_cb) -> void;
    $method: "set_progress_handler"(Option[Fn() -> i32] progress_handler, int32 n) -> void;
    $method: "set_trace_callback"(Option[Fn(str) -> void] trace_callback) -> void;
    $method: "enable_load_extension"(bool enabled) -> void;                                                         # off by default; defensive mode keeps it off
    $method: "load_extension"(str path) -> Result[void, BinaryStoreError];
    $method: "serialize"(str name <- "main") -> $handle[Result[Vec[uint8], BinaryStoreError]];
    $method: "deserialize"(const &[uint8] data, str name <- "main") -> $handle[Result[void, BinaryStoreError]];
    $method: "blobopen"(str table, str column, int64 rowid, bool readonly) -> $handle[Result[SqliteBlob, BinaryStoreError]];
    $method: "getlimit"(int32 category) -> int32;
    $method: "setlimit"(int32 category, int32 limit) -> int32;                                                      # returns the previous limit
    $method: "checkpoint"(SqliteCheckpointMode mode) -> $handle[Result[(int32, int32), BinaryStoreError]];          # (log frames, checkpointed frames); wal_checkpoint_v2
    $method: "checkpoint_wal_truncate"() -> $handle[Result[void, BinaryStoreError]];
    $method: "pragma"(str name, Option[SqliteValue] value) -> $handle[Result[Vec[SqliteRow], BinaryStoreError]];
    $method: "close"() -> $handle[Result[void, BinaryStoreError]];                                                  # checkpoints WAL (PASSIVE) and runs PRAGMA optimize
}

$fn:"sqlite_complete_statement"(str statement) -> bool;
$fn:"sqlite_register_adapter"(str type_name, Fn(Any) -> SqliteValue adapter) -> void;
$fn:"sqlite_register_converter"(str typename, Fn(const &[uint8]) -> Any converter) -> void;
$fn:"sqlite_version"() -> (int32, int32, int32);
$fn:"crc32c"(const &[uint8] data) -> uint32;                                      # Castagnoli, SSE4.2 crc32 / ARMv8 CRC; COMPUTE
$fn:"tfrecord_mask_crc"(uint32 crc) -> uint32;                                    # ((crc >> 15) | (crc << 17)) + 0xa282ead8
$fn:"npy_serialize"(TensorDType dtype, const &[usize] shape, const &[uint8] raw, bool fortran_order) -> Result[Vec[uint8], BinaryStoreError];   # COMPUTE

$cls: ($name <- "DbmDatabase") {                # Python dbm (dbm.ndbm / gnu / dumb / sqlite3) key-value store
    $static $method: "open"(str file, str flag <- "c", u32 mode <- 0o666u32) -> $handle[Result[DbmDatabase, BinaryStoreError]];
    $method: "get"(str key, Option[Vec[uint8]] default_val <- None) -> Option[Vec[uint8]];
    $method: "set"(str key, const &[uint8] val) -> Result[void, BinaryStoreError];
    $method: "delete"(str key) -> Result[bool, BinaryStoreError];
    $method: "keys"() -> Vec[String];
    $method: "firstkey"() -> Option[String];
    $method: "nextkey"(str key) -> Option[String];
    $method: "reorganize"() -> $handle[Result[void, BinaryStoreError]];
    $method: "sync"() -> $handle[Result[void, BinaryStoreError]];
    $method: "close"() -> void;
}

$cls: ($name <- "ShelfStore") {                 # Python shelve / dbm persistent key-value file
    $static $method: "open"(str filename, str flag) -> $handle[Result[ShelfStore, BinaryStoreError]];
    $method: "get"(str key) -> Option[Vec[uint8]];
    $method: "set"(str key, const &[uint8] val) -> Result[void, BinaryStoreError];
    $method: "delete"(str key) -> Result[bool, BinaryStoreError];
    $method: "pop"(str key) -> Result[Option[Vec[uint8]], BinaryStoreError];
    $method: "setdefault"(str key, const &[uint8] default_val) -> Result[Vec[uint8], BinaryStoreError];
    $method: "update"(const &Vec[(String, Vec[uint8])] items) -> Result[void, BinaryStoreError];
    $method: "keys"() -> Vec[String];
    $method: "values"() -> Vec[Vec[uint8]];
    $method: "items"() -> Vec[(String, Vec[uint8])];
    $method: "sync"() -> $handle[Result[void, BinaryStoreError]];
    $method: "close"() -> void;
}

$cls: ($name <- "Shelf")           { $field: DbmDatabase dict; $field: bool writeback; $method: "sync"() -> $handle[Result[void, BinaryStoreError]]; $method: "close"() -> void; }
$cls: ($name <- "BsdDbShelf")      { $field: Shelf base; $method: "set_location"(str key) -> Option[(String, Vec[uint8])]; $method: "next"() -> Option[(String, Vec[uint8])]; $method: "previous"() -> Option[(String, Vec[uint8])]; $method: "first"() -> Option[(String, Vec[uint8])]; $method: "last"() -> Option[(String, Vec[uint8])]; }
$cls: ($name <- "DbfilenameShelf") { $field: Shelf base; }

$fn:"dbm_open"(str file, str flag <- "c", u32 mode <- 0o666u32) -> $handle[Result[DbmDatabase, BinaryStoreError]];
$fn:"dbm_whichdb"(str filename) -> Option[DbmBackendKind];
$fn:"shelve_open"(str filename, str flag <- "c", i32 protocol <- 5I32, bool writeback <- false) -> $handle[Result[DbfilenameShelf, BinaryStoreError]];
```

`DbmDatabase` and `ShelfStore` hold values as bytes; `shelve`'s object values are stored with `$std::serialize` (`.vobj`), never `pickle`; reading a foreign pickled shelf requires `PickleCodec::loads_restricted` explicitly. `dbm` I/O methods marked `Result` (non-async) operate on the already-memory-resident page set of the small key-value file and perform a background write-behind flush; `sync` is the `ASYNC` durability point.

```vetra
$cls: ($name <- "Hdf5Dataset") {                # h5py.Dataset parity
    $attr: shape: Vec[usize];
    $attr: maxshape: Vec[Option[usize]];
    $attr: dtype: TensorDType;
    $attr: chunks: Option[Vec[usize]];
    $attr: compression: Option[String];
    $attr: attrs: Map[String, String];

    $method: "read_slice"(const &[Range[usize]] slices) -> $handle[Result[Vec[float64], BinaryStoreError]];
    $method: "read_raw"(const &[Range[usize]] slices) -> $handle[Result[Vec[uint8], BinaryStoreError]];            # dtype-native bytes, no conversion
    $method: "write_slice"(const &[Range[usize]] slices, const &[float64] data) -> $handle[Result[void, BinaryStoreError]];
    $method: "resize"(const &[usize] new_shape) -> $handle[Result[void, BinaryStoreError]];                       # only within maxshape; chunked datasets only
    $method: "set_attr"(str name, const &Hdf5AttrValue value) -> Result[void, BinaryStoreError];
    $method: "get_attr"(str name) -> Option[Hdf5AttrValue];
}

$enum: Hdf5AttrValue { Int(int64), Float(float64), Text(String), IntArray(Vec[int64]), FloatArray(Vec[float64]), Bytes(Vec[uint8]) }

$cls: ($name <- "Hdf5Group") {
    $method: "create_group"(str name) -> Result[Hdf5Group, BinaryStoreError]; 
    $method: "require_group"(str name) -> Result[Hdf5Group, BinaryStoreError];
    $method: "keys"() -> Vec[String];
    $method: "visit"(Fn(str) -> bool callback) -> Result[void, BinaryStoreError];                                  # callback returns true to stop
    $method: "soft_link"(str name, str target_path) -> Result[void, BinaryStoreError];
    $method: "external_link"(str name, str filename, str target_path) -> Result[void, BinaryStoreError];
    $method: "hard_link"(str name, str existing_path) -> Result[void, BinaryStoreError];
    $method: "delete"(str name) -> Result[void, BinaryStoreError];                                                # unlinks; space reclaimed only by `repack`
}

$cls: ($name <- "Hdf5File") {                   # h5py.File & Group parity
    $static $method: "open"(str path, str mode, bool swmr) -> $handle[Result[Hdf5File, BinaryStoreError]];        # "r", "r+", "w", "w-", "a"
    $static $method: "open_with"(str path, Hdf5OpenOptions opts) -> $handle[Result[Hdf5File, BinaryStoreError]];
    $method: "root"() -> Hdf5Group;
    $method: "create_group"(str name) -> Result[void, BinaryStoreError];
    $method: "create_dataset"(str name, const &[usize] shape, TensorDType dtype, Option[const &[usize]] chunks, Option[str] compression) -> Result[Hdf5Dataset, BinaryStoreError];
    $method: "create_dataset_with"(str name, Hdf5DatasetSpec spec) -> Result[Hdf5Dataset, BinaryStoreError];
    $method: "get_dataset"(str dataset_path) -> Result[Hdf5Dataset, BinaryStoreError];
    $method: "read_dataset_f32"(str dataset_path) -> $handle[Result[Vec[float32], BinaryStoreError]];
    $method: "keys"() -> Vec[String];
    $method: "flush"() -> $handle[Result[void, BinaryStoreError]];                                                 # durable_flush == true adds the SYNC-GATE fence
    $method: "swmr_mode"(bool enable) -> Result[void, BinaryStoreError];
    $method: "close"() -> $handle[Result[void, BinaryStoreError]];
}

$cls: ($name <- "StructCodec") {                # Python struct.Struct parity (<, >, !, =, @ format strings)
    $attr: format: String;
    $attr: size: usize;

    $static $method: "compile"(str format_str) -> Result[StructCodec, BinaryStoreError];                          # StructFormatInvalid
    $static $method: "calcsize"(str format_str) -> Result[usize, BinaryStoreError];
    $method: "pack"(const &[StructValue] values) -> Result[Vec[uint8], BinaryStoreError];
    $method: "pack_into"(&mut [uint8] buffer, usize offset, const &[StructValue] values) -> Result[void, BinaryStoreError];
    $method: "unpack"(const &[uint8] buffer) -> Result[Vec[StructValue], BinaryStoreError];
    $method: "unpack_from"(const &[uint8] buffer, usize offset) -> Result[Vec[StructValue], BinaryStoreError];
    $method: "iter_unpack"(const &[uint8] buffer) -> Result[Vec[Vec[StructValue]], BinaryStoreError];
}

$enum: StructValue { Bool(bool), Int(int64), UInt(uint64), Float(float64), Bytes(Vec[uint8]) }

$cls: ($name <- "PickleCodec") {                # Python pickle / RestrictedUnpickler parity (protocol 0..5) - interop READER; writes are for legacy consumers only
    $static $method: "dumps"(const &Any obj, uint8 protocol) -> Result[Vec[uint8], BinaryStoreError];
    $static $method: "loads_restricted"(const &[uint8] payload, const &[str] module_allowlist) -> Result[Any, BinaryStoreError];
}

$cls: ($name <- "BinReader") {
    $static $method: "open"(str path, Endianness order) -> $handle[Result[BinReader, BinaryStoreError]];
    $static $method: "from_bytes"(const &[uint8] data, Endianness order) -> BinReader;                              # COMPUTE
    $method: "read_u8"() -> Result[uint8, BinaryStoreError];
    $method: "read_u16"() -> Result[uint16, BinaryStoreError];
    $method: "read_u32"() -> Result[uint32, BinaryStoreError];
    $method: "read_u64"() -> Result[uint64, BinaryStoreError];
    $method: "read_i8"() -> Result[int8, BinaryStoreError];
    $method: "read_i16"() -> Result[int16, BinaryStoreError];
    $method: "read_i32"() -> Result[int32, BinaryStoreError];
    $method: "read_i64"() -> Result[int64, BinaryStoreError];
    $method: "read_f32"() -> Result[float32, BinaryStoreError];
    $method: "read_f64"() -> Result[float64, BinaryStoreError];
    $method: "read_varint_u64"() -> Result[uint64, BinaryStoreError];                                               # LEB128, max 10 bytes
    $method: "read_zigzag_i64"() -> Result[int64, BinaryStoreError];
    $method: "read_cstr"() -> Result[String, BinaryStoreError];
    $method: "read_len_prefixed"(uint8 prefix_bytes) -> Result[Vec[uint8], BinaryStoreError];
    $method: "read_exact"(&mut [uint8] dst) -> Result[void, BinaryStoreError];
    $method: "skip"(usize n) -> Result[void, BinaryStoreError];
    $method: "align"(usize boundary) -> Result[void, BinaryStoreError];
    $method: "position"() -> uint64;
}

$cls: ($name <- "BinWriter") {
    $static $method: "create"(str path, Endianness order) -> $handle[Result[BinWriter, BinaryStoreError]];
    $static $method: "into_memory"(Endianness order) -> BinWriter;
    $method: "write_u8"(uint8 v) -> void;
    $method: "write_u16"(uint16 v) -> void;
    $method: "write_u32"(uint32 v) -> void;
    $method: "write_u64"(uint64 v) -> void;
    $method: "write_f32"(float32 v) -> void;
    $method: "write_f64"(float64 v) -> void;
    $method: "write_varint_u64"(uint64 v) -> void;
    $method: "write_cstr"(str s) -> void;
    $method: "write_bytes"(const &[uint8] b) -> void;
    $method: "pad_to"(usize boundary, uint8 fill) -> void;
    $method: "finish"() -> $handle[Result[Vec[uint8], BinaryStoreError]];                                           # file-backed: flush + atomic rename, returns empty Vec
}

# Deep Learning Checkpoint, SavedModel, TFRecord & Edge FlatBuffer I/O (serializing $param, persistent $pbuf, $plist, $pdict, $pshard)
$enum: TFRecordCompression : uint8 { None = 0, GZIP = 1, ZLIB = 2 }

$cls: ($name <- "ModelCheckpointIo") {
    # PyTorch state_dict checkpoints (weights_only=true uses RestrictedUnpickler + SafeGlobals AST allowlist)
    $static $method: "torch_save_state_dict"(str path, const &$pdict[str, Any] state_dict) -> $handle[Result[void, BinaryStoreError]];
    $static $method: "torch_load_state_dict"(str path, bool weights_only <- true) -> $handle[Result[$pdict[str, Any], BinaryStoreError]];
    # TensorFlow SavedModel Bundle (saved_model.pb + variables/ + assets/) & Keras .weights.h5
    $static $method: "save_saved_model"(str export_dir, const &$pdict[str, Any] trackable_root, Option[$dict] signatures <- None) -> $handle[Result[void, BinaryStoreError]];
    $static $method: "load_saved_model"(str export_dir) -> $handle[Result[$pdict[str, Any], BinaryStoreError]];
    $static $method: "save_keras_h5_weights"(str path, const &$plist[$param[float32]] params, const &$plist[$pbuf[float32]] bufs) -> $handle[Result[void, BinaryStoreError]];
    # ONNX & TFLite binary FlatBuffer codecs
    $static $method: "write_onnx_protobuf"(str path, const &$buf[u8] graph_bytes, u32 opset <- 18u) -> $handle[Result[void, BinaryStoreError]];
    $static $method: "write_tflite_flatbuffer"(str path, const &$buf[u8] tflite_bytes) -> $handle[Result[void, BinaryStoreError]];
}

$cls: ($name <- "TfRecordWriter") {
    $static $method: "open"(str path, TFRecordCompression compression <- TFRecordCompression::None) -> $handle[Result[TfRecordWriter, BinaryStoreError]];
    $method: "write_record"(const &$buf[u8] serialized_example) -> Result[void, BinaryStoreError];      # COMPUTE: framing + masked CRC32C into the write buffer
    $method: "flush"() -> $handle[Result[void, BinaryStoreError]];
    $method: "close"() -> $handle[Result[void, BinaryStoreError]];
}

$cls: ($name <- "TfRecordReader") {
    $static $method: "open"(str path, TFRecordCompression compression <- TFRecordCompression::None) -> $handle[Result[TfRecordReader, BinaryStoreError]];
    $method: "next_record"() -> $handle[Result[Option[Vec[uint8]], BinaryStoreError]];
}
```

`SqliteStmt`, `SqliteTxGuard`, `Hdf5Group`, `Hdf5AttrValue`, `StructValue`, `Hdf5OpenOptions`, `Hdf5DatasetSpec`, `BinWriter`, `SafeTensorWriteItem` and `VramTensorHandle` were referenced but undeclared in the earlier draft; they are declared here. Old docs used `SqliteValue` as the struct value type; `StructValue` replaces it (no semantic overlap with SQL values).

---

# 4. FORMAL STATE MACHINE: SAFETENSORS VRAM MMAP PIPELINE (`safetensors_vram_mmap_fsm`)

- **Strict Invariant**: Every individual state MUST strictly be defined as an individual `$struct: $state_*`.

```vetra
$struct: $state_st_hdr_len_read    { $id: 0; $name: "ST_8BYTE_HEADER_LEN_READ"; $hdr_bytes: uint64; }
$struct: $state_st_bounds_verified { $id: 1; $name: "ST_OFFSETS_NO_OVERFLOW_OK"; }
$struct: $state_st_bounds_rejected { $id: 2; $name: "ST_MALFORMED_OFFSET_ABORT"; }
$struct: $state_st_mmap_pinned     { $id: 3; $name: "ST_VMEM_MMAP_ACTIVE"; }
$struct: $state_st_gpu_dma_ready   { $id: 4; $name: "ST_TIER1_VRAM_RESIDENT"; }
$struct: $state_st_gpudirect_nvme_p2p {
    $id: 5;
    $name: "ST_NVME_TO_VRAM_P2P_DMA_COMPLETE";
    $bandwidth_gbps: float32;
}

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
    $transition: ($from <- &$state_st_mmap_pinned, $to <- &$state_st_gpudirect_nvme_p2p, $guard <- (gds_path_selected == true)) {
        $current_state <- &$state_st_gpudirect_nvme_p2p;
    }
    $transition: ($from <- &$state_st_gpudirect_nvme_p2p, $to <- &$state_st_gpu_dma_ready, $guard <- (p2p_dma_done == true)) {
        $current_state <- &$state_st_gpu_dma_ready;
    }
}
```

`$state_st_gpudirect_nvme_p2p` is the GDS branch of the loader (section 8); the host-bounce branch goes straight from `$state_st_mmap_pinned` to `$state_st_gpu_dma_ready`.

---

# 5. SQLITE DETAILS: OPEN FLAGS, PRAGMAS, WAL, CHECKPOINTS, LIMITS, EXTENSIONS

SQLite semantics are those of SQLite 3.45+ file format 4 (page size 512..65536, default 4096); the engine is the Vetra database engine ([`database-engine.md`](../../engines/database-engine.md) section 15, SQLite-compatible file format) so a `.sqlite3` file is interchangeable with the reference library.

| Surface | Vetra mapping | Notes |
| :--- | :--- | :--- |
| `sqlite3_open_v2` flags | `SqliteOpenOptions` | `READONLY`, `READWRITE`, `CREATE`, `URI`, `NOMUTEX`/`FULLMUTEX` (always "serialized per connection lane"), `SHAREDCACHE`, `NOFOLLOW` |
| `sqlite3_prepare_v3`, `bind_*`, `step`, `column_*`, `reset`, `finalize` | `prepare`, `execute*`, `fetch*` | binding is positional (`?`, `?NNN`) or named (`:n`, `@n`, `$n`); `PERSISTENT` flag implied by the statement cache |
| `sqlite3_busy_timeout` / `busy_handler` | `timeout_sec`; `SqliteBusy` after expiry | the wait is a **parked routine** (async), not a spin; SQLITE_BUSY_SNAPSHOT upgrades in WAL read->write transitions surface as `SqliteBusy` and the transaction must retry |
| `sqlite3_wal_checkpoint_v2` | `checkpoint(mode)` | `Passive` (never blocks), `Full` (waits for readers), `Restart`, `Truncate` (resets WAL file to 0 bytes); `wal_autocheckpoint` default 1000 pages |
| Online backup API | `backup(target, pages_per_step)` | yields between steps; source writes during backup restart the copy unless the same connection writes |
| Incremental blob I/O | `blobopen` / `SqliteBlob` | fixed size; write requires write handle |
| `sqlite3_serialize/deserialize` | `serialize` / `deserialize` | in-memory image; `deserialize` result is read-only unless `RESIZEABLE` |
| Session extension (changesets) | `Session`, `Changeset`, `apply_changeset` (see below) | |
| FTS5, R*Tree, JSON1, math functions, window functions | built in | `fts5(content=...)`, `rtree`, `json_*`, `->`/`->>` operators |
| `sqlite3_limit` categories | `getlimit`/`setlimit` | `SQLITE_LIMIT_LENGTH` (1e9), `SQL_LENGTH` (1e6), `COLUMN` (2000), `EXPR_DEPTH` (1000), `COMPOUND_SELECT` (500), `VDBE_OP` (250 000 000), `FUNCTION_ARG` (127), `ATTACHED` (10), `LIKE_PATTERN_LENGTH` (50 000), `VARIABLE_NUMBER` (32 766), `TRIGGER_DEPTH` (1000), `WORKER_THREADS` (0) |
| Authorizer / progress / trace | `set_authorizer`, `set_progress_handler`, `set_trace_callback` | callbacks run on the DB lane inside the statement; a callback that blocks stalls only that connection; trace events carry the expanded SQL (redacted bind values unless `trace_binds`) |
| Run-time loadable extensions | `enable_load_extension`/`load_extension` | disabled by default and **refused** when `defensive == true` unless the extension path is in the signed-extension allowlist of the `$std::security` policy |
| `sqlite3_db_config` | `SqliteOpenOptions` + `pragma` | `DEFENSIVE`, `ENABLE_FKEY`, `ENABLE_TRIGGER`, `DQS_DML/DDL` (off: double-quoted string literals are identifiers), `TRUSTED_SCHEMA` (off) |

```vetra
$struct: SqliteSession { $field: uint64 id; }

$impl: SqliteFile {
    $fn:"session_new"(str schema <- "main") -> Result[SqliteSession, BinaryStoreError];
    $fn:"session_attach"(&SqliteSession s, Option[str] table) -> Result[void, BinaryStoreError];       # None = all tables
    $fn:"session_changeset"(&SqliteSession s) -> $handle[Result[Vec[uint8], BinaryStoreError]];
    $fn:"apply_changeset"(const &[uint8] changeset, Option[Fn(str) -> bool] table_filter, Fn(int32, str) -> int32 conflict) -> $handle[Result[void, BinaryStoreError]];
    $fn:"optimize"() -> $handle[Result[void, BinaryStoreError]];                                           # PRAGMA optimize (analysis_limit 1000)
    $fn:"integrity_check"(bool quick) -> $handle[Result[Vec[String], BinaryStoreError]];                 # ["ok"] when sound; each line is a problem otherwise
    $fn:"foreign_key_check"() -> $handle[Result[Vec[SqliteRow], BinaryStoreError]];
    $fn:"vacuum_into"(str path) -> $handle[Result[void, BinaryStoreError]];                              # VACUUM INTO: consistent compacted copy, no exclusive lock on source
}
```

**Pragma defaults chosen by Vetra** (all overridable via `SqliteOpenOptions`/`pragma`): `journal_mode = WAL` (file DBs), `synchronous = FULL` (WAL: fsync at each commit; `NORMAL` loses at most the last transactions on power loss, never corrupts), `foreign_keys = ON`, `busy_timeout = 5000`, `wal_autocheckpoint = 1000`, `cache_size = -65536` (64 MiB tier-2 pages), `mmap_size = 0` (mmap off by default; set up to 2^30 for read-mostly DBs), `temp_store = FILE`, `secure_delete = FAST`, `trusted_schema = OFF`, `cell_size_check = ON` in defensive mode. `PRAGMA application_id` and `user_version` are exposed through `pragma("user_version", ...)` (schema migration counters).

**Transactions.** `begin_tx(Deferred)` takes locks lazily; `Immediate` takes the write lock at BEGIN (use for read-modify-write to avoid `SQLITE_BUSY_SNAPSHOT`); `Exclusive` additionally blocks readers in rollback-journal mode (identical to Immediate in WAL). `SqliteTxGuard` rolls back on `$drop`. `isolation_level <- None` or `autocommit <- true` makes each statement its own transaction. `executemany` runs inside one implicit transaction, binds the prepared statement repeatedly and returns the total `rowcount`. All write transactions on one database are serialized by the single writer lock; writers do not block WAL readers, and readers see the last commit before their snapshot started (snapshot isolation); the DB lane yields (parks) while waiting.

**Durability model (the SYNC-GATE).** In `Full`/`Strict`, `commit()` appends the WAL frames, writes the commit frame, then issues one `fdatasync`-class barrier; `Strict` (EXTRA) additionally syncs the WAL directory entry on creation. That barrier is the **only** synchronous gate of the SQLite API; the wait for it is expressed as a parked routine on the commit `$handle`, so the calling lane never spins.

**SQL error mapping (Python `sqlite3` exceptions and C result codes -> `BinaryStoreError`):**

| Python exception / SQLite code | `BinaryStoreError` |
| :--- | :--- |
| `OperationalError` `SQLITE_BUSY`, `SQLITE_LOCKED`, `database is locked` | `SqliteBusy` |
| `IntegrityError` (`SQLITE_CONSTRAINT_*`: UNIQUE, PRIMARY KEY, FOREIGN KEY, CHECK, NOT NULL) | `SqliteConstraint` |
| `DatabaseError` `SQLITE_CORRUPT`, `SQLITE_NOTADB` | `SqliteCorrupt` |
| `ProgrammingError` (syntax error, no such table/column, wrong binding count), `InterfaceError`, `SQLITE_MISUSE` | `SqliteMisuse` |
| `OperationalError` `SQLITE_READONLY` (read-only DB/WAL, `query_only`) | `SqliteReadOnly` |
| `OperationalError` `SQLITE_INTERRUPT` | `SqliteInterrupted` |
| `OperationalError` `SQLITE_FULL` / `SQLITE_IOERR_WRITE` ENOSPC | `SqliteFull` |
| `DataError`, `NotSupportedError`, `InternalError` | `SqliteMisuse` with the Python class in `message` |
| `Warning` (e.g. "You can only execute one statement at a time") | `SqliteMisuse` |

---

# 6. HDF5 DETAILS: FILE FORMAT, DATATYPES, FILTERS, LINKS, SWMR, VDS

**File format.** Superblock (versions 0-3; Vetra writes v2 by default, v3 when SWMR is requested), object headers v2 with checksums, link storage (compact in object header / dense via fractal heap + v2 B-tree), chunk index per dataset (`SingleChunk`, `Implicit`, `FixedArray`, `ExtensibleArray`, `BTreeV2`, and legacy `BTreeV1` read-only), local/global heaps for strings and variable-length data, free-space manager. All offsets/lengths are 8 bytes (`O=8, L=8`) on write; 4/8 accepted on read. Every metadata checksum (Jenkins lookup3) is verified; a mismatch is `Hdf5Corrupt`.

**Datatypes.**

| HDF5 class | Vetra mapping | Notes |
| :--- | :--- | :--- |
| Integer (8/16/32/64, signed/unsigned, LE/BE) | `TensorDType::I8..U64` | big-endian data is byte-swapped on read (`read_raw` keeps file order and reports it) |
| Float (16 `F16`, 32, 64; BE/LE) | `F16`, `F32`, `F64`; `BF16` stored as opaque 2-byte with attribute `bfloat16=1` | |
| String fixed-length / variable-length (UTF-8, ASCII) | `Hdf5AttrValue::Text`, `Vec[String]` | vlen strings live in the global heap |
| Compound, Array, Enum, Opaque, Bitfield, Reference (object/region), Time (read) | `Hdf5CompoundType` descriptors via `create_dataset_with` | compound members map to a `$struct` layout declared in the `Hdf5DatasetSpec` |
| Variable-length sequences | `Vec[Vec[T]]` reader | |

```vetra
$struct: Hdf5OpenOptions {
    $field: String mode;                       # "r", "r+", "w", "w-", "a"
    $field: bool swmr;                         # single-writer/multiple-reader
    $field: String driver;                        # "sec2" (default), "core" (in-memory, optional backing file), "family", "mpio" (parallel), "ros3" (read-only S3 via $std::net)
    $field: (uint32, uint32) libver;           # (earliest, latest) format bounds, e.g. (0, 3) = latest
    $field: usize rdcc_nbytes;                 # raw chunk cache size, default 1 MiB per dataset; Vetra default 64 MiB shared in $tier2_dram
    $field: usize rdcc_nslots;                 # default 521 (prime)
    $field: float64 rdcc_w0;                   # preemption policy, default 0.75
    $field: bool durable_flush;                # flush() ends with the strict durability fence (SYNC-GATE)
    $field: bool track_times;                  # false by default: deterministic files (no creation timestamps)
}

$struct: Hdf5DatasetSpec {
    $field: Vec[usize] shape;
    $field: Vec[Option[usize]] maxshape;       # None entry = unlimited
    $field: TensorDType dtype;
    $field: Option[Vec[usize]] chunks;         # required with compression/maxshape; default auto-chunk targeting 1 MiB
    $field: Vec[Hdf5Filter] filters;           # ordered pipeline
    $field: Option[Vec[uint8]] fillvalue;
    $field: bool track_times;
    $field: Option[(str, uint64, uint64)] external;   # (file, offset, size): data stored outside the HDF5 file
}

$struct: Hdf5CompoundType { $field: Vec[(String, TensorDType, usize)] members; $field: usize total_size; }       # (name, member dtype, byte offset)
$struct: Hdf5VirtualMapping { $field: String source_file; $field: String source_dataset; $field: Vec[Range[usize]] source_selection; $field: Vec[Range[usize]] virtual_selection; }

$enum: Hdf5Filter { Shuffle, Fletcher32, Deflate(uint8), Lzf, Zstd(int32), Szip(uint32, uint32), ScaleOffset(uint32), NBit, Blosc2(str, uint8) }
```

**Filters.** Built-in: `Shuffle` (byte transposition, run before compression), `Fletcher32` (checksum), `Deflate(level 0..9)` (id 1), `Szip`, `ScaleOffset`, `NBit`, `Lzf` (id 32000, h5py), `Zstd` (id 32015), `Blosc2` (id 32026). Reading a dataset that needs an unavailable filter returns `Hdf5FeatureUnsupported` naming the filter id (HDF5 dynamic plugin loading is **not** supported: plugins execute native code). Chunk rules: chunk byte size `<= 4 GiB - 1`, rank `<= 32`, chunk dims `<=` shape unless `maxshape` unlimited; rejecting `chunk_elems * dtype_size` overflow (checked multiply) is part of the malformed-file guard.

**Links and groups.** Hard, soft (path string, resolved at access), external (file + path; resolved relative to the linking file's directory, never outside it unless `allow_external_paths <- true`: closes the traversal class of CVEs), and user-defined (not supported). Group traversal `visit` is depth-first with cycle detection through object addresses (hard-link loops terminate).

**SWMR.** `swmr = true` on a v3-superblock file: one writer appends/flushes in an order that keeps the file consistent for concurrent readers; the writer cannot create new groups/datasets/attributes after `swmr_mode(true)`; readers poll via `refresh()`. Only chunked, fixed-rank datasets with `FixedArray`/`ExtensibleArray`/`BTreeV2` index may grow.

**Virtual datasets.** `Hdf5DatasetSpec` gains `virtual_sources: Vec[Hdf5VirtualMapping]` (source file, source dataset, source/destination hyperslab selections; missing sources read as `fillvalue`); implemented as read-only composition at read time with each source read through the same guards.

**Malformed-file guard (applies to every HDF5 read).** Header/heap/B-tree node addresses must be `< file length` and 8-aligned; the object-header chain depth `<= 64`; message counts `<= 65 535` per header; dataspace rank `<= 32`; total elements checked with 128-bit arithmetic; allocation requests are capped by `min(remaining_file_bytes * 8, 2 GiB)` unless the dataset is chunked with an explicit filter pipeline whose declared uncompressed chunk size is within the cap; decompression output is capped at the declared chunk size (no bomb). Violations are `Hdf5Corrupt` or `BoundsExceeded`.

---

# 7. BINARY FORMATS REFERENCE

## 7.1 NumPy `.npy` / `.npz`

| Field | Rule |
| :--- | :--- |
| Magic | `\x93NUMPY` then version bytes `major minor` |
| Header length | v1.0: `u16` little-endian (header <= 65 535 B, `latin1`); v2.0: `u32` LE (`latin1`); v3.0: `u32` LE with UTF-8 header |
| Header dict | ASCII/UTF-8 Python literal: `{'descr': '<f8', 'fortran_order': False, 'shape': (3, 4), }`; terminated by `\n`, space-padded so that `len(magic)+2+lenfield+header` is a multiple of 64 (NumPy >= 1.? writes 64; the reader accepts 16, 32, 64 and any alignment) |
| `descr` | `<`/`>`/`|`/`=` byte order + kind (`b` bool, `i` int, `u` uint, `f` float, `c` complex, `m` timedelta, `M` datetime, `S` bytes, `U` UCS-4, `V` void/structured, `O` object) + itemsize; structured arrays are a list of `(name, descr)` tuples |
| Data | raw, C-order (or Fortran-order when `fortran_order` is true), `prod(shape) * itemsize` bytes, no padding between rows |
| `.npz` | a ZIP (see [`std-file-archive-bundle-library.md`](std-file-archive-bundle-library.md)) of `<name>.npy`; `savez` stores (ZIP_STORED) and `savez_compressed` deflates; ZIP64 is used above 4 GiB |

The reader's header parser is a **non-evaluating** literal parser (dict of three keys; tuples of integers; strings), never Python `eval`; unknown keys, nested expressions, duplicated keys, `shape` products overflowing `u64`, a data region shorter than declared, or `descr` kind `O` fail (`NpyHeaderInvalid` / `UnsafeObjectRejected`). The writer chooses version 1.0 when the header fits, else 2.0, and 3.0 only for non-latin1 field names.

Exact bytes for `np.save` of `np.array([1.0, 2.0])` (float64, shape `(2,)`): `93 4E 55 4D 50 59 01 00 76 00` followed by 118 header bytes (`{'descr': '<f8', 'fortran_order': False, 'shape': (2,), }`, space padding, `0A`), total header 128 bytes, then 16 data bytes.

## 7.2 Safetensors

See section 2 for validation. Example file for one tensor `x` (F32, shape `[2]`): header JSON `{"x":{"dtype":"F32","shape":[2],"data_offsets":[0,8]}}` (54 bytes), so the file is `36 00 00 00 00 00 00 00` + that JSON + 8 data bytes (62 + 8 = 70 bytes total). Writers sort tensors by decreasing dtype alignment then name so that every tensor start is aligned to its element size when the header is padded to 8 bytes.

## 7.3 TFRecord

Record layout (all integers little-endian): `u64 length | u32 masked_crc32c(length bytes) | data[length] | u32 masked_crc32c(data)`. `masked_crc32c(x) = ((crc >> 15) | (crc << 17)) + 0xa282ead8` modulo `2^32`, with `crc` the Castagnoli CRC-32C (polynomial `0x1EDC6F41` reflected) of `x`. Check value: `crc32c("123456789") = 0xE3069283`, whose masked value is `0xC78AB0E5`. GZIP/ZLIB compression wraps the whole stream. `length` over 2^31 or a short read at the tail returns `TfRecordCrcMismatch` (tail) or `BoundsExceeded` (length).

## 7.4 `struct` format characters

Byte order/alignment prefix: `@` native size + native alignment (default), `=` native order standard sizes no padding, `<` little-endian, `>` big-endian, `!` network (big). Codes (standard size in bytes): `x` pad byte (1), `c` char (1), `b`/`B` int8/uint8 (1), `?` bool (1), `h`/`H` (2), `i`/`I`/`l`/`L` (4; `l`/`L` are 8 in native `@` mode on LP64), `q`/`Q` (8), `n`/`N` ssize_t/size_t (native only), `e` binary16 (2), `f` float32 (4), `d` float64 (8), `s` bytes of fixed count (count prefix), `p` Pascal string, `P` pointer (native). Repeat counts `10s`, `3H` allowed. `calcsize` and `pack` verify the arithmetic with checked integers; `StructFormatInvalid` for unknown codes, a count with no code, or `n/N/P` without the native prefix.

## 7.5 Variable-length integers

LEB128 unsigned (`7` data bits per byte, continuation bit `0x80`, at most 10 bytes for `u64`; a 10th byte `> 1` or non-minimal trailing zero groups when `canonical <- true` is `StructFormatInvalid`), zigzag for signed (`(n << 1) ^ (n >> 63)`).

---

# 8. GPUDIRECT STORAGE (`GDS` / `cuFile`) TENSOR LOADER & END-TO-END WORKED EXAMPLES

```vetra
$enum: GdsMode : uint8 { Auto = 0, Required = 1, Disabled = 2 }

# vmem tier placement: $tier1_vram (decorator form removed; not defined by conventions, R2-D5-02)
$async $fn: "load_safetensors_to_vram_pipeline"(str model_path, str tensor_name, uint32 gpu_id, GdsMode gds) -> Result[VramTensorHandle, BinaryStoreError] {
    $pl: (serial, SIME) {
        $stage: "verify_disjoint_8byte_aligned_header" {
            # Audit JSON header offsets for zero overlap and strict file bounds
        }
        $stage: "p2p_nvme_to_vram_dma_transfer" {
            # Map tensor slice directly into $tier1_vram without host bounce buffer
        }
    }
    $var: SafeTensorsFile st <- SafeTensorsFile::open_mmap_checked(model_path).await?;
    $ret st.dma_load_to_gpu_vram(tensor_name, gpu_id).await;
}
```

GDS rules: the file must be opened `O_DIRECT`; both file offset and length are 4 KiB aligned for the DMA (the loader reads the aligned superset and trims); registration of the device buffer (`cuFileBufRegister`-class) is done once per tensor arena; with `GdsMode::Auto` an unavailable GDS stack (no `nvidia-fs`, unsupported filesystem, IOMMU enabled, CXL/NVMe topology that blocks P2P) transparently falls back to a pinned `$tier2_dram` bounce buffer with double buffering (`2 x 16 MiB`) and the same async API; `GdsMode::Required` returns `GdsUnavailable` instead. The final page-table/IOMMU map of the destination range is the only gate in the path; the host never touches tensor bytes on the GDS branch. Design throughput: one PCIe 5.0 x4 NVMe at about 12 GB/s, 4-way striped about 40 GB/s into HBM.

```vetra
$async $fn: "save_and_reload_tensors"(str path) -> Result[void, BinaryStoreError] {
    $var: Vec[uint8] a <- [0u8, 0u8, 128u8, 63u8, 0u8, 0u8, 0u8, 64u8];            # f32 1.0 and 2.0, little-endian
    $var: SafeTensorWriteItem item <- SafeTensorWriteItem { name: "x", dtype: TensorDType::F32, shape: [2usize], raw_bytes: &a };
    SafeTensorsFile::save_tensors(path, &[item], Some({"format": "vt"})).await?;
    $var: SafeTensorsFile st <- SafeTensorsFile::open_mmap_checked(path).await?;
    assert_eq(st.tensor_meta("x").unwrap().data_offset_end, 8u64);
    $ret Ok(());
}

$async $fn: "upsert_counter"(&SqliteFile db, str key) -> Result[int64, BinaryStoreError] {
    $var: SqliteTxGuard tx <- db.begin_tx(SqliteTxMode::Immediate).await?;
    $var: SqliteCursor cur <- db.execute("INSERT INTO kv(k, v) VALUES(?1, 1) ON CONFLICT(k) DO UPDATE SET v = v + 1 RETURNING v;", [SqliteValue::Text(key)]).await?;
    $var: Option[SqliteRow] row <- cur.fetchone().await?;
    tx.commit().await?;                                                            # durability fence (SYNC-GATE) only here when durability >= Full
    $match row.unwrap().get_index(0usize) { Some(SqliteValue::Integer(n)) => { $ret Ok(*n); } _ => { $ret Err(BinaryStoreError::SqliteMisuse); } }
}

$fn: "entry_sqlite_safetensors_worked_example"() -> i32 {
    $ret 0;
}
```

---

# 9. ERRORS (`BinaryStoreError`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `BinaryStoreError` -> `@error_band("E8720..E8739")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E8720..E8739")
$enum: BinaryStoreError : u16 {
    SqliteBusy           = 8720,   # ERR_BINARY_STORE_SQLITE_BUSY: SQLITE_BUSY / database locked past busy_timeout
    SqliteConstraint     = 8721,   # ERR_BINARY_STORE_SQLITE_CONSTRAINT: UNIQUE / FOREIGN KEY / CHECK constraint violation
    SqliteCorrupt        = 8722,   # ERR_BINARY_STORE_SQLITE_CORRUPT: Malformed B-tree page or WAL checksum mismatch
    Hdf5GroupNotFound    = 8723,   # ERR_BINARY_STORE_HDF5_GROUP_NOT_FOUND: Dataset or group path missing in HDF5 file
    SafeTensorOverlap    = 8724,   # ERR_BINARY_STORE_SAFE_TENSOR_OVERLAP: Overlapping or out-of-bounds tensor byte offsets
    NpyHeaderInvalid     = 8725,   # ERR_BINARY_STORE_NPY_HEADER_INVALID: Invalid NumPy magic/descr or Fortran-order mismatch
    TfRecordCrcMismatch  = 8726,   # ERR_BINARY_STORE_TF_RECORD_CRC_MISMATCH: Masked CRC32C check failed on TFRecord length or payload
    SqliteMisuse         = 8727,   # ERR_BINARY_STORE_SQLITE_MISUSE: SQL syntax error, no such table/column, wrong binding count, API misuse
    SqliteReadOnly       = 8728,   # ERR_BINARY_STORE_SQLITE_READ_ONLY: write to read-only database / query_only
    SqliteInterrupted    = 8729,   # ERR_BINARY_STORE_SQLITE_INTERRUPTED: interrupt() or progress-handler abort
    SqliteFull           = 8730,   # ERR_BINARY_STORE_SQLITE_FULL: database or disk full
    Hdf5Corrupt          = 8731,   # ERR_BINARY_STORE_HDF5_CORRUPT: bad checksum, address out of range, impossible rank/size
    Hdf5FeatureUnsupported = 8732, # ERR_BINARY_STORE_HDF5_FEATURE_UNSUPPORTED: missing filter id, user-defined link, plugin-only feature
    SafeTensorHeaderInvalid = 8733, # ERR_BINARY_STORE_SAFE_TENSOR_HEADER_INVALID: header length/JSON/dtype/shape/offset-arithmetic invalid
    UnsafeObjectRejected = 8734,   # ERR_BINARY_STORE_UNSAFE_OBJECT_REJECTED: pickle global outside allowlist, npy object dtype
    StructFormatInvalid  = 8735,   # ERR_BINARY_STORE_STRUCT_FORMAT_INVALID: bad struct format / varint / short buffer
    DbmCorrupt           = 8736,   # ERR_BINARY_STORE_DBM_CORRUPT: dbm/shelve file damaged or backend mismatch
    BoundsExceeded       = 8737,   # ERR_BINARY_STORE_BOUNDS_EXCEEDED: slice/hyperslab/mmap range outside the data, or oversized length field
    GdsUnavailable       = 8738,   # ERR_BINARY_STORE_GDS_UNAVAILABLE: GdsMode::Required without a GPUDirect path
    Cancelled            = 8739    # ERR_BINARY_STORE_CANCELLED: async handle dropped; temp file removed, transaction rolled back
}
```

File-system failures (`ENOENT`, `EACCES`, `EIO`, ...) are `FsErrorKind` values of [`std-fs-library.md`](../core/std-fs-library.md) carried in the error value via `$cause`; GPU runtime failures keep their own codes in the accelerator band and are chained the same way. The earlier undefined `FileFormatError`, `SystemError`, `IoFailure`, `OutOfRange` are replaced by `BinaryStoreError`.

---

# 10. OWNERSHIP, THREAD-SAFETY, COMPLEXITY & EDGE CASES

| Type / Class | Ownership & Memory | Thread-Safety | Complexity | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `SqliteFile` / `SqliteCursor` | Owns `sqlite3*` connection + WAL handle; checkpoints & closes on `$drop` | Serialized per connection (DB lane); `SqliteCursor` borrows `&mut SqliteFile`; many connections may read concurrently in WAL | Index lookup O(log N); WAL append O(pages) | Prepared statements cached in LRU (`cached_statements`) |
| `SafeTensorsFile` / `NpyFile` | `mmap`-backed zero-copy view into `$vmem.$tier2_dram` / `$tier1_vram` | `Send + Sync` (read-only) | Header parse O(tensors); slice O(1) | Never allocates host copy on GPUDirect DMA; the mapping outlives all views (`$ref(&$vmem)` is tied to the file lifetime) |
| `Hdf5File` / `Hdf5Dataset` | Owns HDF5 file handle & chunk cache | Internal lock; one writer, many readers with SWMR | Hyperslab read O(chunks) | Supports deflate/shuffle/fletcher32/lzf/zstd chunked datasets |
| `DbmDatabase` / `ShelfStore` | Owns key-value file handle; flushes on `$drop` | mutating operations for writes | O(1) hash / O(log N) B-tree | Supports `ndbm`, `gdbm`, `sqlite3` backends |
| `StructCodec` / `BinReader` / `BinWriter` | Owns only format/offset state | mutating operations | O(bytes) | compile once, reuse |
| `TfRecordReader`/`Writer` | Owns file + CRC state | mutating operations | O(bytes), CRC32C at ~10-20 GB/s (SSE4.2 `crc32` / ARMv8 CRC) | |

| Case | Required Behavior |
| :--- | :--- |
| `SqliteFile::open_wal` concurrent readers + 1 writer | Readers never block writers; `PRAGMA busy_timeout` retries (parked) before returning `SqliteBusy` |
| `SafeTensorsFile` header > 100 MB or overlapping/gapped offsets | Rejected before `mmap` slice access (`$state_st_bounds_rejected`) with `SafeTensorHeaderInvalid`/`SafeTensorOverlap` |
| `PickleCodec` on untrusted `.pkl` | Runs non-executing opcode allowlist; `GLOBAL`/`REDUCE`/`STACK_GLOBAL`/`INST`/`OBJ` outside allowlist rejected (`UnsafeObjectRejected`) |
| `TfRecordReader` truncated tail or bad CRC32C | Returns `Err(TfRecordCrcMismatch)` immediately |
| File replaced/truncated while mapped | `view_slice` revalidates the mapping length; SIGBUS-class faults are converted to `BoundsExceeded` (guard pages + `$intr` fault handler), never a crash |
| `.npy` with `fortran_order = true` | exposed as-is (`fortran_order()` true); `data()` returns the raw buffer; consumers needing C order transpose through [`std-matrix-tensor-library.md`](../math/std-matrix-tensor-library.md) |
| Big-endian `.npy`/HDF5 data on little-endian host | `data()` is raw; typed accessors byte-swap into a copy; `view_slice` of a non-native-endian tensor fails with `NpyHeaderInvalid` only when the caller demanded a zero-copy typed view (`view_slice` is the zero-copy path) |
| SQLite statement longer than `SQL_LENGTH` limit | `SqliteMisuse` |
| `SqliteFile` used from two routines at once | calls queue on the DB lane in FIFO order; a long-running `fetchall` blocks other callers' statements (use separate connections for parallelism) |
| `executemany` with an iterator that fails mid-way | whole implicit transaction rolled back; no partial rows |
| HDF5 dataset resize beyond `maxshape` | `BoundsExceeded` |
| HDF5 file opened `w` that exists | truncated; `w-` fails with `FsErrorKind::AlreadyExists` chained |
| Cancelled save (`save_tensors`, `NpzFile::savez`) | `Cancelled`; `.tmp` removed; destination untouched |
| Atomicity of `save_tensors` | write to `<path>.tmp-<rand>`, optional `fdatasync` (durable gate), rename; readers never observe a partial file |
| Tensor name not found | `tensor_meta` returns `None`; `view_slice`/`view_rows`/`dma_load_to_gpu_vram` return `BoundsExceeded`; malformed files never reach this point (rejected at open) |

---

# 11. CROSS-LANGUAGE MAPPING, TESTS & BENCHMARKS

| Concept | Vetra (`$std::$file::sqlite`, `hdf5`, `binary`) | C (`sqlite3` / `libhdf5`) | C++ (`SQLiteCpp` / `HighFive`) | Python (`sqlite3` / `h5py` / `dbm` / `struct`) | Rust (`rusqlite` / `hdf5` / `safetensors`) | Java (`sqlite-jdbc` / `JHDF5`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| SQLite connection | `SqliteFile`, `SqliteOpenOptions` | `sqlite3_open_v2` | `SQLite::Database` | `sqlite3.connect` | `rusqlite::Connection::open_with_flags` | `DriverManager.getConnection("jdbc:sqlite:...")` |
| Statements / cursor | `SqliteCursor`, `SqliteStmt` | `sqlite3_stmt` | `SQLite::Statement` | `Cursor` | `Statement`/`Rows` | `PreparedStatement`/`ResultSet` |
| UDF / aggregate / collation | `create_function`, `create_aggregate`, `create_collation` | `sqlite3_create_function_v2` | `SQLite::Database::createFunction` | `Connection.create_function` | `create_scalar_function` | `Function.create` |
| Backup / serialize | `backup`, `serialize` | `sqlite3_backup_*`, `sqlite3_serialize` | n/a | `Connection.backup`, `.serialize` | `backup::Backup` | `Backup` |
| WAL / checkpoint | `checkpoint`, `SqliteJournalMode::Wal` | `sqlite3_wal_checkpoint_v2` | `exec("PRAGMA ...")` | `PRAGMA` | `pragma_update` | `PRAGMA` |
| HDF5 | `Hdf5File`, `Hdf5Dataset` | `H5Fopen`, `H5Dread` | `HighFive::File` | `h5py.File` | `hdf5::File` | `H5File` |
| Safetensors / NPY | `SafeTensorsFile`, `NpyFile` | `safetensors.h` | `cnpy` | `safetensors`, `numpy.load` | `safetensors`, `ndarray_npy` | `nd4j` |
| DBM / Struct | `DbmDatabase`, `StructCodec` | `gdbm_open` | `struct` | `dbm`, `shelve`, `struct` | `byteorder`, `bytemuck` | `ByteBuffer` |
| TFRecord | `TfRecordWriter/Reader` | `tensorflow::io::RecordWriter` | same | `tf.io.TFRecordWriter` | `tfrecord` crate | `TFRecordWriter` (tensorflow-java) |
| Not provided | N-A: HDF5 dynamic filter plugins and user-defined links (native code in data files), `h5py` low-level `h5py.h5*` identifier API, SQLite loadable extensions in defensive mode, `sqlite3_snapshot`, pysqlite `adapt()`/`PrepareProtocol` quirks beyond `SqlitePrepareProtocol`, `.npy` object-dtype and `np.load(allow_pickle=True)`, NumPy `memmap` write mode into a shared file without `Hdf5`/atomic save | | | | | |

```vetra
$test: "sqlite_wal_transaction_and_safetensors_bounds" {
    $var: SqliteFile db <- SqliteFile::open_memory().await?;
    db.execute("CREATE TABLE kv(k TEXT PRIMARY KEY, v INT);", []).await?;
    db.execute("INSERT INTO kv VALUES ('a', 1);", []).await?;
    assert_eq(db.execute("INSERT INTO kv VALUES ('a', 2);", []).await.unwrap_err(), BinaryStoreError::SqliteConstraint);
}

$test: "safetensors_known_layout_and_rejections" {
    # 54-byte header for tensor x: F32[2] at [0,8]; file = LE u64(54) + JSON + 8 data bytes
    $var: Vec[uint8] file <- build_safetensors_fixture(54u64, b"{\"x\":{\"dtype\":\"F32\",\"shape\":[2],\"data_offsets\":[0,8]}}", 8usize);
    assert_eq(file.len(), 70usize);
    $var: SafeTensorsFile st <- SafeTensorsFile::from_bytes(&file)?;
    assert_eq(st.tensor_names(), ["x"]);
    # gap in offsets: data_offsets [0,4] with 8 data bytes present -> not contiguous to end of buffer
    assert_eq(SafeTensorsFile::from_bytes(&gapped_fixture()).unwrap_err(), BinaryStoreError::SafeTensorOverlap);
    # overflowing shape: [2^40, 2^40] F64 -> checked multiply fails
    assert_eq(SafeTensorsFile::from_bytes(&overflow_fixture()).unwrap_err(), BinaryStoreError::SafeTensorHeaderInvalid);
    # header length larger than file
    assert_eq(SafeTensorsFile::from_bytes(&[255u8; 16]).unwrap_err(), BinaryStoreError::SafeTensorHeaderInvalid);
}

$test: "npy_header_bytes" {
    $var: Vec[uint8] f64s <- [0u8, 0u8, 0u8, 0u8, 0u8, 0u8, 240u8, 63u8, 0u8, 0u8, 0u8, 0u8, 0u8, 0u8, 0u8, 64u8];   # 1.0, 2.0 (f64 LE)
    $var: Vec[uint8] bytes <- npy_serialize(TensorDType::F64, &[2usize], &f64s, false)?;
    assert_eq(bytes[0..10], [0x93u8, 0x4Eu8, 0x55u8, 0x4Du8, 0x50u8, 0x59u8, 0x01u8, 0x00u8, 0x76u8, 0x00u8]);
    assert_eq(bytes.len(), 128usize + 16usize);
    assert_eq(NpyFile::from_bytes(&bytes)?.descr(), "<f8");
}

$test: "tfrecord_masked_crc_known_answer" {
    assert_eq(crc32c(b"123456789"), 0xE3069283u32);
    assert_eq(tfrecord_mask_crc(0xE3069283u32), 0xC78AB0E5u32);
}

$test: "struct_roundtrip_and_varint" {
    $var: StructCodec s <- StructCodec::compile("<HIq?3s")?;
    assert_eq(s.size, 2usize + 4usize + 8usize + 1usize + 3usize);                              # '<' = no padding
    $var: Vec[uint8] b <- s.pack(&[StructValue::UInt(7u64), StructValue::UInt(9u64), StructValue::Int(-1I64), StructValue::Bool(true), StructValue::Bytes(b"abc")])?;
    assert_eq(s.unpack(&b)?[2], StructValue::Int(-1I64));
    $var: BinReader r <- BinReader::from_bytes(&[0xE5u8, 0x8Eu8, 0x26u8], Endianness::LittleEndian);
    assert_eq(r.read_varint_u64()?, 624485u64);                                                # LEB128 canonical example
}

$bench: "tfrecord_crc32c_stream_100k_records" {
    $var: TfRecordReader r <- TfRecordReader::open("testdata/train.tfrecord", TFRecordCompression::None).await?;
    $while r.next_record().await?.is_some() {}
}

$bench: "safetensors_open_and_view_7b_model"(iterations: 20, warmup: 2) {
    $measure: [ "open_ms", "first_tensor_view_ns" ];
    $var: SafeTensorsFile st <- SafeTensorsFile::open_mmap_checked("testdata/model-7b.safetensors").await?;
    black_box(st.view_slice("model.embed_tokens.weight")?);
}
```

Fixture helpers named `*_fixture` in the tests are test-local byte builders (not part of the public API). Validation corpora: the official safetensors test vectors and fuzz corpus (malformed headers, overflow shapes), NumPy `test_format.py` fixtures (v1/v2/v3, structured dtypes, `fortran_order`), the SQLite TCL/`sqllogictest` suites and `dbsqlfuzz` seeds (differential: identical results to the reference `sqlite3` for 10^6 random statements), HDF5 test suite files plus the HDF5 CVE fuzz corpus (every file must produce a typed error, never a crash or unbounded allocation), TensorFlow TFRecord vectors, and `$fuzz` targets for `SafeTensorsFile::from_bytes`, `NpyFile::from_bytes`, `StructCodec::compile`, `PickleCodec::loads_restricted` and the HDF5 object-header parser.

---

# 12. `$export` DECLARATIONS (`$export`)

```vetra
$export: {
    $enum:   { TensorDType, Endianness, SqliteValue, SqliteAuthorizerAction, SqliteParseFlag, DbmBackendKind, SqliteDurability,
               SqliteJournalMode, SqliteCheckpointMode, SqliteTxMode, StructValue, Hdf5AttrValue, Hdf5Filter, GdsMode,
               TFRecordCompression, BinaryStoreError },
    $struct: { SafeTensorEntryMeta, SafeTensorWriteItem, VramTensorHandle, SqliteOpenOptions, SqliteSession, Hdf5OpenOptions, Hdf5DatasetSpec, Hdf5CompoundType, Hdf5VirtualMapping,
               $state_st_hdr_len_read, $state_st_bounds_verified, $state_st_bounds_rejected, $state_st_mmap_pinned,
               $state_st_gpu_dma_ready, $state_st_gpudirect_nvme_p2p },
    $obj:    { SafeTensorsFile, NpyFile, NpzFile, SqliteRow, SqliteBlob, SqlitePrepareProtocol, SqliteStmt, SqliteTxGuard, SqliteCursor, SqliteFile,
               DbmDatabase, ShelfStore, Shelf, BsdDbShelf, DbfilenameShelf, Hdf5Dataset, Hdf5Group, Hdf5File, StructCodec, PickleCodec,
               BinReader, BinWriter, ModelCheckpointIo, TfRecordWriter, TfRecordReader },
    $fn:     { sqlite_complete_statement, sqlite_register_adapter, sqlite_register_converter, sqlite_version, crc32c, tfrecord_mask_crc, npy_serialize, dbm_open, dbm_whichdb, shelve_open,
               load_safetensors_to_vram_pipeline },
    $stmac:  { safetensors_vram_mmap_fsm }
}
```

---

# 13. ADDENDUM: Python `sqlite3` PUBLIC NAMES NOT YET LISTED (add-only)

Section 3 already lists `connect`, `Connection`, `Cursor`, `SqliteRow`, `SqliteBlob`, `sqlite_complete_statement`, `sqlite_register_adapter`, `sqlite_register_converter`, `sqlite_version`, `PARSE_DECLTYPES` and the `SQLITE_*` result codes. Errors map to `BinaryStoreError` (section 9).

| Python | Vetra signature | Notes |
| :--- | :--- | :--- |
| `adapt(obj, protocol)` | `sqlite_adapt(&Any obj) -> Result[SqliteValue, BinaryStoreError]` | looks up the registered adapter by type name |
| `PrepareProtocol` | `$struct SqlitePrepareProtocol {}` | marker for adapter protocol |
| `adapters`, `converters` | `sqlite_adapters() -> &[(str, AdapterFn)]`, `sqlite_converters() -> &[(str, ConverterFn)]` | read-only views of registrations |
| `enable_callback_tracebacks(flag)` | `sqlite_set_callback_diagnostics(bool on)` | callbacks report errors through `std-diagnostics` |
| `paramstyle`, `apilevel`, `threadsafety` | `$const SQLITE_PARAMSTYLE: str = "qmark"`, `SQLITE_APILEVEL: str = "2.0"`, `SQLITE_THREADSAFETY: uint8 = 3` | serialized build |
| `sqlite_version_info`, `version_info`, `version` | `sqlite_version() -> (int32, int32, int32)` (exists), `$const SQLITE_BINDING_VERSION: str` | |
| `PARSE_COLNAMES` | `$const SQLITE_PARSE_COLNAMES: uint32` | companion of `PARSE_DECLTYPES` |
| `LEGACY_TRANSACTION_CONTROL` | `$const SQLITE_LEGACY_TRANSACTION_CONTROL: int32 = -1` | `autocommit` attribute values: `true`, `false`, legacy |
| `SQLITE_DBCONFIG_*` constants | `$const SQLITE_DBCONFIG_*: int32` | `Connection.setconfig`/`getconfig` become `set_config(int32 op, bool on)`/`get_config(int32 op) -> bool` |
| `SQLITE_LIMIT_*` constants | `$const SQLITE_LIMIT_*: int32` | `Connection.setlimit`/`getlimit` become `set_limit(int32 cat, int64 v) -> int64`/`get_limit(int32 cat) -> int64` |
| `SQLITE_DENY`, `SQLITE_IGNORE`, authorizer action codes (`SQLITE_CREATE_INDEX` ... `SQLITE_RECURSIVE`) | `$const SQLITE_AUTH_*: int32` | used by `set_authorizer` |
| exception classes `Warning`, `Error`, `InterfaceError`, `DatabaseError`, `DataError`, `OperationalError`, `IntegrityError`, `InternalError`, `ProgrammingError`, `NotSupportedError` | `BinaryStoreErrorKind` values `SqliteWarning`, `SqliteError`, `SqliteInterface`, `SqliteDatabase`, `SqliteData`, `SqliteOperational`, `SqliteIntegrity`, `SqliteInternal`, `SqliteProgramming`, `SqliteNotSupported`; `sqlite_errorcode` and `sqlite_errorname` carried in the detail | |
| `Connection` methods possibly absent from section 3 | verify and add: `blobopen`, `create_window_function`, `create_aggregate`, `create_collation`, `set_progress_handler`, `set_trace_callback`, `interrupt`, `serialize`, `deserialize`, `load_extension` (gated by `enable_load_extension`), `executescript`, `executemany`, `in_transaction`, `isolation_level`, `total_changes`, `row_factory`, `text_factory` | signatures follow the existing `Connection` style |
| `Cursor` attributes | verify and add: `description`, `lastrowid`, `rowcount`, `arraysize`, `fetchone`, `fetchmany`, `fetchall`, `setinputsizes`, `setoutputsize` (no-ops) | |
| `Row` | `SqliteRow` methods `keys`, `get_by_name`, `get_by_index`, `len`, equality and hash by columns | |
| `Blob` | `SqliteBlob` methods `read`, `write`, `seek`, `tell`, `close`, `len`; slice get/set | |
| `Connection.iterdump`, `backup` | existing | |

Decisions: `sqlite3.dump`/`sqlite3.dbapi2` module aliases not exposed; `sqlite3.main` shell out of scope (see `interactive_shell`); deprecated default adapters (date, datetime) are not registered by default (3.12 behaviour), registered via explicit `sqlite_register_adapter`.
Tests added: adapter/converter lookup with `PARSE_DECLTYPES` and `PARSE_COLNAMES`; authorizer deny paths; limit get/set; `serialize`/`deserialize` round trip; each exception kind raised by a crafted statement.

- **See also `.vgr`**: the graph and tree storage format [`std-graphs-vgr-format.md`](../graphs/std-graphs-vgr-format.md) is a binary file (header, section table, typed schema) listed beside the binary and database formats of this library.


## Additional source libraries: scientific storage (add-only mapping rows)

Libraries of the same function that were not yet named in this document. Each maps to the existing public names of this module family; no new module is created.

| Source library | What it does | Vetra equivalent |
| :--- | :--- | :--- |
| `zarr` | chunked n dimensional arrays | sqlite hdf binary module chunked array store |


## Added constant tables (add-only)

Integer constants that were listed as missing names, added as data tables in the module (`$pub $module`, Linux values taken from a CPython 3.14 run on Linux, names as in the source module; names already defined elsewhere in the library tree were skipped).

| Table file | Source module | Constants added |
| :--- | :--- | :--- |
| `file/sqlite_hdf_five_binary/sqlite_result_codes.vtra` | sqlite3 | 171 |

## Value container mapping

The container is the storage value format only (`docs/conventions/unified-value-container-format.md` section 15); external formats keep their bytes and are wrapped. Part `sqlite_hdf_five_binary_container`.

| Value | Container form | Status |
| :--- | :--- | :--- |
| Sqlite, hdf5, npy, safetensors, tfrecord image | byte run plus content hash address | Tier one, `bf_image_*` |
| Rows and datasets | struct and tensor | Remaining: the module has no row or dataset value type to map yet |
