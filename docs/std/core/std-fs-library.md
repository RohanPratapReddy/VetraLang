# FILE SYSTEM & DIRECT NVME STANDARD LIBRARY SPECIFICATION ($std::fs)

- **NOTE**: This specification defines the architecture, kernel-bypass direct NVMe hardware protocols (SPDK), asynchronous file/directory/metadata operations, atomic file system operations and path resolution for `$std::fs`. For format-specific codecs, parsers, writers, and domain engines (CSV/TSV, JSON/JSONL, Excel, Text/Markdown, YAML/TOML/INI, XML/HTML, Parquet/Arrow, PDF/DOCX, Archives, SQLite/HDF5/Safetensors, Media), see the dedicated `$std:$file:*` modules (`std-file-*-library.md` in [`../file/`](../file/std-file-archive-bundle-library.md)). Byte-stream traits (`Reader`, `Writer`, `Seeker`, `BufRead`), `mmap` and the async I/O ring are in [`std-io-library.md`](std-io-library.md); `File` implements those traits.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.
- **NOTE (round 2)**: errors are the typed `$enum` `FsErrorKind` (Section 12.2, band `E13940..E13959`, the last free core-std slot) carried by the payload struct `FsError`; the former ordinals `ERR_FS_001`..`ERR_FS_012` are documented aliases. All former `Result[T, string]` signatures are now `Result[T, FsError]`. Every operation that touches the storage or the OS is `ASYNC` (returns `$handle[...]`); path *lexical* operations are `COMPUTE`; the durability fence is the single `SYNC-GATE` (Section 1.2).

## Table of contents

1. Architecture, execution classes & backend model
2. Kernel-bypass direct NVMe I/O (`$std::fs::nvme`)
3. High-level file API (`$std::fs::file`): open options, positioned and vectored I/O, locking, space management
4. Metadata, permissions, timestamps, extended attributes (`$std::fs::meta`)
5. Paths (`$std::fs::path`): `PathBuf`, components, lexical operations, platform rules
6. Directories, iteration, walking, globbing (`$std::fs::dir`, `::glob`)
7. Copy, move, links, remove, space (`$std::fs::ops`, `shutil`)
8. Atomic operations, durability & write journals (`$std::fs::atomic`)
9. Temporary files and directories (`$std::fs::temp`)
10. File-system watching (`$std::fs::watch`)
11. State machine lifecycle model (`$stmac`), export declarations & worked examples
12. Extended API reference: modes, errors, safety, parity, migration & tests

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$std::fs` operates across standard operating system virtual file systems and directly onto bare-metal NVMe SSD storage tiers.

| Sub-Namespace | Description | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$std::fs::file`** | File handles, positioned/vectored asynchronous read/write, locking, preallocation, file metadata | `$vmem.$tier5_storage` |
| **`$std::fs::nvme`** | Direct kernel-bypass NVMe submission/completion queue drivers (SPDK) | Direct PCIe BAR / DMA |
| **`$std::fs::path`** | Cross-platform path parsing, canonicalization, lexical normalisation | `$vmem.$tier2_dram` |
| **`$std::fs::dir`** | Directory creation/removal, async iteration, recursive walking, glob/fnmatch | `$vmem.$tier2_dram` |
| **`$std::fs::meta`** | `FileMetadata`, `Permissions`, timestamps, xattrs, ACL summary, `FsInfo` | `$vmem.$tier2_dram` |
| **`$std::fs::ops`** | copy/move/link/remove-tree (`ShutilOps`), `CopyOptions` (reflink), disk usage | `$vmem.$tier5_storage` |
| **`$std::fs::atomic`** | Crash-consistent atomic file swaps, atomic writes, transactional write journals | `$vmem.$tier5_storage` |
| **`$std::fs::temp`** | `NamedTemporaryFile`, `TempDir`, `SpooledTemporaryFile`, anonymous `O_TMPFILE` | `$vmem.$tier5_storage` / `$tier2_dram` |
| **`$std::fs::watch`** | inotify/fanotify, kqueue/FSEvents, `ReadDirectoryChangesW` watcher | `$vmem.$tier2_dram` |

## 1.1 Backend model

All asynchronous operations are submitted to a per-worker ring and complete through `$intr_cycle`; the calling `$routine` parks on `await`, never an OS `$thread`.

| Platform | Primary backend | Fallback | Notes |
| :--- | :--- | :--- | :--- |
| Linux >= 5.6 | `io_uring` (`IORING_OP_OPENAT`, `READ`/`WRITE`, `READV`/`WRITEV`, `CLOSE`, `STATX`, `FSYNC` (`DATASYNC` flag), `FALLOCATE`, `FADVISE`, `RENAMEAT`, `UNLINKAT`, `MKDIRAT`, `SYMLINKAT`, `LINKAT`, `SPLICE`, `FSETXATTR`/`FGETXATTR` >= 5.19, `GETDENTS` >= 6.x) | thread-pool of blocking `pread`/`pwrite`/`openat` (`$tc` blocking-pool, default `min(16, cores)`) | operations without an `io_uring` opcode (e.g. `readdir` on older kernels, `copy_file_range` on tmpfs) run on the pool |
| Windows 10+ | IOCP with overlapped `ReadFile`/`WriteFile`; `IoRing` (`ioringapi.h`) when present | threadpool | directory change watch via `ReadDirectoryChangesExW` |
| macOS / BSD | `kqueue` for readiness, `dispatch_io`/thread-pool for regular files (regular files are always "ready") | thread-pool | `F_FULLFSYNC` for durability |
| Bare metal / `$baremetal` | `$std::fs::nvme` + the in-tree file-system driver of [`std-driver-library.md`](../systems/std-driver-library.md) | n/a | no OS page cache |

The fast path (page-cache hit, `pread` that cannot block) completes the handle inline; `await` of a ready handle never parks.

## 1.2 Execution classes (Hyper-Async contract)

| Class | APIs | Rule |
| :-: | :--- | :--- |
| **COMPUTE** | every `PathBuf` lexical operation (`join`, `parent`, `file_name`, `stem`, `extension`, `components`, `with_*`, `strip_prefix`, `lexically_*`, `is_absolute`, `as_posix`, `GlobMatcher.matches`/`fnmatch`), `FileMetadata`/`Permissions` accessors, `OpenOptions` builder, `SeekFrom` arithmetic, `File.fd`/`handle`, `path_max()`, `temp_dir()` | runs on the caller; never parks; no syscall |
| **ASYNC** | every operation that performs I/O or a path lookup: `File.open/read/write/read_at/write_at/seek/set_len/metadata/sync_*/lock*/try_clone/allocate/advise/copy_to`, `exists`, `stat`, `mkdir`, `unlink`, `rename`, `read_dir`, `walk`, `glob`, `copy`, `remove_tree`, `canonicalize`, `atomic_*`, temp-file creation, watcher `next_event`, NVMe submit/poll | return `$handle[Result[T, FsError]]`; completion via `$intr_cycle`; cancellation by dropping the handle cancels queued SQEs best-effort (an executed side effect is never rolled back) |
| **SYNC-GATE** | the **strict durability fence**: the completion of `sync_all`/`sync_data`/`sync_dir`/`atomic_swap`'s directory fsync and the NVMe `Flush`/FUA commit | the waiting is `ASYNC` (the routine parks); the *ordering* it establishes is the gate: the engine does not complete the handle until the device acknowledged durability and does not reorder dependent writes across it. This is the one storage gate named by [`std-sync-library.md`](std-sync-library.md) Section 2.7 and [`std-mem-library.md`](std-mem-library.md) Section 1.1 |

Non-blocking by construction: there is **no synchronous `File.read`**. A test or `$main` bootstrap that must block uses `await_blocking_in_test()` (gap `R2-C3-02`) in `$test`/`$bench` bodies only.

---

# 2. KERNEL-BYPASS DIRECT NVME I/O ($std::fs::nvme)

For enterprise high-throughput databases and AI model weight checkpointing, `$std::fs::nvme` bypasses the OS page cache and file system drivers entirely. The controller is attached through VFIO/UIO (Linux, IOMMU-protected) or the bare-metal PCIe driver; it requires `CAP_SYS_RAWIO`/device ownership (`ERR_FS_PERMISSION_DENIED` otherwise).

```vetra
$struct: NvmeSubmissionQueueEntry {          # 64 bytes, NVMe 1.4/2.0 common command format
    u8  op_code;                             # CDW0[7:0]   (Read 0x02, Write 0x01, Flush 0x00, DSM 0x09, WriteZeroes 0x08, Compare 0x05)
    u8  flags;                               # CDW0[15:8]  FUSE / PSDT
    u16 command_id;
    u32 namespace_id;
    u64 data_pointer_prp1;
    u64 data_pointer_prp2;
    u64 starting_lba;                        # CDW10-11
    u16 block_count;                         # CDW12[15:0], zero-based (0 == one block)
    u16 control;                             # CDW12[31:16]: FUA (bit 14), LR (bit 15), PRINFO
    u32 cdw13;
    u32 cdw14;
    u32 cdw15;
}

$struct: NvmeCompletionQueueEntry {
    u32 command_specific;
    u32 reserved;
    u16 submission_queue_head;
    u16 submission_queue_id;
    u16 command_id;
    u16 status_field;                        # bit 0 phase tag, bits 8:1 SC, 11:9 SCT, 14 More, 15 DNR
}

$enum: NvmeStatusType : u8 { Generic = 0, CommandSpecific = 1, MediaDataIntegrity = 2, PathRelated = 3, VendorSpecific = 7 }

$struct: NvmeNamespaceInfo {
    u32 namespace_id;
    u64 size_blocks;
    u32 block_size;                          # 512 / 4096 (LBADS)
    u32 optimal_io_boundary_blocks;
    bool supports_deallocate;
    bool supports_write_zeroes;
    bool volatile_write_cache;
}

$struct: NvmeIoOptions {
    bool fua;                                # force unit access (write-through to media)
    bool limited_retry;
    u32  queue_id;                           # 0 = auto (one I/O queue pair per worker)
}

$class: "NvmeDirectController" {
    $field: u64 pcie_bar_address;
    $field: $buf[u8] admin_sq;
    $field: $buf[u8] admin_cq;

    $fn:"attach"(str pci_bdf, u32 io_queue_pairs <- 0, u32 queue_depth <- 256) -> $handle[Result[NvmeDirectController, FsError]];   # "0000:3b:00.0"; maps BAR0 via VFIO, creates admin + I/O queues
    $fn:"detach"() -> $handle[Result[$void, FsError]];                    # deletes queues, resets controller
    $fn:"identify_namespace"(u32 ns_id) -> $handle[Result[NvmeNamespaceInfo, FsError]];
    $fn:"submit_read_blocks"(u32 ns_id, u64 lba, u32 count, &mut $buf[u8] dest, NvmeIoOptions opts <- NvmeIoOptions::default()) -> $handle[Result[u32, FsError]];   # Ok(blocks transferred); handle completes on the CQ phase flip
    $fn:"submit_write_blocks"(u32 ns_id, u64 lba, u32 count, &$buf[u8] src, NvmeIoOptions opts <- NvmeIoOptions::default()) -> $handle[Result[u32, FsError]];
    $fn:"flush"(u32 ns_id) -> $handle[Result[$void, FsError]];        # SYNC-GATE (durability fence)
    $fn:"deallocate"(u32 ns_id, u64 lba, u32 count) -> $handle[Result[$void, FsError]];       # DSM (TRIM)
    $fn:"write_zeroes"(u32 ns_id, u64 lba, u32 count) -> $handle[Result[$void, FsError]];
    $fn:"poll_cq"(u16 expected_cid) -> Result[$void, NvmeStatusType];          # COMPUTE: one CQ phase check (used by the polled mode loop)
    $fn:"queue_depth_in_flight"() -> u32;
}
```

- **Polled vs interrupt mode**: default is *polled* on a dedicated `$nano_routine` per I/O queue pair (the `spin_poll_cqe_phase` stage of `nvme_direct_dma_pipeline`, Section 11.3) with MSI-X interrupts masked; `NvmeDirectController::attach(.., io_queue_pairs)` with `interrupt_mode <- true` unmasks MSI-X and completes handles from the ISR bottom half (lower CPU, ~3-10 us higher latency).
- **Alignment and pinning**: `dest`/`src` buffers MUST be page-aligned (4 KiB; or the namespace LBA size if larger) and pinned in `$vmem` (`vmem_pin_pages`); unaligned buffers fail with `ERR_FS_NVME_DMA_UNALIGNED`. Buffers that span a PRP boundary use a PRP list (first PRP page-offset may be non-zero; the rest page-aligned) or SGL when the controller advertises it.
- **Limits**: `count` is bounded by `MDTS` (maximum data transfer size, typically 128 KiB..2 MiB); the library splits larger transfers into `ceil(count*block_size / MDTS)` commands and joins the results; the returned `Ok(n)` is the total.
- **Status decoding**: completion `status_field` is decoded into `NvmeStatusType` + SC; `Generic` SC `0x00` is success, `0x80`+ namespace/LBA range errors map to `ERR_FS_INVALID_ARGUMENT`, media errors (`MediaDataIntegrity`) and timeouts map to `ERR_FS_NVME_IO_TIMEOUT` with the raw `(sct, sc)` in `FsError.os_code` (`sct << 8 | sc`). `DNR` (do not retry) is honoured: retryable errors are retried up to 3 times by the library.
- **Safety**: the controller object owns the queues; `$drop` on an attached controller performs a controller shutdown (`CC.SHN = 01b`, wait for `CSTS.SHST = 10b`) before unmapping the BAR, so in-flight DMA cannot target freed buffers. Buffers lent to an in-flight command are borrowed until the handle completes (the borrow checker ties the lifetime of `dest`/`src` to the handle).

---

# 3. HIGH-LEVEL FILE API ($std::fs::file)

