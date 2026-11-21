# EXTERNAL & POLYGLOT STORE FORMATS STANDARD LIBRARY ($std:$file:stores)

- **NOTE**: This specification defines **`std-file-stores`** (`$std:$file:stores` / `$std:$file:stores::ml` / `$std:$file:stores::schema` / `$std:$file:stores::sci` / `$std:$file:stores::convert`, registered in `$default` scope), Vetra's complete, sandboxed, memory-safe, `$vmem`-accelerated reader, inspector, validator, and bidirectional converter for industry-standard external store formats:
  1. **ML/DL & Tensor Stores (`$std:$file:stores::ml`)**: `.pt` / `.pth` / `.ptl` / `pytorch_model.bin`, `.safetensors` (single + sharded `model.safetensors.index.json`), `.joblib`, `.pkl` / `.pickle` / `.dill` / `.pyc`, `.gguf`, `.onnx` (+ `.onnx_data`), `.keras` / `.h5` / `saved_model.pb` / `.tflite`, `.pmml`, `.mlmodel`.
  2. **Schema & Cross-Language Object Stores (`$std:$file:stores::schema`)**: `.proto` / `.pb` / `.pbtxt` (`FileDescriptorSet`), `.fbs` / `.bfbs` (FlatBuffers), `.capnp` (Cap'n Proto), `.avro` / `.avsc` (Apache Avro), `.thrift`, `.ion`, `.bson` / `.cbor` / `.msgpack`.
  3. **Scientific & Legacy Stores (`$std:$file:stores::sci`)**: `.mat` (MATLAB v5/v7/v7.3), `.rds` / `.rdata` (R XDR), `.npy` / `.npz` (delegating to [`$std:$file:binaryfmt`](std-file-sqlite-hdf5-binary-library.md)), `.mdb` / `.sst` (LMDB/RocksDB snapshot readers).
- **NOTE**: For Vetra's native ML/DL, pipeline (`$pl`/`$ppl`/`$flowchart`), graph/tree, and `$stmac` formats (`.vts`, `.vtm`, `.vml`, `.vtg`, `.vckpt`, `.vtd`, `.vpl`, `.vgr`/`.vtr`, `.vsm`), see [`std-deep-learning-library.md`](../ml-dl/std-deep-learning-library.md) (`$std::model`). For Vetra's native general object serialization (`.vobj`), code marshaling (`.vmar`), and zero-copy arenas (`.vzbuf`), see [`std-serialization-and-marshal-library.md`](../core/std-serialization-and-marshal-library.md) (`$std::serialize` / `$std::marshal`). For inline polyglot `.vtra` execution and cross-language store bridging, see [`translational-engine.md`](../../engines/translational-engine.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`E0801`–`E0810`, `ERR_MOD_501`).
- **NOTE (execution model)**: Vetra is Hyper-Async. All store I/O (`open`, tensor/block reads, conversion) is `ASYNC` (non-`_async` signatures below are in *awaited form*, see section 1.1; reuse of gap `R2-F4-02`); parsing, sandboxed unpickling and bound checking are `COMPUTE`; the only `SYNC-GATE` is constant-time zeroization of decoded secret buffers. No API here blocks an OS thread.
- **NOTE (memory tiers)**: tensor slabs are mapped or copied into `$vmem` at the requested tier (`$tier0_cache`, `$tier1_vram`, `$tier2_dram`, `$tier3_cxl`, `$tier4_zram`, `$tier5_storage`; default `$tier2_dram`, `$tier1_vram` for GPU-bound weights). Files that exceed the tier capacity stay `$tier5_storage`-backed (`mmap`) and page in on demand.
- **NOTE (error type)**: all fallible APIs return `ExternalStoreError` (section 6, `@error_band("E8890..E8899")`). The 12 legacy ids `ERR_EXT_001`..`ERR_EXT_024` are kept as the *legacy-id* column of the mapping table in section 6.
> **PENDING CONVENTION (R2-F5-07)**: this file keeps its round-1 spellings (`$cls: ($name <- ...)`, `$var:` struct fields, `Vec[...]`/`Map[...]`, `$std:$file:stores` namespace separator); they are not defined in conventions and are retained pending the owner's receiver/notation decision (see R2-A3-09,24,25). Only new sections add `$iter[...]` and `$handle` forms from the conventions. Every `$stmac` state MUST strictly be declared as an individual `$struct: $state_*` (`E4001`).

---

# 1. ARCHITECTURE, SECURITY SANDBOX & `$vmem` ZERO-COPY GUARANTEES

| Sub-Namespace | Formats Covered | Core Capability | Execution / Safety Model |
| :--- | :--- | :--- | :--- |
| **`$std:$file:stores::ml`** | `.pt`, `.pth`, `.ptl`, `.safetensors`, `.joblib`, `.pkl`, `.dill`, `.pyc`, `.gguf`, `.onnx`, `.keras`, `.tflite`, `.pmml`, `.mlmodel` | Tensor/weight `mmap`, sandboxed AST unpickling, graph/layer extraction | **Zero arbitrary code execution** (`SafeGlobals` allowlist + header overflow guards) |
| **`$std:$file:stores::schema`** | `.proto`, `.pb`, `.pbtxt`, `.fbs`, `.bfbs`, `.capnp`, `.avro`, `.thrift`, `.ion`, `.bson`, `.cbor`, `.msgpack` | Dynamic schema parsing, bounds-checked wire & zero-copy buffer traversal | Strict vtable/offset/varint bounds verification (`ERR_EXT_014`) |
| **`$std:$file:stores::sci`** | `.mat`, `.rds`, `.rdata`, `.npy`, `.npz`, `.mdb`, `.sst` | Scientific array & embedded KV snapshot import | Delegated HDF5/XDR/B+Tree read-only decoders |
| **`$std:$file:stores::convert`** | Bidirectional Vetra <-> External | `inspect_store`, `convert_to_vetra`, `export_from_vetra` | Emits `.vts`/`.vtm`/`.vml`/`.vtg`/`.vobj`/`.vmar`/`.vzbuf` |

```vetra
$enum: ExternalStoreFormat : uint16 {
    AutoDetect = 0,
    PyTorchZip = 1, PyTorchLegacyTar = 2, Safetensors = 3, SafetensorsSharded = 4,
    Joblib = 5, PythonPickle = 6, Dill = 7, PycMarshal = 8,
    Gguf = 9, Onnx = 10, KerasV3 = 11, TfSavedModel = 12, TfLite = 13,
    Pmml = 14, CoreMl = 15,
    ProtobufBin = 16, ProtobufText = 17, FlatBuffers = 18, CapnProto = 19,
    Avro = 20, Thrift = 21, AmazonIon = 22,
    MatlabMat = 23, RdsData = 24, LmdbSst = 25
}

$struct: StoreSandboxPolicy {
    $var: weights_only: bool <- true;            # Blocks non-tensor/non-allowlist opcodes
    $var: allow_custom_globals: Set[string];     # Explicit allowlist (e.g. "sklearn.linear_model._base.LogisticRegression")
    $var: max_pickle_depth: uint32 <- 256u;
    $var: max_tensor_bytes: uint64 <- 0u;        # 0 = bounded only by available $vmem
    $var: verify_bounds_strict: bool <- true;    # Rejects overlapping slices or OOB vtables
    $var: vmem_target_tier: uint8 <- $vmem.$tier2_dram;
    $var: limits: StoreSandboxLimits <- StoreSandboxLimits{};     # see 1.3
    $var: allow_numpy: bool <- false;                              # extends SafeGlobals with numpy reconstruct helpers (2.5)
}
```


## 1.1 Execution classes

| API | Class | Notes |
| :-- | :-- | :-- |
| `*Store::open`, `open_checked`, `inspect_store` (header/magic/index only) | ASYNC | `$handle[Result[T, ExternalStoreError]]` (awaited form in the signatures below, as in [`std-file-json-jsonl-library.md`](std-file-json-jsonl-library.md) §8.1); reads via the I/O ring, never blocks a worker |
| `read_tensor_vmem`, `mmap_to_vmem`, `convert_to_vetra`, `export_from_vetra`, `iter_records` (block reads) | ASYNC | tensor/block reads are `io_uring` scatter-gather into `$vmem`; `mmap_to_vmem` maps lazily (page-fault driven `$intr`) and completes when the mapping is established |
| Sandboxed unpickling, protobuf/Avro/FlatBuffers walking, header validation, magic probing, `StoreSandboxPolicy` checks | COMPUTE | pure CPU, bounded by `max_pickle_depth`, `max_*` limits; no I/O |
| Hash/AEAD verification of produced artifacts | COMPUTE (small) / ASYNC via `*_async` (large) | |
| Zeroization of decrypted/decoded secret buffers (e.g. encrypted ZIP entries) | SYNC-GATE | constant-time zeroization only |

## 1.2 Format detection (magic bytes and extensions)

`AutoDetect` probes in this order (first match wins); extension is only a tie-breaker, never trusted over magic:

| Format | Magic / signature (offset) | Extension hints |
| :-- | :-- | :-- |
| PyTorch zip | `PK\x03\x04` (0) and entry `*/data.pkl` | `.pt .pth .ptl .bin` |
| PyTorch legacy | pickle protocol-2 header `\x80\x02` + magic number `0x1950a86a20f9469cfc6c` | `.pt .pth` (pre-1.6) |
| Pickle | `\x80\x02`..`\x80\x05` (0) or opcode stream starting `(`/`]`/`}` | `.pkl .pickle .dill` |
| Safetensors | 8-byte LE header length `N <= 100 000 000` followed by `{` at offset 8 | `.safetensors` |
| GGUF | `GGUF` (0) + `u32` version 1/2/3 | `.gguf` |
| ONNX | protobuf `ModelProto` field 1 `ir_version` varint at offset 0 (`0x08`) | `.onnx` |
| ORT format | FlatBuffers identifier `ORTM` (4) | `.ort` |
| TFLite | FlatBuffers identifier `TFL3` (4) | `.tflite` |
| Keras v3 | zip containing `config.json`+`metadata.json`+`model.weights.h5` | `.keras` |
| HDF5 (legacy Keras) | `\x89HDF\r\n\x1a\n` (0) | `.h5 .hdf5` |
| TF SavedModel | directory with `saved_model.pb` (+ `variables/variables.index`) | dir |
| PMML | XML root `<PMML ` | `.pmml` |
| CoreML | protobuf `Model` with `specificationVersion` field 1 | `.mlmodel` (`.mlpackage` = dir) |
| `.npy` | `\x93NUMPY` (0) + version bytes | `.npy` |
| `.npz` | zip of `.npy` entries | `.npz` |
| FlatBuffers | 4-char file identifier at offset 4 (schema-dependent) | `.fbs`-described `.bin` |
| Cap'n Proto | segment table: `u32 segment_count - 1`, `u32` sizes | `.capnp`-described `.bin` |
| Avro OCF | `Obj\x01` (0) | `.avro` |
| Avro single-object | `\xC3\x01` + 8-byte schema fingerprint (CRC-64-AVRO) | -- |
| Ion binary | `\xE0\x01\x00\xEA` (0) | `.ion` |
| BSON | `i32` document length equal to remaining size, ends with `\x00` | `.bson` |
| CBOR | self-describe tag `\xD9\xD9\xF7` (optional) | `.cbor` |
| MATLAB v5/v7 | 124-byte text header `MATLAB 5.0 MAT-file` + endian `IM`/`MI` at 126 | `.mat` |
| MATLAB v7.3 | HDF5 signature at offset 512 (user block) or 0 | `.mat` |
| R | `RDX2\n`/`RDX3\n` (or gzip/bzip2/xz wrapper) then `X\n` (XDR), `A\n` (ASCII) | `.rds .rdata .rda` |
| NetCDF classic | `CDF\x01` / `CDF\x02` / `CDF\x05` | `.nc` |
| FITS | `SIMPLE  =                    T` (0, 80-byte cards) | `.fits .fit` |
| RocksDB/LevelDB SST | footer magic `0x88e241b785f4cff7` (RocksDB block-based, last 8 B) / `0xdb4775248b80fb57` (LevelDB) | `.sst .ldb` |
| LMDB | meta page magic `0xBEEFC0DE` (page 0 offset 16) | `data.mdb` |

An ambiguous probe (two formats match) returns `ExternalStoreError::UnknownFormat` listing candidates unless the caller sets `ExternalStoreFormat` explicitly.

## 1.3 Resource limits and container hardening (all formats)

Fields added to `StoreSandboxPolicy` (defaults shown; every limit is enforced *before* allocation):

| Field | Default | Guards against |
| :-- | --: | :-- |
| `max_header_bytes` | 100 000 000 (safetensors cap) / 16 MiB (others) | header-length bombs |
| `max_zip_entries` | 65 536 | zip entry flooding |
| `max_zip_ratio` | 200 (uncompressed/compressed) | zip bombs (`ERR_EXT_002` class `Corrupted`) |
| `max_zip_uncompressed_bytes` | 0 (bounded by `$vmem`) | disk/memory exhaustion |
| `zip_allow_absolute_or_dotdot` | false | zip-slip: entries with absolute paths, `..`, backslash drive prefixes, symlinks are rejected |
| `max_proto_depth` | 100 | recursive messages (stack bombs) |
| `max_proto_message_bytes` | 2 GiB | oversize LEN fields |
| `max_collection_elems` | 2^28 | Avro/Thrift/CBOR length-prefix inflation |
| `max_string_bytes` | 1 GiB | |
| `max_tensor_rank` | 32 | |
| `follow_symlinks` | false | external-data symlink escape |
| `allow_network` | false | no format may fetch remote resources (ONNX external data URLs, PMML includes) |

```vetra
$struct: StoreSandboxLimits {
    $var: max_header_bytes: uint64 <- 16777216u;
    $var: max_zip_entries: uint32 <- 65536u;
    $var: max_zip_ratio: uint32 <- 200u;
    $var: max_zip_uncompressed_bytes: uint64 <- 0u;
    $var: max_proto_depth: uint32 <- 100u;
    $var: max_collection_elems: uint64 <- 268435456u;
    $var: max_string_bytes: uint64 <- 1073741824u;
    $var: max_tensor_rank: uint32 <- 32u;
    $var: follow_symlinks: bool <- false;
    $var: allow_network: bool <- false;
}
```
`StoreSandboxPolicy.limits: StoreSandboxLimits` carries them. All readers are read-only: opening a store never writes, locks or renames the source (a `.mdb` is opened with `MDB_RDONLY` semantics and `$cap_fs_read` only).

---

# 2. ML/DL & TENSOR STORE FORMATS (`$std:$file:stores::ml`)

## 2.1 PyTorch (`.pt`, `.pth`, `.ptl`, `pytorch_model.bin`)
- **On-Disk Layout**: ZIP container holding `archive/data.pkl` (Pickle protocol 2–5), `archive/data/<storage_id>` (raw little-endian tensor storage blobs), `archive/byteorder`, `archive/version`, plus optional TorchScript `archive/code/*.py` & `archive/constants.pkl`.
- **Sandboxed Loading**: Executes `data.pkl` inside a pure-Vetra opcode VM restricted to `SafeGlobals` (`torch._utils._rebuild_tensor_v2`, `collections.OrderedDict`, `torch.FloatStorage`, `torch.BFloat16Storage`, `torch.HalfStorage`, etc.). Any `GLOBAL`/`REDUCE` referencing `os`, `subprocess`, `builtins.eval`, or unallowlisted callables aborts immediately with `ERR_EXT_003`.

## 2.2 Safetensors (`.safetensors` & Sharded `model.safetensors.index.json`)
- **On-Disk Layout**: `8 B` little-endian `header_len: uint64` + UTF-8 JSON header (`{tensor_name: {dtype, shape, data_offsets: [start, end]}, "__metadata__": {...}}`) + tightly packed raw tensor bytes.
- **Safety & `$vmem` Mapping**: Checks `start <= end`, no integer overflow, no overlapping `[start, end)` intervals, and `end <= file_size - 8 - header_len` (`ERR_EXT_004`), then maps tensor slices directly into `$vmem.$tier1_vram` / `$tier2_dram` via `io_uring`. Sharded models resolve `weight_map` from `model.safetensors.index.json`.

## 2.3 Joblib (`.joblib`), Pickle (`.pkl` / `.dill`), & `.pyc` Marshal
- **`.joblib`**: Decompresses zlib/gzip/bz2/lz4/zstd outer wrapper, decodes `NumpyArrayWrapper` interleaved raw array chunks (`shape`, `dtype`, `order`) without executing arbitrary Python code, and validates estimator class names against `$std::ml`'s closed registry (`ERR_EXT_005`).
- **`.pyc`**: Parses 16-byte PEP 552 header (magic, bitfield, mtime/hash, size) + Python `marshal` code object (`TYPE_CODE`, `TYPE_TUPLE`, `TYPE_SMALL_TUPLE`, `TYPE_UNICODE`, `TYPE_INT`, `TYPE_FLOAT`) into a static `PyCodeObjectAst` convertible to `.vmar`.

## 2.4 GGUF (`.gguf`), ONNX (`.onnx`), Keras/TFLite (`.keras`/`.tflite`), PMML & CoreML
- **`.gguf`**: Validates `"GGUF"` magic (`v1..v3`), `tensor_count`, `metadata_kv_count`, typed KV metadata (`tokenizer.ggml.*`, RoPE, context length), quantized tensor descriptors (`F16`, `BF16`, `Q4_0`, `Q4_K_M`, `Q5_K_M`, `Q6_K`, `Q8_0`, `IQ4_XS` — see [`$std::quant::gguf`](../ml-dl/std-deep-learning-library.md)), and alignment-padded tensor slabs for direct `$vmem` `mmap`.
- **`.onnx` (+ `.onnx_data`)**: Decodes Protobuf `ModelProto` (`ir_version`, `opset_import`, `graph: GraphProto`, `node`, `initializer`, `value_info`), resolves external weight files, and lowers to `.vtg` / `$ppl`.
- **`.keras` / `saved_model.pb` / `.tflite` / `.pmml` / `.mlmodel`**: Reads `.keras` v3 ZIP (`config.json` + `metadata.json` + `model.weights.h5`), `SavedModel` (`saved_model.pb` + `variables/*`), `"TFL3"` FlatBuffers (subgraphs/operators/buffers), XML PMML 4.4, and CoreML Protobuf `.mlmodel`.

```vetra
$struct: ExternalTensorDesc {
    $var: name: string;
    $var: dtype: string;
    $var: shape: Vec[uint64];
    $var: byte_offset: uint64;
    $var: byte_len: uint64;
    $var: quant_kind: string;
}

$cls: ($name <- "PyTorchArchive") {
    $static $method: "open"(str path, const &StoreSandboxPolicy policy <- StoreSandboxPolicy{}) -> Result[PyTorchArchive, ExternalStoreError];
    $method: "tensor_names"() -> Vec[string];
    $method: "read_tensor_vmem"(str name, uint8 vmem_tier <- $vmem.$tier1_vram) -> Result[$vmem_handle, ExternalStoreError];
    $method: "to_vts"(str out_vts_path, float32 shard_max_gb <- 4.0f) -> Result[$void, ExternalStoreError];
}

$cls: ($name <- "ShardedSafetensorsStore") {
    $static $method: "open"(str path_or_index_json, const &StoreSandboxPolicy policy <- StoreSandboxPolicy{}) -> Result[ShardedSafetensorsStore, ExternalStoreError];
    $method: "metadata"() -> &Map[string, string];
    $method: "tensors"() -> Vec[ExternalTensorDesc];
    $method: "mmap_to_vmem"(str tensor_name, uint8 vmem_tier <- $vmem.$tier1_vram) -> Result[$vmem_handle, ExternalStoreError];
    $static $method: "write_sharded"(str out_dir, const &Map[string, $vmem_handle] weights, float32 shard_max_gb <- 4.0f) -> Result[$void, ExternalStoreError];
}

$cls: ($name <- "JoblibStore") {
    $static $method: "open"(str path, const &StoreSandboxPolicy policy <- StoreSandboxPolicy{}) -> Result[JoblibStore, ExternalStoreError];
    $method: "estimator_fqn"() -> string;
    $method: "to_vml"(str out_vml_path) -> Result[$void, ExternalStoreError];
}

$cls: ($name <- "GgufStore") {
    $static $method: "open_mmap"(str path, uint8 vmem_tier <- $vmem.$tier2_dram) -> Result[GgufStore, ExternalStoreError];
    $method: "kv_metadata"() -> &Map[string, Any];
    $method: "tensors"() -> Vec[ExternalTensorDesc];
    $method: "to_vts"(str out_vts_path) -> Result[$void, ExternalStoreError];
}

$cls: ($name <- "OnnxStore") {
    $static $method: "open"(str path, Option[str] external_data_dir <- None) -> Result[OnnxStore, ExternalStoreError];
    $method: "opset_version"() -> uint32;
    $method: "to_vtg"(str out_vtg_path) -> Result[$void, ExternalStoreError];
}

$cls: ($name <- "TfliteStore") {
    $static $method: "open_checked"(str path) -> Result[TfliteStore, ExternalStoreError];
    $method: "subgraph_count"() -> uint32;
    $method: "to_vtg"(str out_vtg_path) -> Result[$void, ExternalStoreError];
}
```


## 2.5 Pickle protocol: opcode handling and `SafeGlobals`

The non-executing VM implements the stack machine of protocols 0-5 (no code execution, no import; `GLOBAL`/`STACK_GLOBAL` resolve names against the allowlist only, to *descriptor objects*, never callables):

| Opcode group | Opcodes | Handling |
| :-- | :-- | :-- |
| Constants | `NONE, NEWTRUE, NEWFALSE, INT, BININT, BININT1, BININT2, LONG, LONG1, LONG4, FLOAT, BINFLOAT, STRING, BINSTRING, SHORT_BINSTRING, UNICODE, BINUNICODE, SHORT_BINUNICODE, BINUNICODE8, BINBYTES, SHORT_BINBYTES, BINBYTES8, BYTEARRAY8` | decoded; lengths checked against `max_string_bytes` |
| Containers | `EMPTY_LIST, LIST, APPEND, APPENDS, EMPTY_TUPLE, TUPLE, TUPLE1..3, EMPTY_DICT, DICT, SETITEM, SETITEMS, EMPTY_SET, ADDITEMS, FROZENSET` | depth/size capped |
| Stack/memo | `MARK, POP, POP_MARK, DUP, PUT, BINPUT, LONG_BINPUT, GET, BINGET, LONG_BINGET, MEMOIZE` | memo bounded by `max_collection_elems` |
| Globals | `GLOBAL, STACK_GLOBAL, REDUCE, BUILD, NEWOBJ, NEWOBJ_EX, OBJ, INST` | allowed only when the resolved `module.name` is in `SafeGlobals` *and* the call is one of the declared tensor/collection rebuilders; otherwise `SandboxViolation` |
| Persistent ids | `PERSID, BINPERSID` | PyTorch storage ids only (`("storage", type, key, location, numel)`) |
| Buffers | `BYTEARRAY8, NEXT_BUFFER, READONLY_BUFFER` (protocol 5 out-of-band) | rejected (out-of-band buffers are not available in files) |
| Frames | `FRAME` | validated (frame length <= remaining) |
| End | `STOP`, `PROTO` | `PROTO` must be first and `<= 5` |

`SafeGlobals` (default, `weights_only` mode): `collections.OrderedDict`, `torch._utils._rebuild_tensor_v2`, `torch._utils._rebuild_parameter`, `torch._utils._rebuild_qtensor`, `torch._utils._rebuild_device_tensor_from_numpy`, `torch._tensor._rebuild_from_type_v2`, `torch.{Float,Double,Half,BFloat16,Long,Int,Short,Char,Byte,Bool,ComplexFloat,ComplexDouble}Storage`, `torch.storage.UntypedStorage`, `torch.Size`, `torch.device`, `torch.dtype` members, `numpy.core.multiarray._reconstruct`, `numpy.ndarray`, `numpy.dtype`, `numpy.core.multiarray.scalar` (only with `allow_numpy`), builtins `set`, `frozenset`, `complex`, `range`, `bytearray`. `allow_custom_globals` adds explicit entries; there is no wildcard. `dill`/`cloudpickle` code-object opcodes (`types.CodeType`, `types.FunctionType`, `_create_function`, `_load_type`) are never allowlistable (`SandboxViolation`, no override): such files are inspect-only (`inspect_store` lists the globals found in `unsafe_opcodes_found`).

## 2.6 PyTorch archive details

- **Zip layout** (torch >= 1.6): entries `<prefix>/data.pkl`, `<prefix>/data/<key>` (storage blobs, 64-byte aligned within the zip so they can be `mmap`ed), `<prefix>/version` (`"3"`), `<prefix>/byteorder` (`"little"`/`"big"`), optional `<prefix>/.data/serialization_id`, TorchScript `<prefix>/code/*.py`, `<prefix>/constants.pkl`, `<prefix>/extra/*`.
- **Legacy** (pre-1.6): sequential pickles (magic number, protocol version, sys info, then the object, then storage keys, then raw storages); converted through the same VM.
- **Lite interpreter** `.ptl` (flatbuffer `PTMF`/pickle bytecode) and ExecuTorch `.pte`: listed and inspected; graph lowering not supported (`Unsupported`).
- Storage dtypes: `float32/64/16, bfloat16, int8/16/32/64, uint8, bool, complex64/128, float8_e4m3fn, float8_e5m2, qint8/quint8/qint32 (+ scale/zero point)`. Tensor rebuild: `(storage, storage_offset, size, stride, requires_grad, backward_hooks)`; strides are validated so that `offset + sum((size_i-1)*stride_i) < numel` (`TensorLayoutInvalid` otherwise); non-contiguous views are materialised only on `to_vts`, otherwise the descriptor carries the strides.
- `mmap`: when the entry is `STORED` (uncompressed, the default) the blob is mapped directly; deflated entries are streamed into `$vmem` by chunks.

## 2.7 Safetensors details

Header: `u64 N` LE then `N` bytes of JSON (UTF-8, no BOM, padded with spaces to 8-byte alignment by writers; readers accept any padding), `N <= 100 000 000`. Keys: tensor names plus the optional `__metadata__` (a `string -> string` map only; non-string values are `Corrupted`). Per tensor: `{"dtype": D, "shape": [..], "data_offsets": [begin, end]}`; `end - begin` must equal `numel * dtype_size`; offsets are relative to the end of the header; tensors are sorted by offset and must tile the data region without gaps or overlap (a gap is accepted with a `$warn`, overlap is `TensorLayoutInvalid`). `dtype` set: `BOOL, U8, I8, F8_E5M2, F8_E4M3, I16, U16, F16, BF16, I32, U32, F32, F64, I64, U64` (plus `F8_E8M0`, `F4`, sub-byte types are accepted only when the byte count is exact). Duplicate JSON keys are rejected. Sharded checkpoints: `model.safetensors.index.json` = `{"metadata": {"total_size": N}, "weight_map": {tensor: shard_file}}`; each referenced shard must exist inside the index directory (no `..`), and every tensor named in `weight_map` must be present in its shard; `total_size` is checked against the sum of tensor sizes (mismatch = `Corrupted`).

## 2.8 GGUF details

Layout (little-endian by default): `magic "GGUF"`, `u32 version` (1: u32 counts; 2/3: u64 counts; 3 adds big-endian files via a flipped version word), `u64 tensor_count`, `u64 metadata_kv_count`, KV records `(string key, u32 value_type, value)`, tensor infos `(string name, u32 n_dims, u64 dims[n_dims], u32 ggml_type, u64 offset)`, then padding to `general.alignment` (default 32) and the tensor data region. KV value types: `0 UINT8, 1 INT8, 2 UINT16, 3 INT16, 4 UINT32, 5 INT32, 6 FLOAT32, 7 BOOL, 8 STRING, 9 ARRAY, 10 UINT64, 11 INT64, 12 FLOAT64`. ggml tensor types recognised: `F32=0, F16=1, Q4_0=2, Q4_1=3, Q5_0=6, Q5_1=7, Q8_0=8, Q8_1=9, Q2_K=10, Q3_K=11, Q4_K=12, Q5_K=13, Q6_K=14, Q8_K=15, IQ2_XXS=16, IQ2_XS=17, IQ3_XXS=18, IQ1_S=19, IQ4_NL=20, IQ3_S=21, IQ2_S=22, IQ4_XS=23, I8=24, I16=25, I32=26, I64=27, F64=28, IQ1_M=29, BF16=30, TQ1_0=34, TQ2_0=35`; unknown ids are listed but not decodable (`Unsupported`). Block geometry (`block_size` elements per `type_size` bytes) is table-driven (`Q4_0`: 32 elems / 18 B, `Q8_0`: 32 / 34 B, `Q4_K`: 256 / 144 B, `Q6_K`: 256 / 210 B): a tensor's byte length must equal `ceil(ne0 / block_size) * type_size * ne1 * ne2 * ne3`, and each tensor offset must be a multiple of `alignment` and inside the file (`TensorLayoutInvalid`). Well-known metadata keys read into typed fields: `general.architecture, general.name, general.alignment, general.file_type, <arch>.context_length, <arch>.embedding_length, <arch>.block_count, <arch>.attention.head_count(_kv), <arch>.rope.freq_base, tokenizer.ggml.model, tokenizer.ggml.tokens, tokenizer.ggml.scores, tokenizer.ggml.token_type, tokenizer.ggml.bos_token_id, tokenizer.chat_template`. Split files `name-00001-of-0000N.gguf` (`split.no`, `split.count`, `split.tensors.count`) are opened as one logical store. Strings: `u64 len` + bytes, length checked against remaining file size.

## 2.9 ONNX details

`ModelProto`: `ir_version` (up to 11), `opset_import[{domain, version}]`, `producer_name/version`, `domain`, `model_version`, `doc_string`, `graph`, `metadata_props`, `training_info`, `functions[]`. `GraphProto`: `node[]` (`op_type, domain, input[], output[], attribute[]`), `initializer[]` (`TensorProto`), `sparse_initializer[]`, `input[]`/`output[]`/`value_info[]` (`ValueInfoProto` with `TypeProto` tensor/sequence/map/optional/sparse), `quantization_annotation[]`. `TensorProto.data_type`: `1 FLOAT, 2 UINT8, 3 INT8, 4 UINT16, 5 INT16, 6 INT32, 7 INT64, 8 STRING, 9 BOOL, 10 FLOAT16, 11 DOUBLE, 12 UINT32, 13 UINT64, 14 COMPLEX64, 15 COMPLEX128, 16 BFLOAT16, 17 FLOAT8E4M3FN, 18 FLOAT8E4M3FNUZ, 19 FLOAT8E5M2, 20 FLOAT8E5M2FNUZ, 21 UINT4, 22 INT4, 23 FLOAT4E2M1`. Data may be in typed repeated fields (`float_data`, ...), `raw_data` (little-endian), or **external data** (`data_location = EXTERNAL`, `external_data = [{location, offset, length, checksum}]`): the `location` is resolved relative to the model directory, canonicalised, must stay inside it, must not be a symlink escape (`follow_symlinks <- false`), `offset + length <= file size`, and `checksum` (SHA-1 hex when present) is verified. Models over 2 GiB must use external data (protobuf limit). The `.ort` flatbuffer form is inspected only. Opset check: `opset_version()` is the default-domain version; `to_vtg` returns `Unsupported` listing operators with no Vetra lowering (`unsupported_ops()`), instead of failing at the first one.

## 2.10 Other ML store formats (table)

| Format | Status | Class | Notes |
| :-- | :-- | :-- | :-- |
| `.keras` v3 (zip: `config.json`, `metadata.json`, `model.weights.h5`) | provided | `KerasStore` | weights read through HDF5 delegation; `config.json` layers mapped to `.vtg`; custom objects not executed |
| Legacy Keras HDF5 `.h5` | provided (read) | `KerasStore` | `model_config` JSON attribute + `model_weights` group |
| TF SavedModel / checkpoint (`variables.index` + `.data-xxxxx-of-yyyyy`) | provided (weights read) | `TfSavedModelStore` | `saved_model.pb` protobuf (MetaGraphDef, signature_def); the bundle index is a LevelDB-style table (`BundleHeaderProto`, `BundleEntryProto`) |
| TFLite `TFL3` | provided | `TfliteStore` | subgraphs, operators (builtin codes), buffers, quantization params (scale/zero_point), metadata zip |
| PMML 4.4 | provided | `PmmlStore` | models: RegressionModel, TreeModel, MiningModel, NeuralNetwork, ... mapped to `$std::ml`; no JS/extension execution |
| CoreML `.mlmodel` / `.mlpackage` | provided (read) | `CoreMlStore` | protobuf `Model` (specificationVersion up to 8) |
| XGBoost JSON/UBJSON (`.json`, `.ubj`) / LightGBM text / CatBoost `.cbm` | provided (read) | `TreeEnsembleStore` | converts to the tree-ensemble format in [`std-machine-learning-library.md`](../ml-dl/std-machine-learning-library.md); XGBoost legacy binary: `Unsupported` |
| scikit-learn `.skops` | provided (read) | `SkopsStore` | zip + `schema.json`; only trusted types allowlisted (no pickle) |
| OpenVINO IR (`.xml` + `.bin`), MLflow `MLmodel` dir | listed only | `inspect_store` | metadata only |
| TensorRT engine `.plan`/`.engine`, Core ML compiled `.mlmodelc`, `.mar` archives | N-A | -- | hardware/vendor-specific opaque blobs; inspect magic only |
| `.npy` v1/v2/v3 / `.npz` | delegated | `NpyStore` | header dict `{'descr', 'fortran_order', 'shape'}`; `descr` must be a numeric/bool/structured-free dtype unless `allow_pickle` (never set by default: object arrays are `SandboxViolation`) |

```vetra
$cls: ($name <- "StoreCommon") {
    $static $method: "detect"(str path) -> Result[ExternalStoreFormat, ExternalStoreError];                     # ASYNC (reads the first 4 KiB + footer)
    $static $method: "detect_bytes"(const &[uint8] head, Option[const &[uint8]] tail) -> Result[ExternalStoreFormat, ExternalStoreError];   # COMPUTE
}
$cls: ($name <- "KerasStore") {
    $static $method: "open"(str path, const &StoreSandboxPolicy policy <- StoreSandboxPolicy{}) -> Result[KerasStore, ExternalStoreError];
    $method: "config_json"() -> str;
    $method: "layer_names"() -> Vec[string];
    $method: "to_vtg"(str out_vtg_path) -> Result[$void, ExternalStoreError];
}
$cls: ($name <- "TfSavedModelStore") {
    $static $method: "open_dir"(str dir, const &StoreSandboxPolicy policy <- StoreSandboxPolicy{}) -> Result[TfSavedModelStore, ExternalStoreError];
    $method: "signatures"() -> Vec[string];
    $method: "variables"() -> Vec[ExternalTensorDesc];
    $method: "mmap_to_vmem"(str tensor_name, uint8 vmem_tier <- $vmem.$tier2_dram) -> Result[$vmem_handle, ExternalStoreError];
}
$cls: ($name <- "PmmlStore") {
    $static $method: "open"(str path) -> Result[PmmlStore, ExternalStoreError];
    $method: "model_kinds"() -> Vec[string];
    $method: "to_vml"(str out_vml_path) -> Result[$void, ExternalStoreError];
}
$cls: ($name <- "CoreMlStore") {
    $static $method: "open"(str path) -> Result[CoreMlStore, ExternalStoreError];
    $method: "specification_version"() -> uint32;
    $method: "to_vtg"(str out_vtg_path) -> Result[$void, ExternalStoreError];
}
$cls: ($name <- "TreeEnsembleStore") {
    $static $method: "open"(str path, ExternalStoreFormat fmt <- ExternalStoreFormat::AutoDetect) -> Result[TreeEnsembleStore, ExternalStoreError];
    $method: "to_vml"(str out_vml_path) -> Result[$void, ExternalStoreError];
}
$cls: ($name <- "NpyStore") {
    $static $method: "open"(str path, const &StoreSandboxPolicy policy <- StoreSandboxPolicy{}) -> Result[NpyStore, ExternalStoreError];
    $method: "arrays"() -> Vec[ExternalTensorDesc];
    $method: "mmap_to_vmem"(str name, uint8 vmem_tier <- $vmem.$tier2_dram) -> Result[$vmem_handle, ExternalStoreError];
}
$cls: ($name <- "OnnxStoreExt") {
    $method: "unsupported_ops"() -> Vec[string];
    $method: "external_data_files"() -> Vec[string];
    $method: "input_specs"() -> Vec[ExternalTensorDesc];
}
$cls: ($name <- "GgufStoreExt") {
    $static $method: "open_split"(str first_shard_path, uint8 vmem_tier <- $vmem.$tier2_dram) -> Result[GgufStore, ExternalStoreError];
    $method: "architecture"() -> string;
    $method: "alignment"() -> uint32;
    $method: "dequantize_to_vmem"(str tensor_name, str out_dtype <- "float32", uint8 vmem_tier <- $vmem.$tier1_vram) -> Result[$vmem_handle, ExternalStoreError];
}
```

---

# 3. SCHEMA-DRIVEN & CROSS-LANGUAGE OBJECT STORES (`$std:$file:stores::schema`)

- **Protocol Buffers (`.proto`, `.pb`, `.pbtxt`, `FileDescriptorSet`)**: Parses `proto2`/`proto3`/Editions schemas, decodes/encodes `Varint`/`I64`/`LEN`/`I32` wire records and `.pbtxt` textproto without generated-code dependencies via `DynamicProtoMessage`.
- **FlatBuffers (`.fbs`, `.bfbs`) & Cap'n Proto (`.capnp`)**: Bounds-checks every vtable, root offset, and segment table (`ERR_EXT_014`) before zero-copy traversal in `$vmem`, with direct export to `.vzbuf`.
- **Apache Avro (`.avro`, `.avsc`), Thrift (`.thrift`), & Ion/BSON/CBOR/MsgPack**: Reads/writes Avro Object Container Files (`"Obj\x01"` magic, embedded JSON schema, sync marker, Deflate/Snappy/Zstd blocks), Thrift Compact/Binary structs, and Amazon Ion streams.

```vetra
$cls: ($name <- "ProtoSchema") {
    $static $method: "from_proto_file"(str proto_path) -> Result[ProtoSchema, ExternalStoreError];
    $static $method: "from_descriptor_set"(const &[uint8] fds_bytes) -> Result[ProtoSchema, ExternalStoreError];
    $method: "decode_pb"(str message_name, const &[uint8] raw_pb) -> Result[DynamicProtoMessage, ExternalStoreError];
    $method: "decode_pbtxt"(str message_name, str pbtxt) -> Result[DynamicProtoMessage, ExternalStoreError];
    $method: "encode_pb"(const &DynamicProtoMessage msg) -> Result[Vec[uint8], ExternalStoreError];
}

$cls: ($name <- "FlatBufStore") {
    $static $method: "open_checked"(str bin_path, Option[str] bfbs_schema_path <- None) -> Result[FlatBufStore, ExternalStoreError];
    $method: "to_vzbuf"(str out_vzbuf_path) -> Result[$void, ExternalStoreError];
}

$cls: ($name <- "AvroContainerFile") {
    $static $method: "open"(str path) -> Result[AvroContainerFile, ExternalStoreError];
    $method: "schema_json"() -> str;
    $method: "iter_records"() -> Vec[Map[string, Any]];
    $static $method: "write"(str path, str schema_json, const &[Map[string, Any]] records, str codec <- "zstd") -> Result[$void, ExternalStoreError];
}
```


## 3.1 Protobuf wire format and dynamic messages

- Wire types: `0 VARINT` (up to 10 bytes; a 10th byte > 1 is `WireFormatInvalid`), `1 I64`, `2 LEN`, `5 I32`; groups (`3 SGROUP`/`4 EGROUP`) are parsed for proto2 compatibility, wire types 6/7 are invalid. Field numbers `1..2^29-1` (19000-19999 reserved). Scalar mapping: `int32/int64/uint32/uint64` varint, `sint32/sint64` ZigZag, `fixed32/64`, `sfixed32/64`, `float/double`, `bool`, `string` (UTF-8 validated in proto3), `bytes`, `enum` (unknown enum numbers preserved in proto3), `map<K,V>` (repeated entry messages), `oneof` (last wins), `repeated` packed/unpacked both accepted on read (packed written by default in proto3), `optional` presence tracking, unknown fields preserved byte-exact in `DynamicProtoMessage.unknown_fields` and re-emitted by `encode_pb`.
- Editions: schemas with `edition = "2023"` use feature resolution (`field_presence`, `enum_type`, `repeated_field_encoding`, `utf8_validation`, `message_encoding`); proto2/proto3 parse as their legacy feature sets.
- Well-known types: `Any` (type URL resolved against the loaded `FileDescriptorSet` only), `Timestamp`, `Duration`, `Struct/Value/ListValue`, `FieldMask`, wrappers, `Empty`.
- JSON mapping: `to_json`/`from_json` follow the canonical proto3 JSON (lowerCamelCase names, 64-bit ints as strings, bytes base64, enums as names, `Any` expanded with `@type`).
- Limits: recursion `max_proto_depth` 100, message size 2 GiB, string/bytes sizes checked against remaining input.

```vetra
$cls: ($name <- "ProtoSchemaExt") {
    $method: "to_json"(const &DynamicProtoMessage msg, bool emit_defaults <- false) -> Result[str, ExternalStoreError];
    $method: "from_json"(str message_name, str json) -> Result[DynamicProtoMessage, ExternalStoreError];
    $method: "message_names"() -> Vec[string];
    $method: "field_descriptors"(str message_name) -> Result[Vec[string], ExternalStoreError];
    $method: "decode_delimited"(str message_name, const &[uint8] raw) -> Result[Vec[DynamicProtoMessage], ExternalStoreError];     # length-delimited stream (varint prefix)
    $method: "encode_text"(const &DynamicProtoMessage msg) -> Result[str, ExternalStoreError];
}
```

## 3.2 FlatBuffers and Cap'n Proto verification rules

- **FlatBuffers verifier**: root offset (`u32` at 0, 4-aligned) inside the buffer; each table's vtable offset (`soffset`) lands inside the buffer, vtable size >= 4 and even, each field offset inside the table; strings: `u32` length + bytes + NUL terminator inside the buffer; vectors: `u32` count with `count * elem_size` inside the buffer (overflow-checked); union tags/types consistent; nesting depth <= `max_proto_depth` (64 in flatc); total table count <= `max_tables` (1 000 000 default) to bound work; unaligned scalar loads are legal on x86-64/ARM64 but the verifier still requires natural alignment when `verify_bounds_strict`. Cyclic vtable or offset graphs are detected via the table counter and depth limit (`WireFormatInvalid`). File identifier (4 bytes at offset 4) is checked when the schema declares `file_identifier`. Size-prefixed buffers (`u32` size first) are accepted with `size_prefixed <- true`.
- **Cap'n Proto**: segment table `u32 (count-1)`, `u32 sizes[count]` (padded to 8 B); pointer kinds (struct, list, far, capability): far-pointer landing pads and double-far hops validated; traversal limit (`traversal_limit_in_words`, default 8 Mi words) and nesting limit (64) bound amplification attacks; packed encoding (zero-byte run-length) supported for read/write; canonical form check available (`is_canonical`). Capabilities (RPC) pointers are rejected in stored messages.

## 3.3 Avro details

Primitive types `null, boolean, int, long (zigzag varint), float, double, bytes, string`; complex `record, enum, array, map, union, fixed`; logical types `decimal (bytes/fixed with precision, scale), uuid, date, time-millis/micros, timestamp-millis/micros/nanos, local-timestamp-*, duration`. Schema resolution (reader vs writer schema): field defaults, promotion `int -> long -> float -> double`, `string <-> bytes`, aliases, union branch matching. Object Container File: header `magic "Obj\x01"`, metadata map (`avro.schema` JSON, `avro.codec`), 16-byte sync marker; blocks `(long count, long byte size, data, sync)` where every block must be followed by the file's sync marker (mismatch is `Corrupted`); codecs `null, deflate, snappy (+ CRC32 trailer), bzip2, xz, zstandard`; a codec outside this set is `Unsupported`. Single-object encoding `C3 01 + CRC-64-AVRO fingerprint + payload`; Confluent wire format (`0x00` + 4-byte schema id + payload) is exposed as `AvroWire::decode_confluent(registry_lookup)`. Block size capped by `max_header_bytes`/`max_collection_elems`; `iter_records` is a streaming `$iter`, not a materialised `Vec` (the original `Vec[...]` signature is retained for small files; `iter_records_stream` is the scalable form).

```vetra
$cls: ($name <- "AvroContainerFileExt") {
    $method: "iter_records_stream"() -> $iter[Result[Map[string, Any], ExternalStoreError]];          # ASYNC refill per block
    $method: "codec"() -> string;
    $method: "block_count"() -> uint64;
    $static $method: "decode_with_reader_schema"(const &[uint8] datum, str writer_schema_json, str reader_schema_json) -> Result[Any, ExternalStoreError];
    $static $method: "fingerprint_crc64"(str canonical_schema_json) -> uint64;
}
```

## 3.4 Thrift, Ion, BSON, CBOR, MessagePack

| Format | Wire rules enforced | Notes |
| :-- | :-- | :-- |
| Thrift Binary | `i16` field id + type byte, `STOP` (0); struct nesting <= 100; string/list sizes checked against remaining input; strict/non-strict version word `0x80010000` | `.thrift` IDL parsed for dynamic structs (`DynamicThriftStruct`) |
| Thrift Compact | field-id delta nibble, zigzag varints, bool in type nibble, list header (size nibble `0xF` => varint) | |
| Amazon Ion | binary: BVM `E0 01 00 EA`, type descriptors (low nibble length, `0xE` => varlen), annotations, symbol tables (local/shared, imports), `typed null`s, decimals/timestamps with precision; text Ion 1.0 read | system symbols 1..9 |
| BSON | document length prefix == remaining, NUL terminators, type bytes of 1.2 in [std-db-nosql-library.md](../db/std-db-nosql-library.md), depth <= 100 | shared decoder with `$std::pymongo` |
| CBOR (RFC 8949) | major types 0-7, indefinite lengths (`0x5F/0x7F/0x9F/0xBF`, `0xFF` break), tags (0/1 date-time, 2/3 bignum, 4/5 decimal fraction/bigfloat, 21-23 base hints, 24 embedded CBOR, 32 URI, 55799 self-describe), `simple` values, half/single/double floats; duplicate map keys rejected in `deterministic` mode; nesting <= 256 | deterministic encoding (RFC 8949 §4.2) on write |
| MessagePack | fixint/fixmap/fixarray/fixstr, `bin 8/16/32`, `ext` (type -1 = timestamp 32/64/96), `str` validated UTF-8, array/map sizes checked | big-endian multi-byte integers |

All five are streaming-capable (`decode_stream` returns `$iter[Result[Any, ExternalStoreError]]`), bounded by the shared `StoreSandboxLimits`.

---

# 4. SCIENTIFIC & LEGACY STORES (`$std:$file:stores::sci`)

- **MATLAB `.mat`**: `MatStore::open(path)` supports Level 5/7 zlib-compressed variables (`miMATRIX`, `mxDOUBLE_CLASS`, sparse matrices, structs/cells) and v7.3 HDF5 delegation via [`$std:$file:binaryfmt::hdf5`](std-file-sqlite-hdf5-binary-library.md).
- **R `.rds` / `.rdata`**: `RdsStore::open(path)` parses gzip/bzip2/xz-wrapped R XDR streams (`RDX2`/`RDX3`) into Vetra `DataFrame` / `Map` / `NDArray`.
- **LMDB & RocksDB Snapshots (`.mdb`, `.sst`)**: `SstableSnapshotReader::open_readonly(path)` inspects key-value blocks and Bloom filters without mutating database state.


## 4.1 MATLAB `.mat` details

Level 5 (v6/v7): 128-byte header (116 B text, 8 B subsystem offset, `u16 version = 0x0100`, `u16 endian` `"IM"` little / `"MI"` big); data elements `(tag: u32 type, u32 nbytes)` with the small-element form (type in low 16 bits, size in high 16 bits, <= 4 bytes); types `miINT8 .. miUINT64, miSINGLE, miDOUBLE, miMATRIX (14), miCOMPRESSED (15, zlib), miUTF8/16/32`; `mxClass` codes `CELL(1), STRUCT(2), OBJECT(3), CHAR(4), SPARSE(5), DOUBLE(6), SINGLE(7), INT8..UINT64(8..15), FUNCTION(16), OPAQUE(17)`. Flags: complex, global, logical. Sparse matrices are returned as CSC (`ir`, `jc`, `pr`, `pi`). Function handles, `OBJECT` (classdef), and `OPAQUE` (MCOS) types are `Unsupported` (reported by name, never executed). v7.3 files are HDF5: delegated, with the MATLAB attribute `MATLAB_class` mapping and the `#refs#` group for cell/struct references (cycle-checked). v4 (`.mat` Level 4: 20-byte matrix headers `MOPT`) is read-only for numeric/text/sparse matrices. Decompression is bounded by `max_zip_ratio`; `miCOMPRESSED` streams over 2 GiB uncompressed are rejected unless `max_zip_uncompressed_bytes` allows.

## 4.2 R `.rds` / `.rdata` details

Serialization versions 2 and 3 (3 adds native encoding); format byte `X` (XDR big-endian, default), `A` (ASCII), `B` (native binary). SEXP types read: `NILSXP, SYMSXP, LISTSXP, CLOSXP (inspect only), ENVSXP (cycle-checked via reference table), PROMSXP, LANGSXP, SPECIALSXP, BUILTINSXP, CHARSXP (with encoding flags), LGLSXP, INTSXP, REALSXP, CPLXSXP, STRSXP, VECSXP, EXPRSXP, RAWSXP, S4SXP, ALTREP (the `compact_intseq`, `compact_realseq`, `deferred_string`, `wrap_*` classes are expanded; unknown ALTREP classes are `Unsupported`)`. Attributes (`names`, `dim`, `dimnames`, `class`, `levels`, `row.names`) map to `DataFrame` (class `data.frame`), factors (`DataFrame` categorical), `Map`, `NDArray`. Closures, environments with functions, and `bytecode` are never evaluated; `.rdata` (a `save()` file: `RDX3\n` + pairlist of named objects) yields a name-to-object `Map`. NA encodings: integer `INT_MIN`, logical `INT_MIN`, real NaN with payload 1954, string `NA_STRING` sentinel.

## 4.3 Further scientific/legacy readers

```vetra
$enum: SciStoreKind { NetCdfClassic, NetCdf4, Fits, StataDta, SpssSav, SasBdat, Parquet, ArrowIpc, Sqlite, Hdf5 }

$cls: ($name <- "StatPackageStore") {
    # Stata .dta (format 117/118/119), SPSS .sav/.zsav, SAS .sas7bdat/.xpt
    $static $method: "open"(str path, const &StoreSandboxPolicy policy <- StoreSandboxPolicy{}) -> Result[StatPackageStore, ExternalStoreError];
    $method: "variable_labels"() -> Map[string, string];
    $method: "value_labels"() -> Map[string, Map[int64, string]];
    $method: "to_dataframe"() -> Result[DataFrame, ExternalStoreError];                    # ASYNC (block reads)
}
$cls: ($name <- "NetCdfStore") {
    $static $method: "open"(str path, const &StoreSandboxPolicy policy <- StoreSandboxPolicy{}) -> Result[NetCdfStore, ExternalStoreError];   # CDF-1/2/5 parsed natively, NetCDF-4 via HDF5 delegation
    $method: "dimensions"() -> Map[string, uint64];
    $method: "variables"() -> Vec[ExternalTensorDesc];
    $method: "global_attributes"() -> Map[string, Any];
    $method: "read_variable_vmem"(str name, uint8 vmem_tier <- $vmem.$tier2_dram) -> Result[$vmem_handle, ExternalStoreError];
}
$cls: ($name <- "FitsStore") {
    $static $method: "open"(str path, const &StoreSandboxPolicy policy <- StoreSandboxPolicy{}) -> Result[FitsStore, ExternalStoreError];
    $method: "hdu_count"() -> uint32;
    $method: "header"(uint32 hdu) -> Result[Map[string, Any], ExternalStoreError];          # 80-byte cards, 2880-byte blocks
    $method: "read_image_vmem"(uint32 hdu, uint8 vmem_tier <- $vmem.$tier2_dram) -> Result[$vmem_handle, ExternalStoreError];
}
$cls: ($name <- "SstableSnapshotReaderExt") {
    $method: "properties"() -> Map[string, string];                                           # table properties block: num_entries, data_size, compression_name, filter_policy_name
    $method: "iter_keys"(Option[const &[uint8]] prefix <- None) -> $iter[Result[Vec[uint8], ExternalStoreError]];
    $method: "may_contain"(const &[uint8] key) -> bool;                                      # consults the Bloom/Ribbon filter block only (false positives possible)
}
```
RocksDB block-based table (read-only): footer `(metaindex handle, index handle, padding, format_version, magic 0x88e241b785f4cff7)` (48 B for legacy, 53 B with checksum type for versions >= 1), blocks `contents + 1 B compression type + 4 B masked CRC32C` (types `none, snappy, zlib, bzip2, lz4, lz4hc, xpress, zstd`; checksum types `crc32c, xxhash, xxhash64, xxh3`), index block (binary search by separator key, optional partitioned index / two-level), filter block (full or partitioned Bloom/Ribbon), properties block. Only SST files are read: `MANIFEST`, `WAL` and `CURRENT` are never parsed (a live database is not opened). LMDB `data.mdb`: meta pages (two, choose the higher `txnid`), page size from `mm_psize`, B+tree branch/leaf/overflow pages, read-only traversal of the main DB and named sub-DBs with every page number bounds- and cycle-checked (visited-page bitmap); `lock.mdb` is never created.

## 4.4 Worked example: audit an untrusted model drop and import it

```vetra
$import: { $std:$file:stores; $std:$file:stores::ml; $std:$file:stores::convert; }

$async $fn: audit_and_import(str path, str out_dir) -> Result[$void, ExternalStoreError] {
    $var: StoreInspectionReport rep <- $await $std:$file:stores::inspect_store_async(path)?;
    $if (!rep.safety_audit_passed) {
        $ret Err(ExternalStoreError::SandboxViolation);        # unsafe_opcodes_found lists module.name symbols
    }
    $var: ConvertOptions opts <- ConvertOptions{};
    opts.sandbox.limits.max_zip_ratio <- 100u;
    opts.compress <- "zstd";
    opts.shard_max_gb <- 2.0f;
    $await $std:$file:stores::convert_to_vetra_async(path, out_dir + "/model.vts", &opts)?;
    $ret Ok(());
}

$test: "safetensors_overlap_is_rejected_before_any_slice" {
    # header: two tensors whose [begin,end) intervals overlap
    $var: Result[ShardedSafetensorsStore, ExternalStoreError] r <- ShardedSafetensorsStore::open("testdata/overlap.safetensors");
    assert_true(r.is_err());
    assert_eq(r.err().kind, ExternalStoreError::TensorLayoutInvalid);
}
```
> **PENDING CONVENTION (R2-F5-06)**: `inspect_store_async` / `convert_to_vetra_async` are the explicit `$handle` twins of `inspect_store` / `convert_to_vetra`; the non-`_async` forms are in awaited form (R2-F4-02). `Result[...].err().kind` accessor spelling is unverified.

---

# 5. UNIFIED INSPECTOR, CONVERTERS & `$ExternalStoreFSM` (`$stmac`)

```vetra
$struct: StoreInspectionReport {
    $var: detected_format: ExternalStoreFormat;
    $var: file_bytes: uint64;
    $var: item_count: uint64;
    $var: safety_audit_passed: bool;
    $var: unsafe_opcodes_found: Vec[string];
    $var: summary_metadata: Map[string, string];
}

$struct: ConvertOptions {
    $var: sandbox: StoreSandboxPolicy <- StoreSandboxPolicy{};
    $var: compress: string <- "zstd";
    $var: aead_alg: string <- "none";
    $var: shard_max_gb: float32 <- 4.0f;
    $var: vmem_tier: uint8 <- $vmem.$tier2_dram;
    $var: allow_lossy: bool <- false;                  # permit dtype/quantization changes (listed in RoundtripReport.lossy_conversions)
    $var: torch_weights_only_export: bool <- false;    # allow the weights-only .pt writer (5)
}

$fn: inspect_store(str path) -> Result[StoreInspectionReport, ExternalStoreError];
$fn: convert_to_vetra(str src_path, str dst_path, const &ConvertOptions opts <- ConvertOptions{}) -> Result[$void, ExternalStoreError];
$fn: export_from_vetra(str vetra_path, str dst_path, ExternalStoreFormat target_fmt) -> Result[$void, ExternalStoreError];

# explicit handle twins (the three functions above are in awaited form; see 1.1)
$fn: inspect_store_async(str path) -> $handle[Result[StoreInspectionReport, ExternalStoreError]];
$fn: convert_to_vetra_async(str src_path, str dst_path, const &ConvertOptions opts) -> $handle[Result[$void, ExternalStoreError]];
$fn: export_from_vetra_async(str vetra_path, str dst_path, ExternalStoreFormat target_fmt) -> $handle[Result[$void, ExternalStoreError]];
$fn: verify_roundtrip(str src_path, ExternalStoreFormat fmt) -> $handle[Result[RoundtripReport, ExternalStoreError]];   # ASYNC: import then export, compares tensor bytes bit-exactly

$struct: RoundtripReport {
    $var: tensors_compared: uint64;
    $var: bit_exact: bool;
    $var: first_mismatch: Option[string];
    $var: lossy_conversions: Vec[string];       # e.g. "Q4_K -> float32 dequantize" (never silent: listed here)
}
```

Report and conversion rules:
- `StoreInspectionReport` additionally carries `unsafe_opcodes_found` (module.name symbols), `external_files` (relative paths referenced), `declared_tensor_bytes` and `largest_tensor`. `inspect_store` never allocates tensor payloads: header-only (ZIP central directory, pickle opcode scan, safetensors/GGUF/ONNX headers, Avro header, SST footer/properties).
- Conversions are *exact* when the target dtype is a superset (`F16 -> .vts F16`, `BF16 -> BF16`, quantized GGUF blocks keep their block layout when `.vts` supports the scheme in [`std-deep-learning-library.md`](../ml-dl/std-deep-learning-library.md)); otherwise the report lists a `lossy_conversions` entry and `ConvertOptions.allow_lossy` must be true (default false => `ConversionIncompatible`).
- `export_from_vetra` to `Safetensors`, `Gguf` (known architectures only), `Onnx` (opset 17..21 graph subset), `Avro`, `ProtobufBin`, `NpyStore` (`.npy`/`.npz`), `Cbor`/`MessagePack`/`Bson` writers are provided; writers to pickle-based formats (`.pt`, `.pkl`, `.joblib`) are **not provided** by default (they would require generating executable pickles; `.pt` export writes the zip layout with a weights-only pickle that uses only `SafeGlobals`, enabled by `ConvertOptions.torch_weights_only_export <- true`).
- Output files are written atomically (`<dst>.partial` then rename after fsync; strict durability fence is the only SYNC-GATE of the writer, off by default) and carry a SHA-256 in `$state_ext_ready.sha256_hex`.

```vetra
$struct: $state_ext_probing     { $var: path: string; $var: magic_hex: string; }
$struct: $state_ext_auditing    { $var: format_name: string; $var: weights_only: bool; }
$struct: $state_ext_decoding    { $var: items_parsed: uint64; $var: bytes_read: uint64; }
$struct: $state_ext_mapping     { $var: vmem_tier: uint8; $var: zero_copy: bool; }
$struct: $state_ext_converting  { $var: target_vetra_ext: string; }
$struct: $state_ext_ready       { $var: sha256_hex: string; }
$struct: $state_ext_rejected    { $var: err_code: string; $var: unsafe_symbol: string; }

$stmac: ($name <- "ExternalStoreFSM"; $model <- finite-state-machines) {
    $states: [$struct:$state_ext_probing, $struct:$state_ext_auditing, $struct:$state_ext_decoding, $struct:$state_ext_mapping, $struct:$state_ext_converting, $struct:$state_ext_ready, $struct:$state_ext_rejected];
    $init: $struct:$state_ext_probing;
    $transition: (from: $state_ext_probing, to: $state_ext_auditing, on: trigger);
    $transition: (from: $state_ext_auditing, to: $state_ext_decoding, on: trigger);
    $transition: (from: $state_ext_auditing, to: $state_ext_rejected, on: trigger);
    $transition: (from: $state_ext_decoding, to: $state_ext_mapping, on: trigger);
    $transition: (from: $state_ext_mapping, to: $state_ext_converting, on: trigger);
    $transition: (from: $state_ext_mapping, to: $state_ext_ready, on: trigger);
    $transition: (from: $state_ext_converting, to: $state_ext_ready, on: trigger);
    $transition: (from: $state_ext_decoding, to: $state_ext_rejected, on: trigger);
}
```

```vetra
$import: { $std:$file:stores; $std:$file:stores::ml; $std:$file:stores::schema; $std:$file:stores::convert; }

$fn: main() -> void {
    # 1. Inspect an untrusted external .pt checkpoint without executing code
    $var: report = $std:$file:stores::inspect_store("downloads/llama_adapter.pt")?;
    $if (!report.safety_audit_passed) { $ret; }

    # 2. Convert .pt / .safetensors / .joblib / .onnx / .gguf to Vetra-native formats
    $std:$file:stores::convert_to_vetra("downloads/model.safetensors.index.json", "vetra_models/llama.vts")?;
    $std:$file:stores::convert_to_vetra("downloads/rf_model.joblib", "vetra_models/rf.vml")?;
    $std:$file:stores::convert_to_vetra("downloads/encoder.onnx", "vetra_models/encoder.vtg")?;

    # 3. Decode Protobuf .pb using .proto schema and export Vetra .vts back to .safetensors
    $var: schema = ProtoSchema::from_proto_file("schemas/events.proto")?;
    $var: msg = schema.decode_pb("TelemetryBatch", raw_pb_bytes)?;
    $std:$file:stores::export_from_vetra("vetra_models/llama.vts", "release/llama.safetensors", ExternalStoreFormat::Safetensors)?;
}
```

---

# 6. ERROR TAXONOMY (`ExternalStoreError`, `@error_band("E8890..E8899")`)

> **Convention (`ERR-RANGE`)**: `ExternalStoreError` -> `@error_band("E8890..E8899")` (claimed in `band-claims.txt`, label F5; the last free slice of the file-format block `E8600`-`E8899`, so the 12 round-1 ids were folded into 10 variants; no growth slots; a larger enum would need the registry post-pass to open part of the reserved `E8900..E8999`). Variants follow `ERR_EXT_<NAME>`.

```vetra
@error_band("E8890..E8899")
$enum: ExternalStoreError : u16 {
    UnknownFormat           = 8890,   # unrecognised/ambiguous magic or unsupported format version (legacy ERR_EXT_001)
    Corrupted               = 8891,   # truncated/corrupted container, zip bomb, sync-marker mismatch, bad checksum (ERR_EXT_002, ERR_EXT_017 sync part)
    SandboxViolation        = 8892,   # blocked pickle GLOBAL/REDUCE/EVAL, code-object opcode, path traversal, network access (ERR_EXT_003)
    TensorLayoutInvalid     = 8893,   # safetensors overflow/overlap/OOB, GGUF alignment/size mismatch, bad strides (ERR_EXT_004, ERR_EXT_007 alignment part)
    EstimatorNotAllowed     = 8894,   # joblib/skops class outside the closed registry (ERR_EXT_005)
    ExternalDataMissing     = 8895,   # ONNX external weight file, shard, or index entry missing (ERR_EXT_009 missing-file part)
    GraphInvalid            = 8896,   # .keras/SavedModel/.tflite missing graph buffer or malformed TFL3 table (ERR_EXT_011)
    WireFormatInvalid       = 8897,   # pb/fbs/capnp/thrift/cbor: OOB length, bad varint, cyclic offsets, invalid UTF-8 (ERR_EXT_014)
    Unsupported             = 8898,   # unsupported quantization/opset op/codec/object type/ALTREP class (ERR_EXT_007, ERR_EXT_009 opset, ERR_EXT_017 codec, ERR_EXT_020)
    ConversionIncompatible  = 8899    # convert_to_vetra / export_from_vetra schema/dtype mapping impossible, lossy without allow_lossy (ERR_EXT_024)
}
```

Legacy id mapping (round-1 numbering kept as documentation ids; they are NOT numeric codes):

| Legacy id | Condition | `ExternalStoreError` |
| :--- | :--- | :--- |
| `ERR_EXT_001` | Unrecognized external store magic bytes or unsupported format version | `UnknownFormat` (8890) |
| `ERR_EXT_002` | Truncated or corrupted container (`ZIP`/`HDF5`/`Protobuf`/`FlatBuffers`/`Avro`) | `Corrupted` (8891) |
| `ERR_EXT_003` | Security sandbox violation: blocked pickle `GLOBAL`/`REDUCE`/`EVAL` opcode in `.pt`/`.pkl`/`.dill` | `SandboxViolation` (8892) |
| `ERR_EXT_004` | `.safetensors` header integer overflow, overlapping `data_offsets`, or out-of-bounds slice | `TensorLayoutInvalid` (8893) |
| `ERR_EXT_005` | `.joblib` unregistered estimator class rejected by `$std::ml` closed allowlist | `EstimatorNotAllowed` (8894) |
| `ERR_EXT_007` | `.gguf` unsupported quantization block or invalid alignment padding | `Unsupported` (8898) / `TensorLayoutInvalid` (8893) |
| `ERR_EXT_009` | `.onnx` missing external `.onnx_data` weight file or unsupported opset operator | `ExternalDataMissing` (8895) / `Unsupported` (8898) |
| `ERR_EXT_011` | `.keras` / `SavedModel` / `.tflite` missing graph buffer or malformed `TFL3` table | `GraphInvalid` (8896) |
| `ERR_EXT_014` | `.pb` / `.fbs` / `.capnp` out-of-bounds wire length, invalid UTF-8, or cyclic vtable offset | `WireFormatInvalid` (8897) |
| `ERR_EXT_017` | `.avro` sync marker mismatch or unsupported block compression codec | `Corrupted` (8891) / `Unsupported` (8898) |
| `ERR_EXT_020` | `.mat` / `.rds` unsupported MATLAB/R object type or corrupted XDR stream | `Unsupported` (8898) / `Corrupted` (8891) |
| `ERR_EXT_024` | `convert_to_vetra` / `export_from_vetra` incompatible source-to-target schema mapping | `ConversionIncompatible` (8899) |

Every error value carries a context record (`format`, `byte_offset`, `item_name`) so a caller can distinguish the sub-cause without an extra code.

```vetra
$export: {
    ExternalStoreFormat, StoreSandboxPolicy, ExternalTensorDesc,
    PyTorchArchive, ShardedSafetensorsStore, JoblibStore, GgufStore, OnnxStore, TfliteStore,
    ProtoSchema, DynamicProtoMessage, FlatBufStore, AvroContainerFile,
    MatStore, RdsStore, SstableSnapshotReader,
    StoreInspectionReport, ConvertOptions, ExternalStoreError, StoreSandboxLimits, RoundtripReport,
    StoreCommon, KerasStore, TfSavedModelStore, PmmlStore, CoreMlStore, TreeEnsembleStore, NpyStore,
    OnnxStoreExt, GgufStoreExt, ProtoSchemaExt, AvroContainerFileExt,
    SciStoreKind, StatPackageStore, NetCdfStore, FitsStore, SstableSnapshotReaderExt,
    inspect_store, convert_to_vetra, export_from_vetra,
    inspect_store_async, convert_to_vetra_async, export_from_vetra_async, verify_roundtrip,
    $ExternalStoreFSM, $state_ext_probing, $state_ext_auditing, $state_ext_decoding,
    $state_ext_mapping, $state_ext_converting, $state_ext_ready, $state_ext_rejected
}
```

---

# 7. SUPPLEMENTAL REFERENCE: OWNERSHIP, THREAD-SAFETY, SECURITY INVARIANTS, CROSS-LANGUAGE MAP & TEST/BENCH GUIDANCE (`$std::$file::stores`)

## 7.1 Ownership, Thread-Safety & Complexity

| Type / Class | Ownership & Memory | Thread-Safety | Complexity | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `ShardedSafetensorsStore` | Memory-maps (`mmap`) shard files zero-copy into `$vmem.$tier2_dram` / `$tier1_vram` | `Send + Sync` (read-only tensor views) | Header parse O(tensors); tensor slice O(1) | Validates JSON header size & non-overlapping offsets before mapping |
| `PyTorchArchive` / `JoblibStore` | Opens ZIP/pickle stream inside **non-executing** opcode VM | mutating operations during audit/decode | O(opcodes) | Never invokes Python `eval`, `os.system`, or arbitrary `__reduce__` |
| `GgufStore` / `OnnxStore` / `TfliteStore` | `mmap`-backed tensor/graph reader | `Send + Sync` | O(tensors) | Validates quantization block alignment & external `.onnx_data` bounds |
| `TfSavedModelStore` / `KerasStore` / `NpyStore` | Maps variable/weight files read-only | `Send + Sync` (views) | O(tensors) | `.index` bundle tables are bounds-checked like SST blocks |
| `StatPackageStore` / `NetCdfStore` / `FitsStore` | Streams blocks; metadata owned | mutating operations for reads | O(blocks) | zip-ratio and element-count limits apply |
| `SstableSnapshotReader` / LMDB reader | Read-only mapping, no locks created | `Send + Sync` (immutable) | O(log n) point, O(n) scan | live databases are not opened (no `MANIFEST`/WAL parse) |
| `ProtoSchema` / `AvroContainerFile` | Owns compiled `.proto`/Avro schema | `ProtoSchema` is `Send + Sync`; `AvroContainerFile` reader is mutating operations | O(wire_bytes) | Enforces recursion depth cap (`<= 100`) on nested messages |

## 7.2 Security & Edge-Case Invariants

| Case | Required Behavior |
| :--- | :--- |
| Untrusted `.pt` / `.pkl` with `GLOBAL` / `REDUCE` outside allowlist | Blocked with `ERR_EXT_003` before any object instantiation |
| `.safetensors` integer overflow or overlapping `data_offsets` | Rejected with `ERR_EXT_004` before returning any slice |
| `.onnx` path-traversal in `external_data.location` | Canonicalized inside model directory; escapes rejected |
| `.pb` / `.fbs` cyclic vtable or varint > 64 bits | Rejected with `ERR_EXT_014` |
| Zip entry with absolute path, `..`, or symlink (`.pt`, `.keras`, `.npz`, `.skops`) | `SandboxViolation` (zip-slip), nothing extracted to disk: entries are read in memory/`$vmem` only |
| Zip/gzip/zlib ratio over `max_zip_ratio` | `Corrupted` before inflating further |
| Safetensors header length > 100 000 000 or header not valid UTF-8 JSON | `Corrupted`, no allocation of the declared size |
| Pickle with `STACK_GLOBAL` of `os.system` in a `.joblib`/`.dill`/`.skops` wrapper | `SandboxViolation`; `inspect_store` reports the symbol |
| GGUF with `tensor_count`/`metadata_kv_count` larger than the file could contain | `Corrupted` (counts are checked against `file_size / min_record_size` before iteration) |
| ONNX `external_data.location` absolute, containing `..`, or symlink | `SandboxViolation` |
| Avro array/map block count negative | accepted per spec (negative count + byte size), magnitude checked against `max_collection_elems` |
| `.npy` object array (`dtype('O')`) | `SandboxViolation` unless `allow_pickle` (unavailable in `weights_only`) |
| Protobuf unknown fields / enum values | preserved verbatim, re-emitted on `encode_pb` |
| LMDB/RocksDB page or block pointer outside file / revisited page | `Corrupted` (visited bitmap) |
| Endianness on `.mat` / `.rds` / `.safetensors` | `.safetensors` & `.gguf` are little-endian; `.rds` XDR is big-endian; `.mat` honors `MI` endian indicator |

## 7.3 Cross-Language Equivalence Map

| Format | Vetra (`$std::$file::stores`) | C / C++ | Python | Rust | Java |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Safetensors | `ShardedSafetensorsStore` | `safetensors.h` | `safetensors` | `safetensors` | `safetensors-java` |
| GGUF | `GgufStore` | `llama.cpp` (`gguf_init_from_file`) | `gguf` | `candle-core::quantized::gguf_file` | `llama.cpp` JNI |
| ONNX / TFLite | `OnnxStore`, `TfliteStore` | `onnxruntime`, `tflite` | `onnx` | `ort` / `tract` | `onnxruntime-java` |
| Protobuf / FlatBuffers / Avro | `ProtoSchema`, `FlatBufStore`, `AvroContainerFile` | `protobuf`, `flatbuffers`, `avro-c` | `protobuf`, `fastavro` | `prost`, `flatbuffers`, `apache-avro` | `protobuf-java`, `avro` |
| PyTorch checkpoint | `PyTorchArchive` (non-executing VM) | `libtorch` `torch::load` | `torch.load(weights_only=True)` | `tch`, `candle` (`pth` reader), `burn-import` | DJL `PtModel` |
| Pickle | sandboxed VM, `SafeGlobals` | -- | `pickle`, `fickling`, `picklescan` | `serde-pickle` | `jython`-free: `Unpickler` (Pickle4J) |
| Keras/TF | `KerasStore`, `TfSavedModelStore` | `libtensorflow` | `keras.saving`, `tf.saved_model` | `tensorflow` crate | `tensorflow-java` |
| Thrift/Ion/CBOR/MsgPack/BSON | `$std:$file:stores::schema` | `libthrift`, `ion-c`, `tinycbor`, `msgpack-c`, `libbson` | `thrift`, `amazon.ion`, `cbor2`, `msgpack`, `bson` | `thrift`, `ion-rs`, `ciborium`, `rmp`, `bson` | `libthrift`, `ion-java`, `jackson-dataformat-cbor`, `msgpack-java` |
| NetCDF/FITS/Stata/SPSS/SAS | `NetCdfStore`, `FitsStore`, `StatPackageStore` | `netcdf-c`, `cfitsio`, `readstat` | `netCDF4`, `astropy.io.fits`, `pyreadstat`, `pandas.read_stata` | `netcdf`, `fitsio` | `netcdf-java`, `nom.tam.fits` |
| SST/LMDB | `SstableSnapshotReader` | `rocksdb::SstFileReader`, `liblmdb` | `rocksdict`, `lmdb` | `rocksdb` (`SstFileReader`), `heed` | `rocksdbjni`, `lmdbjava` |

## 7.4 Test & Benchmark Guidance

```vetra
$test: "pickle_sandbox_blocks_reduce_exploit" {
    $var: StoreInspectionReport rep <- $std:$file:stores::inspect_store("testdata/malicious_reduce.pt")?;
    assert_false(rep.safety_audit_passed);
}

$bench: "safetensors_mmap_zero_copy_open" {
    $var: ShardedSafetensorsStore s <- ShardedSafetensorsStore::open("testdata/model.safetensors")?;
    assert_true(s.tensor_count() > 0usize);
}
```

```vetra
$test: "gguf_tensor_size_matches_block_geometry" {
    $var: GgufStore g <- GgufStore::open_mmap("testdata/tiny-q4_0.gguf", $vmem.$tier2_dram)?;
    for (t in g.tensors()) {
        $if (t.quant_kind == "Q4_0") {
            # 32 elements per 18-byte block
            $var: uint64 elems <- t.shape.iter().product();
            assert_eq(t.byte_len, ((elems + 31u) / 32u) * 18u);
        }
    }
}

$test: "zip_slip_and_ratio_guards" {
    assert_eq(PyTorchArchive::open("testdata/zipslip.pt").err().kind, ExternalStoreError::SandboxViolation);
    assert_eq(NpyStore::open("testdata/bomb.npz").err().kind, ExternalStoreError::Corrupted);
}

$test: "avro_roundtrip_all_codecs" {
    for (codec in ["null", "deflate", "snappy", "zstandard"]) {
        $var: str schema <- "{\"type\":\"record\",\"name\":\"R\",\"fields\":[{\"name\":\"a\",\"type\":\"long\"}]}";
        AvroContainerFile::write("/tmp/t.avro", schema, &[{ "a": 1I64 }, { "a": -2I64 }], codec)?;
        assert_eq(AvroContainerFile::open("/tmp/t.avro")?.iter_records().len(), 2usize);
    }
}

$bench: "pickle_scan_1gib_checkpoint_header_only"(iterations: 20, warmup: 2) {
    $measure: [ "ms", "alloc_bytes" ];
    black_box($await inspect_store_async("testdata/1gib.pt")?);        # must stay O(header), never O(tensor bytes)
}
```

## 7.5 Migration table (C / C++ / Java / Python / Rust -> Vetra)

| Source | Vetra |
| :-- | :-- |
| Python `torch.load(path, weights_only=True)` | `PyTorchArchive::open` + `read_tensor_vmem` |
| Python `safetensors.safe_open(path, "pt")` | `ShardedSafetensorsStore::open` + `mmap_to_vmem` |
| Python `joblib.load` / `pickle.load` (untrusted) | `JoblibStore::open` / `inspect_store` (never `load`) |
| Python `gguf.GGUFReader` / llama.cpp `gguf_init_from_file` | `GgufStore::open_mmap` |
| Python `onnx.load` / `onnx.external_data_helper` | `OnnxStore::open` |
| Python `tf.lite.Interpreter` model parse | `TfliteStore::open_checked` |
| Python `scipy.io.loadmat` / `h5py` (v7.3) | `MatStore::open` |
| Python `pyreadr.read_r` / R `readRDS` | `RdsStore::open` |
| Python `fastavro.reader` / Java `DataFileReader` | `AvroContainerFile::iter_records_stream` |
| Python `google.protobuf.descriptor_pool` + `json_format` | `ProtoSchema` + `ProtoSchemaExt::to_json` |
| Python `flatbuffers` Verifier / C++ `flatbuffers::Verifier` | `FlatBufStore::open_checked` |
| Python `capnp.load` | `$std:$file:stores::schema` Cap'n Proto reader |
| Rust `safetensors::SafeTensors::deserialize` | `ShardedSafetensorsStore` |
| Rust `candle_core::quantized::gguf_file::Content::read` | `GgufStore` |
| Java `ai.onnxruntime.OrtSession` model parse | `OnnxStore::open` (parse only; execution is `$std::onnx`) |
| C `rocksdb_sstfilereader_*` | `SstableSnapshotReader::open_readonly` |

## 7.6 Not provided

| Upstream | Reason |
| :-- | :-- |
| `pickle.load`, `dill.load`, `cloudpickle`, `torch.load(weights_only=False)`, `joblib.load` of arbitrary estimators | arbitrary code execution; replaced by the non-executing VM and closed registries (inspect-only for code-bearing pickles) |
| Writing `.pkl`/`.joblib`/`.dill`/`.pyc` | would emit executable pickles/marshal; only the weights-only `.pt` writer and `.vobj`/`.vmar` (native) are offered |
| TensorRT/OpenVINO compiled engines, Core ML `.mlmodelc`, TorchServe `.mar`, MLflow flavors | vendor/hardware-specific or code-bearing; detection and metadata only |
| ONNX/TF *execution* | store readers only; execution belongs to `$std::onnx` / the tensor engine |
| `h5py` object-reference arbitrary callbacks, HDF5 filters implemented as plugins | HDF5 reading is delegated and plugin-free (`$std:$file:binaryfmt`) |
| SAS7BDAT/SPSS writers, MATLAB writers (`savemat`) | read-only legacy ingestion; use native or Parquet export |
| RocksDB `MANIFEST`/WAL/`CURRENT`, live LMDB environments | opening live databases is the database engine's job (`database-engine.md`), not a file-format reader |

- **See also `.vgr`**: the Vetra graph and tree store [`std-graphs-vgr-format.md`](../graphs/std-graphs-vgr-format.md) is a binary format listed with the store formats of `std-data-structures-library.md` Section 5.1.


## Additional source libraries: cloud storage sdk (add-only mapping rows)

Libraries of the same function that were not yet named in this document. Each maps to the existing public names of this module family; no new module is created.

| Source library | What it does | Vetra equivalent |
| :--- | :--- | :--- |
| `azure-sdk-for-go` | Azure client modules for Go | object_store (blob parts) plus the http client; service management out of scope |

## Value container mapping

Storage format: the unified value container (docs/conventions/unified-value-container-format.md section 15), never used for in-memory values. Tier one `es_to_container` / `es_from_container` wraps the image unchanged and checks its sha256 on decode (ERR_VALUE_CONTAINER_INVALID_VALUE on mismatch).

| Stored | Domain and subtype |
| :--- | :--- |
| Whole image bytes (unchanged) | byte run, domain scalar subtype byte |
| Image content hash | address, content hash (sha256 and length) |
| Schema name "external_store_image", version one, kind "external_model_image" | text, uint |

Remaining: tensor and header adapters (tier two) for pickle, safetensors and similar images.
