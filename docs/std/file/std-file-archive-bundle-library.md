# ZIP64, TAR & COMPRESSED ARCHIVE BUNDLE FILES LIBRARY ($std:$file:archive)

- **NOTE**: This specification defines the complete **ZIP/ZIP64, POSIX TAR (ustar/PAX), `.tar.gz`/`.tgz`, `.tar.zst`, `.tar.xz`, `.gz`, and `.zst` Archive File Handling Standard Library** (`$std:$file:archive`, `$default` scope), providing streaming random-access central-directory parsing, UNIX permissions/symlink preservation, deterministic reproducible builds, mandatory **Zip-Slip path-traversal canonicalization**, and **decompression-bomb ratio guards**.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

| Sub-Namespace | Formats Covered | Python Stdlib Parity & Security Protections |
| :--- | :--- | :--- |
| **`$std:$file:archive::zip`** | `.zip` (Store / Deflate / BZip2 / LZMA / Zstd), ZIP64 (`>4 GB`), `.jar`, `.whl` | Python `zipfile` (`ZipFile`, `ZipInfo`, `PyZipFile`, `ZipPath`, `is_zipfile`, `ZIP_*` modes, `testzip`, `setpassword`) + Zip-Slip canonical jail |
| **`$std:$file:archive::tar`** | `.tar` (POSIX ustar, PAX, GNU), `.tar.gz`, `.tar.bz2`, `.tar.zst`, `.tar.xz` | Python `tarfile` (`TarFile`, `TarInfo`, `open`, `is_tarfile`, PEP 706 `data_filter` / `tar_filter` / `fully_trusted_filter`) + symlink escape checks |
| **`$std:$file:archive::stream`** | `.gz`, `.zst`, `.lz4`, `.xz` single-file streaming + high-level bundle helpers | Python `shutil` (`make_archive`, `unpack_archive`, `register_archive_format`, `get_archive_formats`) + `MaxExpansionRatio` bomb fuse |

---

# 2. PYTHON `zipfile` & `tarfile` PARITY, ZIP-SLIP JAIL & BOMB FUSE (`$std:$file:archive`)