## 3.1 `FileMetadata` and `File`

```vetra
$struct: FileMetadata {
    u64 size_bytes;
    u64 created_timestamp;                   # Unix ns; 0 when the platform/file system does not record a birth time
    u64 modified_timestamp;                  # Unix ns
    bool is_directory;
    bool is_readonly;
    # --- round 2 additions (full definition in Section 4) ---
    FileType file_type;
    u64 accessed_timestamp;                  # Unix ns; 0 when unavailable (noatime / FAT)
    u64 changed_timestamp;                   # ctime (inode change) Unix ns; 0 on Windows (use created/modified)
    u32 mode;                                # POSIX permission + type bits (st_mode); synthesised on Windows
    u32 uid;  u32 gid;                       # 0 on Windows
    u64 inode;  u64 device;  u32 nlink;
    u64 blocks_512;  u32 block_size;         # st_blocks, st_blksize
    u32 windows_attributes;                  # FILE_ATTRIBUTE_* (0 on POSIX)
}

$enum: OpenFlag : u8 { Read = 0, Write = 1, Append = 2, Truncate = 3, Create = 4, CreateNew = 5 }

$struct: OpenOptions {                       # builder, COMPUTE; Java StandardOpenOption / Rust OpenOptions / Python open() flags
    bool read;  bool write;  bool append;  bool truncate;  bool create;  bool create_new;
    u32  mode;                               # POSIX creation mode, default 0o666 & ~umask
    bool direct;                             # O_DIRECT / FILE_FLAG_NO_BUFFERING (alignment rules in Section 3.4)
    bool dsync;  bool sync_all_writes;       # O_DSYNC / O_SYNC / FILE_FLAG_WRITE_THROUGH
    bool no_follow;                          # O_NOFOLLOW (final component)
    bool no_atime;                           # O_NOATIME when permitted
    bool share_read;  bool share_write;  bool share_delete;   # Windows sharing mode (FILE_SHARE_*); POSIX ignores
    bool random_access;  bool sequential_scan;                # FILE_FLAG_*/posix_fadvise hints
}
# O_CLOEXEC is always set; descriptors are never inherited across process spawn unless the process library duplicates them explicitly.

$class: "File" {
    $field: u64 raw_handle;                  # fd (POSIX) / HANDLE (Windows); never exposed without `fd()`

    $fn:"open"(PathBuf path, str mode) -> $handle[Result[File, FsError]];                       # mode strings: Section 12.1
    $fn:"open_with"(PathBuf path, OpenOptions opts) -> $handle[Result[File, FsError]];
    $fn:"create"(PathBuf path) -> $handle[Result[File, FsError]];                               # write + create + truncate
    $fn:"create_new"(PathBuf path) -> $handle[Result[File, FsError]];                           # exclusive: ERR_FS_ALREADY_EXISTS
    $fn:"read"(&mut $buf[u8] buffer) -> $handle[Result[u64, FsError]];
    $fn:"write"(&$buf[u8] buffer) -> $handle[Result[u64, FsError]];
    $fn:"sync_all"() -> $handle[Result[$void, FsError]];                               # SYNC-GATE: data + metadata durable
    $fn:"close"() -> $handle[Result[$void, FsError]];
}
```

`File.$drop` closes the descriptor without reporting errors (like Rust/C++): code that must see `close` errors (NFS, quotas) calls `close().await?` explicitly; a dropped dirty `File` on a `sync_all_writes`-less handle does **not** fsync (documented footgun; use `atomic_write`, Section 8).

## 3.2 Extended `File` signatures

```vetra
$enum: SeekFrom : u8 { Start = 0, Current = 1, End = 2 }

# Additional methods on File (all ASYNC unless marked COMPUTE):
$fn:"read_exact"(&mut $buf[u8] buf) -> $handle[Result[$void, FsError]];                   # ERR_FS_UNEXPECTED_EOF on short file
$fn:"write_all"(&$buf[u8] buf) -> $handle[Result[$void, FsError]];
$fn:"read_at"(u64 offset, &mut $buf[u8] buf) -> $handle[Result[u64, FsError]];                # pread: does not move the shared offset, safe for concurrent use
$fn:"write_at"(u64 offset, &$buf[u8] buf) -> $handle[Result[u64, FsError]];                   # pwrite
$fn:"read_exact_at"(u64 offset, &mut $buf[u8] buf) -> $handle[Result[$void, FsError]];
$fn:"write_all_at"(u64 offset, &$buf[u8] buf) -> $handle[Result[$void, FsError]];
$fn:"read_vectored"(&mut $arr[$buf[u8]] bufs) -> $handle[Result[u64, FsError]];           # readv; IOV_MAX = 1024
$fn:"write_vectored"(&$arr[$buf[u8]] bufs) -> $handle[Result[u64, FsError]];              # writev
$fn:"read_to_end"(&mut $buf[u8] out) -> $handle[Result[u64, FsError]];                    # appends; sizes the buffer from fstat
$fn:"read_to_string"() -> $handle[Result[string, FsError]];                                 # UTF-8 validated (ERR_FS_INVALID_PATH_ENCODING is for paths; content errors: ERR_FS_INVALID_ARGUMENT)
$fn:"seek"(SeekFrom pos, i64 offset) -> $handle[Result[u64, FsError]];                    # returns the new absolute offset; negative absolute result -> ERR_FS_INVALID_ARGUMENT
$fn:"stream_position"() -> $handle[Result[u64, FsError]];
$fn:"metadata"() -> $handle[Result[FileMetadata, FsError]];                                     # fstat / GetFileInformationByHandleEx
$fn:"set_len"(u64 size) -> $handle[Result[$void, FsError]];                               # ftruncate: extends with zeros (sparse where supported)
$fn:"set_permissions"(Permissions p) -> $handle[Result[$void, FsError]];                  # fchmod
$fn:"set_times"(FileTimes times) -> $handle[Result[$void, FsError]];                      # futimens
$fn:"sync_data"() -> $handle[Result[$void, FsError]];                                       # SYNC-GATE: data (and size) durable, other metadata not guaranteed (fdatasync)
$fn:"try_clone"() -> Result[File, FsError];                                                     # COMPUTE: dup/DuplicateHandle; shares the kernel offset
$fn:"fd"() -> i32;                                                                              # COMPUTE; $unsafe borrow of the raw descriptor (POSIX); `handle()` on Windows
$fn:"allocate"(u64 offset, u64 len, bool keep_size <- false) -> $handle[Result[$void, FsError]];   # fallocate / F_PREALLOCATE / SetFileInformationByHandle(AllocationInfo)
$fn:"punch_hole"(u64 offset, u64 len) -> $handle[Result[$void, FsError]];                 # FALLOC_FL_PUNCH_HOLE|KEEP_SIZE; Err(ERR_FS_UNSUPPORTED) when absent
$fn:"zero_range"(u64 offset, u64 len) -> $handle[Result[$void, FsError]];                 # FALLOC_FL_ZERO_RANGE
$fn:"advise"(u64 offset, u64 len, Advice advice) -> $handle[Result[$void, FsError]];          # posix_fadvise
$fn:"copy_to"(&File dst, u64 src_off, u64 dst_off, u64 len) -> $handle[Result[u64, FsError]]; # copy_file_range/sendfile/FSCTL_DUPLICATE_EXTENTS_TO_FILE; falls back to a buffered loop
$fn:"lock"(LockMode mode) -> $handle[Result[LockGuard, FsError]];                             # advisory, Section 3.3
$fn:"try_lock"(LockMode mode) -> Result[Option[LockGuard], FsError];                          # COMPUTE: one non-blocking attempt
$fn:"seek_data"(u64 offset) -> $handle[Result[Option[u64], FsError]];                     # SEEK_DATA; None at EOF (sparse-file scanning)
$fn:"seek_hole"(u64 offset) -> $handle[Result[Option[u64], FsError]];                     # SEEK_HOLE

$enum: Advice : u8 { Normal = 0, Sequential = 1, Random = 2, WillNeed = 3, DontNeed = 4, NoReuse = 5 }
$struct: FileTimes { Option[u64] accessed_ns; Option[u64] modified_ns; Option[u64] created_ns; }       # created is Windows/macOS only (else ignored)
```

- `read`/`write` share the descriptor's file offset; concurrent routines on one `File` must use `read_at`/`write_at` or `try_clone()` + external ordering. `read` may return fewer bytes than requested (short read); `Ok(0)` on a non-empty buffer is EOF. `write` may be short; use `write_all`.
- **Interrupted calls** (`EINTR`) are retried internally and never surface. `EAGAIN` on regular files is not produced.
- **Cancellation**: dropping a pending `read`/`write` handle cancels the SQE; bytes already transferred are reported by a later successful `seek`/`stream_position` only (the offset *may* have advanced).
- **Large files**: all offsets are `u64`/`i64`; 32-bit targets use `O_LARGEFILE`/`off64_t` implicitly.
- **Alignment with `direct`**: `O_DIRECT` requires offset, length and buffer address to be multiples of the logical block size (`FileMetadata.block_size`, 512 or 4096); violations return `ERR_FS_INVALID_ARGUMENT` (the OS `EINVAL`), not a silent bounce-buffer copy.
- **Mode strings** are the C/Python grammar: `"r"`, `"w"`, `"a"`, `"x"`, `"+"`, `"b"`; `"t"` (text) is accepted and ignored (text decoding is a codec concern); `File.open` always opens binary.

## 3.3 Advisory locking: `LockMode`, `LockGuard`, `FileLock`

```vetra
$enum: LockMode : u8 { Shared = 0, Exclusive = 1 }
$class: "LockGuard" { $fn:"unlock"() -> $handle[Result[$void, FsError]]; }          # $drop unlocks; guard borrows the File

$class: "FileLock" {
    $fn:"acquire_shared"(const &File f) -> $handle[Result[$void, FsError]];
    $fn:"acquire_exclusive"(const &File f) -> $handle[Result[$void, FsError]];
    $fn:"try_acquire_shared"(const &File f) -> Result[bool, FsError];                         # COMPUTE; false == would block (ERR_FS_LOCK_CONFLICT is for the guard API)
    $fn:"try_acquire_exclusive"(const &File f) -> Result[bool, FsError];
    $fn:"acquire_range"(const &File f, u64 offset, u64 len, LockMode mode) -> $handle[Result[$void, FsError]];   # byte-range lock (fcntl OFD / LockFileEx)
    $fn:"release"(const &File f) -> $handle[Result[$void, FsError]];
}
```

- Locks are **advisory** on POSIX (`flock`/`fcntl(F_OFD_SETLK)` - open-file-description locks, so they follow the `File`, not the process, and survive `fork` correctly) and **mandatory** for the sharing mode on Windows (`LockFileEx`). `flock` semantics differ across NFS; byte-range OFD locks are used where the kernel provides them (Linux >= 3.15), `fcntl(F_SETLK)` per-process locks are never used (they are dropped when *any* descriptor of the file is closed).
- Lock acquisition is `ASYNC`: waiting parks the routine, never the thread. Deadlock detection is not provided (kernel `EDEADLK` surfaces as `ERR_FS_LOCK_CONFLICT`).
- Equivalents: Rust `File::lock`/`lock_shared`/`try_lock`, `fs2`/`fd-lock`; Java `FileChannel.lock`/`tryLock`; Python `fcntl.flock`/`lockf`, `msvcrt.locking`; C `flock`/`fcntl`/`LockFileEx`.

## 3.4 Convenience whole-file helpers

```vetra
$fn:"read_bytes"(PathBuf path) -> $handle[Result[$buf[u8], FsError]];                          # fs::read, Files.readAllBytes, Path.read_bytes
$fn:"read_string"(PathBuf path) -> $handle[Result[string, FsError]];                           # fs::read_to_string, Path.read_text (UTF-8 only)
$fn:"read_lines"(PathBuf path) -> $handle[Result[$list[string], FsError]];                     # Files.readAllLines; \n, \r\n split; for huge files use BufRead.lines()
$fn:"write_bytes"(PathBuf path, &$buf[u8] data) -> $handle[Result[u64, FsError]];              # create+truncate+write_all (NOT atomic; see atomic_write)
$fn:"write_string"(PathBuf path, str data) -> $handle[Result[u64, FsError]];
$fn:"append_bytes"(PathBuf path, &$buf[u8] data) -> $handle[Result[u64, FsError]];             # O_APPEND: each write is atomic w.r.t. other appenders on local file systems
```

---

# 4. METADATA, PERMISSIONS, TIMESTAMPS & EXTENDED ATTRIBUTES ($std::fs::meta)

