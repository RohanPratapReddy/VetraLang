# ZIP64, TAR & COMPRESSED ARCHIVE BUNDLE FILES LIBRARY ($std:$file:archive)

- **NOTE**: This specification defines the complete **ZIP/ZIP64, POSIX TAR (ustar/PAX/GNU), cpio (newc), `ar`, 7z, `.tar.gz`/`.tgz`, `.tar.zst`, `.tar.xz`, `.tar.bz2`, `.gz`, `.zst`, `.xz`, `.bz2`, `.lz4`, Brotli and zlib Archive/Codec File Handling Standard Library** (`$std:$file:archive`, `$default` scope), providing streaming random-access central-directory parsing, UNIX permissions/symlink preservation, deterministic reproducible builds, mandatory **Zip-Slip path-traversal canonicalization**, **decompression-bomb ratio guards**, ZIP overlap-bomb detection and content-defined chunking.
- **NOTE (execution model, Hyper-Async)**: every call that touches a file, directory, pipe or socket is `ASYNC` (`*_async` twin or `$handle[Result[T, ArchiveError]]`; completion arrives through `$intr_cycle` from the `$std::fs`/`sfs` I/O plane). CPU work - deflate/zstd/xz coding, CRC32/BLAKE3, header parsing, `canonical_safe_join`, FastCDC rolling hash - is `COMPUTE` and calls `$yield` once per 64 KiB of input so a 100 GB archive does not starve `$tc`. Block-parallel codecs (`zstd` frames, `xz` blocks, `bzip2` blocks, `pigz`-style deflate segments) fan out over `$tc` workers with `threads` > 1. The **only `SYNC-GATE`** is the optional strict durability fence (`durable <- true`) at `ArchiveWriter::finish` (one `fdatasync`-class barrier after all data and the central directory/trailer are written); everything before it is asynchronous.
- **NOTE**: Buffers are `$tier2_dram` by default; archives memory-mapped for random-access reading are `$tier5_storage` (via `$std::fs` mmap) with a `$tier2_dram` decompression window; `$vmem` tiers use the canonical six names. Staging temp files are created on the destination filesystem so the final `rename` is atomic.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

## TABLE OF CONTENTS

