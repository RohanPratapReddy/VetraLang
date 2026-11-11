# ZIP64, TAR & COMPRESSED ARCHIVE BUNDLE FILES LIBRARY ($std:$file:archive)

- **NOTE**: This specification defines the complete **ZIP/ZIP64, POSIX TAR (ustar/PAX), `.tar.gz`/`.tgz`, `.tar.zst`, `.tar.xz`, `.gz`, and `.zst` Archive File Handling Standard Library** (`$std:$file:archive`, `$default` scope), providing streaming random-access central-directory parsing, UNIX permissions/symlink preservation, deterministic reproducible builds, mandatory **Zip-Slip path-traversal canonicalization**, and **decompression-bomb ratio guards**.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

| Sub-Namespace | Formats Covered | Security & Runtime Protections |
| :--- | :--- | :--- |
| **`$std:$file:archive::zip`** | `.zip` (Deflate / Zstd / Store), ZIP64 (`>4 GB`), `.jar`, `.whl` | CRC-32 verify, Zip-Slip canonical jail, max uncompressed size budget |
| **`$std:$file:archive::tar`** | `.tar` (POSIX ustar & PAX extended headers), `.tar.gz`, `.tar.zst`, `.tar.xz` | Hardlink/symlink escape checks, reproducible UID/GID/mtime clamps |
| **`$std:$file:archive::stream`** | `.gz`, `.zst`, `.lz4`, `.xz` single-file streaming wrappers (`$std::compress` bridge) | Expansion-ratio bomb fuse (`MaxExpansionRatio`, default `100:1`) |

---

# 2. ZIP64, TAR, ZIP-SLIP CANONICAL JAIL & BOMB FUSE (`$std:$file:archive`)

```vetra
$enum: ArchiveFormat : uint8 { Zip64 = 0, TarPax = 1, TarGz = 2, TarZst = 3, TarXz = 4 }
$enum: SymlinkPolicy : uint8 { RejectSymlinks = 0, AllowInternalRelativeOnly = 1, PreserveUnsafeExplicit = 2 }

$struct: ExtractSecurityPolicy {
    $field: usize max_total_uncompressed_bytes;   # Default 4 GB cap per unpack
    $field: uint32 max_expansion_ratio;           # Default 100 (aborts zip bombs e.g. 42.zip)
    $field: usize max_entry_count;
    $field: SymlinkPolicy symlink_policy;
    $field: bool enforce_zipslip_canonical_jail;  # Rejects '../', drive letters, and root escapes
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
    $enum:   { ArchiveFormat, SymlinkPolicy },
    $struct: { ExtractSecurityPolicy, ArchiveEntryMeta, $state_arc_dir_indexed, $state_arc_path_sanitizing, $state_arc_ratio_streaming, $state_arc_bomb_or_escape, $state_arc_extract_complete },
    $obj:    { ArchiveReader, ArchiveWriter },
    $fn:     { canonical_safe_join },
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