```vetra
$enum: FileType : u8 { Regular = 0, Directory = 1, Symlink = 2, BlockDevice = 3, CharDevice = 4, Fifo = 5, Socket = 6, Other = 7 }

$struct: Permissions {
    u32 mode;                                # POSIX: 0o7777 permission bits (setuid/setgid/sticky included); Windows: 0o444 or 0o666 derived from READONLY
    bool readonly;                           # no write bit for anyone (Windows FILE_ATTRIBUTE_READONLY)
}
# Permissions methods (COMPUTE): from_mode(u32), mode(), readonly(), set_readonly(bool), owner_can_write(), allows(Access) where Access = Read | Write | Execute | Delete

$enum: Access : u8 { Read = 0, Write = 1, Execute = 2 }

$struct: FsInfo {                            # statvfs / GetDiskFreeSpaceEx / statfs: C++ std::filesystem::space_info, Python os.statvfs
    u64 capacity_bytes;  u64 free_bytes;  u64 available_bytes;                  # available = usable by the unprivileged caller
    u64 block_size;  u64 total_inodes;  u64 free_inodes;
    u64 fs_type_magic;                       # Linux f_type (e.g. 0xEF53 ext4, 0x58465342 XFS, 0x9123683E btrfs); 0 elsewhere
    str fs_name;                             # "ext4", "xfs", "btrfs", "zfs", "tmpfs", "ntfs", "apfs", ...
    u32 max_name_len;
    bool read_only;  bool case_sensitive;  bool case_preserving;
    bool supports_reflink;  bool supports_hardlinks;  bool supports_symlinks;  bool supports_xattr;  bool supports_sparse;
}

$class: "Xattrs" {                           # extended attributes (Linux xattr(7), macOS xattr, Windows alternate data streams as `name:stream`)
    $fn:"get"(PathBuf path, str name) -> $handle[Result[Option[$buf[u8]], FsError]];
    $fn:"set"(PathBuf path, str name, &$buf[u8] value, XattrFlag flag <- XattrFlag::Any) -> $handle[Result[$void, FsError]];
    $fn:"remove"(PathBuf path, str name) -> $handle[Result[$void, FsError]];
    $fn:"list"(PathBuf path) -> $handle[Result[$list[string], FsError]];
}
$enum: XattrFlag : u8 { Any = 0, CreateOnly = 1, ReplaceOnly = 2 }

# Path-level metadata API (all ASYNC)
$fn:"metadata"(PathBuf path) -> $handle[Result[FileMetadata, FsError]];                         # follows symlinks (stat)
$fn:"symlink_metadata"(PathBuf path) -> $handle[Result[FileMetadata, FsError]];                  # lstat
$fn:"set_permissions"(PathBuf path, Permissions p) -> $handle[Result[$void, FsError]];           # chmod
$fn:"set_owner"(PathBuf path, Option[u32] uid, Option[u32] gid, bool follow <- true) -> $handle[Result[$void, FsError]];  # chown/lchown; ERR_FS_PERMISSION_DENIED when unprivileged
$fn:"set_times"(PathBuf path, FileTimes times, bool follow <- true) -> $handle[Result[$void, FsError]];                 # utimensat
$fn:"fs_info"(PathBuf path) -> $handle[Result[FsInfo, FsError]];
$fn:"access"(PathBuf path, Access mode) -> $handle[Result[bool, FsError]];                       # access(2)/faccessat(AT_EACCESS); TOCTOU-prone, advisory only
$fn:"same_file"(PathBuf a, PathBuf b) -> $handle[Result[bool, FsError]];                         # (device, inode) / file index equality (std::filesystem::equivalent)
$struct: MountEntry { $field: PathBuf mount_point; $field: string device; $field: string fs_name; $field: bool read_only; $field: $list[string] options; }
$fn:"mounts"() -> $handle[Result[$list[MountEntry], FsError]];                                   # /proc/self/mountinfo, getmntinfo(3), GetVolumePathNamesForVolumeName; Python psutil.disk_partitions
$fn:"is_mount"(PathBuf path) -> $handle[Result[bool, FsError]];                                  # Path.is_mount(): device differs from parent, or same inode as parent (root)
```

- **Time precision**: timestamps are Unix **nanoseconds** (`u64`, range 1970..2554); stored precision is file-system dependent (ext4 1 ns, NTFS 100 ns, FAT 2 s, HFS+ 1 s, APFS 1 ns, ext3 1 s). `FileTimes` writes are rounded to the file system granularity; the library never silently extends past `u64`.
- **Birth time** (`created_timestamp`): `statx` `STATX_BTIME` on Linux >= 4.11 (0 when the file system lacks it), `st_birthtime` on macOS/BSD, `ftCreationTime` on Windows.
- **Permissions on Windows**: only the READONLY attribute is mapped; full ACLs are not modelled (Java `AclFileAttributeView`, `icacls`); `mode` is synthesised (`0o444`/`0o666`, `0o111` for directories and `.exe`/`.bat`/`.cmd`). ACL editing is **N-A** here (security library `$std::os::acl` is future).
- `access()` and `exists()` followed by `open()` is a TOCTOU race: prefer opening and handling `ERR_FS_NOT_FOUND`.

---

# 5. PATHS ($std::fs::path)

## 5.1 `PathBuf`, `Path`, components

A `PathBuf` is an **owned byte string** (`$buf[u8]`) that is valid UTF-8 on the common case but may hold arbitrary OS bytes (POSIX file names are bytes; Windows file names are WTF-8-encoded UTF-16 with unpaired surrogates preserved). The accessor `to_str()` returns `None` for non-UTF-8 paths; `to_string_lossy()` replaces invalid sequences with U+FFFD. Path **lexical** operations never touch the file system and are `COMPUTE`.

```vetra
$enum: PathStyle : u8 { Posix = 0, Windows = 1 }              # PurePosixPath / PureWindowsPath; `native()` selects by target
$enum: Component : u8 { Prefix = 0, RootDir = 1, CurDir = 2, ParentDir = 3, Normal = 4 }     # Rust Component; Windows Prefix: drive `C:`, UNC `\\srv\share`, verbatim `\\?\`

$struct: PathBuf {
    $field: $buf[u8] raw_bytes;               # lossless representation (replaces the former UTF-8-only `raw_path` string)
    $field: PathStyle style;                  # defaults to the build target's native style

    # construction and conversion (COMPUTE)
    $fn:"from_str"(string p) -> PathBuf;
    $fn:"from_bytes"(&$buf[u8] b) -> Result[PathBuf, FsError];                      # ERR_FS_INVALID_PATH_ENCODING on interior NUL
    $fn:"with_style"(string p, PathStyle style) -> PathBuf;                         # pure paths of the other platform
    $fn:"to_str"() -> Option[str];
    $fn:"to_string_lossy"() -> string;
    $fn:"as_posix"() -> string;                                                # separators -> '/'
    $fn:"as_uri"() -> Result[string, FsError];                                 # file:// with percent-encoding; relative path -> Err(ERR_FS_INVALID_ARGUMENT)
    $fn:"from_uri"(string uri) -> Result[PathBuf, FsError];
    $fn:"push"(str segment) -> void;                                     # in-place join
    $fn:"pop"() -> bool;                                                   # remove last component

    # process-environment lookups (ASYNC-free COMPUTE: cached snapshots)
    $fn:"cwd"() -> Result[PathBuf, FsError];
    $fn:"home"() -> Result[PathBuf, FsError];                                       # $HOME / SHGetKnownFolderPath(Profile) / getpwuid_r fallback
    $fn:"temp_dir"() -> PathBuf;                                                    # $TMPDIR, /tmp; %TEMP%
    $fn:"exe_path"() -> Result[PathBuf, FsError];                                   # /proc/self/exe, GetModuleFileNameW, _NSGetExecutablePath

    # lexical operations (COMPUTE)
    $fn:"join"(string segment) -> PathBuf;                                   # absolute segment replaces; Windows rooted/prefix segments follow Win32 rules
    $fn:"parts"() -> $list[string];
    $fn:"components"() -> $list[Component];
    $fn:"parent"() -> Option[PathBuf];
    $fn:"parents"() -> $list[PathBuf];
    $fn:"file_name"() -> Option[string];
    $fn:"stem"() -> Option[string];
    $fn:"extension"() -> Option[string];
    $fn:"suffixes"() -> $list[string];                                           # with leading dots, like Python: [".tar", ".gz"]
    $fn:"with_name"(string name) -> Result[PathBuf, FsError];
    $fn:"with_stem"(string stem) -> Result[PathBuf, FsError];
    $fn:"with_suffix"(string suffix) -> Result[PathBuf, FsError];
    $fn:"with_extension"(string ext) -> PathBuf;                             # Rust set_extension / Path.with_suffix without the dot
    $fn:"is_absolute"() -> bool;
    $fn:"has_root"() -> bool;
    $fn:"is_relative_to"(const &PathBuf other) -> bool;
    $fn:"strip_prefix"(const &PathBuf base) -> Result[PathBuf, FsError];     # Rust strip_prefix; Python relative_to
    $fn:"starts_with"(const &PathBuf base) -> bool;                          # component-wise, not string-wise
    $fn:"ends_with"(const &PathBuf tail) -> bool;
    $fn:"lexically_normal"() -> PathBuf;                                       # C++ lexically_normal: collapse `.`/`..`/duplicate separators; no file system access (symlink-unsafe)
    $fn:"lexically_relative"(const &PathBuf base) -> PathBuf;                # C++ lexically_relative; empty when no relative path exists
    $fn:"lexically_proximate"(const &PathBuf base) -> PathBuf;               # relative, or `$cslf` when none
    $fn:"absolute"() -> Result[PathBuf, FsError];                              # Rust std::path::absolute: cwd.join + lexical_normal, no symlink resolution, no existence check
    $fn:"is_reserved_name"() -> bool;                                          # Windows CON, PRN, AUX, NUL, COM1-9, LPT1-9 (with/without extension); false on POSIX
    $fn:"match_glob"(string pattern) -> bool;                                # PurePath.match / PurePath.full_match (Python 3.13) semantics

    # file-system queries (ASYNC)
    $fn:"canonicalize"() -> $handle[Result[PathBuf, FsError]];                 # realpath: all symlinks resolved, must exist
    $fn:"resolve"(bool strict <- false) -> $handle[Result[PathBuf, FsError]];
    $fn:"exists"(bool follow_symlinks <- true) -> $handle[bool];             # errors map to false; use try_exists to distinguish
    $fn:"try_exists"() -> $handle[Result[bool, FsError]];                      # Ok(false) only for ENOENT/ENOTDIR
    $fn:"is_file"() -> $handle[bool];
    $fn:"is_dir"() -> $handle[bool];
    $fn:"is_symlink"() -> $handle[bool];
    $fn:"stat"() -> $handle[Result[FileMetadata, FsError]];
    $fn:"mkdir"(bool parents <- false, bool exist_ok <- false) -> $handle[Result[$void, FsError]];
    $fn:"unlink"(bool missing_ok <- false) -> $handle[Result[$void, FsError]];
    $fn:"rmdir"() -> $handle[Result[$void, FsError]];
    $fn:"rename"(const &PathBuf target) -> $handle[Result[PathBuf, FsError]];
    $fn:"replace"(const &PathBuf target) -> $handle[Result[PathBuf, FsError]];      # atomic replace (rename(2) / MoveFileEx REPLACE_EXISTING)
    $fn:"touch"(u32 mode <- 0o666, bool exist_ok <- true) -> $handle[Result[$void, FsError]];
    $fn:"symlink_to"(const &PathBuf target, bool target_is_dir <- false) -> $handle[Result[$void, FsError]];   # target_is_dir only matters on Windows
    $fn:"hardlink_to"(const &PathBuf target) -> $handle[Result[$void, FsError]];
    $fn:"readlink"() -> $handle[Result[PathBuf, FsError]];
    $fn:"read_bytes"() -> $handle[Result[$buf[u8], FsError]];
    $fn:"read_text"(string encoding <- "utf-8") -> $handle[Result[string, FsError]];       # encodings other than UTF-8 via the encoding library
    $fn:"write_bytes"(&$buf[u8] data) -> $handle[Result[u64, FsError]];
    $fn:"write_text"(string data, string encoding <- "utf-8") -> $handle[Result[u64, FsError]];
    $fn:"glob"(string pattern) -> $handle[Result[$list[PathBuf], FsError]];
    $fn:"rglob"(string pattern) -> $handle[Result[$list[PathBuf], FsError]];
    $fn:"samefile"(const &PathBuf other) -> $handle[Result[bool, FsError]];
    $fn:"owner"() -> $handle[Result[string, FsError]];                         # Path.owner()/group(): name lookup via getpwuid_r (users database, outside std::fs: returns uid decimal when unresolved)
    $fn:"chmod"(u32 mode, bool follow <- true) -> $handle[Result[$void, FsError]];
}

$type: Path <- PathBuf;
$type: PurePath <- PathBuf;
```

## 5.2 Platform rules

| Rule | POSIX | Windows | Notes |
| :--- | :--- | :--- | :--- |
| Separator | `/` | `\` and `/` accepted on input, `\` emitted | `as_posix()` always `/` |
| Absolute | starts with `/` | has root **and** prefix (`C:\`, `\\srv\share\`, `\\?\`) | `C:foo` (drive-relative) and `\foo` (root-relative) are *not* absolute |
| Case | sensitive | insensitive, case-preserving (per directory with `fsutil`) | `starts_with`/`==` compare ASCII-case-insensitively on `PathStyle::Windows` |
| Max lengths | `NAME_MAX` 255 B, `PATH_MAX` 4096 B | 255 UTF-16 units per component; 260 total (`MAX_PATH`) unless `\\?\` | `ERR_FS_NAME_TOO_LONG`; the library prefixes `\\?\` automatically for absolute paths >= 248 chars |
| Normalisation | none | none (`\\?\` paths skip Win32 normalisation: `.`/`..`/trailing dot/space are literal) | macOS APFS/HFS+ normalises names to NFD on HFS+/preserves on APFS; compare with `unicode_normalize` from strings library if portable equality is needed |
| Reserved names | none (`.` and `..`) | `CON PRN AUX NUL COM1-9 LPT1-9`, trailing `.`/space, `<>:"|?*` | `is_reserved_name()` |
| Symlinks | any process | require `SeCreateSymbolicLinkPrivilege` or Developer Mode; directory vs file symlink flag | `ERR_FS_PERMISSION_DENIED` |
| `~` | not expanded | not expanded | tilde expansion is a shell feature: `PathBuf::home().join(...)`; `expanduser` N-A |
| Interior NUL | forbidden | forbidden | `ERR_FS_INVALID_PATH_ENCODING` |