```vetra
$enum: ArchiveFormat : uint8 { Zip64 = 0, TarPax = 1, TarGz = 2, TarZst = 3, TarXz = 4, TarBz2 = 5 }
$enum: ZipCompression : uint16 { ZIP_STORED = 0, ZIP_DEFLATED = 8, ZIP_BZIP2 = 12, ZIP_LZMA = 14, ZIP_ZSTANDARD = 93 }
$enum: TarFormatKind  : uint8 { USTAR_FORMAT = 0, GNU_FORMAT = 1, PAX_FORMAT = 2 }
$enum: TarFilterKind  : uint8 { DataFilter = 0, TarFilter = 1, FullyTrustedFilter = 2 }   # PEP 706 extraction filters
$enum: SymlinkPolicy  : uint8 { RejectSymlinks = 0, AllowInternalRelativeOnly = 1, PreserveUnsafeExplicit = 2 }

$struct: ExtractSecurityPolicy {
    $field: usize max_total_uncompressed_bytes;   # Default 4 GB cap per unpack
    $field: uint32 max_expansion_ratio;           # Default 100 (aborts zip bombs e.g. 42.zip)
    $field: usize max_entry_count;
    $field: SymlinkPolicy symlink_policy;
    $field: bool enforce_zipslip_canonical_jail;  # Rejects '../', drive letters, and root escapes
    $field: TarFilterKind pep706_filter;          # Default DataFilter (Python 3.14 default)
}

$struct: ZipInfo {                                # Python zipfile.ZipInfo parity
    $field: String filename;
    $field: (uint16, uint8, uint8, uint8, uint8, uint8) date_time;
    $field: ZipCompression compress_type;
    $field: uint64 file_size;
    $field: uint64 compress_size;
    $field: uint32 crc;
    $field: bool is_dir_flag;
    $field: Option[String] comment;
    $method: "is_dir"() -> bool;
}

$struct: TarInfo {                                # Python tarfile.TarInfo parity
    $field: String name;
    $field: uint64 size;
    $field: uint64 mtime;
    $field: uint32 mode;
    $field: uint32 uid;
    $field: uint32 gid;
    $field: String linkname;
    $field: Map[String, String] pax_headers;
    $method: "isreg"() -> bool;
    $method: "isdir"() -> bool;
    $method: "issym"() -> bool;
    $method: "islnk"() -> bool;
}

$cls: ($name <- "ZipFile") {                      # Python zipfile.ZipFile parity
    $static $method: "open"(str file_path, str mode, ZipCompression compression, bool allow_zip64) -> Result[ZipFile, FileFormatError];
    $static $method: "is_zipfile"(str path) -> bool;
    $method: "namelist"() -> Vec[String];
    $method: "infolist"() -> Vec[ZipInfo];
    $method: "getinfo"(str name) -> Result[ZipInfo, FileFormatError];
    $method: "setpassword"(const &[uint8] pwd) -> void;
    $method: "read"(str name, Option[const &[uint8]] pwd) -> Result[Vec[uint8], FileFormatError];
    $method: "write"(str filename, Option[str] arcname, Option[ZipCompression] compress_type) -> Result[void, SystemError];
    $method: "writestr"(str zinfo_or_arcname, const &[uint8] data) -> Result[void, SystemError];
    $method: "extract"(str member, Option[str] path, ExtractSecurityPolicy sec) -> Result[String, SystemError];
    $method: "extractall"(Option[str] path, Option[const &[str]] members, ExtractSecurityPolicy sec) -> Result[usize, SystemError];
    $method: "testzip"() -> Result[Option[String], FileFormatError];
    $method: "close"() -> Result[void, SystemError];
}

$cls: ($name <- "TarFile") {                      # Python tarfile.TarFile parity
    $attr: extraction_filter: TarFilterKind;
    $attr: format: TarFormatKind;

    $static $method: "open"(str name, str mode) -> Result[TarFile, FileFormatError];   # "r:gz", "r:xz", "r:bz2", "r:zst", "w:gz", etc.
    $static $method: "is_tarfile"(str name) -> bool;
    $method: "getmembers"() -> Vec[TarInfo];
    $method: "getnames"() -> Vec[String];
    $method: "getmember"(str name) -> Result[TarInfo, FileFormatError];
    $method: "extractfile"(str member) -> Result[Option[Vec[uint8]], FileFormatError];
    $method: "add"(str name, Option[str] arcname, bool recursive) -> Result[void, SystemError];
    $method: "addfile"(TarInfo tarinfo, Option[const &[uint8]] fileobj) -> Result[void, IoFailure];
    $method: "extract"(str member, str path, TarFilterKind filter) -> Result[void, SystemError];
    $method: "extractall"(str path, Option[const &[TarInfo]] members, TarFilterKind filter) -> Result[usize, SystemError];
    $method: "close"() -> Result[void, SystemError];
}

$struct: ArchiveEntryMeta {
    $field: String entry_path;
    $field: uint64 uncompressed_bytes;
    $field: uint64 compressed_bytes;
    $field: uint32 unix_mode;
    $field: uint64 mtime_epoch_sec;
    $field: uint32 crc32_checksum;
    $field: bool is_dir;
    $field: Option[String] symlink_target;
}

$cls: ($name <- "ArchiveReader") {
    $static $method: "open"(str path, ArchiveFormat fmt) -> Result[ArchiveReader, FileFormatError];
    $method: "list_entries"() -> &[ArchiveEntryMeta];
    $method: "read_entry_bytes"(str entry_name, ExtractSecurityPolicy sec) -> Result[Vec[uint8], FileFormatError];
    $method: "extract_all_guarded"(str dest_dir, ExtractSecurityPolicy sec) -> Result[usize, SystemError];
}

$cls: ($name <- "ArchiveWriter") {
    $static $method: "create"(str path, ArchiveFormat fmt, bool deterministic_mtime_zero) -> Result[ArchiveWriter, SystemError];
    $method: "add_file_from_disk"(str archive_rel_path, str src_path, uint32 unix_mode) -> Result[void, SystemError];
    $method: "add_bytes"(str archive_rel_path, const &[uint8] data, uint32 unix_mode) -> Result[void, IoFailure];
    $method: "finish"() -> Result[void, SystemError];
}

$fn:"make_archive"(str base_name, str format, Option[str] root_dir, Option[str] base_dir) -> Result[String, SystemError];
$fn:"unpack_archive"(str filename, Option[str] extract_dir, Option[str] format, TarFilterKind filter) -> Result[void, SystemError];
$fn:"get_archive_formats"() -> Vec[(String, String)];
$fn:"canonical_safe_join"(str extract_root_dir, str untrusted_entry_path) -> Result[String, FileFormatError];
```

---

# 3. FORMAL STATE MACHINE: ZIP-SLIP GUARDED EXTRACTION (`archive_zipslip_guarded_extract_fsm`)

- **Strict Invariant**: Every individual state MUST strictly be defined as an individual `$struct: $state_*`.

