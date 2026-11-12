# VETRA OBJECT SERIALIZATION, ZERO-COPY ARENA & CODE MARSHAL LIBRARY ($std::serialize / $std::marshal)

- **NOTE**: This specification defines **`std-serialize`** (`$std::serialize` / `$std::marshal` / `$std::serialize::wire` / `$std::serialize::zerocopy` / `$std::serialize::bridge`, registered in `$default` scope), Vetra's native, memory-safe, zero-arbitrary-code-execution, `$vmem`-backed standard library for:
  1. **General Object Graph Serialization (`.vobj`)**: Arbitrary Vetra primitives, `$struct`, `$cls`, `$enum`, generics, tuples, collections (`Vec`, `Map`, `Set`, `Deque`), `$buf` / `$reg`, shared DAGs, and cyclic graphs via topological `ObjectId` reference tables.
  2. **Deterministic Code, AST, VIR & Constant-Pool Marshaling (`.vmar`)**: Compiled `$fn` / `$method` / `$routine` bytecode, constant pools, debug line maps, and module metadata — Vetra's native counterpart to Python's `marshal` / `.pyc`, used by `vetrac`, [`interpreter-engine.md`](../../engines/interpreter-engine.md), and `vetra cache`.
  3. **Zero-Copy Relocatable `$vmem` Arenas (`.vzbuf`)**: 64-byte / 4 KiB page-aligned pointer-free arenas (`RelPtr[T]`, `RelSlice[T]`) mmap-able directly into `$vmem` `$tier2_dram` / `$tier3_cxl` / `$tier1_vram` with $O(1)$ field access and zero deserialization parsing.
  4. **Polyglot Wire Codecs & Bridges**: Decoupled `Serializer` / `Deserializer` visitor traits driving **Vetra Binary Wire (`VBW`)**, **CBOR** (RFC 8949), **MessagePack**, **BSON**, **Protobuf**, **FlatBuffers**, plus delegation to [`$std:$file::json`](../file/std-file-json-jsonl-library.md), [`$std:$file::config`](../file/std-file-yaml-toml-ini-library.md), [`$std:$file::markup`](../file/std-file-xml-html-library.md), and sandboxed legacy Python `.pkl` / `marshal` migration via [`$std:$file:binaryfmt::codec`](../file/std-file-sqlite-hdf5-binary-library.md).
- **NOTE**: For ML/DL model weights, `$pl`/`$ppl`/`$flowchart` pipelines, `$graph`/`$trees`, and `$stmac` persistence (`.vts`, `.vtm`, `.vml`, `.vtg`, `.vckpt`, `.vtd`, `.vpl`, `.vgr`/`.vtr`, `.vsm`), see [`std-model-format-and-serialization-library.md`](../ml-dl/std-model-format-and-serialization-library.md) (`$std::model`). For external store formats (`.pt`, `.pkl`, `.proto`/`.pb`, `.safetensors`, `.joblib`, `.gguf`, `.onnx`, `.keras`/`.tflite`, `.fbs`, `.capnp`, `.avro`, `.mat`, `.rds`), see [`std-file-external-store-formats-library.md`](../file/std-file-external-store-formats-library.md) (`$std:$file:stores`). For inline polyglot `.vtra` blocks bridging `.vobj`/`.vmar`/`.vzbuf` across languages, see [`translational-engine.md`](../../engines/translational-engine.md).
- **NOTE**: Unlike Python `pickle` / `dill` / `cloudpickle`, **all Vetra native formats strictly forbid arbitrary bytecode/opcode execution on `deserialize()` / `load()`**. Type instantiation is restricted to compile-time monomorphized types or an explicitly allowlisted closed `TypeRegistry`.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`E0801`–`E0810`, `ERR_MOD_501`). Every `$stmac` state MUST strictly be declared as an individual `$struct: $state_*` (`E4001`).

---

# 1. UNIVERSAL 64-BYTE CONTAINER HEADER & SECURITY MODEL

Every `.vobj`, `.vmar`, and `.vzbuf` artifact begins at byte `0x00` with a fixed, little-endian, 64-byte cache-line-aligned `VetraSerializeHeader` (wire-compatible with [`VetraArtifactHeader`](../ml-dl/std-model-format-and-serialization-library.md)):