1. [Architecture & sub-namespace layout](#1-architecture--sub-namespace-layout)
2. [`zipfile` / `tarfile` parity, Zip-Slip jail & bomb fuse](#2-python-zipfile--tarfile-parity-zip-slip-jail--bomb-fuse-stdfilearchive)
3. [Zip-Slip guarded extraction state machine](#3-formal-state-machine-zip-slip-guarded-extraction-archive_zipslip_guarded_extract_fsm)
4. [Codec layer: deflate, gzip, zlib, bzip2, xz, zstd, lz4, Brotli](#4-codec-layer-streaming-compressors-and-decompressors)
5. [ZIP format details (ZIP64, extra fields, encryption)](#5-zip-format-details)
6. [TAR/cpio/ar/7z format details and extraction filters](#6-tar-cpio-ar-7z-format-details-and-extraction-filters)
7. [Safe extraction algorithm (jail, Windows names, TOCTOU)](#7-safe-extraction-algorithm)
8. [Reproducible archives](#8-reproducible-archives)
9. [Content-defined chunking (`FastCDC`) and worked example](#9-content-defined-chunking-fastcdc-and-worked-example)
10. [Errors (`ArchiveError`)](#10-errors-archiveerror)
11. [Ownership, thread-safety, edge cases](#11-ownership-thread-safety-complexity-and-edge-cases)
12. [Cross-language mapping](#12-cross-language-mapping-migration-table)
13. [Tests and benchmarks](#13-tests-and-benchmarks)
14. [`$export`](#14-export-declarations-export)

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

| Sub-Namespace | Formats Covered | Upstream Parity & Security Protections |
| :--- | :--- | :--- |
| **`$std:$file:archive::zip`** | `.zip` (Store / Deflate / Deflate64 read-only / BZip2 / LZMA / Zstd), ZIP64 (`>4 GB`), `.jar`, `.war`, `.apk` (v1/v2 signing block preserved), `.whl`, `.epub`, `.docx`-family containers | Python `zipfile` (`ZipFile`, `ZipInfo`, `PyZipFile`, `ZipPath`, `is_zipfile`, `ZIP_*` modes, `testzip`, `setpassword`), Java `java.util.zip.ZipFile/ZipInputStream/ZipOutputStream`, Rust `zip`, `libzip`, `minizip-ng`; + Zip-Slip canonical jail |
| **`$std:$file:archive::tar`** | `.tar` (POSIX ustar, PAX, GNU), `.tar.gz`, `.tar.bz2`, `.tar.zst`, `.tar.xz`, `.tar.lz4` | Python `tarfile` (`TarFile`, `TarInfo`, `open`, `is_tarfile`, PEP 706 `data_filter` / `tar_filter` / `fully_trusted_filter`), Rust `tar`, Commons Compress, `libarchive`; + symlink escape checks |
| **`$std:$file:archive::cpio`** | cpio `newc`/`crc`/`odc`, `.rpm` payload, initramfs | libarchive, GNU cpio |
| **`$std:$file:archive::ar`** | `ar` (`.a` static libs, `.deb` container, BSD/GNU long-name tables) | binutils `ar`, libarchive |
| **`$std:$file:archive::sevenz`** | `.7z` (LZMA/LZMA2/PPMd/BZip2/Deflate/Copy, BCJ/BCJ2/ARM64/Delta filters, AES-256+SHA-256 key derivation), read + write | `7-Zip`, `p7zip`, Commons Compress, Rust `sevenz-rust` |
| **`$std:$file:archive::codec`** | deflate/zlib/gzip, bzip2, xz/LZMA2, zstd (dictionaries, LDM, multithread), lz4 frame/block, Brotli, Snappy framed | `zlib`, `libbz2`, `liblzma`, `libzstd`, `liblz4`, `brotli`, Python `zlib/gzip/bz2/lzma/compression.zstd`, Java `Deflater/Inflater/GZIPInputStream`, Rust `flate2`/`zstd`/`xz2` |
| **`$std:$file:archive::stream`** | `.gz`, `.zst`, `.lz4`, `.xz` single-file streaming + high-level bundle helpers | Python `shutil` (`make_archive`, `unpack_archive`, `register_archive_format`, `get_archive_formats`) + `MaxExpansionRatio` bomb fuse |

Not provided (see section 12 "Not provided" row): RAR (proprietary compressor; read-only third-party license), ISO9660/UDF, CAB/LZX, LHA, ARJ, StuffIt, `.Z` LZW compress; a package registry can plug a reader through `ArchiveFormatPlugin` (section 2).

---

# 2. PYTHON `zipfile` & `tarfile` PARITY, ZIP-SLIP JAIL & BOMB FUSE (`$std:$file:archive`)

```vetra
$enum: ArchiveFormat : uint8 { Zip64 = 0, TarPax = 1, TarGz = 2, TarZst = 3, TarXz = 4, TarBz2 = 5, TarLz4 = 6, Cpio = 7, Ar = 8, SevenZ = 9 }
$enum: ZipCompression : uint16 { ZIP_STORED = 0, ZIP_DEFLATED = 8, ZIP_DEFLATE64 = 9, ZIP_BZIP2 = 12, ZIP_LZMA = 14, ZIP_ZSTANDARD = 93, ZIP_AES = 99 }
$enum: TarFormatKind  : uint8 { USTAR_FORMAT = 0, GNU_FORMAT = 1, PAX_FORMAT = 2 }
$enum: TarFilterKind  : uint8 { DataFilter = 0, TarFilter = 1, FullyTrustedFilter = 2 }   # PEP 706 extraction filters
$enum: SymlinkPolicy  : uint8 { RejectSymlinks = 0, AllowInternalRelativeOnly = 1, PreserveUnsafeExplicit = 2 }

$struct: ExtractSecurityPolicy {
    $field: usize max_total_uncompressed_bytes;   # Default 4 GB cap per unpack
    $field: uint32 max_expansion_ratio;           # Default 100 (aborts zip bombs e.g. 42.zip); per entry AND aggregate
    $field: usize max_entry_count;                # Default 100_000
    $field: usize max_path_len;                   # Default 4096 bytes, each component <= 255
    $field: uint32 max_nesting_depth;             # Default 3 for archives within archives (recursive scan only)
    $field: SymlinkPolicy symlink_policy;
    $field: bool enforce_zipslip_canonical_jail;  # Rejects '../', drive letters, and root escapes
    $field: bool reject_overlapping_entries;      # Default true: ZIP local-header ranges must not overlap (Fifield "better zip bomb")
    $field: bool reject_device_nodes;             # Default true: char/block devices, FIFOs, sockets
    $field: bool strip_setid_bits;                # Default true: clear setuid/setgid/sticky
    $field: bool windows_name_rules;              # Default true on Windows targets, opt-in elsewhere (reserved names, ADS, trailing dot/space)
    $field: bool allow_overwrite;                 # Default false: existing destination file => DuplicateEntry
    $field: TarFilterKind pep706_filter;          # Default DataFilter (Python 3.14 default)
}

$struct: ZipInfo {                                # Python zipfile.ZipInfo parity
    $field: String filename;
    $field: (uint16, uint8, uint8, uint8, uint8, uint8) date_time;   # DOS time: 1980..2107, 2-second resolution
    $field: ZipCompression compress_type;
    $field: uint64 file_size;
    $field: uint64 compress_size;
    $field: uint32 crc;
    $field: bool is_dir_flag;
    $field: Option[String] comment;
    $field: uint32 external_attr;                 # high 16 bits: UNIX st_mode when create_system == 3
    $field: uint8 create_system;                  # 0 FAT, 3 UNIX, 10 NTFS
    $field: uint64 header_offset;
    $field: uint16 flag_bits;                     # bit0 encrypted, bit3 data descriptor, bit11 UTF-8 names
    $field: Vec[(uint16, Vec[uint8])] extra;      # parsed extra fields (section 5)
    $method: "is_dir"() -> bool;
    $method: "unix_mode"() -> Option[uint32];
}

$struct: TarInfo {                                # Python tarfile.TarInfo parity
    $field: String name;
    $field: uint64 size;
    $field: uint64 mtime;
    $field: uint32 mode;
    $field: uint32 uid;
    $field: uint32 gid;
    $field: String uname;
    $field: String gname;
    $field: String linkname;
    $field: uint8 type_flag;                      # '0' regular, '1' hardlink, '2' symlink, '3' chr, '4' blk, '5' dir, '6' fifo, 'x'/'g' PAX, 'L'/'K' GNU long name/link, 'S' sparse
    $field: uint32 devmajor;
    $field: uint32 devminor;
    $field: Map[String, String] pax_headers;
    $method: "isreg"() -> bool;
    $method: "isdir"() -> bool;
    $method: "issym"() -> bool;
    $method: "islnk"() -> bool;
    $method: "ischr"() -> bool;
    $method: "isblk"() -> bool;
    $method: "isfifo"() -> bool;
    $method: "issparse"() -> bool;
}

# All $method entries below that perform I/O are ASYNC and return $handle[Result[T, ArchiveError]];
# the sync-looking forms in the table of section 2.1 are the `.await?` call forms inside a `$async $fn`.
$cls: ($name <- "ZipFile") {                      # Python zipfile.ZipFile parity
    $static $method: "open"(str file_path, str mode, ZipCompression compression, bool allow_zip64) -> $handle[Result[ZipFile, ArchiveError]];
    $static $method: "open_memory"(const &[uint8] data) -> Result[ZipFile, ArchiveError];       # COMPUTE: in-memory image
    $static $method: "is_zipfile"(str path) -> $handle[bool];
    $method: "namelist"() -> Vec[String];
    $method: "infolist"() -> Vec[ZipInfo];
    $method: "getinfo"(str name) -> Result[ZipInfo, ArchiveError];
    $method: "setpassword"(const &[uint8] pwd) -> void;
    $method: "read"(str name, Option[const &[uint8]] pwd) -> $handle[Result[Vec[uint8], ArchiveError]];
    $method: "open_entry"(str name, Option[const &[uint8]] pwd) -> $handle[Result[ArchiveEntryStream, ArchiveError]];  # streaming, bounded memory
    $method: "write"(str filename, Option[str] arcname, Option[ZipCompression] compress_type) -> $handle[Result[void, ArchiveError]];
    $method: "writestr"(str zinfo_or_arcname, const &[uint8] data) -> $handle[Result[void, ArchiveError]];
    $method: "mkdir"(str name, uint32 mode) -> $handle[Result[void, ArchiveError]];
    $method: "extract"(str member, Option[str] path, ExtractSecurityPolicy sec) -> $handle[Result[String, ArchiveError]];
    $method: "extractall"(Option[str] path, Option[const &[str]] members, ExtractSecurityPolicy sec) -> $handle[Result[usize, ArchiveError]];
    $method: "testzip"() -> $handle[Result[Option[String], ArchiveError]];
    $method: "comment"() -> Vec[uint8];
    $method: "set_comment"(const &[uint8] comment) -> void;
    $method: "close"() -> $handle[Result[void, ArchiveError]];
}

$cls: ($name <- "TarFile") {                      # Python tarfile.TarFile parity
    $attr: extraction_filter: TarFilterKind;
    $attr: format: TarFormatKind;

    $static $method: "open"(str name, str mode) -> $handle[Result[TarFile, ArchiveError]];   # "r:gz", "r:xz", "r:bz2", "r:zst", "r:*", "w:gz", "w|xz" (stream) etc.
    $static $method: "is_tarfile"(str name) -> $handle[bool];
    $method: "getmembers"() -> $handle[Result[Vec[TarInfo], ArchiveError]];       # forces a full header scan on compressed streams
    $method: "getnames"() -> $handle[Result[Vec[String], ArchiveError]];
    $method: "getmember"(str name) -> Result[TarInfo, ArchiveError];
    $method: "next"() -> $handle[Result[Option[TarInfo], ArchiveError]];           # sequential iteration, O(1) memory
    $method: "extractfile"(str member) -> $handle[Result[Option[ArchiveEntryStream], ArchiveError]];
    $method: "add"(str name, Option[str] arcname, bool recursive) -> $handle[Result[void, ArchiveError]];
    $method: "addfile"(TarInfo tarinfo, Option[const &[uint8]] fileobj) -> $handle[Result[void, ArchiveError]];
    $method: "gettarinfo"(str name, Option[str] arcname) -> $handle[Result[TarInfo, ArchiveError]];
    $method: "extract"(str member, str path, TarFilterKind filter) -> $handle[Result[void, ArchiveError]];
    $method: "extractall"(str path, Option[const &[TarInfo]] members, TarFilterKind filter) -> $handle[Result[usize, ArchiveError]];
    $method: "close"() -> $handle[Result[void, ArchiveError]];
}

$cls: ($name <- "ArchiveEntryStream") {          # pull-based entry body
    $method: "read_chunk"(uint32 max_bytes) -> $handle[Result[Vec[uint8], ArchiveError]];    # empty Vec = EOF; CRC/ratio checked incrementally; CRC verified at EOF
    $method: "size_hint"() -> Option[uint64];
    $method: "close"() -> void;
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
    $static $method: "open"(str path, ArchiveFormat fmt) -> $handle[Result[ArchiveReader, ArchiveError]];
    $static $method: "open_auto"(str path) -> $handle[Result[ArchiveReader, ArchiveError]];        # magic-number sniff (section 2.2)
    $method: "list_entries"() -> &[ArchiveEntryMeta];
    $method: "read_entry_bytes"(str entry_name, ExtractSecurityPolicy sec) -> $handle[Result[Vec[uint8], ArchiveError]];
    $method: "extract_all_guarded"(str dest_dir, ExtractSecurityPolicy sec) -> $handle[Result[usize, ArchiveError]];
}

$cls: ($name <- "ArchiveWriter") {
    $static $method: "create"(str path, ArchiveFormat fmt, bool deterministic_mtime_zero) -> $handle[Result[ArchiveWriter, ArchiveError]];
    $method: "with_options"(ArchiveWriteOptions opts) -> ArchiveWriter;
    $method: "add_file_from_disk"(str archive_rel_path, str src_path, uint32 unix_mode) -> $handle[Result[void, ArchiveError]];
    $method: "add_bytes"(str archive_rel_path, const &[uint8] data, uint32 unix_mode) -> $handle[Result[void, ArchiveError]];
    $method: "add_dir"(str archive_rel_path, uint32 unix_mode) -> $handle[Result[void, ArchiveError]];
    $method: "add_symlink"(str archive_rel_path, str target, uint32 unix_mode) -> $handle[Result[void, ArchiveError]];
    $method: "add_tree"(str archive_root, str src_dir) -> $handle[Result[usize, ArchiveError]];    # sorted, recursive, no symlink follow
    $method: "finish"() -> $handle[Result[void, ArchiveError]];                                     # `durable <- true` makes the final fence a SYNC-GATE
}

$struct: ArchiveWriteOptions {
    $field: ZipCompression zip_method;            # default ZIP_DEFLATED
    $field: int32 level;                          # codec level; -1 = codec default
    $field: uint32 threads;                       # 1 = single; 0 = one per $tc worker
    $field: bool durable;                         # strict durability fence at finish (SYNC-GATE)
    $field: bool deterministic;                   # section 8
    $field: Option[uint64] source_date_epoch;     # overrides mtime clamp
    $field: Option[Vec[uint8]] aes_password;      # ZIP AES-256 / 7z AES
}

$cls: ($name <- "ArchiveFormatPlugin") {          # trait-like registration point for third-party readers
    $static $method: "register"(str name, Vec[Vec[uint8]] magics, usize magic_offset) -> Result[void, ArchiveError];
}

$fn:"make_archive"(str base_name, str format, Option[str] root_dir, Option[str] base_dir) -> $handle[Result[String, ArchiveError]];
$fn:"unpack_archive"(str filename, Option[str] extract_dir, Option[str] format, TarFilterKind filter) -> $handle[Result[void, ArchiveError]];
$fn:"get_archive_formats"() -> Vec[(String, String)];
$fn:"canonical_safe_join"(str extract_root_dir, str untrusted_entry_path) -> Result[String, ArchiveError];     # COMPUTE, pure string algorithm (section 7), default policy
$fn:"canonical_safe_join_with"(str extract_root_dir, str untrusted_entry_path, &ExtractSecurityPolicy sec) -> Result[String, ArchiveError];   # honours windows_name_rules, max_path_len
$fn:"default_extract_policy"() -> ExtractSecurityPolicy;                                                          # the defaults documented on each field
```

## 2.1 Execution class table

| API group | Class | Notes |
| :--- | :--- | :--- |
| `canonical_safe_join`, `ZipInfo`/`TarInfo` accessors, `namelist`, `getinfo`, `getmember` | `COMPUTE` | pure, no I/O, `O(path length)` / `O(1)` after index |
| `ZipFile::open` / `ArchiveReader::open` | `ASYNC` | reads EOCD tail (<= 64 KiB + 22) then central directory via one or two `$tier5_storage` reads |
| `read`, `read_entry_bytes`, `extractall`, `extract_all_guarded`, `unpack_archive`, `make_archive` | `ASYNC` | file I/O; decode `COMPUTE` slices per 64 KiB |
| `ArchiveEntryStream::read_chunk` | `ASYNC` | one chunk per await; read-ahead of 2 chunks |
| `ArchiveWriter::finish(durable <- true)` | `SYNC-GATE` (strict durability fence only) | all earlier steps async |
| Password KDF (ZIP AES PBKDF2-HMAC-SHA1 1000 iters; 7z SHA-256 2^19 rounds) | `COMPUTE`, yields every 4096 iterations | |

## 2.2 Format auto-detection

`ArchiveReader::open_auto` sniffs the first bytes: `50 4B 03 04` / `50 4B 05 06` (ZIP, also located by scanning the last 64 KiB for the EOCD signature `50 4B 05 06` to support self-extracting prefixes), `1F 8B` (gzip), `28 B5 2F FD` (zstd), `FD 37 7A 58 5A 00` (xz), `42 5A 68` (bzip2), `04 22 4D 18` (lz4 frame), `37 7A BC AF 27 1C` (7z), `!<arch>\n` (ar), `070701`/`070702`/`070707` (cpio) and `ustar` at offset 257 (tar). A compressed stream is peeled once (e.g. gzip -> tar). A nesting deeper than `max_nesting_depth` fails with `UnsupportedFeature`.

---

# 3. FORMAL STATE MACHINE: ZIP-SLIP GUARDED EXTRACTION (`archive_zipslip_guarded_extract_fsm`)

- **Strict Invariant**: Every individual state MUST strictly be defined as an individual `$struct: $state_*`.

```vetra
$struct: $state_arc_dir_indexed      { $id: 0; $name: "ARC_CENTRAL_DIR_VERIFIED"; }
$struct: $state_arc_path_sanitizing  { $id: 1; $name: "ARC_ZIPSLIP_CANONICAL_CHECK"; }
$struct: $state_arc_ratio_streaming  { $id: 2; $name: "ARC_DECOMPRESS_RATIO_WATCH"; $ratio_x: uint32; }
$struct: $state_arc_bomb_or_escape   { $id: 3; $name: "ARC_BOMB_OR_TRAVERSAL_BLOCKED"; }
$struct: $state_arc_extract_complete { $id: 4; $name: "ARC_CRC_VERIFIED_COMMIT"; }
$struct: $state_arc_reproducible_sealed {
    $id: 5;
    $name: "ARC_DETERMINISTIC_MTIME_SORTED_SEALED";
    $sha256_manifest: String;
}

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
    $transition: ($from <- &$state_arc_extract_complete, $to <- &$state_arc_path_sanitizing, $guard <- (next_entry_ready == true)) {
        $current_state <- &$state_arc_path_sanitizing;       # loop over remaining entries
    }
}
```

`$state_arc_reproducible_sealed` belongs to the writer pipeline of section 8 (a separate use of the state struct; the extraction machine above never enters it). On `$state_arc_bomb_or_escape` the partially extracted tree is removed (`rollback <- true` default): every file created so far is unlinked in reverse creation order and created directories are removed if empty.

---

# 4. CODEC LAYER: STREAMING COMPRESSORS AND DECOMPRESSORS

```vetra
$enum: Codec : uint8 { Deflate, Zlib, Gzip, Bzip2, Xz, Lzma, Zstd, Lz4Frame, Lz4Block, Brotli, SnappyFramed }

$struct: CodecParams {
    $field: Codec codec;
    $field: int32 level;                     # deflate 0..9, bzip2 1..9, xz 0..9 (+ extreme flag), zstd -131072..22, lz4 0..12, brotli 0..11
    $field: Option[uint32] window_log;       # deflate 8..15, zstd 10..31 (LDM up to 31), brotli lgwin 10..24, xz dict size
    $field: uint32 threads;                  # 1 = single, 0 = auto
    $field: bool content_checksum;           # gzip always; zstd xxh64 frame checksum; xz CRC64/SHA-256 check; lz4 content checksum
    $field: Option[Vec[uint8]] dictionary;   # zstd/deflate preset dictionary
    $field: bool long_distance_matching;     # zstd --long
    $field: Option[uint64] pledged_size;     # zstd frame content size, enables smaller tables
}

$cls: ($name <- "Compressor") {
    $static $method: "new"(CodecParams params) -> Result[Compressor, ArchiveError];
    $method: "update"(const &[uint8] input, &mut Vec[uint8] out) -> Result[usize, ArchiveError];   # COMPUTE, bounded by input, yields per 64 KiB
    $method: "flush"(&mut Vec[uint8] out) -> Result[usize, ArchiveError];                          # sync flush point (deflate Z_SYNC_FLUSH / zstd flush)
    $method: "finish"(&mut Vec[uint8] out) -> Result[usize, ArchiveError];
    $method: "reset"() -> void;
    $method: "total_in"() -> uint64;
    $method: "total_out"() -> uint64;
    $method: "compress_async"(Vec[uint8] input) -> $handle[Result[Vec[uint8], ArchiveError]];      # one-shot, block-parallel when threads > 1
}

$cls: ($name <- "Decompressor") {
    $static $method: "new"(Codec codec, Option[Vec[uint8]] dictionary, ExtractSecurityPolicy sec) -> Result[Decompressor, ArchiveError];
    $method: "update"(const &[uint8] input, &mut Vec[uint8] out, usize max_out) -> Result[(usize, bool), ArchiveError];   # (consumed, stream_finished); ZipBombExceeded when ratio/limits break
    $method: "reset"() -> void;
    $method: "unused_data"() -> &[uint8];                      # bytes after the end of the first frame (multi-member gzip/zstd concatenation)
    $method: "decompress_async"(Vec[uint8] input) -> $handle[Result[Vec[uint8], ArchiveError]];
}

$cls: ($name <- "ZstdDictionary") {
    $static $method: "train"(const &[Vec[uint8]] samples, uint32 dict_size) -> Result[ZstdDictionary, ArchiveError];   # COVER/fastCover; COMPUTE, yields per sample
    $method: "id"() -> uint32;
    $method: "bytes"() -> &[uint8];
}

$fn:"compress"(Codec codec, const &[uint8] data, int32 level) -> Result[Vec[uint8], ArchiveError];
$fn:"decompress"(Codec codec, const &[uint8] data, ExtractSecurityPolicy sec) -> Result[Vec[uint8], ArchiveError];
$fn:"crc32"(const &[uint8] data, uint32 seed) -> uint32;          # IEEE, slice-by-16 / PCLMULQDQ / ARMv8-CRC
$fn:"adler32"(const &[uint8] data, uint32 seed) -> uint32;
$fn:"xxh64"(const &[uint8] data, uint64 seed) -> uint64;
$fn:"crc32_combine"(uint32 crc1, uint32 crc2, uint64 len2) -> uint32;
```

| Codec | Spec | Levels | Window | Typical ratio on text / speed (design targets, single thread, 3 GHz) | Notes |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Deflate/zlib/gzip | RFC 1951 / 1950 / 1952 | 0-9 | 32 KiB | 3.1x at level 6, 60 MB/s compress, 400 MB/s decompress | multi-member gzip (RFC 1952 section 2.2) decoded as concatenation; zlib header `CMF/FLG` checksum validated; `FDICT` preset dictionary supported |
| bzip2 | libbz2 format | 1-9 (100-900 kB blocks) | block | 4.0x, 10 MB/s, 40 MB/s | block-parallel on decode if `threads > 1` |
| xz / lzma | LZMA2, `.xz` container (CRC32/CRC64/SHA-256) | 0-9e | 64 KiB-1.5 GiB dict | 5.0x, 4 MB/s, 100 MB/s | block-parallel encoder; memory = `~dict * 10.5` for level 9 |
| zstd | RFC 8878 | -131072..22 | 1 KiB-2 GiB (`window_log` 31 with LDM) | level 3: 3.3x, 350 MB/s, 1.3 GB/s; level 19: 4.4x, 3 MB/s | dictionaries, skippable frames, content-size + checksum fields |
| lz4 | frame spec v1.6 | 0-12 | 64 KiB | 2.1x, 650 MB/s, 3 GB/s | block-independent flag default on |
| Brotli | RFC 7932 | 0-11 | 1 KiB-16 MiB | 4.2x at 11, 0.5 MB/s | built-in 122 KiB static dictionary |
| Snappy framed | Google framing | n/a | 64 KiB | 1.9x | CRC32C masked |

Decompression-bomb fuse (applies to every `Decompressor`/`Reader`): the fuse tracks `out_bytes` against `max_total_uncompressed_bytes`, the per-stream `out_bytes / max(in_bytes, 1)` against `max_expansion_ratio` once `in_bytes >= 4096` (so tiny valid inputs of highly compressible data do not trip it) and, for formats that declare size (ZIP `file_size`, zstd content size, gzip `ISIZE`), checks declared size against actual output at EOF (`CorruptHeader` on mismatch). `max_out` in `update` bounds the working buffer so memory never exceeds `max_out + window`.

---

# 5. ZIP FORMAT DETAILS

## 5.1 Structures

| Structure | Signature | Key fields / rules |
| :--- | :--- | :--- |
| Local file header | `50 4B 03 04` | version needed, flags, method, DOS time/date, CRC32, sizes (or `0` + data descriptor when flag bit 3), name, extra |
| Data descriptor | optional `50 4B 07 08` | CRC32, sizes (8-byte each if ZIP64) |
| Central directory header | `50 4B 01 02` | version made by (high byte = host system), external attrs (UNIX mode in high 16 bits), local header offset |
| ZIP64 EOCD record + locator | `50 4B 06 06` / `50 4B 06 07` | used when entries > 65 535, size/offset > 4 GiB - 1 |
| End of central directory | `50 4B 05 06` | entries, CD size/offset, comment (<= 65 535 B) |

`ArchiveWriter` switches to ZIP64 automatically (per entry when size >= `0xFFFFFFFF`, per archive when entries >= `0xFFFF`), `allow_zip64 <- false` returns `UnsupportedFeature` instead. Multi-disk/split archives (`.z01`) are not supported (`UnsupportedFeature`).

## 5.2 Extra fields understood (all others are preserved byte-exact)

| ID | Name | Use |
| :--- | :--- | :--- |
| `0x0001` | ZIP64 extended information | 8-byte sizes/offset |
| `0x000A` | NTFS | 100-ns FILETIME mtime/atime/ctime |
| `0x5455` | Extended Timestamp (`UT`) | 1-second UNIX mtime/atime/ctime |
| `0x7875` | Info-ZIP UNIX (`ux`) | uid/gid variable size |
| `0x7075` | Unicode Path (`up`) | UTF-8 name when flag bit 11 not used |
| `0x9901` | WinZip AES | strength (1=128, 2=192, 3=256), real compression method, vendor `AE` |
| `0xCAFE` | JAR marker | Java executable-JAR hint |

## 5.3 Encryption

| Scheme | Read | Write | Notes |
| :--- | :---: | :---: | :--- |
| ZipCrypto (PKWARE traditional) | `@cfg(feature = "crypto_legacy")` only | no | broken by known-plaintext (Biham-Kocher); never offered for write |
| WinZip AES-256 (AE-2) | yes | yes (`aes_password`) | PBKDF2-HMAC-SHA1, 1000 iterations, 16-byte salt, 2-byte password verifier, AES-CTR (LE counter), 10-byte truncated HMAC-SHA1 at the end of the entry; AE-2 omits the CRC (zeroed) so integrity is the HMAC |
| PKWARE strong encryption (SES, X.509 recipients) | no | no | `UnsupportedFeature` |

> **PENDING CONVENTION (R2-F2-01)**: `@cfg(feature = "crypto_legacy")` is used as the gate for weak/legacy algorithms (replacing the undefined `$unsafe_legacy` flag of the earlier draft); the conventions define `@cfg(feature = "...")` predicates but no registry of crypto feature names. Proposed: package feature `crypto_legacy` of `std-crypto`, off by default, never enabled by any profile.

A wrong password is detected by the 2-byte verifier (`InvalidPassword`, 1/65536 false-accept) and finally by the HMAC (`CrcMismatch`-class `InvalidPassword`).

## 5.4 Overlap and quine bombs

Beyond ratio guards, the central directory is validated before any entry is read: (1) every local header offset must be `<` CD offset and local header ranges `[offset, offset + 30 + n + m + compress_size)` must be pairwise disjoint (`OverlappingEntries`, defeating the Fifield 2019 "non-recursive zip bomb" that reuses one deflate stream for many entries), (2) local header name/method/flags must equal the central directory copy (`HeaderMismatch`, guards against the well-known CD-vs-LFH parser differential used in malware evasion and Android Master Key bugs), (3) duplicate names are rejected (`DuplicateEntry`), (4) `file_size / compress_size` aggregate across entries is checked against the policy before the first byte is inflated. The checks are `O(entries log entries)` (sort by offset) and `COMPUTE`.

---

# 6. TAR, CPIO, AR, 7Z FORMAT DETAILS AND EXTRACTION FILTERS

## 6.1 TAR

| Aspect | Rule |
| :--- | :--- |
| Block | 512-byte records; archive ends with two zero blocks; stream padded to `blocking_factor` (20) records unless `pad <- false` |
| ustar header | name[100], mode[8], uid[8], gid[8], size[12], mtime[12], chksum[8], typeflag, linkname[100], magic `ustar\0`, version `00`, uname[32], gname[32], devmajor[8], devminor[8], prefix[155]; numeric fields are octal ASCII, chksum = unsigned byte sum with the chksum field read as 8 spaces (signed-sum variant also accepted on read) |
| GNU | typeflag `L`/`K` carry long name/link bodies; base-256 numeric encoding (high bit of first byte) for size > 8 GiB, negative mtime; `S` sparse map with 4 inline + extension blocks |
| PAX | typeflag `x` (per-entry) / `g` (global) records `len key=value\n`; keys `path`, `linkpath`, `size`, `uid`, `gid`, `uname`, `gname`, `mtime` (fractional), `atime`, `ctime`, `comment`, `charset`, `hdrcharset`, `SCHILY.xattr.<name>`, `LIBARCHIVE.xattr.<name>`, `GNU.sparse.*` (0.0/0.1/1.0 sparse maps), `SCHILY.fflags`, `SCHILY.acl.*`; the writer emits PAX records only when a ustar field overflows (`PAX_FORMAT` default) |
| Typeflags | `0`/NUL regular, `1` hardlink, `2` symlink, `3` char dev, `4` block dev, `5` dir, `6` FIFO, `7` contiguous (read as regular), `g`/`x` PAX, `L`/`K`/`S` GNU |
| Names | UTF-8 default (`hdrcharset=BINARY` honoured on read for legacy latin-1); paths longer than 100+155 need PAX `path` or GNU `L` |
| Sparse files | read: holes materialized lazily (sparse-aware extraction creates holes via `SEEK_HOLE`/`fallocate(PUNCH_HOLE)`); write: `add(..., sparse <- true)` detects holes through `SEEK_DATA`/`SEEK_HOLE` |

### PEP 706 filter semantics (normative)

| Filter | Strips/Rejects |
| :--- | :--- |
| `FullyTrustedFilter` | nothing (`extract` honours all metadata); only for archives you created |
| `TarFilter` | strips leading `/`, rejects members whose resolved path leaves `dest` (`AbsolutePathError`-class = `ZipSlipAttempt`), clears setuid/setgid/sticky and group/other write bits (`mode &= ~0o7022`), rejects link targets outside dest only when `SymlinkPolicy` requires |
| `DataFilter` (default) | all of `TarFilter` plus: refuses device nodes/FIFOs/sockets (`DeviceEntryRejected`), rejects symlinks and hardlinks whose target resolves outside dest (`SymlinkRejected`), forces `mode`: regular files `rw-r--r--` plus `x` if owner-x was set, directories `rwxr-xr-x`; ignores uid/gid/uname/gname |

## 6.2 cpio, ar, 7z

- **cpio `newc`** (`070701`) 110-byte ASCII-hex header, 4-byte alignment, trailer entry `TRAILER!!!`; `crc` variant (`070702`) carries a 32-bit additive checksum; old `odc` (`070707`) read-only. Used for initramfs/RPM payload.
- **ar**: global header `!<arch>\n`, 60-byte member headers; GNU `//` long-name table and `/` symbol table, BSD `#1/<len>` extended names; `.deb` = `debian-binary`, `control.tar.*`, `data.tar.*`.
- **7z**: signature header (CRC-protected), encoded header (usually LZMA), `PackInfo/UnpackInfo/SubStreamsInfo` folders with coder chains (BCJ x86/ARM64/RISC-V + LZMA2, Delta + LZMA2), solid blocks, `Attributes` (UNIX mode in high 16 bits with bit `0x8000`), AES-256 coder (SHA-256 key derivation with `2^NumCyclesPower` rounds, default 19) - read and write.

## 6.3 Types for non-ZIP/TAR formats

```vetra
$cls: ($name <- "CpioWriter") {
    $static $method: "create"(str path, bool crc_variant) -> $handle[Result[CpioWriter, ArchiveError]];
    $method: "add"(str name, uint32 mode, uint32 uid, uint32 gid, uint64 mtime, const &[uint8] data) -> $handle[Result[void, ArchiveError]];
    $method: "finish"() -> $handle[Result[void, ArchiveError]];
}
$cls: ($name <- "ArWriter") {
    $static $method: "create"(str path, bool gnu_long_names) -> $handle[Result[ArWriter, ArchiveError]];
    $method: "add"(str name, uint32 mode, uint64 mtime, const &[uint8] data) -> $handle[Result[void, ArchiveError]];
    $method: "finish"() -> $handle[Result[void, ArchiveError]];
}
$cls: ($name <- "SevenZFile") {
    $static $method: "open"(str path, Option[const &[uint8]] password) -> $handle[Result[SevenZFile, ArchiveError]];
    $method: "entries"() -> Vec[ArchiveEntryMeta];
    $method: "extract_all"(str dest, ExtractSecurityPolicy sec) -> $handle[Result[usize, ArchiveError]];
}
```

---

# 7. SAFE EXTRACTION ALGORITHM

`canonical_safe_join(root, entry)` (pure, `COMPUTE`) implements, in order:

1. Reject NUL bytes, bytes `< 0x20`, invalid UTF-8 in strict mode (`NameEncodingInvalid`), total length > `max_path_len`, any component > 255 bytes.
2. Normalize separators (`\` -> `/` for ZIP, which mandates `/`; accept `\` only when `create_system == 0 (FAT)`), reject absolute paths (`/x`, `\x`, `C:\x`, `C:x`, `\\server\share`) with `ZipSlipAttempt`.
3. Split on `/`; drop empty and `.` components; for `..` pop one component, and if the stack would underflow reject (`ZipSlipAttempt`). This is a lexical check performed **before** touching the file system.
4. If `windows_name_rules`: reject components (case-insensitively, with or without extension) named `CON, PRN, AUX, NUL, COM1..COM9, LPT1..LPT9`, components ending in `.` or space, containing `<>:"|?*`, or an NTFS alternate data stream `name:stream` (`WindowsReservedName`).
5. Join with `root` and return the lexical path; `extract` then performs the **file-system jail** below.

File-system jail: the extractor holds a directory handle `root_fd` (opened once, `O_DIRECTORY|O_NOFOLLOW`) and creates every directory and file with `openat(dirfd, component, O_NOFOLLOW|O_EXCL...)` relative to handles it already verified, never by re-resolving a string path. This closes the symlink-then-write race (an earlier entry creating `a -> /etc` and a later entry `a/passwd`), TOCTOU races with concurrent processes and case-insensitive collisions (`Foo` vs `foo`; Unicode NFC/NFD duplicates are detected through a normalized-name set; `DuplicateEntry`). Hardlinks (`type_flag '1'`) are only created if the link target is an already-extracted regular file inside the jail. Extracted file permission bits are masked with `0o0777 & ~umask` after `strip_setid_bits`. All files are first written to a staging name `.<name>.vtmp-<rand>` and renamed atomically after CRC validation; a failed entry leaves no partial file.

Platform notes: on Windows `openat` is emulated with `NtCreateFile` relative handles; reparse points are not followed (`FILE_FLAG_OPEN_REPARSE_POINT`); on Linux `openat2(RESOLVE_BENEATH|RESOLVE_NO_SYMLINKS)` is used when the kernel provides it.

---

# 8. REPRODUCIBLE ARCHIVES

With `deterministic <- true` (or `deterministic_mtime_zero`) the writer produces bit-identical archives for identical inputs on every platform and thread count:

- entries sorted by byte-wise UTF-8 path, directories before their children;
- `mtime = min(source_date_epoch, file mtime)` (when `SOURCE_DATE_EPOCH` env var is present it overrides; else `0` = 1970-01-01, rendered as 1980-01-01 in ZIP DOS time);
- uid/gid `0`, uname/gname empty, mode normalized to `0o644`/`0o755` (executable bit preserved), no extended timestamps/NTFS fields, no ZIP "version made by" host dependence (host `3` = UNIX always);
- codec output is **canonical**: the Vetra deflate/zstd/xz encoders are specified to be thread-count independent (fixed block boundaries, `threads` only changes speed) but are **not** byte-identical to zlib/libzstd; an archive that must match a third-party tool byte-for-byte is out of scope;
- an optional `MANIFEST.sha256` (sorted `path<TAB>hex`) is appended and its digest stored in `$state_arc_reproducible_sealed.$sha256_manifest`.

---

# 9. CONTENT-DEFINED CHUNKING (`FastCDC`) AND WORKED EXAMPLE

```vetra
$struct: FastCdcChunk {
    $field: uint64 offset;
    $field: uint32 length;
    $field: Arr[uint8:32] blake3_hash;
}

$cls: ($name <- "ContentDefinedChunker") {
    $static $method: "chunk_file_fastcdc"(str path, uint32 min_kb, uint32 avg_kb, uint32 max_kb) -> $handle[Result[Vec[FastCdcChunk], ArchiveError]];
    $static $method: "chunk_bytes_fastcdc"(const &[uint8] data, uint32 min_kb, uint32 avg_kb, uint32 max_kb) -> Result[Vec[FastCdcChunk], ArchiveError];   # COMPUTE
}
```

FastCDC (Xia et al., USENIX ATC 2016): Gear rolling hash `fp = (fp << 1) + GEAR[b]` with a 256-entry table, normalized chunking (two masks: stricter `mask_s` below the average, looser `mask_l` above it, "cut-point skipping" of the first `min` bytes), `min <= avg/4` typical, `avg` power of two between 1 KiB and 1 MiB. Parameter rules: `0 < min_kb < avg_kb < max_kb`, `avg_kb` power of two, else `ChunkParamsInvalid`. Cost `O(n)`, ~1.5 GB/s per core; chunk hashes are BLAKE3 (32 bytes). Chunk streams feed deduplicating bundles (borg/restic-style stores) and rsync-like delta transfers.

```vetra
# vmem tier placement: $tier2_dram (decorator form removed; not defined by conventions, R2-D5-02)
$async $fn: "extract_archive_guarded_pipeline"(str archive_path, str dest_dir) -> Result[usize, ArchiveError] {
    $var: ExtractSecurityPolicy policy <- ExtractSecurityPolicy {
        max_total_uncompressed_bytes: 1073741824u,
        max_expansion_ratio: 100u32,
        max_entry_count: 10000u,
        max_path_len: 4096u,
        max_nesting_depth: 3u32,
        symlink_policy: SymlinkPolicy::RejectSymlinks,
        enforce_zipslip_canonical_jail: true,
        reject_overlapping_entries: true,
        reject_device_nodes: true,
        strip_setid_bits: true,
        windows_name_rules: false,
        allow_overwrite: false,
        pep706_filter: TarFilterKind::DataFilter
    };
    $var: ArchiveReader reader <- ArchiveReader::open(archive_path, ArchiveFormat::TarZst).await?;
    $ret reader.extract_all_guarded(dest_dir, policy).await;
}

$async $fn: "build_release_bundle"(str src_dir, str out_path) -> Result[void, ArchiveError] {
    $var: ArchiveWriteOptions opts <- ArchiveWriteOptions {
        zip_method: ZipCompression::ZIP_ZSTANDARD, level: 19, threads: 0u32, durable: true,
        deterministic: true, source_date_epoch: Some(1_700_000_000u64), aes_password: None
    };
    $var: ArchiveWriter w <- ArchiveWriter::create(out_path, ArchiveFormat::TarZst, true).await?.with_options(opts);
    w.add_tree("release", src_dir).await?;
    w.finish().await?;              # durable fence = the only SYNC-GATE of the pipeline
    $ret Ok(());
}

$fn: "entry_archive_bundle_worked_example"() -> i32 {
    $var: String safe_path <- canonical_safe_join("/var/sandbox/unpack", "subdir/config.toml").unwrap();
    $ret 0;
}
```

---

# 10. ERRORS (`ArchiveError`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `ArchiveError` -> `@error_band("E8740..E8759")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E8740..E8759")
$enum: ArchiveError : u16 {
    CorruptHeader       = 8740,   # ERR_ARCHIVE_CORRUPT_HEADER: Invalid ZIP EOCD, tar checksum, or zstd/gzip frame magic
    ZipSlipAttempt      = 8741,   # ERR_ARCHIVE_ZIP_SLIP_ATTEMPT: Entry path contains '..' escaping dest_dir or absolute root
    ZipBombExceeded     = 8742,   # ERR_ARCHIVE_ZIP_BOMB_EXCEEDED: Uncompressed bytes > max_total_uncompressed_bytes or ratio > max_expansion_ratio
    SymlinkRejected     = 8743,   # ERR_ARCHIVE_SYMLINK_REJECTED: Entry is symlink/hardlink under SymlinkPolicy::RejectSymlinks
    EntryLimitExceeded  = 8744,   # ERR_ARCHIVE_ENTRY_LIMIT_EXCEEDED: Entry count > max_entry_count
    CrcMismatch         = 8745,   # ERR_ARCHIVE_CRC_MISMATCH: CRC32 / BLAKE3 verification failed on entry payload
    UnsupportedCodec    = 8746,   # ERR_ARCHIVE_UNSUPPORTED_CODEC: Unsupported compression method (e.g. legacy Shrink/Implode)
    EncryptedEntry      = 8747,   # ERR_ARCHIVE_ENCRYPTED_ENTRY: Password-protected ZIP entry without key
    DeviceEntryRejected = 8748,   # ERR_ARCHIVE_DEVICE_ENTRY_REJECTED: char/block device, FIFO or socket member refused by the filter
    DuplicateEntry      = 8749,   # ERR_ARCHIVE_DUPLICATE_ENTRY: same (normalized) name twice, or destination exists and allow_overwrite == false
    OverlappingEntries  = 8750,   # ERR_ARCHIVE_OVERLAPPING_ENTRIES: ZIP local-header ranges overlap (overlap/quine bomb)
    HeaderMismatch      = 8751,   # ERR_ARCHIVE_HEADER_MISMATCH: central directory and local header disagree
    TruncatedArchive    = 8752,   # ERR_ARCHIVE_TRUNCATED_ARCHIVE: stream ended before trailer / end-of-archive blocks / frame end
    UnsupportedFeature  = 8753,   # ERR_ARCHIVE_UNSUPPORTED_FEATURE: multi-disk ZIP, strong encryption, nesting too deep, ZIP64 disabled
    InvalidPassword     = 8754,   # ERR_ARCHIVE_INVALID_PASSWORD: ZIP AES / 7z password verifier or HMAC failed
    Cancelled           = 8755,   # ERR_ARCHIVE_CANCELLED: $handle dropped; partial output rolled back
    WindowsReservedName = 8756,   # ERR_ARCHIVE_WINDOWS_RESERVED_NAME: CON/NUL/COMn, trailing dot/space, ADS
    NameEncodingInvalid = 8757,   # ERR_ARCHIVE_NAME_ENCODING_INVALID: NUL/control byte, invalid UTF-8 in strict mode, path too long
    SparseMapInvalid    = 8758,   # ERR_ARCHIVE_SPARSE_MAP_INVALID: tar sparse map overlaps/out of range
    ChunkParamsInvalid  = 8759    # ERR_ARCHIVE_CHUNK_PARAMS_INVALID: FastCDC min/avg/max constraint violated; also invalid codec level/window
}
```

I/O failures of the underlying file system (`ENOSPC`, `EACCES`, ...) are surfaced as `FsErrorKind` of [`std-fs-library.md`](../core/std-fs-library.md) wrapped by `ArchiveError` through `$cause` chaining; the 20 codes of the band are therefore all format-level. The earlier undefined return types `FileFormatError`, `SystemError`, `IoFailure` are replaced by `ArchiveError`.

---

# 11. OWNERSHIP, THREAD-SAFETY, COMPLEXITY AND EDGE CASES

| Type / Class | Ownership & Memory | Thread-Safety | Complexity | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `ZipFile` / `TarFile` / `ArchiveReader` | Owns open file handle & decompression ring buffer; closes on `$drop` | mutating operations for sequential read; `ZipFile` random-access entries can be read concurrently if cloned handle | Central dir O(entries); stream O(bytes) | Streaming extraction uses O(1) RAM (window + 2 chunks) |
| `ArchiveWriter` | Owns buffered compressor + staging temp file; `finish()` commits central dir | mutating operations | O(bytes) | Deterministic mode sorts paths & pins `mtime = 0` |
| `Compressor`/`Decompressor` | Owns codec state (zstd ctx ~ `window + 3 * block`, xz ~ `10.5 * dict`) | mutating operations | O(n) | `reset` reuses allocations |
| `ContentDefinedChunker` | Stateless FastCDC rolling Gear hash | `Send + Sync` | O(file_size) | Average chunk size `avg_kb`, bounded `[min_kb, max_kb]` |

| Case | Required Behavior |
| :--- | :--- |
| Path traversal (`../../etc/passwd`, `C:\...`, NUL bytes) | `canonical_safe_join` & `extract_all_guarded` reject immediately with `ZipSlipAttempt` before creating any parent directory |
| Zip bomb (nested or high-ratio deflate) | Streaming decompressor tracks cumulative output bytes & ratio per chunk; aborts immediately on threshold breach |
| Overlapping/quine ZIP entries | Rejected before any inflate (`OverlappingEntries`) |
| Symlink / hardlink in untrusted archive | `RejectSymlinks` errors; `AllowInternalRelativeOnly` verifies the link target stays inside `dest_dir` (resolved lexically and again via the jail handle); `PreserveUnsafeExplicit` requires the caller to pass `FullyTrustedFilter` |
| Duplicate entry names in ZIP | Last-entry-wins is disabled in strict mode; `extract_all_guarded` rejects duplicate paths (`DuplicateEntry`) |
| ZIP64 (> 4 GiB or > 65,535 entries) | Enabled automatically by `ArchiveWriter` when thresholds are exceeded |
| Empty archive | ZIP: only EOCD (22 bytes) is valid; TAR: 1024 zero bytes; both open with zero entries |
| Concatenated gzip/zstd members | Decoded as one logical stream; `Decompressor::unused_data` is non-empty only for non-member trailing bytes |
| Trailing garbage after ZIP EOCD (comment overflow) | tolerated up to 64 KiB if the EOCD comment length matches; otherwise `CorruptHeader` |
| Truncated tar.gz | gzip CRC/`ISIZE` mismatch -> `TruncatedArchive` (not silently accepted as a shorter tar) |
| Entry timestamps before 1980 / after 2107 in ZIP | clamped to DOS range, UNIX `0x5455` field keeps the real value |
| Names differing only by case on a case-insensitive target | `DuplicateEntry` (detected by the normalized-name set) |
| Cancelled `$handle` mid-extract | `Cancelled`; staged `.vtmp` files removed; completed files kept only when `rollback <- false` |
| Setuid/setgid bits on extracted regular file | stripped unless `FullyTrustedFilter` |
| Archive of archives (zip within zip) | `max_nesting_depth` applies to recursive scanners only (`list_recursive`); `extract` never auto-recurses |

---

# 12. CROSS-LANGUAGE MAPPING (MIGRATION TABLE)

| Concept | Vetra (`$std::$file::archive`) | C (`libarchive` / `zlib`) | C++ (`libzip` / `minizip-ng`) | Python (`zipfile` / `tarfile` / `shutil`) | Rust (`zip` / `tar` / `flate2`) | Java (`java.util.zip`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| ZIP archive | `ZipFile` | `zip_open` (`libzip`) | `mz_zip_*` | `zipfile.ZipFile` | `zip::ZipArchive` | `ZipFile` / `ZipInputStream` / `ZipOutputStream` |
| TAR + zstd/gz | `TarFile`, `ArchiveReader` | `archive_read_new` | `libarchive` | `tarfile.TarFile` | `tar::Archive` | `TarArchiveInputStream` (Commons) |
| Safe extract filters | `TarFilterKind`, `ExtractSecurityPolicy` | `ARCHIVE_EXTRACT_SECURE_*` flags | n/a | `tarfile.data_filter`, `extraction_filter` | `tar::Archive::set_*` (manual) | manual path checks |
| High-level pack/unpack | `make_archive`, `unpack_archive` | Custom | Custom | `shutil.make_archive` / `unpack_archive` | Custom | Custom |
| Compression streams | `Compressor`/`Decompressor` | `deflateInit`/`inflateInit`, `BZ2_bzCompress`, `lzma_code`, `ZSTD_compressStream2` | same | `zlib.compressobj`, `bz2.BZ2Compressor`, `lzma.LZMACompressor`, `compression.zstd` | `flate2::write::GzEncoder`, `zstd::Encoder`, `xz2` | `Deflater`, `Inflater`, `GZIPOutputStream` |
| Zstd dictionaries | `ZstdDictionary::train` | `ZDICT_trainFromBuffer` | same | `compression.zstd.train_dict` | `zstd::dict::from_samples` | `zstd-jni` |
| Checksums | `crc32`, `adler32`, `xxh64` | `crc32()`, `adler32()` | same | `zlib.crc32`, `zlib.adler32` | `crc32fast` | `CRC32`, `Adler32`, `CRC32C` |
| cpio / ar | `CpioWriter`, `ArWriter` | `archive_write_set_format_cpio_newc` | `libarchive` | none | `cpio`, `ar` crates | Commons Compress |
| 7z | `SevenZFile` | `archive_read_support_format_7zip` | `libarchive` | `py7zr` (3rd party) | `sevenz-rust` | Commons Compress `SevenZFile` |
| Not provided | N-A: RAR (proprietary), `.Z`, ISO9660/UDF, CAB/LZX, LHA, `zipfile.PyZipFile` byte-compile helper (no `.pyc`), `shutil.copyfileobj`-style raw copy (use `$std::fs`), PKWARE strong encryption, multi-volume/split archives | | | | | |

---

# 13. TESTS AND BENCHMARKS

```vetra
$test: "canonical_safe_join_blocks_zipslip" {
    assert_true(canonical_safe_join("/var/sandbox", "a/b.txt").is_ok());
    assert_true(canonical_safe_join("/var/sandbox", "../../etc/passwd").is_err());
    assert_true(canonical_safe_join("/var/sandbox", "/abs/path").is_err());
    assert_true(canonical_safe_join("/var/sandbox", "a/../../b").is_err());
    assert_eq(canonical_safe_join("/var/sandbox", "a/./b//c").unwrap(), "/var/sandbox/a/b/c");
    assert_eq(canonical_safe_join("/var/sandbox", "a/b/../c").unwrap(), "/var/sandbox/a/c");
    assert_eq(canonical_safe_join("/s", "x/\x00y").unwrap_err(), ArchiveError::NameEncodingInvalid);
}

$test: "windows_names_and_drive_letters" {
    $var: ExtractSecurityPolicy win <- default_extract_policy();
    win.windows_name_rules <- true;
    assert_eq(canonical_safe_join_with("C:\\sandbox", "CON.txt", &win).unwrap_err(), ArchiveError::WindowsReservedName);
    assert_eq(canonical_safe_join_with("C:\\sandbox", "file.txt:stream", &win).unwrap_err(), ArchiveError::WindowsReservedName);
    assert_eq(canonical_safe_join_with("C:\\sandbox", "D:\\x", &win).unwrap_err(), ArchiveError::ZipSlipAttempt);
}

$test: "bomb_fuse_trips_on_high_ratio" {
    $var: Vec[uint8] bomb <- compress(Codec::Deflate, &[0u8; 104_857_600], 9)?;           # 100 MiB of zeros -> ~100 KiB
    $var: ExtractSecurityPolicy sec <- default_extract_policy();
    sec.max_expansion_ratio <- 100u32;
    assert_eq(decompress(Codec::Deflate, &bomb, sec).unwrap_err(), ArchiveError::ZipBombExceeded);
}

$test: "zip_overlap_rejected" {
    assert_eq(ZipFile::open_memory(&OVERLAPPING_ZIP_FIXTURE).unwrap_err(), ArchiveError::OverlappingEntries);
}

$test: "gzip_known_answer" {
    # empty input at level 6 begins with the gzip magic and ends with CRC32 = 0 and ISIZE = 0
    $var: Vec[uint8] g <- compress(Codec::Gzip, &[], 6)?;
    assert_eq(g[0], 0x1fu8);
    assert_eq(g[1], 0x8bu8);
    assert_eq(g[g.len() - 8], 0u8);                                  # CRC32 of empty input = 0 (low byte)
    assert_eq(crc32(b"123456789", 0u32), 0xCBF43926u32);          # CRC-32/IEEE check value
    assert_eq(adler32(b"Wikipedia", 1u32), 0x11E60398u32);         # classic Adler-32 example
}

$test: "reproducible_archive_is_bit_identical" {
    $var: Vec[uint8] a <- build_tar_zst_in_memory(&TREE_FIXTURE, 1u32)?;
    $var: Vec[uint8] b <- build_tar_zst_in_memory(&TREE_FIXTURE, 8u32)?;     # different thread counts
    assert_eq(blake3(&a), blake3(&b));
}

$bench: "fastcdc_chunking_throughput" {
    $var: Vec[FastCdcChunk] _ <- ContentDefinedChunker::chunk_file_fastcdc("testdata/sample.bin", 16u32, 64u32, 256u32).await?;
}

$bench: "zstd3_vs_deflate6_1gib"(iterations: 3, warmup: 1) {
    $measure: [ "mb_per_s_compress", "mb_per_s_decompress", "ratio" ];
    black_box(compress(Codec::Zstd, &CORPUS_1GIB, 3));
}
```

Validation corpora: the official test vectors of each format (zlib `test/`, `libarchive/test`, Info-Ziptest, `tar` PAX/GNU sparse fixtures, 7-Zip test archives), Fifield's overlapped-zip bomb, `42.zip`, "zipslip" (Snyk, 2018) fixtures, CVE-2007-4559 tar traversal fixtures, a `libFuzzer`-style `$fuzz` target per reader (`ZipFile::open_memory`, `TarFile` iterator, `Decompressor::update`) and a differential test against `libarchive` for list/extract equality on well-formed archives.

---

# 14. `$export` DECLARATIONS (`$export`)

```vetra
$export: {
    $enum:   { ArchiveFormat, ZipCompression, TarFormatKind, TarFilterKind, SymlinkPolicy, Codec, ArchiveError },
    $struct: { ExtractSecurityPolicy, ArchiveWriteOptions, ZipInfo, TarInfo, ArchiveEntryMeta, CodecParams, FastCdcChunk,
               $state_arc_dir_indexed, $state_arc_path_sanitizing, $state_arc_ratio_streaming, $state_arc_bomb_or_escape,
               $state_arc_extract_complete, $state_arc_reproducible_sealed },
    $obj:    { ZipFile, TarFile, ArchiveEntryStream, ArchiveReader, ArchiveWriter, ArchiveFormatPlugin,
               Compressor, Decompressor, ZstdDictionary, CpioWriter, ArWriter, SevenZFile, ContentDefinedChunker },
    $fn:     { make_archive, unpack_archive, get_archive_formats, canonical_safe_join, canonical_safe_join_with, default_extract_policy, compress, decompress, crc32, adler32, xxh64, crc32_combine },
    $stmac:  { archive_zipslip_guarded_extract_fsm }
}
```

---

# ADDENDUM: `zipapp` (add-only)

Python `zipapp` builds an executable archive. Vetra form: a runnable bundle with an entry unit, loaded by `BundleImporter` (see `std-import-system-library.md`). Variables: none public (`ZipAppError` is the only class).

| Python | Vetra signature | Notes |
| :--- | :--- | :--- |
| `create_archive(source, target, interpreter, main, filter, compressed)` | `create_archive(str source, Option[str] target, Option[str] interpreter, Option[str] main, Option[Fn[(str) -> bool]] filter, bool compressed) -> $handle[Result[str, ArchiveError]]` | source is a directory or bundle; `main` is `pkg.mod:fn`, generates the entry unit; returns target path; `ERR_ARCHIVE_ZIPAPP_NO_MAIN` if no entry unit; shebang from `interpreter` written as header line |
| `get_interpreter(archive)` | `get_interpreter(str archive) -> $handle[Result[Option[str], ArchiveError]]` | reads shebang header |
| `ZipAppError` | `ArchiveError::ERR_ARCHIVE_ZIPAPP_NO_MAIN` | new name, number PENDING |
| `main(args)`, `MAIN_TEMPLATE`, `shebang_encoding` | none | CLI/internal; out of scope |

Tests: create from a fixture directory with `main`, run through `run_path`, shebang round trip with `get_interpreter`, missing entry fails, `filter` excludes a file, `compressed` smaller than stored.

## Value container mapping

Storage format: the unified value container (docs/conventions/unified-value-container-format.md section 15), never used for in-memory values. Tier one `arc_to_container` / `arc_from_container` wraps the image unchanged and checks its sha256 on decode (ERR_VALUE_CONTAINER_INVALID_VALUE on mismatch).

| Stored | Domain and subtype |
| :--- | :--- |
| Whole image bytes (unchanged) | byte run, domain scalar subtype byte |
| Image content hash | address, content hash (sha256 and length) |
| Schema name "archive_bundle_image", version one, kind "archive_file_image" | text, uint |
| Tar entry list (name, kind, size, mode, mtime, data) | struct record; text, uint scalars, byte run, content hash address (arc_entries_to_container) |

Remaining: zip entry list, entry extraction streams, links and uid or gid; zip images use tier one.
