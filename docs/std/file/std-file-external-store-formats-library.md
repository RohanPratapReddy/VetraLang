# EXTERNAL & POLYGLOT STORE FORMATS STANDARD LIBRARY ($std:$file:stores)

- **NOTE**: This specification defines **`std-file-stores`** (`$std:$file:stores` / `$std:$file:stores::ml` / `$std:$file:stores::schema` / `$std:$file:stores::sci` / `$std:$file:stores::convert`, registered in `$default` scope), Vetra's complete, sandboxed, memory-safe, `$vmem`-accelerated reader, inspector, validator, and bidirectional converter for industry-standard external store formats:
  1. **ML/DL & Tensor Stores (`$std:$file:stores::ml`)**: `.pt` / `.pth` / `.ptl` / `pytorch_model.bin`, `.safetensors` (single + sharded `model.safetensors.index.json`), `.joblib`, `.pkl` / `.pickle` / `.dill` / `.pyc`, `.gguf`, `.onnx` (+ `.onnx_data`), `.keras` / `.h5` / `saved_model.pb` / `.tflite`, `.pmml`, `.mlmodel`.
  2. **Schema & Cross-Language Object Stores (`$std:$file:stores::schema`)**: `.proto` / `.pb` / `.pbtxt` (`FileDescriptorSet`), `.fbs` / `.bfbs` (FlatBuffers), `.capnp` (Cap'n Proto), `.avro` / `.avsc` (Apache Avro), `.thrift`, `.ion`, `.bson` / `.cbor` / `.msgpack`.
  3. **Scientific & Legacy Stores (`$std:$file:stores::sci`)**: `.mat` (MATLAB v5/v7/v7.3), `.rds` / `.rdata` (R XDR), `.npy` / `.npz` (delegating to [`$std:$file:binaryfmt`](std-file-sqlite-hdf5-binary-library.md)), `.mdb` / `.sst` (LMDB/RocksDB snapshot readers).
- **NOTE**: For Vetra's native ML/DL, pipeline (`$pl`/`$ppl`/`$flowchart`), graph/tree, and `$stmac` formats (`.vts`, `.vtm`, `.vml`, `.vtg`, `.vckpt`, `.vtd`, `.vpl`, `.vgr`/`.vtr`, `.vsm`), see [`std-model-format-and-serialization-library.md`](../ml-dl/std-model-format-and-serialization-library.md) (`$std::model`). For Vetra's native general object serialization (`.vobj`), code marshaling (`.vmar`), and zero-copy arenas (`.vzbuf`), see [`std-serialization-and-marshal-library.md`](../core/std-serialization-and-marshal-library.md) (`$std::serialize` / `$std::marshal`). For inline polyglot `.vtra` execution and cross-language store bridging, see [`translational-engine.md`](../../engines/translational-engine.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`E0801`–`E0810`, `ERR_MOD_501`). Every `$stmac` state MUST strictly be declared as an individual `$struct: $state_*` (`E4001`).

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
}
```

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
- **`.gguf`**: Validates `"GGUF"` magic (`v1..v3`), `tensor_count`, `metadata_kv_count`, typed KV metadata (`tokenizer.ggml.*`, RoPE, context length), quantized tensor descriptors (`F16`, `BF16`, `Q4_0`, `Q4_K_M`, `Q5_K_M`, `Q6_K`, `Q8_0`, `IQ4_XS` — see [`$std::quant::gguf`](../ml-dl/std-quantization-compression-library.md)), and alignment-padded tensor slabs for direct `$vmem` `mmap`.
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
    $method: "tensor_names"(&self) -> Vec[string];
    $method: "read_tensor_vmem"(mut &self, str name, uint8 vmem_tier <- $vmem.$tier1_vram) -> Result[$vmem_handle, ExternalStoreError];
    $method: "to_vts"(mut &self, str out_vts_path, float32 shard_max_gb <- 4.0f) -> Result[void, ExternalStoreError];
}

$cls: ($name <- "ShardedSafetensorsStore") {
    $static $method: "open"(str path_or_index_json, const &StoreSandboxPolicy policy <- StoreSandboxPolicy{}) -> Result[ShardedSafetensorsStore, ExternalStoreError];
    $method: "metadata"(&self) -> &Map[string, string];
    $method: "tensors"(&self) -> Vec[ExternalTensorDesc];
    $method: "mmap_to_vmem"(mut &self, str tensor_name, uint8 vmem_tier <- $vmem.$tier1_vram) -> Result[$vmem_handle, ExternalStoreError];
    $static $method: "write_sharded"(str out_dir, const &Map[string, $vmem_handle] weights, float32 shard_max_gb <- 4.0f) -> Result[void, ExternalStoreError];
}

$cls: ($name <- "JoblibStore") {
    $static $method: "open"(str path, const &StoreSandboxPolicy policy <- StoreSandboxPolicy{}) -> Result[JoblibStore, ExternalStoreError];
    $method: "estimator_fqn"(&self) -> string;
    $method: "to_vml"(mut &self, str out_vml_path) -> Result[void, ExternalStoreError];
}

$cls: ($name <- "GgufStore") {
    $static $method: "open_mmap"(str path, uint8 vmem_tier <- $vmem.$tier2_dram) -> Result[GgufStore, ExternalStoreError];
    $method: "kv_metadata"(&self) -> &Map[string, Any];
    $method: "tensors"(&self) -> Vec[ExternalTensorDesc];
    $method: "to_vts"(mut &self, str out_vts_path) -> Result[void, ExternalStoreError];
}

$cls: ($name <- "OnnxStore") {
    $static $method: "open"(str path, Option[str] external_data_dir <- None) -> Result[OnnxStore, ExternalStoreError];
    $method: "opset_version"(&self) -> uint32;
    $method: "to_vtg"(mut &self, str out_vtg_path) -> Result[void, ExternalStoreError];
}

$cls: ($name <- "TfliteStore") {
    $static $method: "open_checked"(str path) -> Result[TfliteStore, ExternalStoreError];
    $method: "subgraph_count"(&self) -> uint32;
    $method: "to_vtg"(mut &self, str out_vtg_path) -> Result[void, ExternalStoreError];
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
    $method: "decode_pb"(&self, str message_name, const &[uint8] raw_pb) -> Result[DynamicProtoMessage, ExternalStoreError];
    $method: "decode_pbtxt"(&self, str message_name, str pbtxt) -> Result[DynamicProtoMessage, ExternalStoreError];
    $method: "encode_pb"(&self, const &DynamicProtoMessage msg) -> Result[Vec[uint8], ExternalStoreError];
}

$cls: ($name <- "FlatBufStore") {
    $static $method: "open_checked"(str bin_path, Option[str] bfbs_schema_path <- None) -> Result[FlatBufStore, ExternalStoreError];
    $method: "to_vzbuf"(mut &self, str out_vzbuf_path) -> Result[void, ExternalStoreError];
}

$cls: ($name <- "AvroContainerFile") {
    $static $method: "open"(str path) -> Result[AvroContainerFile, ExternalStoreError];
    $method: "schema_json"(&self) -> str;
    $method: "iter_records"(mut &self) -> Vec[Map[string, Any]];
    $static $method: "write"(str path, str schema_json, const &[Map[string, Any]] records, str codec <- "zstd") -> Result[void, ExternalStoreError];
}
```