| Offset | Size | Field | Type | Description |
| :--- | :-: | :--- | :--- | :--- |
| `0x00` | `8 B` | `magic` | `uint8[8]` | `"VTRA_OBJ"` (`.vobj`), `"VTRA_MAR"` (`.vmar`), `"VTRA_ZBF"` (`.vzbuf`) |
| `0x08` | `2 B` | `format_ver` | `uint16` | Major/minor wire format version (`0x0100` = v1.0) |
| `0x0A` | `2 B` | `flags` | `uint16` | Bits `[1:0]` Compress (`0=None, 1=LZ4, 2=Zstd, 3=Hyper4`); `[3:2]` AEAD (`0=None, 1=AES256GCM, 2=XChaCha20`); `[5:4]` ECC (`0=CRC32C, 1=SECDED+CRC32C`); `[6]` Canonical; `[7]` HasCycleTable |
| `0x0C` | `4 B` | `header_crc32c` | `uint32` | CRC32C of bytes `0x00..0x0B` + `0x10..0x3F` |
| `0x10` | `8 B` | `metadata_offset` | `uint64` | 64-byte aligned byte offset of typed binary metadata section |
| `0x18` | `8 B` | `metadata_len` | `uint64` | Byte length of metadata section |
| `0x20` | `8 B` | `payload_offset` | `uint64` | **4 KiB (4096 B) page-aligned** offset of primary payload for zero-copy `mmap` |
| `0x28` | `8 B` | `payload_len` | `uint64` | Byte length of payload (compressed/encrypted if flagged) |
| `0x30` | `16 B` | `payload_sha256_prefix` | `uint8[16]` | First 128 bits of payload SHA-256 (full 32-byte SHA-256 + optional 16-byte AEAD tag in 48-byte footer trailer) |

---

# 2. EXHAUSTIVE PER-FORMAT DATA STORAGE & METADATA SPECIFICATIONS

## 2.1 `.vobj` — Vetra Object Graph Archive (Equivalent to `.pkl` / `dill` / `bincode`)
- **Purpose**: Safe, schema-validated, cyclic/DAG-aware binary serialization for arbitrary Vetra objects (`$struct`, `$cls`, `$enum`, generics, collections, `$buf`, `$reg`).
- **Metadata Section (`VobjMetadata`)**:
  - `root_type_fqn` (`string`), `schema_fingerprint_u64` (`uint64`), `object_count` (`uint64`), `ref_table_count` (`uint64`), `cycle_policy` (`uint8`: `0=ErrorOnCycle, 1=PreserveRef, 2=MaxDepth`), `type_registry_mode` (`uint8`: `0=StrictCompileTime, 1=AllowlistedRegistry`), `canonical_deterministic` (`bool`), `schema_evolution_mode` (`uint8`: `0=Strict, 1=ForwardCompatibleSkipUnknown`), `vmem_tier_hint` (`uint8`).
- **Data Storage (Chunked Binary Sections)**:
  - `[SEC_TYPE_TABLE]`: Closed type descriptor table (`type_id: uint32`, `fqn`, `schema_ver: uint32`, field list `(field_id: uint16, name, wire_tag, flags, default_offset)`). Unregistered types fail immediately with `ERR_SER_007`.
  - `[SEC_STRING_INTERN]`: Deduplicated UTF-8 string pool (`ULEB128` length + UTF-8 bytes, optional Zstd dictionary compression).
  - `[SEC_OBJECT_NODES]`: Topological/BFS encoded object records (`ObjectId: uint64`, `type_id: uint32`, ZigZag/ULEB128 scalar fields, `$ref(ObjectId)` back-edges for shared references and cyclic pointers).
  - `[SEC_RAW_BUFFERS]`: 64-byte aligned `$buf` / `Bytes` / `Arr[T:N]` / `$reg` raw binary slices enabling zero-copy slice borrowing on `mmap_vobj()`.