- **Joining**: `join("/etc")` on `a/b` yields `/etc` (absolute segment replaces, like Python/Rust). On Windows `PathBuf::from("C:\\a").join("D:b")` yields `D:b` (a segment with a different prefix replaces).
- **`..` handling**: `parent()` is lexical (`a/b/..`.parent() == `a/b`); `lexically_normal` collapses `a/b/..` to `a` even if `b` is a symlink (documented hazard); `canonicalize`/`resolve(strict)` resolve symlinks first. `..` at the root stays at the root.
- **Symlink loops**: `resolve(strict: true)`/`canonicalize` stop at 40 links (`ELOOP` -> `ERR_FS_SYMLINK_LOOP`); `resolve(strict: false)` returns the longest resolvable prefix plus the remaining lexical tail.

---

# 6. DIRECTORIES, ITERATION, WALKING & GLOBBING (`$std::fs::dir`)

```vetra
$struct: DiskUsage { $field: u64 total; $field: u64 used; $field: u64 free; }

$struct: DirEntry {
    $field: PathBuf path;
    $field: FileMetadata meta;               # for read_dir: type/inode from d_type/getdents (no extra stat); other fields lazily filled by `metadata()`
    $field: FileType file_type;
    $field: u64 inode;
    $fn:"metadata"() -> $handle[Result[FileMetadata, FsError]];      # full lstat, cached after first call
    $fn:"file_name"() -> string;
}

$class: "DirIterator" {
    $fn:"open"(PathBuf dir_path) -> $handle[Result[DirIterator, FsError]];
    $fn:"next_entry"() -> $handle[Option[Result[DirEntry, FsError]]];     # ASYNC: one batch of getdents fills many entries; `.` and `..` are never yielded
    $fn:"next_batch"(u32 max <- 256) -> $handle[Result[$list[DirEntry], FsError]];   # amortises ring round-trips: one SQE per ~32 KiB of dirents
    $fn:"rewind"() -> $handle[Result[$void, FsError]];
}

$fn:"read_dir"(PathBuf dir_path) -> $handle[Result[$list[DirEntry], FsError]];     # whole directory (unsorted: file-system order), Java Files.list/newDirectoryStream, os.listdir/scandir
$fn:"read_dir_sorted"(PathBuf dir_path) -> $handle[Result[$list[DirEntry], FsError]];   # byte-wise name order, deterministic
$fn:"create_dir"(PathBuf p, u32 mode <- 0o777) -> $handle[Result[$void, FsError]];  # mkdir
$fn:"create_dir_all"(PathBuf p, u32 mode <- 0o777) -> $handle[Result[$void, FsError]];   # mkdir -p; idempotent, race-safe (EEXIST on an existing *directory* is success)
$fn:"remove_dir"(PathBuf p) -> $handle[Result[$void, FsError]];                     # ERR_FS_NOT_EMPTY
$fn:"remove_dir_all"(PathBuf p) -> $handle[Result[u64, FsError]];                   # fd-relative (openat/unlinkat) traversal: immune to symlink-swap races (CVE-2022-21658 class); returns entries removed
$fn:"remove_file"(PathBuf p) -> $handle[Result[$void, FsError]];

# Recursive walking (fd-relative, async, bounded memory)
$struct: WalkOptions {
    u32  min_depth;  u32 max_depth;          # 0 = the root itself; max_depth 0 means "unbounded"
    bool follow_symlinks;                    # cycle-safe: tracks (device, inode) of ancestors; a loop yields Err(ERR_FS_SYMLINK_LOOP) for that entry and continues
    bool contents_first;                     # post-order (needed to delete trees)
    bool same_file_system;                   # do not cross mount points (find -xdev, du -x)
    bool skip_hidden;                        # names beginning with '.' (POSIX) or FILE_ATTRIBUTE_HIDDEN (Windows)
    bool sort_by_name;                       # deterministic order
    u32  max_open_dirs;                      # default 64 descriptors in flight; deeper trees reopen by relative path
}

$class: "Walker" {
    $fn:"new"(PathBuf root, WalkOptions opts <- WalkOptions::default()) -> Walker;
    $fn:"filter_entry"(Fn[bool(&DirEntry)] pred) -> Walker;                   # prune: false on a directory skips its subtree (walkdir::filter_entry)
    $fn:"next"() -> $handle[Option[Result[WalkEntry, FsError]]];
    $fn:"skip_current_dir"() -> void;                                       # COMPUTE
    $fn:"collect"() -> $handle[Result[$list[WalkEntry], FsError]];
}
$struct: WalkEntry { $field: DirEntry entry; $field: u32 depth; $field: bool is_loop; }

# Glob and fnmatch: Python glob/fnmatch, Rust glob/globset, Java PathMatcher("glob:..")
$class: "GlobMatcher" {
    $field: string pattern;
    $fn:"compile"(string glob_pat, GlobOptions opts <- GlobOptions::default()) -> Result[GlobMatcher, FsError];   # ERR_FS_INVALID_ARGUMENT on unbalanced []/{} 
    $fn:"matches"(PathBuf candidate) -> bool;                                       # COMPUTE
    $fn:"fnmatch"(string name, string pat) -> bool;                                 # COMPUTE; fnmatch.fnmatch (platform case rule)
    $fn:"fnmatchcase"(string name, string pat) -> bool;                             # always case-sensitive
    $fn:"filter"(&$list[string] names, string pat) -> $list[string];                # fnmatch.filter
    $fn:"translate"(string pat) -> string;                                          # glob -> regex source (regex library syntax)
    $fn:"expand"(PathBuf root) -> $handle[Result[$list[PathBuf], FsError]];  # ASYNC walk of only the needed prefix; results sorted when opts.sorted
}
$struct: GlobOptions { bool recursive_double_star; bool include_hidden; bool case_sensitive; bool braces; bool sorted; bool dirs_only; }
```

- **Glob grammar**: `*` any run of non-separator characters; `?` one non-separator character; `[abc]`, `[a-z]`, `[!abc]`/`[^abc]` character classes (`[[:alpha:]]` POSIX classes accepted); `**` as a whole path component matches zero or more directories (only when `recursive_double_star`, default true for `rglob`/`expand`); `{a,b,c}` alternation when `braces` (off by default, matches Java/globset, not Python); a leading `.` is **not** matched by `*`/`?`/`[..]` unless `include_hidden` or the pattern itself begins with `.`; `\` escapes the next character (POSIX) - on Windows `/` is the separator in patterns and `\` is a separator, so escapes use `[x]`.
- **Case rule**: `fnmatch` and `matches` are case-sensitive on `PathStyle::Posix` and case-insensitive on Windows (and macOS default volumes, determined by `FsInfo.case_sensitive` for `expand`); `fnmatchcase` is always sensitive.
- **Complexity**: `matches` is `O(n*m)` worst case with memoised backtracking for `*` runs (no exponential blow-up); `expand` is `O(entries visited)`, descending only into directories whose prefix pattern can still match.
- **TOCTOU**: `read_dir`/`Walker` snapshot semantics follow the OS: entries created or removed during iteration may or may not be seen, but each name appears at most once and iteration terminates. `remove_dir_all` is race-safe by construction (fd-relative); a symlink replaced mid-walk is unlinked, not followed.

---

# 7. COPY, MOVE, LINKS, REMOVE & SPACE (`$std::fs::ops`, Python `shutil`)

```vetra
$enum: ReflinkMode : u8 { Never = 0, Auto = 1, Always = 2 }          # copy-on-write clone: FICLONE (btrfs/XFS/bcachefs), clonefile(2) (APFS), ReFS block clone

$struct: CopyOptions {
    bool overwrite;                          # default false: ERR_FS_ALREADY_EXISTS
    bool preserve_mode;                      # default true
    bool preserve_times;                     # copy2 semantics: atime/mtime
    bool preserve_ownership;                 # default false (needs privilege)
    bool preserve_xattrs;                    # default false
    bool follow_symlinks;                    # default true for files; copytree copies the link itself when false
    bool sparse;                             # keep holes via SEEK_HOLE/SEEK_DATA
    ReflinkMode reflink;                     # default Auto
    bool dirs_exist_ok;                      # copytree into an existing directory
    bool fsync;                              # fsync the destination file and its parent directory before returning
}

$class: "ShutilOps" {                          # Python shutil file/tree/disk operations parity
    $fn:"copy"(string src, string dst) -> $handle[Result[string, FsError]];                       # data + mode (shutil.copy)
    $fn:"copy2"(string src, string dst) -> $handle[Result[string, FsError]];                      # data + mode + times (+ xattrs where available)
    $fn:"copyfile"(string src, string dst) -> $handle[Result[string, FsError]];                   # data only
    $fn:"copy_with"(PathBuf src, PathBuf dst, CopyOptions opts) -> $handle[Result[u64, FsError]]; # std::filesystem::copy_file(options); returns bytes copied (0 for a reflink)
    $fn:"copytree"(string src, string dst, bool dirs_exist_ok <- false) -> $handle[Result[string, FsError]];
    $fn:"copytree_with"(PathBuf src, PathBuf dst, CopyOptions opts) -> $handle[Result[u64, FsError]];
    $fn:"rmtree"(string path, bool ignore_errors <- false) -> $handle[Result[$void, FsError]];    # same algorithm as remove_dir_all
    $fn:"move"(string src, string dst) -> $handle[Result[string, FsError]];                       # rename(2); on EXDEV: copy2 + remove (cross-device); dst directory -> move inside
    $fn:"disk_usage"(string path) -> $handle[Result[DiskUsage, FsError]];
    $fn:"which"(string cmd) -> $handle[Option[string]];                                             # ASYNC: PATH scan with PATHEXT on Windows; no execution
    $fn:"chown"(string path, Option[u32] uid, Option[u32] gid) -> $handle[Result[$void, FsError]];
    $fn:"make_archive"(string base, string format, string root_dir) -> $handle[Result[string, FsError]];     # delegates to the archive library: std-file-archive-bundle-library.md
    $fn:"unpack_archive"(string archive, string dest) -> $handle[Result[$void, FsError]];
}

$fn:"hard_link"(PathBuf original, PathBuf link) -> $handle[Result[$void, FsError]];
$fn:"symlink"(PathBuf target, PathBuf link) -> $handle[Result[$void, FsError]];                  # unix symlink / Windows file-or-dir symlink chosen by the target's type when it exists
$fn:"read_link"(PathBuf link) -> $handle[Result[PathBuf, FsError]];
$fn:"canonicalize"(PathBuf p) -> $handle[Result[PathBuf, FsError]];
$fn:"rename"(PathBuf from, PathBuf to) -> $handle[Result[$void, FsError]];                       # atomic within one file system; replaces an existing *file*; directory over non-empty directory -> ERR_FS_NOT_EMPTY
$fn:"rename_noreplace"(PathBuf from, PathBuf to) -> $handle[Result[$void, FsError]];             # renameat2(RENAME_NOREPLACE) / link+unlink / MoveFile; ERR_FS_ALREADY_EXISTS
$fn:"rename_exchange"(PathBuf a, PathBuf b) -> $handle[Result[$void, FsError]];                  # renameat2(RENAME_EXCHANGE) atomic swap (Linux) / renamex_np(RENAME_SWAP) (macOS); ERR_FS_UNSUPPORTED elsewhere
$fn:"current_dir"() -> Result[PathBuf, FsError];                                                 # COMPUTE (process-global)
$fn:"set_current_dir"(PathBuf p) -> $handle[Result[$void, FsError]];                             # process-global: races with other routines using relative paths; prefer absolute paths / dirfd-relative APIs
$fn:"space"(PathBuf p) -> $handle[Result[FsInfo, FsError]];                                      # alias of fs_info
```

- **Copy algorithm** (`copy_with`): (1) `reflink != Never` and same file system -> `FICLONE`/`clonefile` (O(1), no data read); (2) else `copy_file_range` loop (Linux >= 5.3 cross-fs, kernel-side), `sendfile`, `fcopyfile` (macOS), `CopyFile2` (Windows); (3) else a 1 MiB buffered read/write loop with `posix_fadvise(SEQUENTIAL)`; `sparse` copies skip holes. The destination is written into a sibling temp file and renamed when `overwrite` is true, so a failed copy never leaves a truncated destination.
- **Cross-device `rename`** is never emulated by `rename` (it returns `ERR_FS_CROSS_DEVICE_LINK`); only `ShutilOps.move` falls back to copy + delete (and is **not atomic** then).
- **`rmtree` safety**: refuses `/`, a drive root, and the current directory unless `ignore_errors`; follows no symlinks; on Windows clears READONLY before delete; uses `unlinkat` relative to the directory descriptor.
- `which` scans `PATH` (with `PATHEXT` on Windows) and stats each candidate, so it is `ASYNC`; it never executes anything. See the process library for execution.

---

# 8. ATOMIC OPERATIONS, DURABILITY & WRITE JOURNALS ($std::fs::atomic)

```vetra
$fn:"atomic_swap"(PathBuf temp_file_path, PathBuf live_file_path) -> $handle[Result[$void, FsError]];

$struct: AtomicWriteOptions {
    bool fsync_file;                         # default true: sync_all the temp file before rename
    bool fsync_dir;                          # default true: fsync the parent directory after rename (makes the rename durable)
    u32  mode;                               # creation mode of a NEW target; an existing target keeps its mode/owner unless preserve_metadata is false
    bool preserve_metadata;                  # default true: copy mode/owner/xattrs from the existing target
    Option[PathBuf] temp_dir;                # must be on the same file system; default = target's directory
    bool no_replace;                         # fail with ERR_FS_ALREADY_EXISTS when the target exists
}

$fn:"atomic_write"(PathBuf target, &$buf[u8] data, AtomicWriteOptions opts <- AtomicWriteOptions::default()) -> $handle[Result[$void, FsError]];
$fn:"atomic_write_with"(PathBuf target, Fn[$handle[Result[$void, FsError]](&mut File)] writer, AtomicWriteOptions opts <- AtomicWriteOptions::default()) -> $handle[Result[$void, FsError]];   # streams into the temp file; any Err/panic removes the temp file, target untouched
$fn:"sync_dir"(PathBuf dir) -> $handle[Result[$void, FsError]];                                  # SYNC-GATE: open(O_DIRECTORY)+fsync; no-op on Windows (NTFS journals metadata) -> Ok