```vetra
$struct: $state_arc_dir_indexed      { $id: 0; $name: "ARC_CENTRAL_DIR_VERIFIED"; }
$struct: $state_arc_path_sanitizing  { $id: 1; $name: "ARC_ZIPSLIP_CANONICAL_CHECK"; }
$struct: $state_arc_ratio_streaming  { $id: 2; $name: "ARC_DECOMPRESS_RATIO_WATCH"; $ratio_x: uint32; }
$struct: $state_arc_bomb_or_escape   { $id: 3; $name: "ARC_BOMB_OR_TRAVERSAL_BLOCKED"; }
$struct: $state_arc_extract_complete { $id: 4; $name: "ARC_CRC_VERIFIED_COMMIT"; }

$stmac: ($name <- "archive_zipslip_guarded_extract_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_arc_dir_indexed;

    $transition: ($from <- &$state_arc_dir_indexed, $to <- &$state_arc_path_sanitizing, $guard <- (next_entry_ready == true)) {
        $current_state <- &$state_arc_path_sanitizing;
    }
    $transition: ($from <- &$state_arc_path_sanitizing, $to <- &$state_arc_bomb_or_escape, $guard <- (path_escapes_root == true)) {
        $current_state <- &$state_arc_bomb_or_escape;
    }
    $transition: ($from <- &$state_arc_path_sanitizing, $to <- &$state_arc_ratio_streaming, $guard <- (canonical_path_safe == true)) {
        $current_state <- &$state_arc_ratio_streaming;
    }
    $transition: ($from <- &$state_arc_ratio_streaming, $to <- &$state_arc_bomb_or_escape, $guard <- (expansion_exceeds_limit == true)) {
        $current_state <- &$state_arc_bomb_or_escape;
    }
    $transition: ($from <- &$state_arc_ratio_streaming, $to <- &$state_arc_extract_complete, $guard <- (crc_and_entries_ok == true)) {
        $current_state <- &$state_arc_extract_complete;
    }
}
```

---

# 4. EXPORT DECLARATIONS ($export)

```vetra
$export: {
    $enum:   { ArchiveFormat, ZipCompression, TarFormatKind, TarFilterKind, SymlinkPolicy },
    $struct: { ExtractSecurityPolicy, ZipInfo, TarInfo, ArchiveEntryMeta, FastCdcChunk, $state_arc_dir_indexed, $state_arc_path_sanitizing, $state_arc_ratio_streaming, $state_arc_bomb_or_escape, $state_arc_extract_complete },
    $obj:    { ZipFile, TarFile, ArchiveReader, ArchiveWriter, ContentDefinedChunker },
    $fn:     { make_archive, unpack_archive, get_archive_formats, canonical_safe_join },
    $stmac:  { archive_zipslip_guarded_extract_fsm }
}
```

---

# 5. CONTENT-DEFINED CHUNKING (`FastCDC`), DETERMINISTIC TAR PIPELINE & WORKED EXAMPLE

```vetra
$struct: $state_arc_reproducible_sealed {
    $id: 5;
    $name: "ARC_DETERMINISTIC_MTIME_SORTED_SEALED";
    $sha256_manifest: String;
}

$struct: FastCdcChunk {
    $field: uint64 offset;
    $field: uint32 length;
    $field: Arr[uint8:32] blake3_hash;
}

$cls: ($name <- "ContentDefinedChunker") {
    $static $method: "chunk_file_fastcdc"(str path, uint32 min_kb, uint32 avg_kb, uint32 max_kb) -> Result[Vec[FastCdcChunk], SystemError];
}

$@Hod: "vmem_tier"($tier2_dram)
$fn: "extract_archive_guarded_pipeline"(str archive_path, str dest_dir) -> Result[usize, SystemError] {
    $var: ExtractSecurityPolicy policy <- ExtractSecurityPolicy {
        max_total_uncompressed_bytes: 1073741824u,
        max_expansion_ratio: 100u32,
        max_entry_count: 10000u,
        symlink_policy: SymlinkPolicy::RejectSymlinks,
        enforce_zipslip_canonical_jail: true
    };
    $var: ArchiveReader reader <- ArchiveReader::open(archive_path, ArchiveFormat::TarZst).unwrap();
    $ret reader.extract_all_guarded(dest_dir, policy);
}

$fn: "entry_archive_bundle_worked_example"() -> i32 {
    $var: String safe_path <- canonical_safe_join("/var/sandbox/unpack", "subdir/config.toml").unwrap();
    $ret 0;
}
```

---