## 2.2 `.vmar` — Vetra Marshal Code & Constant Stream (Equivalent to Python `marshal` / `.pyc`)
- **Purpose**: Deterministic binary marshaling of compiled `$fn` / `$method` / `$routine` code objects, VIR/AST nodes, immutable constant pools, and debug line tables for `vetrac`, `interpreter-engine`, and `vetra cache`.
- **Metadata Section (`VmarMetadata`)**:
  - `vetra_abi_ver` (`uint32`), `target_arch` (`string`: `"VIR_SSA"` | `"x86_64"` | `"aarch64"` | `"wasm32"`), `module_fqn` (`string`), `source_sha256` (`uint8[32]`), `code_object_count` (`uint32`), `const_pool_count` (`uint32`), `deterministic_strip` (`bool`), `has_debug_lines` (`bool`).
- **Data Storage (Chunked Binary Sections)**:
  - `[SEC_CONST_POOL]`: Immutable primitive constants, interned symbols, tuples, frozen sets, `$enum` discriminants, and `$static` literal slabs.
  - `[SEC_CODE_OBJECTS]`: Fixed-layout `MarCodeObject` descriptors (`fn_name`, `arg_count`, `kwonly_count`, `local_slots`, `max_stack_depth`, `vmem_tier_req`, `bytecode_rel_offset`, `bytecode_len`, `exception_table_offset`).
  - `[SEC_BYTECODE]`: Verified Vetra SSA / register bytecode stream; bounds-checked and stack-effect verified on `unmarshal` (`ERR_SER_015` on malformed opcodes).
  - `[SEC_DEBUG_MAP]`: Compact LEB128 PC-to-(file, line, col) table & local slot names (omitted when `deterministic_strip == true` for reproducible builds).

## 2.3 `.vzbuf` — Vetra Zero-Copy `$vmem` Arena Buffer (Equivalent to Cap'n Proto / FlatBuffers / `rkyv`)
- **Purpose**: Pointer-free, relocatable `$vmem` memory arena allowing $O(1)$ field reads directly from `mmap`'d storage, `$tier2_dram`, `$tier3_cxl`, or `$tier1_vram` without deserialization allocations.
- **Metadata Section (`VzbufMetadata`)**:
  - `root_struct_fqn` (`string`), `arena_align` (`uint32`: `64` or `4096`), `vmem_tier_hint` (`uint8`), `root_rel_offset` (`uint64`), `schema_hash_u64` (`uint64`), `arena_bytes` (`uint64`).
- **Data Storage Layout**:
  - Single contiguous, little-endian relocatable slab starting at `payload_offset` (4 KiB aligned). All nested structs, strings, `Vec`, and `Map` values are stored as self-relative `RelPtr[T]` (`int64` byte delta from pointer slot) and `RelSlice[T]` (`offset + len`).

---

# 3. TRAITS, DERIVE MACROS & FIELD ATTRIBUTES (`$std::serialize`)

