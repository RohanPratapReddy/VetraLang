# SQLITE, SAFETENSORS, NUMPY NPY/NPZ, HDF5 & BINARY FILES LIBRARY ($std:$file:binaryfmt)

- **NOTE**: This specification defines the complete **SQLite 3 (`.sqlite`/`.db`), `.safetensors`, NumPy (`.npy`/`.npz`), HDF5 (`.h5`), and Structured Binary (`.bin`) File Handling Standard Library** (`$std:$file:binaryfmt`, `$default` scope), providing zero-copy `$vmem` memory mapping directly into CPU DRAM or GPU `$tier1_vram` for AI weights (with strict header bounds and integer-overflow checks preventing malformed slice exploits), native SQLite B-tree/WAL transactions, and endian-safe structured binary codecs. For high-level Django-style async ORM `QuerySet` & AST migrations over SQLite/Postgres/MySQL, see [`$std::backend::orm`](std-backend-orm-auth-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

| Sub-Namespace | Formats Covered | Hardware / `$vmem` Affinity |
| :--- | :--- | :--- |
| **`$std:$file:binaryfmt::safetensors`** | `.safetensors`, `.npy`, `.npz` AI & numeric tensor files | Direct `$vmem.$tier5_storage` mmap -> `$tier1_vram` |
| **`$std:$file:binaryfmt::sqlite`** | `.sqlite`, `.sqlite3`, `.db` (WAL journal & B-tree page cache) | `$vmem.$tier2_dram` + `$tier5_storage` |
| **`$std:$file:binaryfmt::hdf5`** | `.h5`, `.hdf5` hierarchical datasets, attributes & chunked filters | `$vmem.$tier2_dram` |
| **`$std:$file:binaryfmt::codec`** | `.bin` endian-aware `BinReader` / `BinWriter`, ELF/PE/Mach-O magic sniffer | Stack / Registers |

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
    $method: "tensor_names"() -> Vec[String];
    $method: "tensor_meta"(str name) -> Option[&SafeTensorEntryMeta];
    $method: "view_slice"(str name) -> Result[$ref(&$vmem), OutOfRange];
    $method: "dma_load_to_gpu_vram"(str name, uint32 gpu_device_id) -> Result[VramTensorHandle, SystemError];
    $static $method: "save_tensors"(str path, const &[SafeTensorWriteItem] items) -> Result[void, SystemError];
}

$cls: ($name <- "NpyFile") {
    $static $method: "open_mmap"(str path) -> Result[NpyFile, FileFormatError];
    $method: "dtype"() -> TensorDType;
    $method: "shape"() -> &[usize];
    $method: "fortran_order"() -> bool;
}
```

---

# 3. EMBEDDED SQLITE3 ENGINE, HDF5 & STRUCTURED BINARY I/O (`$std:$file:binaryfmt::sqlite`, `hdf5`, `codec`)

```vetra
$enum: Endianness : uint8 { LittleEndian = 0, BigEndian = 1, NativeEndian = 2 }

$cls: ($name <- "SqliteFile") {
    $static $method: "open_wal"(str db_path, bool read_only) -> Result[SqliteFile, SystemError];
    $method: "prepare"(str sql_query) -> Result[SqliteStmt, FileFormatError];
    $method: "begin_tx"() -> Result[SqliteTxGuard, SystemError];
    $method: "checkpoint_wal_truncate"() -> Result[void, SystemError];
}

$cls: ($name <- "Hdf5File") {
    $static $method: "open"(str path, bool read_only) -> Result[Hdf5File, FileFormatError];
    $method: "read_dataset_f32"(str dataset_path) -> Result[Vec[float32], FileFormatError];
}

$cls: ($name <- "BinReader") {
    $static $method: "open"(str path, Endianness order) -> Result[BinReader, SystemError];
    $method: "read_u16"() -> Result[uint16, IoFailure];
    $method: "read_u32"() -> Result[uint32, IoFailure];
    $method: "read_u64"() -> Result[uint64, IoFailure];
    $method: "read_exact"(mut &[uint8] dst) -> Result[void, IoFailure];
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
    $enum:   { TensorDType, Endianness },
    $struct: { SafeTensorEntryMeta, $state_st_hdr_len_read, $state_st_bounds_verified, $state_st_bounds_rejected, $state_st_mmap_pinned, $state_st_gpu_dma_ready },
    $obj:    { SafeTensorsFile, NpyFile, SqliteFile, Hdf5File, BinReader },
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