# Transactional write journal: append-only, checksummed, crash-recoverable record log (RocksDB WAL / SQLite journal style)
$struct: JournalRecord { u64 sequence; $buf[u8] payload; u32 crc32c; }
$class: "WriteJournal" {
    $fn:"open"(PathBuf path, bool create <- true) -> $handle[Result[WriteJournal, FsError]];     # recovers: scans records, truncates a torn tail (partial record or CRC mismatch)
    $fn:"append"(&$buf[u8] payload) -> $handle[Result[u64, FsError]];                 # Ok(sequence); NOT durable until commit
    $fn:"commit"() -> $handle[Result[$void, FsError]];                                  # SYNC-GATE: group commit - all appends so far become durable with one fdatasync/FUA
    $fn:"replay"(u64 from_sequence <- 0) -> $handle[Result[$list[JournalRecord], FsError]];
    $fn:"checkpoint"(u64 upto_sequence) -> $handle[Result[$void, FsError]];           # drops records <= upto (new segment + atomic_swap of the manifest)
    $fn:"len_records"() -> u64;
}
```

## 8.1 Durability matrix (what each primitive guarantees)

| Primitive | Linux | macOS | Windows | Guarantee |
| :--- | :--- | :--- | :--- | :--- |
| `File.sync_all` | `fsync(fd)` | `fcntl(F_FULLFSYNC)` (plain `fsync` does **not** flush the drive cache) | `FlushFileBuffers` | file data and metadata durable |
| `File.sync_data` | `fdatasync(fd)` | `F_FULLFSYNC` | `FlushFileBuffers` | file data and size durable |
| `sync_dir` | `fsync(dirfd)` | `F_FULLFSYNC` on the dir | no-op | directory entries (new names, renames) durable |
| `OpenOptions.dsync` / `sync_all_writes` | `O_DSYNC` / `O_SYNC` | `O_DSYNC` | `FILE_FLAG_WRITE_THROUGH` | every write is durable when it completes (slow) |
| NVMe `flush` / `NvmeIoOptions.fua` | Flush / FUA bit | n/a | n/a | volatile write cache flushed / this write bypasses it |
| `rename`/`atomic_swap` | atomic w.r.t. crashes on ext4 (`data=ordered`), XFS, btrfs, ZFS; **no data durability without fsync** | APFS atomic | `MoveFileExW(REPLACE_EXISTING \| WRITE_THROUGH)`; `ReplaceFileW` keeps ACLs | a reader/crash observes old or new, never half |

- **`atomic_write` algorithm**: create `target.tmp.<random>` with `O_CREAT|O_EXCL|O_NOFOLLOW` (mode `0o600` then fixed to the target's), `write_all`, `sync_all` (if `fsync_file`), copy metadata (if existing), `rename` over the target, `sync_dir(parent)` (if `fsync_dir`). On any failure the temp file is unlinked. A crash can leave an orphan `*.tmp.*` file but never a torn target; `cleanup_orphans(dir, older_than)` removes them.
- **Error semantics of fsync** ("fsyncgate"): after a failed `sync_*` the dirty pages may be dropped by the kernel and a retry can falsely succeed; the library therefore marks the `File` **poisoned** after a failed `sync_all`/`sync_data`: further writes/syncs return `ERR_FS_IO` until the file is reopened, and the error is reported once to the awaiting routine and logged through the audit event `fs.sync_failed`.
- **Both files must reside on the same mount/volume** for `atomic_swap` (`ERR_FS_CROSS_DEVICE_LINK` on `EXDEV`); `atomic_swap` writes to `temp_file_path` MUST be flushed via `sync_all()` before the call: on POSIX it performs `rename(2)` followed by `fsync` on the parent directory fd; on Windows it uses `ReplaceFileW` / `MoveFileExW(MOVEFILE_REPLACE_EXISTING | MOVEFILE_WRITE_THROUGH)`.

---

# 9. TEMPORARY FILES AND DIRECTORIES (`$std::fs::temp`; Python `tempfile`, Rust `tempfile`, Java `Files.createTemp*`)

```vetra
$class: "NamedTemporaryFile" {                 # Python tempfile parity
    $field: string name;
    $fn:"create"(string mode <- "w+b", Option[string] suffix <- None, Option[string] prefix <- None, Option[PathBuf] dir <- None, bool delete <- true) -> $handle[Result[NamedTemporaryFile, FsError]];
    $fn:"mkstemp"(Option[string] suffix <- None, Option[string] prefix <- None, Option[PathBuf] dir <- None) -> $handle[Result[(File, PathBuf), FsError]];       # returns an owned File instead of a raw fd
    $fn:"mkdtemp"(Option[string] suffix <- None, Option[string] prefix <- None, Option[PathBuf] dir <- None) -> $handle[Result[PathBuf, FsError]];
    $fn:"gettempdir"() -> PathBuf;                                                   # COMPUTE: $TMPDIR / $TEMP / $TMP / /tmp / /var/tmp / cwd, first existing writable
    $fn:"file"() -> &mut File;
    $fn:"persist"(PathBuf target) -> $handle[Result[File, FsError]];           # atomic rename to the final name; cancels delete-on-drop
    $fn:"close"() -> $handle[Result[$void, FsError]];
}

$class: "TempDir" {                              # RAII directory: recursively removed on $drop (remove_dir_all semantics)
    $fn:"create"(Option[string] prefix <- None, Option[PathBuf] dir <- None) -> $handle[Result[TempDir, FsError]];
    $fn:"path"() -> &PathBuf;
    $fn:"keep"() -> PathBuf;                                                     # disables removal
    $fn:"close"() -> $handle[Result[$void, FsError]];                            # remove now and report errors
}

$class: "SpooledTemporaryFile" {                 # Python tempfile.SpooledTemporaryFile: RAM buffer, rolls to disk beyond max_size
    $fn:"create"(u64 max_size <- 1048576, string mode <- "w+b") -> SpooledTemporaryFile;     # COMPUTE: nothing on disk yet
    $fn:"rollover"() -> $handle[Result[$void, FsError]];
    $fn:"is_rolled"() -> bool;
}

$fn:"anonymous_tempfile"(Option[PathBuf] dir <- None) -> $handle[Result[File, FsError]];   # O_TMPFILE (Linux >= 3.11): unnamed inode, never visible; `link_into(path)` publishes it atomically (linkat via /proc/self/fd); fallback: create+unlink
```

- **Security**: names are `prefix` + 8 random base-32 characters (>= 40 bits from the OS CSPRNG) + `suffix`; creation uses `O_CREAT | O_EXCL | O_NOFOLLOW | O_CLOEXEC` with mode `0o600` (directories `0o700`), preventing symlink and TOCTOU races. `tmpnam`/`mktemp` style name-only APIs are not provided.
- **Delete-on-drop**: on POSIX the file is unlinked at `$drop` (and by `close`); on Windows `FILE_FLAG_DELETE_ON_CLOSE` removes it when the last handle closes. A crash leaves the file (`delete` is best-effort); `$std::fs::temp::reap(dir, prefix, older_than)` removes stale ones.
- `TempDir` removal errors in `$drop` are logged and swallowed; call `close().await?` to observe them.

---

# 10. FILE-SYSTEM WATCHING (`$std::fs::watch`; Java `WatchService`, Rust `notify`, Python `watchdog`/`inotify`)

```vetra
$enum: FsEventKind : u8 { Created = 0, Modified = 1, Removed = 2, RenamedFrom = 3, RenamedTo = 4, AttribChanged = 5, Accessed = 6, Overflow = 7 }

$struct: FsEvent {
    $field: FsEventKind kind;
    $field: PathBuf path;                    # for rename pairs, `RenamedFrom` and `RenamedTo` share `cookie`
    $field: u64 cookie;
    $field: bool is_dir;
}

$struct: WatchOptions { bool recursive; bool follow_symlinks; u32 debounce_ms; u32 queue_capacity; }   # debounce_ms 0 = raw events; queue_capacity default 16384

$class: "FsWatcher" {
    $fn:"new"(WatchOptions opts <- WatchOptions::default()) -> $handle[Result[FsWatcher, FsError]];
    $fn:"watch"(PathBuf path) -> $handle[Result[WatchId, FsError]];       # a recursive watch on Linux adds one inotify watch per directory (max_user_watches applies -> ERR_FS_TOO_MANY_OPEN)
    $fn:"unwatch"(WatchId id) -> $handle[Result[$void, FsError]];
    $fn:"next_event"() -> $handle[Option[Result[FsEvent, FsError]]];        # ASYNC stream; None after close()
    $fn:"close"() -> $handle[Result[$void, FsError]];
}
$type: WatchId <- u64;
```

- Backends: Linux `inotify` (`IN_CREATE|IN_MODIFY|IN_DELETE|IN_MOVED_*|IN_ATTRIB|IN_Q_OVERFLOW`; `fanotify` for mount-wide watches with `CAP_SYS_ADMIN`), macOS `FSEvents` (directory-level, coalesced; per-file via `kqueue` `EVFILT_VNODE`), Windows `ReadDirectoryChangesExW` with `FILE_NOTIFY_CHANGE_*`, BSD `kqueue`. Network file systems (NFS/SMB) deliver no events for remote changes: `FsWatcher` offers `poll_fallback(interval_ms)`.
- Delivery is at-most-once with coalescing; an overflowing kernel queue emits `Overflow` and the application must rescan. Ordering holds per watched directory only.
- Event handling is **observational**: it does not replace content hashing/`mtime` checks for correctness (editors write temp files and rename).

---

# 11. STATE MACHINE LIFECYCLE MODEL ($stmac), EXPORT DECLARATIONS & WORKED EXAMPLES

## 11.1 NVMe direct I/O lifecycle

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

$struct: $state_nvme_retry {
    $id: 6;
    $name: "NVME_RETRY_PENDING";
    $attempt: u32;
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

    $transition: ($from <- &$state_nvme_cq_polled, $to <- &$state_nvme_retry, $guard <- (status_ok == false && dnr == false && attempts < 3)) {
        $current_state <- &$state_nvme_retry;
    }

    $transition: ($from <- &$state_nvme_retry, $to <- &$state_nvme_sq_submitted, $guard <- (cmd_reposted == true)) {
        $current_state <- &$state_nvme_sq_submitted;
    }

    $transition: ($from <- &$state_nvme_cq_polled, $to <- &$state_nvme_error, $guard <- (status_ok == false && (dnr == true || attempts >= 3))) {
        $current_state <- &$state_nvme_error;
    }

    $transition: ($from <- &$state_nvme_completed, $to <- &$state_nvme_idle, $guard <- (handle_resolved == true)) {
        $current_state <- &$state_nvme_idle;
    }
}
```

## 11.2 Atomic-write lifecycle

```vetra
$struct: $state_aw_temp_created { $id: 0; $name: "AW_TEMP_CREATED"; }
$struct: $state_aw_data_written { $id: 1; $name: "AW_DATA_WRITTEN"; $bytes: u64; }
$struct: $state_aw_file_synced  { $id: 2; $name: "AW_FILE_DURABLE"; }
$struct: $state_aw_renamed      { $id: 3; $name: "AW_RENAMED_OVER_TARGET"; }
$struct: $state_aw_committed    { $id: 4; $name: "AW_DIR_FSYNCED_COMMITTED"; }
$struct: $state_aw_aborted      { $id: 5; $name: "AW_TEMP_UNLINKED"; }

$stmac: ($name <- "atomic_write_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_aw_temp_created;

    $transition: ($from <- &$state_aw_temp_created, $to <- &$state_aw_data_written, $guard <- (write_all_ok == true)) {
        $current_state <- &$state_aw_data_written;
    }
    $transition: ($from <- &$state_aw_data_written, $to <- &$state_aw_file_synced, $guard <- (sync_all_ok == true)) {
        $current_state <- &$state_aw_file_synced;
    }
    $transition: ($from <- &$state_aw_file_synced, $to <- &$state_aw_renamed, $guard <- (rename_ok == true)) {
        $current_state <- &$state_aw_renamed;
    }
    $transition: ($from <- &$state_aw_renamed, $to <- &$state_aw_committed, $guard <- (dir_fsync_ok == true)) {
        $current_state <- &$state_aw_committed;
    }
    $transition: ($from <- &$state_aw_temp_created, $to <- &$state_aw_aborted, $guard <- (any_step_failed == true)) {
        $current_state <- &$state_aw_aborted;
    }
    $transition: ($from <- &$state_aw_data_written, $to <- &$state_aw_aborted, $guard <- (any_step_failed == true)) {
        $current_state <- &$state_aw_aborted;
    }
    $transition: ($from <- &$state_aw_file_synced, $to <- &$state_aw_aborted, $guard <- (any_step_failed == true)) {
        $current_state <- &$state_aw_aborted;
    }
}
```

## 11.3 NVMe pipeline

```vetra
$pl: ($name <- "nvme_direct_dma_pipeline"; $pipelining <- "parallel"; $parallelism <- "MIME") {
    $stage: "sqe_build"     { $micro_routine: "populate_prp_list"() -> void {} }
    $stage: "doorbell_poll" { $nano_routine: "spin_poll_cqe_phase"() -> void {} }
}
```

## 11.4 Export declarations

