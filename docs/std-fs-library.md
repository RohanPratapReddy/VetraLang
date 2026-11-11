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
    $fn:"poll_cq"(u16 expected_cid) -> Result<void, u16>;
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
    $fn:"open"(string path, string mode) -> Result<File, string>;
    $fn:"read"(&mut $buf[u8] buffer) -> Result<u64, string>;
    $fn:"write"(&$buf[u8] buffer) -> Result<u64, string>;
    $fn:"sync_all"() -> Result<void, string>;
    $fn:"close"() -> void;
}

$fn:"atomic_swap"(string temp_file_path, string live_file_path) -> Result<void, string>;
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

# 5. PATH MANIPULATION, DIRECTORY ITERATION & GLOBBING (`$std::fs::path`)

Implements the `$std::fs::path` sub-namespace promised in Section 1 for cross-platform path canonicalization, component splitting, directory walking, advisory/mandatory file locking, and glob matching:

```vetra
$struct: PathBuf {
    $field: string raw_path;

    $fn:"from_str"(string p) -> PathBuf;
    $fn:"join"(string segment) -> PathBuf;
    $fn:"parent"() -> Option<PathBuf>;
    $fn:"file_name"() -> Option<string>;
    $fn:"extension"() -> Option<string>;
    $fn:"canonicalize"() -> Result<PathBuf, string>;
    $fn:"exists"() -> bool;
}

$struct: DirEntry {
    $field: PathBuf path;
    $field: FileMetadata meta;
}

$class: "DirIterator" {
    $fn:"open"(PathBuf dir_path) -> Result<DirIterator, string>;
    $fn:"next_entry"() -> Option<DirEntry>;
}

$class: "GlobMatcher" {
    $field: string pattern;
    $fn:"compile"(string glob_pat) -> Result<GlobMatcher, string>;
    $fn:"matches"(PathBuf candidate) -> bool;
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
    $obj: { File, NvmeDirectController, DirIterator, GlobMatcher },
    $fn: { atomic_swap },
    $struct: { NvmeSubmissionQueueEntry, NvmeCompletionQueueEntry, FileMetadata, PathBuf, DirEntry, $state_nvme_idle, $state_nvme_sq_submitted, $state_nvme_dma_transfer, $state_nvme_cq_polled, $state_nvme_completed, $state_nvme_error },
    $stmac: { nvme_direct_io_fsm },
    $pl: { nvme_direct_dma_pipeline }
}
```

```vetra
at $env:$path::$default <- "std.fs" get { "File", "PathBuf", "atomic_swap" }

$fn:"transactional_checkpoint_commit"(string dir) -> Result<void, string> {
    $var: PathBuf target <- PathBuf.from_str(dir).join("model.weights");
    $var: PathBuf staging <- PathBuf.from_str(dir).join("model.weights.tmp");
    ret atomic_swap(staging.raw_path, target.raw_path);
}
```
