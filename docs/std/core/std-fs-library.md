# FILE SYSTEM & DIRECT NVME STANDARD LIBRARY SPECIFICATION ($std::fs)

- **NOTE**: This specification defines the architecture, kernel-bypass direct NVMe hardware protocols (SPDK), atomic file system operations, and path resolution for `$std::fs`. For format-specific codecs, parsers, writers, and domain engines (CSV/TSV, JSON/JSONL, Excel, Text/Markdown, YAML/TOML/INI, XML/HTML, Parquet/Arrow, PDF/DOCX, Archives, SQLite/HDF5/Safetensors, Media), see the dedicated `$std:$file:*` modules (`std-file-*-library.md`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$std::fs` operates across standard operating system virtual file systems and directly onto bare-metal NVMe SSD storage tiers.

| Sub-Namespace | Description | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$std::fs::file`** | File handles, synchronous and asynchronous read/write, file metadata | `$vmem.$tier5_storage` |
| **`$std::fs::nvme`** | Direct kernel-bypass NVMe submission/completion queue drivers (SPDK) | Direct PCIe BAR / DMA |
| **`$std::fs::path`** | Cross-platform path parsing, canonicalization, directory iteration | `$vmem.$tier2_dram` |
| **`$std::fs::atomic`** | Crash-consistent atomic file swaps, transactional write journals | `$vmem.$tier5_storage` |

---

# 2. KERNEL-BYPASS DIRECT NVME I/O ($std::fs::nvme)

For enterprise high-throughput databases and AI model weight checkpointing, `$std::fs::nvme` bypasses the OS page cache and file system drivers entirely:

```vetra
$struct: NvmeSubmissionQueueEntry {
    u8  op_code;
    u8  flags;
    u16 command_id;
    u32 namespace_id;
    u64 data_pointer_prp1;
    u64 data_pointer_prp2;
    u64 starting_lba;
    u16 block_count;
}

$struct: NvmeCompletionQueueEntry {
    u32 command_specific;
    u32 reserved;
    u16 submission_queue_head;
    u16 submission_queue_id;
    u16 command_id;
    u16 status_field;
}

$class: "NvmeDirectController" {
    $field: u64 pcie_bar_address;
    $field: $buf[u8] admin_sq;
    $field: $buf[u8] admin_cq;

    $fn:"submit_read_blocks"(u32 ns_id, u64 lba, u32 count, &mut $buf[u8] dest) -> u16;
    $fn:"submit_write_blocks"(u32 ns_id, u64 lba, u32 count, &$buf[u8] src) -> u16;
    $fn:"poll_cq"(u16 expected_cid) -> Result[void, u16];
}
```

---

# 3. HIGH-LEVEL FILE & ATOMIC SWAP API ($std::fs::file & $std::fs::atomic)

```vetra
$struct: FileMetadata {
    u64 size_bytes;
    u64 created_timestamp;
    u64 modified_timestamp;
    bool is_directory;
    bool is_readonly;
}

$class: "File" {
    $fn:"open"(string path, string mode) -> Result[File, string];
    $fn:"read"(&mut $buf[u8] buffer) -> Result[u64, string];
    $fn:"write"(&$buf[u8] buffer) -> Result[u64, string];
    $fn:"sync_all"() -> Result[void, string];
    $fn:"close"() -> void;
}

$fn:"atomic_swap"(string temp_file_path, string live_file_path) -> Result[void, string];
```

---

# 4. STATE MACHINE LIFECYCLE MODEL ($stmac)

The hardware NVMe DMA request lifecycle is modeled through `nvme_direct_io_fsm`:
- **Strict Invariant**: Every individual state MUST strictly be defined as an individual `$struct`.

```vetra
# Definition of individual state structs
$struct: $state_nvme_idle {
    $id: 0;
    $name: "NVME_IDLE";
}

$struct: $state_nvme_sq_submitted {
    $id: 1;
    $name: "NVME_SQ_SUBMITTED";
}

$struct: $state_nvme_dma_transfer {
    $id: 2;
    $name: "NVME_DMA_IN_PROGRESS";
}

$struct: $state_nvme_cq_polled {
    $id: 3;
    $name: "NVME_CQ_POLLED";
}

$struct: $state_nvme_completed {
    $id: 4;
    $name: "NVME_TRANSACTION_COMPLETED";
}

$struct: $state_nvme_error {
    $id: 5;
    $name: "NVME_CONTROLLER_ERROR";
}

# State machine declaration
$stmac: ($name <- "nvme_direct_io_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_nvme_idle;

    $transition: ($from <- &$state_nvme_idle, $to <- &$state_nvme_sq_submitted, $guard <- (cmd_posted == true)) {
        $current_state <- &$state_nvme_sq_submitted;
    }

    $transition: ($from <- &$state_nvme_sq_submitted, $to <- &$state_nvme_dma_transfer, $guard <- (doorbell_rung == true)) {
        $current_state <- &$state_nvme_dma_transfer;
    }

    $transition: ($from <- &$state_nvme_dma_transfer, $to <- &$state_nvme_cq_polled, $guard <- (hardware_phase_toggled == true)) {
        $current_state <- &$state_nvme_cq_polled;
    }

    $transition: ($from <- &$state_nvme_cq_polled, $to <- &$state_nvme_completed, $guard <- (status_ok == true)) {
        $current_state <- &$state_nvme_completed;
    }

    $transition: ($from <- &$state_nvme_cq_polled, $to <- &$state_nvme_error, $guard <- (status_ok == false)) {
        $current_state <- &$state_nvme_error;
    }
}
```

---

# 5. PYTHON `pathlib`, `glob`, `shutil`, `tempfile` & FILE LOCKING (`$std::fs::path`, `shutil`, `temp`)

Full parity with Python's `pathlib` (`PurePath`, `PurePosixPath`, `PureWindowsPath`, `Path`), `os.path` / `os.scandir`, `glob` / `fnmatch`, `shutil` (`copy`, `copy2`, `copyfile`, `copytree`, `rmtree`, `move`, `disk_usage`, `which`), `tempfile` (`TemporaryFile`, `NamedTemporaryFile`, `SpooledTemporaryFile`, `TemporaryDirectory`, `mkstemp`, `mkdtemp`), and `fcntl`/`flock` advisory locking:

```vetra
$struct: PathBuf {
    $field: string raw_path;

    $fn:"from_str"(string p) -> PathBuf;
    $fn:"cwd"() -> Result[PathBuf, string];
    $fn:"home"() -> Result[PathBuf, string];
    $fn:"join"(string segment) -> PathBuf;
    $fn:"parts"() -> $list<string>;
    $fn:"parent"() -> Option<PathBuf>;
    $fn:"parents"() -> $list<PathBuf>;
    $fn:"file_name"() -> Option<string>;
    $fn:"stem"() -> Option<string>;
    $fn:"extension"() -> Option<string>;
    $fn:"suffixes"() -> $list<string>;
    $fn:"with_name"(string name) -> Result[PathBuf, string];
    $fn:"with_stem"(string stem) -> Result[PathBuf, string];
    $fn:"with_suffix"(string suffix) -> Result[PathBuf, string];
    $fn:"as_posix"() -> string;
    $fn:"as_uri"() -> Result[string, string];
    $fn:"is_absolute"() -> bool;
    $fn:"is_relative_to"(const &PathBuf other) -> bool;
    $fn:"canonicalize"() -> Result[PathBuf, string];
    $fn:"resolve"(bool strict <- false) -> Result[PathBuf, string];
    $fn:"exists"(bool follow_symlinks <- true) -> bool;
    $fn:"is_file"() -> bool;
    $fn:"is_dir"() -> bool;
    $fn:"is_symlink"() -> bool;
    $fn:"stat"() -> Result[FileMetadata, string];
    $fn:"mkdir"(bool parents <- false, bool exist_ok <- false) -> Result[void, string];
    $fn:"unlink"(bool missing_ok <- false) -> Result[void, string];
    $fn:"rmdir"() -> Result[void, string];
    $fn:"rename"(const &PathBuf target) -> Result[PathBuf, string];
    $fn:"replace"(const &PathBuf target) -> Result[PathBuf, string];
    $fn:"touch"(u32 mode <- 0o666, bool exist_ok <- true) -> Result[void, string];
    $fn:"symlink_to"(const &PathBuf target) -> Result[void, string];
    $fn:"hardlink_to"(const &PathBuf target) -> Result[void, string];
    $fn:"readlink"() -> Result[PathBuf, string];
    $fn:"read_bytes"() -> Result[$buf[u8], string];
    $fn:"read_text"(string encoding <- "utf-8") -> Result[string, string];
    $fn:"write_bytes"(&$buf[u8] data) -> Result[u64, string];
    $fn:"write_text"(string data, string encoding <- "utf-8") -> Result[u64, string];
    $fn:"glob"(string pattern) -> Result[$list<PathBuf>, string];
    $fn:"rglob"(string pattern) -> Result[$list<PathBuf>, string];
    $fn:"samefile"(const &PathBuf other) -> Result[bool, string];
}

$type: Path <- PathBuf;
$type: PurePath <- PathBuf;

$struct: DiskUsage { $field: u64 total; $field: u64 used; $field: u64 free; }

$struct: DirEntry {
    $field: PathBuf path;
    $field: FileMetadata meta;
}

$class: "DirIterator" {
    $fn:"open"(PathBuf dir_path) -> Result[DirIterator, string];
    $fn:"next_entry"() -> Option<DirEntry>;
}

$class: "GlobMatcher" {
    $field: string pattern;
    $fn:"compile"(string glob_pat) -> Result[GlobMatcher, string];
    $fn:"matches"(PathBuf candidate) -> bool;
    $fn:"fnmatch"(string name, string pat) -> bool;
}

$class: "ShutilOps" {                          # Python shutil file/tree/disk operations parity
    $fn:"copy"(string src, string dst) -> Result[string, string];
    $fn:"copy2"(string src, string dst) -> Result[string, string];
    $fn:"copytree"(string src, string dst, bool dirs_exist_ok <- false) -> Result[string, string];
    $fn:"rmtree"(string path, bool ignore_errors <- false) -> Result[void, string];
    $fn:"move"(string src, string dst) -> Result[string, string];
    $fn:"disk_usage"(string path) -> Result[DiskUsage, string];
    $fn:"which"(string cmd) -> Option<string>;
}

$class: "NamedTemporaryFile" {                 # Python tempfile parity
    $field: string name;
    $fn:"create"(string mode <- "w+b", Option<string> suffix <- None, Option<string> prefix <- None, Option<string> dir <- None, bool delete <- true) -> Result[NamedTemporaryFile, string];
    $fn:"mkstemp"(Option<string> suffix <- None, Option<string> prefix <- None, Option<string> dir <- None) -> Result[(i32, string), string];
    $fn:"mkdtemp"(Option<string> suffix <- None, Option<string> prefix <- None, Option<string> dir <- None) -> Result[string, string];
    $fn:"gettempdir"() -> string;
    $fn:"close"() -> void;
}

$class: "FileLock" {
    $fn:"acquire_shared"(const &File f) -> Result[void, string];
    $fn:"acquire_exclusive"(const &File f) -> Result[void, string];
    $fn:"release"(const &File f) -> Result[void, string];
}

$pl: ($name <- "nvme_direct_dma_pipeline"; $pipelining <- "parallel"; $parallelism <- "MIME") {
    $stage: "sqe_build"     { $micro_routine: "populate_prp_list"() -> void {} }
    $stage: "doorbell_poll" { $nano_routine: "spin_poll_cqe_phase"() -> void {} }
}
```

---

# 6. EXPORT DECLARATIONS ($export) & WORKED EXAMPLE

```vetra
$export: {
    $obj: { File, NvmeDirectController, DirIterator, GlobMatcher, ShutilOps, NamedTemporaryFile, FileLock },
    $fn: { atomic_swap },
    $struct: { NvmeSubmissionQueueEntry, NvmeCompletionQueueEntry, FileMetadata, PathBuf, DiskUsage, DirEntry, $state_nvme_idle, $state_nvme_sq_submitted, $state_nvme_dma_transfer, $state_nvme_cq_polled, $state_nvme_completed, $state_nvme_error },
    $stmac: { nvme_direct_io_fsm },
    $pl: { nvme_direct_dma_pipeline }
}
```

```vetra
at $env:$path::$default <- "std.fs" get { "File", "PathBuf", "atomic_swap" }

$fn:"transactional_checkpoint_commit"(string dir) -> Result[void, string] {
    $var: PathBuf target <- PathBuf.from_str(dir).join("model.weights");
    $var: PathBuf staging <- PathBuf.from_str(dir).join("model.weights.tmp");
    $ret atomic_swap(staging.raw_path, target.raw_path);
}
```

---

# 7. EXTENDED API REFERENCE: FILE MODES, ERRORS, SAFETY & PARITY (`$std::fs`)

## 1. Extended `File` Signatures & Open Modes

```vetra
$enum: SeekFrom : u8 { Start = 0, Current = 1, End = 2 }

# Additional methods on File:
$fn:"read_exact"(&mut self, &mut $buf[u8] buf) -> Result[void, FsError];
$fn:"write_all"(&mut self, &$buf[u8] buf) -> Result[void, FsError];
$fn:"seek"(&mut self, SeekFrom pos, i64 offset) -> Result[u64, FsError];
$fn:"metadata"(&self) -> Result[FileMetadata, FsError];
$fn:"set_len"(&mut self, u64 size) -> Result[void, FsError];
$fn:"try_clone"(&self) -> Result[File, FsError];
```

- **Mode strings**: `"r"` (read), `"w"` (truncate/create write), `"a"` (append), `"x"` (exclusive create `O_CREAT | O_EXCL`), `"+"` (read+write), `"b"` (binary).

## 2. Edge Cases & Crash-Consistency Guarantees

- **`atomic_swap` durability**: writes to `temp_file_path` MUST be flushed via `sync_all()` before `atomic_swap`; on POSIX `atomic_swap` performs `rename(2)` followed by `fsync` on the parent directory fd; on Windows it uses `ReplaceFileW` / `MoveFileExW(MOVEFILE_REPLACE_EXISTING | MOVEFILE_WRITE_THROUGH)`. Both files must reside on the same mount/volume (`ERR_FS_008` on `EXDEV`).
- **`PathBuf.join` absolute segment**: joining an absolute segment (e.g. `"/etc"`) replaces the preceding path, matching Python `pathlib.Path` and Rust `PathBuf`.
- **Symlink loops & Windows long paths**: `resolve(strict: true)` detects symlink cycles (`ELOOP` -> `ERR_FS_007`); Windows paths `>= 260` chars automatically use `\\?\` extended-length prefixes.
- **Temporary file security**: `NamedTemporaryFile.create` and `mkstemp` open with `O_CREAT | O_EXCL | O_NOFOLLOW` and mode `0o600` (owner read/write only) to prevent symlink/TOCTOU races.
- **NVMe DMA alignment**: `NvmeDirectController` requires `dest`/`src` buffers to be 4 KiB page-aligned and pinned in `$vmem`; unaligned buffers fail with `ERR_FS_011`.

## 3. Error Codes (`ERR_FS_001`–`ERR_FS_012`)

| Code | Name | Trigger |
| :--- | :--- | :--- |
| `ERR_FS_001` | `NOT_FOUND` | File or directory does not exist (`ENOENT`) |
| `ERR_FS_002` | `PERMISSION_DENIED` | Insufficient privileges (`EACCES` / `EPERM`) |
| `ERR_FS_003` | `ALREADY_EXISTS` | `"x"` exclusive create or `mkdir(exist_ok: false)` on existing path (`EEXIST`) |
| `ERR_FS_004` | `IS_A_DIRECTORY` | File read/write attempted on directory (`EISDIR`) |
| `ERR_FS_005` | `NOT_A_DIRECTORY` | `DirIterator.open` or path traversal through non-directory (`ENOTDIR`) |
| `ERR_FS_006` | `UNEXPECTED_EOF` | `File.read_exact` hit EOF before filling buffer |
| `ERR_FS_007` | `SYMLINK_LOOP` | Too many levels of symbolic links (`ELOOP`) |
| `ERR_FS_008` | `CROSS_DEVICE_LINK` | `atomic_swap` or `rename` across different filesystems (`EXDEV`) |
| `ERR_FS_009` | `STORAGE_FULL` | Disk quota or device space exhausted (`ENOSPC` / `EDQUOT`) |
| `ERR_FS_010` | `INVALID_PATH_ENCODING` | Non-UTF-8 OS path or interior NUL byte |
| `ERR_FS_011` | `NVME_DMA_UNALIGNED` | SPDK NVMe PRP buffer not 4 KiB-aligned or not DMA-pinned |
| `ERR_FS_012` | `NVME_IO_TIMEOUT` | NVMe completion queue poll timed out or controller reported media error |

## 4. Thread-Safety, Ownership & Parity

- **Thread-safety**: `File` is `Send`; concurrent `read`/`write` on the same `File` shares the OS kernel file offset (use `try_clone()` or external `Mutex` for independent or serialized access). `File.$drop` closes the underlying fd/HANDLE automatically. `PathBuf` is an owned, immutable-value-like buffer (`Send + Sync`).

| Feature | C | C++17 | Python | Rust | Java | Vetra (`$std::fs`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| File handle | `FILE*` / `fd` | `std::fstream` | `open()` | `std::fs::File` | `FileChannel` | `File` |
| Path manipulation | – | `std::filesystem::path` | `pathlib.Path` | `std::path::PathBuf` | `java.nio.file.Path` | `PathBuf` / `Path` |
| Tree copy / delete | – | `fs::copy` / `remove_all` | `shutil.copytree` / `rmtree` | `fs::remove_dir_all` | `Files.walkFileTree` | `ShutilOps` |
| Temp files | `tmpfile` / `mkstemp` | – | `tempfile` | `tempfile` crate | `Files.createTempFile` | `NamedTemporaryFile` |
| Advisory locks | `flock` / `fcntl` | – | `fcntl.flock` | `fs2` / `File::lock` | `FileLock` | `FileLock` |

## 5. Test & Benchmark Guidance

- **Crash-consistency test**: simulate power-loss interruption before vs after `atomic_swap` and assert the target file is always either the complete old version or the complete new version (never 0-byte or half-written).
- **Throughput benchmark**: compare `File.read` (buffered page cache) vs `NvmeDirectController.submit_read_blocks` (QD=64, 4 KiB random IOPS).

```vetra
at $env:$path::$default <- "std.fs" get { "File", "FileLock", "DirIterator", "PathBuf" }

$fn:"count_regular_files"(PathBuf root) -> Result[u64, string] {
    $var: DirIterator it <- DirIterator.open(root)?;
    $var: u64 total <- 0u;
    while ($true) {
        $match (it.next_entry()) {
            Some(entry) -> { if (!entry.meta.is_directory) { total <- total + 1u; } },
            None -> { break; }
        }
    }
    $ret Ok(total);
}
```