```vetra
$export: {
    $enum: { FsErrorKind, SeekFrom, Advice, LockMode, FileType, Access, XattrFlag, PathStyle, Component, ReflinkMode, FsEventKind, NvmeStatusType, OpenFlag },
    $obj: { File, LockGuard, NvmeDirectController, DirIterator, Walker, GlobMatcher, ShutilOps, NamedTemporaryFile, TempDir, SpooledTemporaryFile, FileLock, WriteJournal, Xattrs, FsWatcher },
    $fn: { atomic_swap, atomic_write, atomic_write_with, sync_dir, read_bytes, read_string, read_lines, write_bytes, write_string, append_bytes, metadata, symlink_metadata, set_permissions, set_owner, set_times, fs_info, access, same_file, mounts, is_mount, read_dir, read_dir_sorted, create_dir, create_dir_all, remove_dir, remove_dir_all, remove_file, hard_link, symlink, read_link, canonicalize, rename, rename_noreplace, rename_exchange, current_dir, set_current_dir, space, anonymous_tempfile },
    $struct: { MountEntry, NvmeSubmissionQueueEntry, NvmeCompletionQueueEntry, NvmeNamespaceInfo, NvmeIoOptions, FileMetadata, FileTimes, OpenOptions, Permissions, FsInfo, FsError, PathBuf, DiskUsage, DirEntry, WalkOptions, WalkEntry, GlobOptions, CopyOptions, AtomicWriteOptions, JournalRecord, FsEvent, WatchOptions, $state_nvme_idle, $state_nvme_sq_submitted, $state_nvme_dma_transfer, $state_nvme_cq_polled, $state_nvme_completed, $state_nvme_error, $state_nvme_retry, $state_aw_temp_created, $state_aw_data_written, $state_aw_file_synced, $state_aw_renamed, $state_aw_committed, $state_aw_aborted },
    $type: { Path, PurePath, WatchId },
    $stmac: { nvme_direct_io_fsm, atomic_write_fsm },
    $pl: { nvme_direct_dma_pipeline }
}
```

## 11.5 Worked examples

```vetra
at $env:$path::$default <- "std.fs" get { "File", "PathBuf", "atomic_swap", "atomic_write" }

$async $fn:"transactional_checkpoint_commit"(string dir) -> Result[$void, FsError] {
    $var: PathBuf target <- PathBuf.from_str(dir).join("model.weights");
    $var: PathBuf staging <- PathBuf.from_str(dir).join("model.weights.tmp");
    # `staging` was written and sync_all()'d by the producer; the swap publishes it atomically
    $ret await atomic_swap(staging, target);
}

$async $fn:"save_config"(PathBuf path, &$buf[u8] bytes) -> Result[$void, FsError] {
    # temp file + fsync + rename + directory fsync in one call; the old file survives any crash
    $ret await atomic_write(path, bytes, AtomicWriteOptions { fsync_file: true, fsync_dir: true, mode: 0o640, preserve_metadata: true, temp_dir: None, no_replace: false });
}
```

```vetra
at $env:$path::$default <- "std.fs" get { "Walker", "WalkOptions", "GlobMatcher", "FileType" }

# Sum the sizes of all "*.log" files below a root, never crossing mount points, skipping hidden directories.
$async $fn:"log_bytes_below"(PathBuf root) -> Result[u64, FsError] {
    $var: GlobMatcher m <- GlobMatcher.compile("*.log")?;
    $var: Walker w <- Walker.new(root, WalkOptions { min_depth: 1, max_depth: 0, follow_symlinks: false, contents_first: false,
                                                      same_file_system: true, skip_hidden: true, sort_by_name: false, max_open_dirs: 64 });
    $var: u64 total <- 0u;
    while ($true) {
        $match (await w.next()) {
            Some(Ok(e))  => {
                if (e.entry.file_type == FileType::Regular && m.matches(e.entry.path)) {
                    total <- total + (await e.entry.metadata())?.size_bytes;
                }
            },
            Some(Err(_)) => { },                    # unreadable subtree: skip, keep walking
            None         => { break; }
        }
    }
    $ret Ok(total);
}
```

---

# 12. EXTENDED API REFERENCE: MODES, ERRORS, SAFETY & PARITY (`$std::fs`)

## 12.1 Open modes

- **Mode strings**: `"r"` (read), `"w"` (truncate/create write), `"a"` (append), `"x"` (exclusive create `O_CREAT | O_EXCL`), `"+"` (read+write), `"b"` (binary). Equivalent `OpenOptions`: `"r"` = `{read}`; `"w"` = `{write, create, truncate}`; `"a"` = `{append, create}`; `"x"` = `{write, create_new}`; `"r+"` = `{read, write}`; `"w+"` = `{read, write, create, truncate}`; `"a+"` = `{read, append, create}`.
- **Append**: `O_APPEND` writes are positioned atomically at the current EOF by the kernel on local file systems (not on NFS); `write_at` on an append-mode file ignores the offset on Linux (POSIX unspecified) - documented, not hidden.

## 12.2 Error enum `FsErrorKind` (`E13940..E13959`) and payload `FsError`

> **Registry note (was R2-C6-01)**: band `E13940..E13959` (`FsErrorKind`) is registered in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) Section 8.12.

```vetra
@error_band("E13940..E13959")
$enum: FsErrorKind : u16 {
    ERR_FS_NOT_FOUND            = 13940,   # ENOENT / ERROR_FILE_NOT_FOUND / ERROR_PATH_NOT_FOUND
    ERR_FS_PERMISSION_DENIED    = 13941,   # EACCES / EPERM / ERROR_ACCESS_DENIED
    ERR_FS_ALREADY_EXISTS       = 13942,   # EEXIST / ERROR_ALREADY_EXISTS ("x" mode, mkdir(exist_ok: false), no_replace)
    ERR_FS_IS_A_DIRECTORY       = 13943,   # EISDIR
    ERR_FS_NOT_A_DIRECTORY      = 13944,   # ENOTDIR
    ERR_FS_UNEXPECTED_EOF       = 13945,   # read_exact hit EOF before filling the buffer
    ERR_FS_SYMLINK_LOOP         = 13946,   # ELOOP / ERROR_CANT_RESOLVE_FILENAME
    ERR_FS_CROSS_DEVICE_LINK    = 13947,   # EXDEV
    ERR_FS_STORAGE_FULL         = 13948,   # ENOSPC / EDQUOT / ERROR_DISK_FULL
    ERR_FS_INVALID_PATH_ENCODING = 13949,  # non-UTF-8 where UTF-8 required, or interior NUL
    ERR_FS_NVME_DMA_UNALIGNED   = 13950,   # SPDK PRP buffer not page-aligned or not DMA-pinned
    ERR_FS_NVME_IO_TIMEOUT      = 13951,   # NVMe completion timed out or controller reported a media error
    ERR_FS_NOT_EMPTY            = 13952,   # ENOTEMPTY (remove_dir, rename over a non-empty directory)
    ERR_FS_NAME_TOO_LONG        = 13953,   # ENAMETOOLONG / ERROR_FILENAME_EXCED_RANGE
    ERR_FS_BUSY                 = 13954,   # EBUSY / ETXTBSY / ERROR_SHARING_VIOLATION (file in use)
    ERR_FS_INVALID_ARGUMENT     = 13955,   # EINVAL: bad offset/alignment (O_DIRECT), malformed glob/URI, negative seek, invalid UTF-8 content, NVMe LBA out of range
    ERR_FS_TOO_MANY_OPEN        = 13956,   # EMFILE / ENFILE / inotify watch limit (ENOSPC from inotify_add_watch)
    ERR_FS_LOCK_CONFLICT        = 13957,   # EWOULDBLOCK on try_lock / EDEADLK / ERROR_LOCK_VIOLATION
    ERR_FS_UNSUPPORTED          = 13958,   # ENOTSUP / ENOSYS / EOPNOTSUPP (reflink, punch_hole, O_TMPFILE, rename_exchange absent)
    ERR_FS_IO                   = 13959    # EIO / failed fsync (poisoned file) / any other device error
}

$struct: FsError {
    $field: FsErrorKind kind;
    $field: i32 os_code;                  # errno / GetLastError / (sct << 8 | sc) for NVMe; 0 when none
    $field: str operation;                # "open", "rename", "fsync", ...
    $field: Option[PathBuf] path;         # primary path when known
    $field: Option[PathBuf] other_path;   # second path for rename/copy/link
}
```

| Legacy ordinal | Variant | Trigger |
| :--- | :--- | :--- |
| `ERR_FS_001` | `ERR_FS_NOT_FOUND` | File or directory does not exist (`ENOENT`) |
| `ERR_FS_002` | `ERR_FS_PERMISSION_DENIED` | Insufficient privileges (`EACCES` / `EPERM`) |
| `ERR_FS_003` | `ERR_FS_ALREADY_EXISTS` | `"x"` exclusive create or `mkdir(exist_ok: false)` on existing path (`EEXIST`) |
| `ERR_FS_004` | `ERR_FS_IS_A_DIRECTORY` | File read/write attempted on directory (`EISDIR`) |
| `ERR_FS_005` | `ERR_FS_NOT_A_DIRECTORY` | `DirIterator.open` or path traversal through non-directory (`ENOTDIR`) |
| `ERR_FS_006` | `ERR_FS_UNEXPECTED_EOF` | `File.read_exact` hit EOF before filling buffer |
| `ERR_FS_007` | `ERR_FS_SYMLINK_LOOP` | Too many levels of symbolic links (`ELOOP`) |
| `ERR_FS_008` | `ERR_FS_CROSS_DEVICE_LINK` | `atomic_swap` or `rename` across different filesystems (`EXDEV`) |
| `ERR_FS_009` | `ERR_FS_STORAGE_FULL` | Disk quota or device space exhausted (`ENOSPC` / `EDQUOT`) |
| `ERR_FS_010` | `ERR_FS_INVALID_PATH_ENCODING` | Non-UTF-8 OS path where UTF-8 is required, or interior NUL byte |
| `ERR_FS_011` | `ERR_FS_NVME_DMA_UNALIGNED` | SPDK NVMe PRP buffer not 4 KiB-aligned or not DMA-pinned |
| `ERR_FS_012` | `ERR_FS_NVME_IO_TIMEOUT` | NVMe completion queue poll timed out or controller reported media error |
| (new) | `ERR_FS_NOT_EMPTY` ... `ERR_FS_IO` | see enum comments |

The band is **full** (20 of 20). `EROFS`/`ERROR_WRITE_PROTECT` map to `ERR_FS_PERMISSION_DENIED` (with `os_code` = `EROFS`); errno values without a dedicated kind (`EFBIG`, `EMLINK`, `ESTALE`, `ETIMEDOUT` from network file systems; `EINTR` is retried) map to `ERR_FS_IO` with `os_code` carrying the raw value; `EINVAL` on a *capability probe* maps to `ERR_FS_UNSUPPORTED`; `Errc` of [`std-errors-and-exceptions-library.md`](std-errors-and-exceptions-library.md) is the portable errno mirror (`FsError::as_errc()`). The `ERR_FS_NNN` ordinals are names only (error document Section 8.9).

## 12.3 Edge cases & crash-consistency guarantees