# 6. SUPPLEMENTAL REFERENCE: ERROR TAXONOMY, OWNERSHIP, SECURITY EDGE CASES, CROSS-LANGUAGE MAP & TEST/BENCH GUIDANCE (`$std::$file::archive`)

## 1. Error Taxonomy (`ArchiveError`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `ArchiveError` -> `@error_band("E8740..E8759")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E8740..E8759")
$enum: ArchiveError : u16 {
    CorruptHeader       = 8740,   # Invalid ZIP EOCD, tar checksum, or zstd/gzip frame magic
    ZipSlipAttempt      = 8741,   # Entry path contains '..' escaping dest_dir or absolute root
    ZipBombExceeded     = 8742,   # Uncompressed bytes > max_total_uncompressed_bytes or ratio > max_expansion_ratio
    SymlinkRejected     = 8743,   # Entry is symlink/hardlink under SymlinkPolicy::RejectSymlinks
    EntryLimitExceeded  = 8744,   # Entry count > max_entry_count
    CrcMismatch         = 8745,   # CRC32 / BLAKE3 verification failed on entry payload
    UnsupportedCodec    = 8746,   # Unsupported compression method (e.g. legacy Shrink/Implode)
    EncryptedEntry      = 8747    # Password-protected ZIP entry without key
}
```

## 2. Ownership, Thread-Safety & Complexity

| Type / Class | Ownership & Memory | Thread-Safety | Complexity | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `ZipFile` / `TarFile` / `ArchiveReader` | Owns open file handle & decompression ring buffer; closes on `$drop` | `&mut self` for sequential read; `ZipFile` random-access entries can be read concurrently if cloned handle | Central dir O(entries); stream O(bytes) | Streaming extraction uses O(1) RAM |
| `ArchiveWriter` | Owns buffered compressor + staging temp file; `finish()` commits central dir | `&mut self` | O(bytes) | Deterministic mode sorts paths & pins `mtime = 0` |
| `ContentDefinedChunker` | Stateless FastCDC rolling Gear hash | `Send + Sync` | O(file_size) | Average chunk size `avg_kb`, bounded `[min_kb, max_kb]` |

## 3. Security & Edge-Case Rules

| Case | Required Behavior |
| :--- | :--- |
| Path traversal (`../../etc/passwd`, `C:\...`, NUL bytes) | `canonical_safe_join` & `extract_all_guarded` reject immediately with `ZipSlipAttempt` before creating any parent directory |
| Zip bomb (nested or high-ratio deflate) | Streaming decompressor tracks cumulative output bytes & ratio per chunk; aborts immediately on threshold breach |
| Symlink / hardlink in untrusted archive | `RejectSymlinks` skips/errors; `ResolveInsideJail` verifies link target stays inside `dest_dir` |
| Duplicate entry names in ZIP | Last-entry-wins is disabled in strict mode; `extract_all_guarded` rejects duplicate paths |
| ZIP64 (> 4 GiB or > 65,535 entries) | Enabled automatically by `ArchiveWriter` when thresholds are exceeded |

## 4. Cross-Language Equivalence Map

| Concept | Vetra (`$std::$file::archive`) | C (`libarchive` / `zlib`) | C++ (`libzip` / `minizip-ng`) | Python (`zipfile` / `tarfile` / `shutil`) | Rust (`zip` / `tar` / `flate2`) | Java (`java.util.zip`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| ZIP archive | `ZipFile` | `zip_open` (`libzip`) | `mz_zip_*` | `zipfile.ZipFile` | `zip::ZipArchive` | `ZipFile` / `ZipInputStream` |
| TAR + zstd/gz | `TarFile`, `ArchiveReader` | `archive_read_new` | `libarchive` | `tarfile.TarFile` | `tar::Archive` | `TarArchiveInputStream` (Commons) |
| High-level pack/unpack | `make_archive`, `unpack_archive` | Custom | Custom | `shutil.make_archive` / `unpack_archive` | Custom | Custom |

## 5. Test & Benchmark Guidance

```vetra
$test: "canonical_safe_join_blocks_zipslip" {
    assert_true(canonical_safe_join("/var/sandbox", "a/b.txt").is_ok());
    assert_true(canonical_safe_join("/var/sandbox", "../../etc/passwd").is_err());
    assert_true(canonical_safe_join("/var/sandbox", "/abs/path").is_err());
}

$bench: "fastcdc_chunking_throughput" {
    $var: Vec[FastCdcChunk] _ <- ContentDefinedChunker::chunk_file_fastcdc("testdata/sample.bin", 16u32, 64u32, 256u32)?;
}
```