```vetra
$enum: WireKind : uint8 {
    Vobj = 0, Vmar = 1, Vzbuf = 2, Vbw = 3,
    Cbor = 4, MsgPack = 5, Bson = 6, Protobuf = 7, FlatBuf = 8, Json = 9
}

$enum: CyclePolicy : uint8 { ErrorOnCycle = 0, PreserveRef = 1, MaxDepth = 2 }
$enum: SchemaEvolutionMode : uint8 { Strict = 0, ForwardCompatibleSkipUnknown = 1 }

$struct: SerializeOptions {
    $var: compress: string <- "zstd";            # "none" | "lz4" | "zstd" | "hyper4"
    $var: aead_alg: string <- "none";            # "none" | "aes256gcm" | "xchacha20"
    $var: ecc_secded: bool <- false;
    $var: canonical: bool <- false;              # Deterministic sorted keys & stripped nondeterminism
    $var: cycle_policy: CyclePolicy <- CyclePolicy::PreserveRef;
    $var: max_depth: uint32 <- 256u;
    $var: evolution: SchemaEvolutionMode <- SchemaEvolutionMode::ForwardCompatibleSkipUnknown;
    $var: vmem_tier: uint8 <- $vmem.$tier2_dram;
}

# Core decoupled traits (data model <-> format backend)
$trait: Serialize {
    $method: "serialize"[S: Serializer](&self, mut &S ser) -> Result[void, SerializeError];
}

$trait: Deserialize {
    $static $method: "deserialize"[D: Deserializer](mut &D de) -> Result[Self, SerializeError];
}

$trait: Marshal {
    $method: "marshal_bytes"(&self, bool deterministic <- true) -> Result[Vec[uint8], SerializeError];
    $static $method: "unmarshal_bytes"(const &[uint8] raw) -> Result[Self, SerializeError];
}

$trait: ZeroCopyView {
    $static $method: "validate_arena"(const &[uint8] slab, uint64 root_off) -> Result[void, SerializeError];
    $static $method: "view_at"(const &$vmem_slice slab, uint64 root_off) -> Result[&Self, SerializeError];
}

$trait: Serializer {
    $method: "write_bool"(mut &self, bool v) -> Result[void, SerializeError];
    $method: "write_i64"(mut &self, int64 v) -> Result[void, SerializeError];
    $method: "write_u64"(mut &self, uint64 v) -> Result[void, SerializeError];
    $method: "write_f64"(mut &self, float64 v) -> Result[void, SerializeError];
    $method: "write_str"(mut &self, str v) -> Result[void, SerializeError];
    $method: "write_bytes"(mut &self, const &[uint8] v) -> Result[void, SerializeError];
    $method: "begin_struct"(mut &self, str name, uint32 field_count) -> Result[void, SerializeError];
    $method: "write_field"[T: Serialize](mut &self, uint16 id, str name, const &T val) -> Result[void, SerializeError];
    $method: "end_struct"(mut &self) -> Result[void, SerializeError];
}

$trait: Deserializer {
    $method: "read_bool"(mut &self) -> Result[bool, SerializeError];
    $method: "read_i64"(mut &self) -> Result[int64, SerializeError];
    $method: "read_u64"(mut &self) -> Result[uint64, SerializeError];
    $method: "read_f64"(mut &self) -> Result[float64, SerializeError];
    $method: "read_str"(mut &self) -> Result[string, SerializeError];
    $method: "read_bytes"(mut &self) -> Result[Vec[uint8], SerializeError];
    $method: "read_struct"[T: Deserialize](mut &self, str expected_name) -> Result[T, SerializeError];
}
```

### Compile-Time Derive & Field Decorators (`$@derive`, `$@ser`)
- `$@derive(Serialize, Deserialize)` generates zero-overhead static `Serializer`/`Deserializer` implementations at `$comptime`.
- `$@derive(ZeroCopyView)` validates `#[repr(C)]` / 64-byte alignment and synthesizes relocatable `RelPtr[T]` / `RelSlice[T]` accessors for `.vzbuf`.
- Field decorators: `$@ser(id: 1, rename: "user_id")`, `$@ser(skip)`, `$@ser(skip_if: "is_empty")`, `$@ser(default)`, `$@ser(flatten)`, `$@ser(since: "1.2")`, `$@ser(deprecated)`, `$@ser(redact)` (zeroizes/omits secrets on wire), `$@ser(align: 64)`.

---

# 4. OBJECT GRAPH IDENTITY, POLYMORPHISM & CODE MARSHAL (`$std::marshal`)