- **`atomic_swap` durability**: see Section 8.1; `ERR_FS_CROSS_DEVICE_LINK` on `EXDEV`.
- **`PathBuf.join` absolute segment**: joining an absolute segment (e.g. `"/etc"`) replaces the preceding path, matching Python `pathlib.Path` and Rust `PathBuf`.
- **Symlink loops & Windows long paths**: `resolve(strict: true)` detects symlink cycles (`ELOOP` -> `ERR_FS_SYMLINK_LOOP`); Windows paths `>= 260` chars automatically use `\\?\` extended-length prefixes.
- **Temporary file security**: `NamedTemporaryFile.create` and `mkstemp` open with `O_CREAT | O_EXCL | O_NOFOLLOW` and mode `0o600` (owner read/write only) to prevent symlink/TOCTOU races.
- **NVMe DMA alignment**: `NvmeDirectController` requires `dest`/`src` buffers to be 4 KiB page-aligned and pinned in `$vmem`; unaligned buffers fail with `ERR_FS_NVME_DMA_UNALIGNED`.
- **Case-insensitive collisions**: creating `A` then `a` on a case-insensitive volume yields `ERR_FS_ALREADY_EXISTS`; copy/extract tools must detect it (the archive library does).
- **Unicode normalisation**: HFS+ (NFD) and APFS (normalisation-insensitive) can return a different byte sequence than the one created; compare with `same_file` rather than string equality.
- **Sparse files and `set_len`**: extending with `set_len` creates a hole where supported; `metadata().blocks_512` reflects allocation; `copy` keeps holes only with `CopyOptions.sparse`.
- **Rename semantics**: replacing an existing file is atomic; replacing a directory requires it to be empty (POSIX) or fails outright (Windows `MoveFileEx` cannot replace directories).
- **Unlinking open files**: POSIX allows it (inode lives until the last close); Windows fails with `ERR_FS_BUSY` unless opened with `share_delete`.
- **No implicit global state**: relative paths resolve against the process cwd at the time the handle *completes its submission*; routines that care use absolute paths (or `Dir` handles, future).

## 12.4 Thread-safety, ownership & parity

- **Thread-safety**: `File` is `Send`; `read_at`/`write_at` are `Sync`-safe concurrent operations on one `File`; offset-based `read`/`write` share the OS kernel file offset (use `try_clone()` or external `Mutex` for independent or serialized access). `File.$drop` closes the underlying fd/HANDLE automatically. `PathBuf` is an owned, immutable-value-like buffer (`Send + Sync`). `FsWatcher`/`Walker`/`DirIterator` are `Send` (one consumer routine).
- **Process-global state**: `set_current_dir`, `umask` (not exposed: set once at startup by the process library), and environment-derived paths (`home`, `temp_dir`) are global; changes are visible to all routines immediately.

| Feature | C | C++17 | Python | Rust | Java | Vetra (`$std::fs`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| File handle | `FILE*` / `fd` | `std::fstream` | `open()` | `std::fs::File` | `FileChannel` / `AsynchronousFileChannel` | `File` (async) |
| Positioned I/O | `pread`/`pwrite` | -- | `os.pread`/`pwrite` | `FileExt::read_at` | `FileChannel.read(buf, pos)` | `read_at`/`write_at` |
| Vectored I/O | `readv`/`writev` | -- | `os.readv`/`writev` | `read_vectored` | `GatheringByteChannel` | `read_vectored`/`write_vectored` |
| Path manipulation | -- | `std::filesystem::path` | `pathlib.Path` | `std::path::PathBuf` | `java.nio.file.Path` | `PathBuf` / `Path` |
| Lexical normal/relative | -- | `lexically_normal/relative/proximate` | `os.path.normpath`/`relpath` | `components()`, `path::absolute` | `Path.normalize`/`relativize` | `lexically_*`, `absolute` |
| Directory iteration | `opendir` | `directory_iterator` | `os.scandir` | `fs::read_dir` | `Files.newDirectoryStream` | `DirIterator`, `read_dir` |
| Recursive walk | `nftw`/`fts` | `recursive_directory_iterator` | `os.walk` | `walkdir` | `Files.walkFileTree` | `Walker` |
| Glob | `glob(3)`/`fnmatch` | -- | `glob`/`fnmatch` | `glob`/`globset` | `PathMatcher` | `GlobMatcher` |
| Tree copy / delete | -- | `fs::copy` / `remove_all` | `shutil.copytree` / `rmtree` | `fs::remove_dir_all` | `Files.walkFileTree` | `ShutilOps` |
| Reflink copy | `ioctl(FICLONE)` | -- | `shutil.copy` (3.14 `copy_file_range`) | `reflink-copy` | -- | `CopyOptions.reflink` |
| Temp files | `tmpfile` / `mkstemp` | -- | `tempfile` | `tempfile` crate | `Files.createTempFile` | `NamedTemporaryFile`, `TempDir` |
| Advisory locks | `flock` / `fcntl` | -- | `fcntl.flock` | `File::lock` / `fs2` | `FileLock` | `FileLock` / `File.lock` |
| fsync | `fsync`/`fdatasync` | -- | `os.fsync` | `File::sync_all`/`sync_data` | `FileChannel.force` | `sync_all`/`sync_data`/`sync_dir` |
| Atomic write | (manual) | -- | (manual) | `atomicwrites` crate | `Files.move(ATOMIC_MOVE)` | `atomic_write` |
| Watching | `inotify` | -- | `watchdog` | `notify` | `WatchService` | `FsWatcher` |
| Free space | `statvfs` | `space_info` | `shutil.disk_usage` | `fs2::available_space` | `FileStore.getUsableSpace` | `fs_info`, `disk_usage` |
| xattr | `getxattr` | -- | `os.getxattr` | `xattr` crate | `UserDefinedFileAttributeView` | `Xattrs` |
| Not provided | `chroot`, `mknod` | `fs::permissions` ACL semantics | `os.chroot` | -- | `AclFileAttributeView` | N-A (privileged/OS-specific; see Section 4) |

## 12.5 Migration: C/C++/Java/Python/Rust -> Vetra

| Source idiom | Vetra equivalent |
| :--- | :--- |
| Rust `fs::read_to_string(p)?` | `read_string(p).await?` |
| Rust `fs::create_dir_all(p)?` | `create_dir_all(p, 0o777).await?` |
| Rust `OpenOptions::new().append(true).create(true).open(p)?` | `File::open("a"-mode)` / `open_with(p, OpenOptions { append: true, create: true, .. })` |
| C++ `fs::weakly_canonical(p)` | `p.resolve(false).await?` |
| C++ `fs::lexically_relative(a, b)` | `a.lexically_relative(&b)` |
| Python `Path(p).read_text()` | `p.read_text("utf-8").await?` |
| Python `shutil.copytree(a, b, dirs_exist_ok=True)` | `ShutilOps.copytree(a, b, true).await?` |
| Python `tempfile.TemporaryDirectory()` | `TempDir::create(None, None).await?` |
| Python `os.walk(top)` | `Walker::new(top, WalkOptions::default())` + `next()` loop |
| Java `Files.walkFileTree(start, visitor)` | `Walker` + `filter_entry`; visitor callbacks become the loop body |
| Java `Files.move(a, b, ATOMIC_MOVE)` | `rename(a, b).await?` (same volume) |
| Java `FileChannel.force(true)` | `file.sync_all().await?` |
| C `fsync(fd); rename(tmp, dst);` | `atomic_write(dst, bytes, AtomicWriteOptions::default()).await?` |

## 12.6 Test & Benchmark Guidance

- **Crash-consistency test**: simulate power-loss interruption before vs after `atomic_swap`/`atomic_write` (fault-injecting file system or `dm-flakey`/ptrace-based fsync dropping) and assert the target file is always either the complete old version or the complete new version (never 0-byte or half-written); `WriteJournal` recovery must truncate exactly the torn tail.
- **Throughput benchmark**: compare `File.read` (buffered page cache) vs `NvmeDirectController.submit_read_blocks` (QD=64, 4 KiB random IOPS).
- **Path conformance**: run the Python `pathlib` and C++ `filesystem` path test-suites on `PathStyle::Posix` and `PathStyle::Windows` pure paths (no I/O); property test `p.lexically_normal().lexically_normal() == p.lexically_normal()`.
- **Walk safety**: stress `remove_dir_all` against a racing symlink-swapper; the target of the symlink must never be deleted.
- **Cancellation test**: drop pending read handles mid-flight 10^5 times; no descriptor/leaked SQE (`FsInfo` descriptor count back to baseline).

```vetra
at $env:$path::$default <- "std.fs" get { "File", "FileLock", "DirIterator", "PathBuf", "FileType" }

$async $fn:"count_regular_files"(PathBuf root) -> Result[u64, FsError] {
    $var: DirIterator it <- await DirIterator.open(root)?;
    $var: u64 total <- 0u;
    while ($true) {
        $match (await it.next_entry()) {
            Some(Ok(entry)) => { if (entry.file_type == FileType::Regular) { total <- total + 1u; } },
            Some(Err(e))    => { $ret Err(e); },
            None            => { break; }
        }
    }
    $ret Ok(total);
}

$test: "path_lexical_roundtrip" {
    $var: PathBuf p <- PathBuf.with_style("a/./b/../c//d.tar.gz", PathStyle::Posix);
    assert_eq(p.lexically_normal().as_posix(), "a/c/d.tar.gz");
    assert_eq(p.file_name().unwrap(), "d.tar.gz");
    assert_eq(p.extension().unwrap(), "gz");
    assert_eq(p.suffixes(), [".tar", ".gz"]);
    assert_eq(PathBuf.with_style("/etc", PathStyle::Posix).is_absolute(), true);
    assert_eq(PathBuf.with_style("C:foo", PathStyle::Windows).is_absolute(), false);
    assert_eq(PathBuf.with_style("/a/b", PathStyle::Posix).join("/etc").as_posix(), "/etc");
}

$test: "atomic_write_replaces_whole_file" {
    $var: TempDir d <- TempDir.create(None, None).await_blocking_in_test().unwrap();
    $var: PathBuf f <- d.path().join("cfg");
    atomic_write(f, "v1".as_bytes(), AtomicWriteOptions::default()).await_blocking_in_test().unwrap();
    atomic_write(f, "v2".as_bytes(), AtomicWriteOptions::default()).await_blocking_in_test().unwrap();
    assert_eq(read_bytes(f).await_blocking_in_test().unwrap().as_slice(), "v2".as_bytes());
    assert_eq(read_dir(d.path().clone()).await_blocking_in_test().unwrap().len(), 1u64);     # no orphan temp file left
}