---

# 4. SCIENTIFIC & LEGACY STORES (`$std:$file:stores::sci`)

- **MATLAB `.mat`**: `MatStore::open(path)` supports Level 5/7 zlib-compressed variables (`miMATRIX`, `mxDOUBLE_CLASS`, sparse matrices, structs/cells) and v7.3 HDF5 delegation via [`$std:$file:binaryfmt::hdf5`](std-file-sqlite-hdf5-binary-library.md).
- **R `.rds` / `.rdata`**: `RdsStore::open(path)` parses gzip/bzip2/xz-wrapped R XDR streams (`RDX2`/`RDX3`) into Vetra `DataFrame` / `Map` / `NDArray`.
- **LMDB & RocksDB Snapshots (`.mdb`, `.sst`)**: `SstableSnapshotReader::open_readonly(path)` inspects key-value blocks and Bloom filters without mutating database state.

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
}

$fn: inspect_store(str path) -> Result[StoreInspectionReport, ExternalStoreError];
$fn: convert_to_vetra(str src_path, str dst_path, const &ConvertOptions opts <- ConvertOptions{}) -> Result[void, ExternalStoreError];
$fn: export_from_vetra(str vetra_path, str dst_path, ExternalStoreFormat target_fmt) -> Result[void, ExternalStoreError];
```

```vetra
$struct: $state_ext_probing     { $var: path: string; $var: magic_hex: string; }
$struct: $state_ext_auditing    { $var: format_name: string; $var: weights_only: bool; }
$struct: $state_ext_decoding    { $var: items_parsed: uint64; $var: bytes_read: uint64; }
$struct: $state_ext_mapping     { $var: vmem_tier: uint8; $var: zero_copy: bool; }
$struct: $state_ext_converting  { $var: target_vetra_ext: string; }
$struct: $state_ext_ready       { $var: sha256_hex: string; }
$struct: $state_ext_rejected    { $var: err_code: string; $var: unsafe_symbol: string; }