```vetra
# Closed TypeRegistry for safe polymorphic $trait / $cls deserialization (never arbitrary code exec)
$cls: ($name <- "TypeRegistry") {
    $static $method: "new"() -> TypeRegistry;
    $method: "register"[T: Serialize + Deserialize](mut &self, str type_fqn) -> void;
    $method: "is_registered"(&self, str type_fqn) -> bool;
    $method: "seal"(mut &self) -> void;        # Freezes registry before untrusted network decode
}

# Self-relative zero-copy arena types for .vzbuf
$struct: RelPtr[T] { $var: rel_offset: int64; }
$struct: RelSlice[T] { $var: rel_offset: int64; $var: len: uint64; }

$cls: ($name <- "ArenaBuilder") {
    $static $method: "new"(uint64 initial_cap <- 4096u, uint8 vmem_tier <- $vmem.$tier2_dram) -> ArenaBuilder;
    $method: "alloc_struct"[T: ZeroCopyView](mut &self, const &T val) -> Result[RelPtr[T], SerializeError];
    $method: "alloc_slice"[T](mut &self, const &[T] items) -> Result[RelSlice[T], SerializeError];
    $method: "write_vzbuf"(mut &self, str path, const &SerializeOptions opts <- SerializeOptions{}) -> Result[void, SerializeError];
}

# High-level object, arena & marshal APIs
$fn: save_vobj[T: Serialize](const &T obj, str path, const &SerializeOptions opts <- SerializeOptions{}) -> Result[void, SerializeError];
$fn: load_vobj[T: Deserialize](str path, Option[&TypeRegistry] registry <- None, const &SerializeOptions opts <- SerializeOptions{}) -> Result[T, SerializeError];
$fn: mmap_vobj(str path) -> Result[$vmem_handle, SerializeError];
$fn: mmap_vzbuf[T: ZeroCopyView](str path, uint8 vmem_tier <- $vmem.$tier2_dram) -> Result[&T, SerializeError];

# Deterministic bytecode / AST / constant-pool marshaling ($std::marshal)
$fn: marshal_fn(const &$fn_ref func, str path, bool deterministic_strip <- true) -> Result[void, SerializeError];
$fn: unmarshal_fn(str path, bool verify_bytecode <- true) -> Result[MarCodeObject, SerializeError];
$fn: marshal_const[T: Marshal](const &T val) -> Result[Vec[uint8], SerializeError];
$fn: unmarshal_const[T: Marshal](const &[uint8] raw) -> Result[T, SerializeError];
$fn: verify_vmar_bytecode(const &[uint8] vmar_bytes) -> Result[VmarMetadata, SerializeError];
```

---

# 5. WIRE CODECS, STREAMING & POLYGLOT BRIDGES (`$std::serialize::wire` / `bridge`)

- **Wire Codecs (`$std::serialize::wire`)**: `VbwCodec` (Vetra Binary Wire), `CborCodec` (RFC 8949, leveraging [`$std::encoding`](std-encoding-library.md)), `MsgPackCodec`, `BsonCodec`, `ProtobufWireCodec`, `FlatBufCodec`, plus `SerializerStream` / `DeserializerStream` for length-prefixed QUIC / RDMA / IPC framing.
- **Text Format Delegation**: JSON/JSONL, YAML/TOML/INI, and XML codecs delegate directly to [`$std:$file::json`](../file/std-file-json-jsonl-library.md), [`$std:$file::config`](../file/std-file-yaml-toml-ini-library.md), and [`$std:$file::markup`](../file/std-file-xml-html-library.md) via `Serializer`/`Deserializer` adapters.
- **Legacy Sandbox Migration (`$std::serialize::bridge`)**: `from_pickle_sandboxed[T](str path, const &TypeRegistry allowlist)` and `from_py_marshal(str path)` wrap [`$std:$file:binaryfmt::codec`](../file/std-file-sqlite-hdf5-binary-library.md) (`RestrictedUnpickler`) to convert legacy `.pkl` / `.pyc` objects into `.vobj` / `.vmar` safely.

---

# 6. `$ObjectSerializeFSM` (`$stmac`) & END-TO-END USAGE

```vetra
$struct: $state_ser_inspecting     { $var: root_type: string; $var: cycle_policy: uint8; }
$struct: $state_ser_resolving_refs { $var: visited_nodes: uint64; $var: ref_edges: uint64; }
$struct: $state_ser_encoding       { $var: wire_kind: uint8; $var: bytes_written: uint64; }
$struct: $state_ser_compressing    { $var: codec: string; $var: ratio_x100: uint32; }
$struct: $state_ser_encrypting     { $var: aead_alg: string; $var: key_id: uint64; }
$struct: $state_ser_sealed         { $var: sha256_hex: string; }
$struct: $state_ser_decoding       { $var: depth: uint32; $var: registry_checked: bool; }
$struct: $state_ser_failed         { $var: err_code: string; $var: reason: string; }

$stmac: $ObjectSerializeFSM {
    $states: [
        $state_ser_inspecting, $state_ser_resolving_refs, $state_ser_encoding,
        $state_ser_compressing, $state_ser_encrypting, $state_ser_sealed,
        $state_ser_decoding, $state_ser_failed
    ];
    $initial: $state_ser_inspecting;
    $transitions: [
        $state_ser_inspecting -> $state_ser_resolving_refs,
        $state_ser_inspecting -> $state_ser_decoding,
        $state_ser_resolving_refs -> $state_ser_encoding,
        $state_ser_encoding -> $state_ser_compressing,
        $state_ser_compressing -> $state_ser_encrypting,
        $state_ser_compressing -> $state_ser_sealed,
        $state_ser_encrypting -> $state_ser_sealed,
        $state_ser_inspecting -> $state_ser_failed,
        $state_ser_resolving_refs -> $state_ser_failed,
        $state_ser_decoding -> $state_ser_failed
    ];
}
```