$bench: "read_at_4k_random"(iterations: 100, warmup: 10) {
    $var: File f <- File.open(PathBuf.from_str("bench.dat"), "r").await_blocking_in_test().unwrap();
    $var: $buf[u8] b <- $buf[u8].zeroed(4096u);
    for (i in 0..10000) { black_box(f.read_at((i * 7919u64 % 65536u64) * 4096u64, &mut b).await_blocking_in_test()); }
}
```

---

## 12.7 Additional Python-parity names (add-only: `pathlib`, `shutil`, `tempfile`, `glob`)

| Python | Vetra | Signature | X | Notes |
| :--- | :--- | :--- | :-: | :--- |
| `pathlib.Path.iterdir` | `PathBuf::iterdir` | `() -> $handle[Result[$iter[PathBuf], FsError]]` | A | child paths (not `DirEntry`); order unspecified; alias of `read_dir` mapped to paths |
| `shutil.copymode` | `copymode` | `(str src, str dst, bool follow_symlinks <- true) -> $handle[Result[$void, FsError]]` | A | permission bits only |
| `shutil.copystat` | `copystat` | `(str src, str dst, bool follow_symlinks <- true) -> $handle[Result[$void, FsError]]` | A | mode, atime/mtime (ns), flags, xattrs where available |
| `shutil.get_terminal_size` | `get_terminal_size` | `(TerminalSize fallback <- TerminalSize { columns: 80u, lines: 24u }) -> TerminalSize` | C | honours `COLUMNS`/`LINES`, then tty query, then fallback |
| `shutil.ignore_patterns` | `ignore_patterns` | `(&$list[str] patterns) -> IgnoreFn` | C | `$typedef: IgnoreFn <- Fn[(str dir, &$list[str] names) -> $set[str]]`; matches with `fnmatch`; used by `copytree_with` via `CopyOptions.ignore` |
| `tempfile.gettempprefix` | `gettempprefix` | `() -> str` | C | `"tmp"`; `gettempprefixb() -> $buf[u8]` |
| `glob.iglob` | `iglob` | `(str pattern, Option[str] root_dir <- $none, bool recursive <- false, bool include_hidden <- false) -> $iter[Result[str, FsError]]` | A | lazy form of `GlobMatcher::expand`; same grammar and case rule |
| `glob.has_magic` | `has_magic` | `(str s) -> bool` | C | true if `*`, `?`, `[` present |
| `glob.translate` | `glob_translate` | `(str pat, bool recursive <- false, bool include_hidden <- false, Option[&$list[str]] seps <- $none) -> string` | C | path-aware translation to regex source (unlike `GlobMatcher::translate`, which is the `fnmatch.translate` form); `**` spans separators only when `recursive` |

Error mapping: all return `FsError`; no new codes. Tests: `iterdir` vs `read_dir` set equality; `copymode/copystat` round trip on a temp file (mode, mtime_ns equal); `ignore_patterns` filter on `copytree_with`; `iglob` laziness (first result before the walk ends); `has_magic` truth table; `glob_translate` golden strings for `*.txt`, `**/a?`, hidden rules; `get_terminal_size` fallback when no tty.


## Additional source libraries: filesystem abstraction (add-only mapping rows)

Libraries of the same function that were not yet named in this document. Each maps to the existing public names of this module family; no new module is created.

| Source library | What it does | Vetra equivalent |
| :--- | :--- | :--- |
| `watchfiles` | file change notification | watch api of the fs module (inotify and equivalents) |
| `camino` | utf-8 path types for Rust | path types of the fs module (always valid text paths) |

# 13. FILE-SYSTEM UTILITIES: stat, filecmp, fileinput, linecache ($std::fs::utils)

- **NOTE**: Scope is the public variables/constants, functions and classes (with methods and attributes) of `stat`, `filecmp`, `fileinput`, `linecache`. Behaviour reference, idiomatic Vetra result.
- **NOTE (execution classes)**: mode-bit constants and predicates are `COMPUTE` (pure); anything that opens or reads files (`cmp`, `cmpfiles`, `dircmp` listing/compare, `FileInput` reads, `linecache` fills) is `ASYNC` and returns `$handle[Result[T, FsUtilsError]]`.
- **NOTE (float gate)**: no float is required; `stat` time fields are integer nanoseconds (see [`std-os-services-library.md`](std-os-services-library.md) `StatResult`).

## 13.0 Sub-table of contents

14. Purpose, dependencies, layout
15. `stat`: constants, predicates, `filemode`
16. `filecmp`: functions and `DirCmp`
17. `fileinput`: functions and `FileInput`
18. `linecache`: variables and functions
19. Error model
20. Decisions
21. Examples
22. Test list

---

# 14. PURPOSE, DEPENDENCIES, LAYOUT

| Sub-namespace | Python | Depends on |
| :--- | :--- | :--- |
| `$std::fs::utils::stat` | `stat` | none (pure) |
| `$std::fs::utils::cmp` | `filecmp` | `$std::fs` (read, `read_dir`), `$std::os` (`StatResult`) |
| `$std::fs::utils::input` | `fileinput` | `$std::fs`, `$std::io` (`BufRead`, `TextIOWrapper`), `$std::compress` (hooks) |
| `$std::fs::utils::lines` | `linecache` | `$std::fs`, `$std::io` |

Dependencies: [`std-fs-library.md`](std-fs-library.md), [`std-os-services-library.md`](std-os-services-library.md), [`std-io-library.md`](std-io-library.md), [`std-compress-library.md`](std-compress-library.md) (`hook_compressed`).

---

# 15. `stat` (`$std::fs::utils::stat`)

## 15.1 Constants

```vetra
# index constants of the 10-tuple view (StatResult::index)
ST_MODE ST_INO ST_DEV ST_NLINK ST_UID ST_GID ST_SIZE ST_ATIME ST_MTIME ST_CTIME          # u32 0..9
# file type bits
S_IFMT S_IFDIR S_IFCHR S_IFBLK S_IFREG S_IFIFO S_IFLNK S_IFSOCK S_IFDOOR S_IFPORT S_IFWHT   # u32; absent types are 0
# permission bits
S_ISUID S_ISGID S_ISVTX S_ENFMT
S_IRWXU S_IRUSR S_IWUSR S_IXUSR   S_IRWXG S_IRGRP S_IWGRP S_IXGRP   S_IRWXO S_IROTH S_IWOTH S_IXOTH   S_IREAD S_IWRITE S_IEXEC
# BSD/macOS flags
UF_SETTABLE UF_NODUMP UF_IMMUTABLE UF_APPEND UF_OPAQUE UF_NOUNLINK UF_COMPRESSED UF_TRACKED UF_DATAVAULT UF_HIDDEN
SF_SETTABLE SF_ARCHIVED SF_IMMUTABLE SF_APPEND SF_RESTRICTED SF_NOUNLINK SF_SNAPSHOT SF_FIRMLINK SF_DATALESS
# Windows attributes and reparse tags
FILE_ATTRIBUTE_ARCHIVE FILE_ATTRIBUTE_COMPRESSED FILE_ATTRIBUTE_DEVICE FILE_ATTRIBUTE_DIRECTORY FILE_ATTRIBUTE_ENCRYPTED FILE_ATTRIBUTE_HIDDEN
FILE_ATTRIBUTE_INTEGRITY_STREAM FILE_ATTRIBUTE_NORMAL FILE_ATTRIBUTE_NOT_CONTENT_INDEXED FILE_ATTRIBUTE_NO_SCRUB_DATA FILE_ATTRIBUTE_OFFLINE
FILE_ATTRIBUTE_READONLY FILE_ATTRIBUTE_REPARSE_POINT FILE_ATTRIBUTE_SPARSE_FILE FILE_ATTRIBUTE_SYSTEM FILE_ATTRIBUTE_TEMPORARY FILE_ATTRIBUTE_VIRTUAL
IO_REPARSE_TAG_SYMLINK IO_REPARSE_TAG_MOUNT_POINT IO_REPARSE_TAG_APPEXECLINK
```

Values follow the POSIX/Windows headers (`S_IFDIR = 0o040000`, `S_IFREG = 0o100000`, ...). Constants the target OS does not define are `0`.

## 15.2 Functions (all `COMPUTE`)

| Python | Vetra | Signature | Notes |
| :--- | :--- | :--- | :--- |
| `S_IMODE` | `s_imode` | `(u32 mode) -> u32` | permission bits only (`mode & 0o7777`) |
| `S_IFMT` (function) | `s_ifmt` | `(u32 mode) -> u32` | type bits (`mode & S_IFMT`); the constant keeps `S_IFMT` |
| `S_ISDIR S_ISCHR S_ISBLK S_ISREG S_ISFIFO S_ISLNK S_ISSOCK S_ISDOOR S_ISPORT S_ISWHT` | `s_isdir s_ischr s_isblk s_isreg s_isfifo s_islnk s_issock s_isdoor s_isport s_iswht` | `(u32 mode) -> bool` | door/port/whiteout always false where the OS has none |
| `filemode` | `filemode` | `(u32 mode) -> str` | `"-rwxr-xr-x"`, `"drwx------"`, setuid/sticky as `s`/`S`/`t`/`T` |

Convenience methods on `StatResult` (owned by os_services): `is_dir() is_file() is_symlink() imode() filemode()` call the functions above.

---

# 16. `filecmp` (`$std::fs::utils::cmp`)

```vetra
$const: $list[str] DEFAULT_IGNORES;       # ["RCS","CVS","tags",".git",".hg",".bzr","_darcs","__pycache__"]
$const: u64 BUFSIZE <- 8192;

$fn:"cmp"(str a, str b, bool shallow <- true) -> $handle[Result[bool, FsUtilsError]];            # ASYNC: shallow = (type, size, mtime_ns) signature equal => equal; else byte compare
$fn:"cmpfiles"(str a, str b, &$list[str] common, bool shallow <- true) -> $handle[Result[CmpFilesResult, FsUtilsError]];
$fn:"clear_cache"() -> void;               # COMPUTE: drops the (a, b, signatures) -> bool memo (bounded, 100 entries)
$struct: CmpFilesResult { $list[str] match; $list[str] mismatch; $list[str] errors; }
```

```vetra
$class: "DirCmp" {                          # filecmp.dircmp
    $field: str left;  $field: str right;  $field: $list[str] hide;  $field: $list[str] ignore;          # defaults: hide = [".", ".."], ignore = DEFAULT_IGNORES
    $fn:"new"(str a, str b, Option[$list[str]] ignore <- $none, Option[$list[str]] hide <- $none) -> DirCmp;       # COMPUTE, lazy
    # lazy attributes, each ASYNC on first use then cached; all `-> $handle[Result[T, FsUtilsError]]`
    $fn:"left_list"() -> $list[str];  $fn:"right_list"() -> $list[str];  $fn:"common"() -> $list[str];  $fn:"left_only"() -> $list[str];  $fn:"right_only"() -> $list[str];
    $fn:"common_dirs"() -> $list[str];  $fn:"common_files"() -> $list[str];  $fn:"common_funny"() -> $list[str];
    $fn:"same_files"() -> $list[str];  $fn:"diff_files"() -> $list[str];  $fn:"funny_files"() -> $list[str];
    $fn:"subdirs"() -> $map[str, DirCmp];
    # reports (write to a Writer; default stdout)
    $fn:"report"(Option[&mut Writer] out <- $none) -> $handle[Result[$void, FsUtilsError]];
    $fn:"report_partial_closure"(Option[&mut Writer] out <- $none) -> $handle[Result[$void, FsUtilsError]];     # this level + immediate subdirs
    $fn:"report_full_closure"(Option[&mut Writer] out <- $none) -> $handle[Result[$void, FsUtilsError]];        # recursive
}
```

- `common_funny` / `funny_files`: entries whose type differs between sides or that cannot be `stat`ed. The report text lines are byte-for-byte the reference format (`diff <a> <b>`, `Only in <dir> : [...]`, `Identical files : [...]`, `Differing files : [...]`, `Trouble with common files : [...]`, `Common subdirectories : [...]`, `Common funny cases : [...]`).
- Internal lazily built attribute tables of the reference are not exported.

---

# 17. `fileinput` (`$std::fs::utils::input`)

```vetra
$fn:"input"(Option[$list[str]] files <- $none, bool inplace <- false, str backup <- "", str mode <- "r", Option[OpenHook] openhook <- $none, Option[str] encoding <- $none, Option[str] errors <- $none) -> Result[$void, FsUtilsError];     # sets the process-global FileInput
$fn:"close"() -> $handle[Result[$void, FsUtilsError]];
$fn:"nextfile"() -> $handle[Result[$void, FsUtilsError]];
$fn:"filename"() -> Result[Option[str], FsUtilsError];     # ERR_FS_UTILITY_NO_ACTIVE_INPUT when not active
$fn:"lineno"() -> Result[u64, FsUtilsError];               # cumulative
$fn:"filelineno"() -> Result[u64, FsUtilsError];           # within current file
$fn:"fileno"() -> Result[i32, FsUtilsError];               # -1 when no file open
$fn:"isfirstline"() -> Result[bool, FsUtilsError];
$fn:"isstdin"() -> Result[bool, FsUtilsError];
$fn:"hook_compressed"(str filename, str mode, Option[str] encoding <- $none, Option[str] errors <- $none) -> $handle[Result[$dyn BufRead, FsUtilsError]];    # by extension: .gz .bz2 .xz .zst via std-compress
$fn:"hook_encoded"(str encoding, str errors <- "strict") -> OpenHook;      # returns a hook closure
$typedef: OpenHook <- Fn[(str, str) -> $handle[Result[$dyn BufRead, FsUtilsError]]];
```

```vetra
$class: "FileInput" {                      # FileInput(files, inplace, backup, mode, openhook, encoding, errors); `files` empty or ["-"] = stdin
    $fn:"new"(Option[$list[str]] files <- $none, bool inplace <- false, str backup <- "", str mode <- "r", Option[OpenHook] openhook <- $none, Option[str] encoding <- $none, Option[str] errors <- $none) -> Result[FileInput, FsUtilsError];
    $fn:"readline"() -> $handle[Result[Option[str], FsUtilsError]];            # $none = exhausted
    $fn:"lines"() -> $iter[Result[str, FsUtilsError]];                         # __iter__/__next__
    $fn:"next"() -> $handle[Result[Option[str], FsUtilsError]];
    $fn:"close"() -> $handle[Result[$void, FsUtilsError]];                     # context-managed ($defer close)
    $fn:"nextfile"() -> $handle[Result[$void, FsUtilsError]];
    $fn:"filename"() -> Option[str];  $fn:"lineno"() -> u64;  $fn:"filelineno"() -> u64;  $fn:"fileno"() -> i32;  $fn:"isfirstline"() -> bool;  $fn:"isstdin"() -> bool;
}
```

- `inplace = true`: each file is renamed to `<name><backup>` (or a hidden temp when `backup` is empty, deleted at close); standard output is redirected to a new file of the original name for the loop body; restored on `close`/`nextfile`/error. `mode` other than `"r"` or `"rb"` returns `ERR_FS_UTILITY_INVALID_ARGUMENT`. Inplace with stdin: `ERR_FS_UTILITY_INPLACE_STDIN`.
- Python 3.10+ `encoding`/`errors` are keyword-only; they cannot be combined with `openhook` (`ERR_FS_UTILITY_INVALID_ARGUMENT`).

---

# 18. `linecache` (`$std::fs::utils::lines`)

```vetra
$var: $map[str, LineCacheEntry] cache;      # module-level, process-wide, guarded by a `$std::sync` RwLock
$struct: LineCacheEntry { u64 size; Option[u64] mtime_ns; $list[str] lines; str fullname; Option[LazyLoader] lazy; }

$fn:"getline"(str filename, u64 lineno, Option[ModuleGlobals] module_globals <- $none) -> $handle[str];                    # "" for out of range (1-based)
$fn:"getlines"(str filename, Option[ModuleGlobals] module_globals <- $none) -> $handle[Result[$list[str], FsUtilsError]];  # [] on missing/undecodable per reference; the Result form exposes the cause
$fn:"clearcache"() -> void;                 # COMPUTE
$fn:"checkcache"(Option[str] filename <- $none) -> $handle[$void];                    # drop entries whose size or mtime changed
$fn:"updatecache"(str filename, Option[ModuleGlobals] module_globals <- $none) -> $handle[Result[$list[str], FsUtilsError]];
$fn:"lazycache"(str filename, ModuleGlobals module_globals) -> bool;                  # COMPUTE: registers a loader without I/O; true when added
$struct: ModuleGlobals { Option[str] name; Option[str] file; Option[$dyn SourceLoader] loader; }      # replaces the reference's `module_globals` dict: only __name__, __file__, __loader__ are read
```

Source decoding follows the source-encoding rule (UTF-8, or `# coding:` cookie if present, `tokenize.open` semantics from the lang-services library).

---

# 19. ERROR MODEL

`FsUtilsError` wraps `FsError` / `IoError` for I/O causes; library-specific codes:

```vetra
@error_band("E?????..E?????")   # PENDING: band not yet assigned in the registry
$enum: FsUtilsErrorKind : u16 {
    ERR_FS_UTILITY_OK                = PENDING,
    ERR_FS_UTILITY_INVALID_ARGUMENT  = PENDING,   # bad mode, openhook+encoding, empty cmp operand
    ERR_FS_UTILITY_NO_ACTIVE_INPUT   = PENDING,   # fileinput.filename() etc. with no active input (RuntimeError)
    ERR_FS_UTILITY_INPLACE_STDIN     = PENDING,   # inplace requested with stdin
    ERR_FS_UTILITY_ALREADY_ACTIVE    = PENDING,   # fileinput.input() while a global input is active
    ERR_FS_UTILITY_DECODE            = PENDING,   # linecache source not decodable
}
```

# 20. DECISIONS

| Item | Decision |
| :--- | :--- |
| `stat.S_IFDOOR/S_IFPORT/S_IFWHT` and their predicates | built; constants `0` and predicates false off Solaris/BSD |
| `stat` Windows `FILE_ATTRIBUTE_*`, `IO_REPARSE_TAG_*` | built everywhere (pure constants) |
| `S_ENFMT`, `S_IREAD/S_IWRITE/S_IEXEC` | built (legacy aliases) |
| `filecmp.dircmp` internal lazy method table | not exported |
| `filecmp.cmp` signature memo | built, bounded, shared with `clear_cache` |
| `fileinput` global `input()` state | built (single process-global instance; second `input()` while active is `ERR_FS_UTILITY_ALREADY_ACTIVE`) |
| `fileinput` `openhook` closure type | needs closures; until closures land, `hook_compressed`/`hook_encoded` are provided as named hook constants and `OpenHook` stubbed (`ERR_FS_UTILITY_INVALID_ARGUMENT` for user closures) |
| `linecache.cache` as plain dict | exposed read-only view; mutation only through the functions |
| `spwd`/`nis` (not this doc) | see [`std-unix-services-library.md`](std-unix-services-library.md) |

# 21. EXAMPLES

```vetra
$var: str m <- filemode(0o100755u32)                        # "-rwxr-xr-x"
$var: bool same <- cmp("a.bin", "b.bin", false).await().unwrap()
$var: DirCmp d <- DirCmp::new("old", "new")
d.report_full_closure().await().unwrap()
$var: str line <- getline("main.vtra", 10u).await()
```

# 22. TEST LIST

- `stat`: every predicate against hand-built modes for each type bit; `filemode` golden table including `s S t T`; constant values spot-checked against the host headers.
- `filecmp`: `cmp` shallow vs deep (same size/mtime different bytes), `cmpfiles` three buckets, `DirCmp` attributes on a fixture tree, report text golden, `clear_cache` effect.
- `fileinput`: multi-file lineno/filelineno/isfirstline, stdin `-`, `nextfile`, inplace with and without backup, `hook_compressed` for gz and bz2, error when inactive.
- `linecache`: `getline` bounds, `checkcache` after rewriting a file, `lazycache` loader invoked on first `getlines`, `clearcache`.