$stmac: $ExternalStoreFSM {
    $states: [
        $state_ext_probing, $state_ext_auditing, $state_ext_decoding,
        $state_ext_mapping, $state_ext_converting, $state_ext_ready, $state_ext_rejected
    ];
    $initial: $state_ext_probing;
    $transitions: [
        $state_ext_probing -> $state_ext_auditing,
        $state_ext_auditing -> $state_ext_decoding,
        $state_ext_auditing -> $state_ext_rejected,
        $state_ext_decoding -> $state_ext_mapping,
        $state_ext_mapping -> $state_ext_converting,
        $state_ext_mapping -> $state_ext_ready,
        $state_ext_converting -> $state_ext_ready,
        $state_ext_decoding -> $state_ext_rejected
    ];
}
```

```vetra
$import: { $std:$file:stores; $std:$file:stores::ml; $std:$file:stores::schema; $std:$file:stores::convert; }

$fn: main() -> void {
    # 1. Inspect an untrusted external .pt checkpoint without executing code
    $var: report = $std:$file:stores::inspect_store("downloads/llama_adapter.pt")?;
    if !report.safety_audit_passed { return; }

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

# 6. ERROR CODES (`ERR_EXT_001`–`ERR_EXT_024`)

| Error Code | Condition |
| :--- | :--- |
| `ERR_EXT_001` | Unrecognized external store magic bytes or unsupported format version |
| `ERR_EXT_002` | Truncated or corrupted container (`ZIP`/`HDF5`/`Protobuf`/`FlatBuffers`/`Avro`) |
| `ERR_EXT_003` | Security sandbox violation: blocked pickle `GLOBAL`/`REDUCE`/`EVAL` opcode in `.pt`/`.pkl`/`.dill` |
| `ERR_EXT_004` | `.safetensors` header integer overflow, overlapping `data_offsets`, or out-of-bounds slice |
| `ERR_EXT_005` | `.joblib` unregistered estimator class rejected by `$std::ml` closed allowlist |
| `ERR_EXT_007` | `.gguf` unsupported quantization block or invalid alignment padding |
| `ERR_EXT_009` | `.onnx` missing external `.onnx_data` weight file or unsupported opset operator |
| `ERR_EXT_011` | `.keras` / `SavedModel` / `.tflite` missing graph buffer or malformed `TFL3` table |
| `ERR_EXT_014` | `.pb` / `.fbs` / `.capnp` out-of-bounds wire length, invalid UTF-8, or cyclic vtable offset |
| `ERR_EXT_017` | `.avro` sync marker mismatch or unsupported block compression codec |
| `ERR_EXT_020` | `.mat` / `.rds` unsupported MATLAB/R object type or corrupted XDR stream |
| `ERR_EXT_024` | `convert_to_vetra` / `export_from_vetra` incompatible source-to-target schema mapping |

```vetra
$export: {
    ExternalStoreFormat, StoreSandboxPolicy, ExternalTensorDesc,
    PyTorchArchive, ShardedSafetensorsStore, JoblibStore, GgufStore, OnnxStore, TfliteStore,
    ProtoSchema, DynamicProtoMessage, FlatBufStore, AvroContainerFile,
    MatStore, RdsStore, SstableSnapshotReader,
    StoreInspectionReport, ConvertOptions,
    inspect_store, convert_to_vetra, export_from_vetra,
    $ExternalStoreFSM, $state_ext_probing, $state_ext_auditing, $state_ext_decoding,
    $state_ext_mapping, $state_ext_converting, $state_ext_ready, $state_ext_rejected
}
```

---

# 7. SUPPLEMENTAL REFERENCE: OWNERSHIP, THREAD-SAFETY, SECURITY INVARIANTS, CROSS-LANGUAGE MAP & TEST/BENCH GUIDANCE (`$std::$file::stores`)

## 1. Ownership, Thread-Safety & Complexity

| Type / Class | Ownership & Memory | Thread-Safety | Complexity | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `ShardedSafetensorsStore` | Memory-maps (`mmap`) shard files zero-copy into `$vmem.$tier2_dram` / `$tier1_vram` | `Send + Sync` (read-only tensor views) | Header parse O(tensors); tensor slice O(1) | Validates JSON header size & non-overlapping offsets before mapping |
| `PyTorchArchive` / `JoblibStore` | Opens ZIP/pickle stream inside **non-executing** opcode VM | `&mut self` during audit/decode | O(opcodes) | Never invokes Python `eval`, `os.system`, or arbitrary `__reduce__` |
| `GgufStore` / `OnnxStore` / `TfliteStore` | `mmap`-backed tensor/graph reader | `Send + Sync` | O(tensors) | Validates quantization block alignment & external `.onnx_data` bounds |
| `ProtoSchema` / `AvroContainerFile` | Owns compiled `.proto`/Avro schema | `ProtoSchema` is `Send + Sync`; `AvroContainerFile` reader is `&mut self` | O(wire_bytes) | Enforces recursion depth cap (`<= 100`) on nested messages |

## 2. Security & Edge-Case Invariants

| Case | Required Behavior |
| :--- | :--- |
| Untrusted `.pt` / `.pkl` with `GLOBAL` / `REDUCE` outside allowlist | Blocked with `ERR_EXT_003` before any object instantiation |
| `.safetensors` integer overflow or overlapping `data_offsets` | Rejected with `ERR_EXT_004` before returning any slice |
| `.onnx` path-traversal in `external_data.location` | Canonicalized inside model directory; escapes rejected |
| `.pb` / `.fbs` cyclic vtable or varint > 64 bits | Rejected with `ERR_EXT_014` |
| Endianness on `.mat` / `.rds` / `.safetensors` | `.safetensors` & `.gguf` are little-endian; `.rds` XDR is big-endian; `.mat` honors `MI` endian indicator |

## 3. Cross-Language Equivalence Map

| Format | Vetra (`$std::$file::stores`) | C / C++ | Python | Rust | Java |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Safetensors | `ShardedSafetensorsStore` | `safetensors.h` | `safetensors` | `safetensors` | `safetensors-java` |
| GGUF | `GgufStore` | `llama.cpp` (`gguf_init_from_file`) | `gguf` | `candle-core::quantized::gguf_file` | `llama.cpp` JNI |
| ONNX / TFLite | `OnnxStore`, `TfliteStore` | `onnxruntime`, `tflite` | `onnx` | `ort` / `tract` | `onnxruntime-java` |
| Protobuf / FlatBuffers / Avro | `ProtoSchema`, `FlatBufStore`, `AvroContainerFile` | `protobuf`, `flatbuffers`, `avro-c` | `protobuf`, `fastavro` | `prost`, `flatbuffers`, `apache-avro` | `protobuf-java`, `avro` |

## 4. Test & Benchmark Guidance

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