```vetra
$import: { $std::serialize; $std::marshal; $std::serialize::wire; $std::serialize::zerocopy; }

$@derive(Serialize, Deserialize, ZeroCopyView)
$struct: SessionSnapshot {
    $@ser(id: 1, rename: "session_id")
    $var: id: uint64;
    $@ser(id: 2, redact)
    $var: auth_token: string;
    $@ser(id: 3, align: 64)
    $var: payload_buf: $buf[uint8:4096];
}

$fn: main() -> void {
    $var: snap = SessionSnapshot{ id: 42u, auth_token: "secret", payload_buf: ... };

    # 1. Safe object graph serialization (.vobj) with AEAD + Zstd
    $std::serialize::save_vobj(snap, "state/session.vobj", SerializeOptions{ compress: "zstd", aead_alg: "xchacha20" });
    $var: restored = $std::serialize::load_vobj[SessionSnapshot]("state/session.vobj");

    # 2. Zero-copy relocatable $vmem arena (.vzbuf)
    $var: arena = ArenaBuilder::new(8192u, $vmem.$tier2_dram);
    $var: root_ptr = arena.alloc_struct(snap);
    arena.write_vzbuf("state/session.vzbuf");
    $var: view_ref = $std::serialize::mmap_vzbuf[SessionSnapshot]("state/session.vzbuf");

    # 3. Deterministic bytecode/constant marshaling (.vmar) + CBOR wire encoding
    $std::marshal::marshal_fn(compute_kernel, "cache/compute_kernel.vmar", deterministic_strip: true);
    $var: cbor_bytes = $std::serialize::wire::CborCodec::encode(snap);
}
```

---

# 7. ERROR CODES (`ERR_SER_001`–`ERR_SER_024`)

| Error Code | Condition |
| :--- | :--- |
| `ERR_SER_001` | Invalid `VetraSerializeHeader` magic bytes (`VTRA_OBJ`/`VTRA_MAR`/`VTRA_ZBF`) or unsupported `format_ver` |
| `ERR_SER_002` | `header_crc32c` or payload `SHA-256` integrity verification failure |
| `ERR_SER_004` | `payload_offset` or `.vzbuf` arena not 64 B / 4 KiB page-aligned for zero-copy `mmap` |
| `ERR_SER_006` | `AEAD` authentication tag mismatch on encrypted `.vobj` / `.vmar` / `.vzbuf` |
| `ERR_SER_007` | Security violation: unregistered `$cls`/`$trait` type rejected during `load_vobj` (`TypeRegistry` miss) |
| `ERR_SER_009` | Cyclic object reference encountered while `CyclePolicy::ErrorOnCycle` is active |
| `ERR_SER_011` | Recursion/nesting depth exceeded `max_depth` guard |
| `ERR_SER_013` | Schema fingerprint mismatch or missing required field under `SchemaEvolutionMode::Strict` |
| `ERR_SER_015` | `.vmar` bytecode verification failure (invalid opcode, stack underflow, or out-of-bounds jump) |
| `ERR_SER_018` | `.vzbuf` `RelPtr[T]` / `RelSlice[T]` out-of-bounds or unaligned relative offset |
| `ERR_SER_021` | `CanonicalMode` violation (non-deterministic float NaN payload or unsorted map keys) |
| `ERR_SER_024` | `SerializerStream` / `DeserializerStream` framed packet truncated or wire codec mismatch |

```vetra
$export: {
    VetraSerializeHeader, VobjMetadata, VmarMetadata, VzbufMetadata, MarCodeObject,
    WireKind, CyclePolicy, SchemaEvolutionMode, SerializeOptions,
    Serialize, Deserialize, Marshal, ZeroCopyView, Serializer, Deserializer,
    TypeRegistry, RelPtr, RelSlice, ArenaBuilder,
    save_vobj, load_vobj, mmap_vobj, mmap_vzbuf,
    marshal_fn, unmarshal_fn, marshal_const, unmarshal_const, verify_vmar_bytecode,
    VbwCodec, CborCodec, MsgPackCodec, BsonCodec, ProtobufWireCodec, FlatBufCodec,
    SerializerStream, DeserializerStream,
    from_pickle_sandboxed, from_py_marshal,
    $ObjectSerializeFSM, $state_ser_inspecting, $state_ser_resolving_refs, $state_ser_encoding,
    $state_ser_compressing, $state_ser_encrypting, $state_ser_sealed, $state_ser_decoding, $state_ser_failed
}
```

---

# 8. EXTENDED API REFERENCE: SECURITY, SCHEMA EVOLUTION, SAFETY & PARITY (`$std::serialize`)

## 1. `SerializeError` & Schema Evolution Rules

```vetra
$struct: SerializeError {
    $field: u32 code;
    $field: string error_id;
    $field: u64 byte_offset;
    $field: string field_path;
    $field: string message;
}
```

- **Forward/backward compatibility (`ForwardCompatibleSkipUnknown`)**: fields carry explicit `id: uint16` tags (`$@ser(id: N)`). Readers skip unknown field IDs using wire length prefixes; missing optional/defaulted fields (`$@ser(default)`) populate their default value without error.
- **`.vzbuf` `validate_arena()` guarantees**: before `mmap_vzbuf[T]` returns `&T`, `validate_arena()` verifies in a single linear pass that every `RelPtr[U]` and `RelSlice[U]` resolves within `[0, arena_bytes)`, satisfies `align_of[U]()`, and contains no overlapping or cyclic relative offsets (`ERR_SER_018`).
- **Canonical deterministic mode (`canonical: true`)**: sorts `$dict`/`Map` keys by UTF-8/numeric order, canonicalizes IEEE-754 `-0.0` to `+0.0` and all NaNs to quiet `0x7FF8000000000000`, and strips debug line tables in `.vmar` so identical inputs produce bit-for-bit identical SHA-256 digests.
- **Secret redaction (`$@ser(redact)`)**: replaces annotated fields with empty/zeroed wire values on serialize, preventing accidental credential leakage in `.vobj` snapshots or wire logs.

## 2. Thread-Safety, Memory Ownership & Parity

- **Thread-safety**: a sealed `TypeRegistry` (`registry.seal()`) is immutable and `Send + Sync`. `mmap_vzbuf` mappings are `Send + Sync` for shared `&T` reads across `$worker_pool` threads. `ArenaBuilder` is `Send` (single-writer).
- **Zero-arbitrary-code-exec guarantee**: unlike Python `pickle`, `.vobj` and `.vmar` contain zero executable constructors (`__reduce__`-style gadgets do not exist); `.vmar` bytecode runs only after stack-effect & opcode verification (`verify_vmar_bytecode`).

| Feature | C++ | Python | Rust | Java | Vetra (`$std::serialize`) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Object graph | `Boost.Serialization` | `pickle` (unsafe) | `serde` + `bincode` | `ObjectOutputStream` | `.vobj` (`TypeRegistry`-safe) |
| Code / bytecode marshal | – | `marshal` / `.pyc` | – | `.class` | `.vmar` (`marshal_fn`) |
| Zero-copy arena | `FlatBuffers` / `Cap'n Proto` | – | `rkyv` | `FlatBuffers` | `.vzbuf` (`RelPtr`, `ZeroCopyView`) |
| Wire formats | `protobuf` | `json`, `cbor2` | `serde_json`, `ciborium` | Jackson | `VbwCodec`, `CborCodec`, `MsgPackCodec` |

## 3. Test & Benchmark Guidance

- **Fuzzing untrusted inputs**: fuzz `load_vobj`, `unmarshal_fn`, and `mmap_vzbuf` with truncated headers, forged `RelPtr` offsets, and unregistered type IDs; assert every invalid input returns `Err(ERR_SER_*)` with zero panics or OOB reads.
- **Zero-copy benchmark**: compare `load_vobj` vs `mmap_vzbuf` cold-read latency on a 100 MB struct array (`mmap_vzbuf` must be `O(1)` `< 1 us`).

