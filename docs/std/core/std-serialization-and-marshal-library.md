# VETRA OBJECT SERIALIZATION, ZERO-COPY ARENA & CODE MARSHAL LIBRARY ($std::serialize / $std::marshal)

- **NOTE**: This specification defines **`std-serialize`** (`$std::serialize` / `$std::marshal` / `$std::serialize::wire` / `$std::serialize::zerocopy` / `$std::serialize::bridge`, registered in `$default` scope), Vetra's native, memory-safe, zero-arbitrary-code-execution, `$vmem`-backed standard library for:
  1. **General Object Graph Serialization (`.vobj`)**: Arbitrary Vetra primitives, `$struct`, `$cls`, `$enum`, generics, tuples, collections (`Vector`, `HashMap`, `HashSet`, `Deque`), `$buf` / `$reg`, shared DAGs, and cyclic graphs via topological `ObjectId` reference tables.
  2. **Deterministic Code, AST, VIR & Constant-Pool Marshaling (`.vmar`)**: Compiled `$fn` / `$method` / `$routine` bytecode, constant pools, debug line maps, and module metadata — Vetra's native counterpart to Python's `marshal` / `.pyc`, used by `vetrac`, [`interpreter-engine.md`](../../engines/interpreter-engine.md), and `vetra cache`.
  3. **Zero-Copy Relocatable `$vmem` Arenas (`.vzbuf`)**: 64-byte / 4 KiB page-aligned pointer-free arenas (`RelPtr[T]`, `RelSlice[T]`) mmap-able directly into `$vmem` `$tier2_dram` / `$tier3_cxl` / `$tier1_vram` with $O(1)$ field access and zero deserialization parsing.
  4. **Polyglot Wire Codecs & Bridges**: Decoupled `Serializer` / `Deserializer` visitor traits driving **Vetra Binary Wire (`VBW`)**, **CBOR** (RFC 8949), **MessagePack**, **BSON**, **Protobuf**, **FlatBuffers**, plus delegation to [`$std:$file::json`](../file/std-file-json-jsonl-library.md), [`$std:$file::config`](../file/std-file-yaml-toml-ini-library.md), [`$std:$file::markup`](../file/std-file-xml-html-library.md), and sandboxed legacy Python `.pkl` / `marshal` migration via [`$std:$file:binaryfmt::codec`](../file/std-file-sqlite-hdf5-binary-library.md).
- **NOTE (naming)**: wire names are strings and may use any casing (`rename_all: "camelCase"` and the others are legal), while Vetra identifiers in this document are strict snake_case by default; the PascalCase type and variant spellings used in the examples below are read under the pending decisions `R11-NAME-01`..`03` of [`../../conventions/naming-and-identifiers.md`](../../conventions/naming-and-identifiers.md) (Sections 9.5 and 14).
- **NOTE**: For ML/DL model weights, `$pl`/`$ppl`/`$flowchart` pipelines, `$graph`/`$trees`, and `$stmac` persistence (`.vts`, `.vtm`, `.vml`, `.vtg`, `.vckpt`, `.vtd`, `.vpl`, `.vgr`/`.vtr`, `.vsm`), see [`std-deep-learning-library.md`](../ml-dl/std-deep-learning-library.md) (`$std::model`). For external store formats (`.pt`, `.pkl`, `.proto`/`.pb`, `.safetensors`, `.joblib`, `.gguf`, `.onnx`, `.keras`/`.tflite`, `.fbs`, `.capnp`, `.avro`, `.mat`, `.rds`), see [`std-file-external-store-formats-library.md`](../file/std-file-external-store-formats-library.md) (`$std:$file:stores`). For inline polyglot `.vtra` blocks bridging `.vobj`/`.vmar`/`.vzbuf` across languages, see [`translational-engine.md`](../../engines/translational-engine.md).
- **NOTE**: Unlike Python `pickle` / `dill` / `cloudpickle`, **all Vetra native formats strictly forbid arbitrary bytecode/opcode execution on `deserialize()` / `load()`**. Type instantiation is restricted to compile-time monomorphized types or an explicitly allowlisted closed `TypeRegistry`.
- **NOTE (execution model)**: encode/decode over memory is pure-local `COMPUTE`; every file/socket/`mmap` operation is `ASYNC` (`$handle[Result[...]]`); the strict durability fence of `durable` saves and constant-time key zeroization are the only SYNC-GATEs (Section 3.1). Errors: `SerializeErrorKind` (`E8820..E8859`, Section 7). `$vmem` tiers: six canonical tiers; `vmem_tier_hint` values are tier numbers `0`-`5` (aliases resolve per [`containers-and-constants.md`](../../conventions/containers-and-constants.md)).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard; serialization failures are the typed members `SerializeErrorKind::ERR_SER_001`..`ERR_SER_030` (`E8820..E8859`, Section 7). Every `$stmac` state MUST strictly be declared as an individual `$struct: $state_*` (`E4001`).

## Table of Contents

1. Universal 64-byte container header & security model
2. Per-format storage specs (`.vobj`, `.vmar`, `.vzbuf`), layout rules (2.4)
3. Traits, derive macros & attributes; data model, API & execution classes (3.1), VBW (3.1.2), attributes (3.1.3), limits (3.1.4)
4. Object graph identity, polymorphism & code marshal
5. Wire codecs, streaming & bridges; codec details & sandbox rules (5.1)
6. `ObjectSerializeFSM` & end-to-end usage
7. Error codes (`SerializeErrorKind`)
8. Extended reference: schema evolution (8.1), thread-safety (8.2), tests (8.3), migration (8.4), tests & fuzzing (8.5)

---

# 1. UNIVERSAL 64-BYTE CONTAINER HEADER & SECURITY MODEL

Every `.vobj`, `.vmar`, and `.vzbuf` artifact begins at byte `0x00` with a fixed, little-endian, 64-byte cache-line-aligned `VetraSerializeHeader` (wire-compatible with [`VetraArtifactHeader`](../ml-dl/std-deep-learning-library.md)):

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

```vetra
# Fixed layouts (little-endian, 64-byte aligned where stated); field offsets match the table above.
$struct: VetraSerializeHeader {
    $field: $arr[u8, 8] magic;
    $field: u16 format_ver;
    $field: u16 flags;
    $field: u32 header_crc32c;
    $field: u64 metadata_offset;
    $field: u64 metadata_len;
    $field: u64 payload_offset;
    $field: u64 payload_len;
    $field: $arr[u8, 16] payload_sha256_prefix;
}

$struct: VobjMetadata {
    $field: string root_type_fqn;
    $field: u64 schema_fingerprint_u64;
    $field: u64 object_count;
    $field: u64 ref_table_count;
    $field: u8 cycle_policy;
    $field: u8 type_registry_mode;
    $field: bool canonical_deterministic;
    $field: u8 schema_evolution_mode;
    $field: u8 vmem_tier_hint;
}

$struct: VmarMetadata {
    $field: u32 vetra_abi_ver;
    $field: string target_arch;
    $field: string module_fqn;
    $field: $arr[u8, 32] source_sha256;
    $field: u32 code_object_count;
    $field: u32 const_pool_count;
    $field: bool deterministic_strip;
    $field: bool has_debug_lines;
}

$struct: VzbufMetadata {
    $field: string root_struct_fqn;
    $field: u32 arena_align;
    $field: u8 vmem_tier_hint;
    $field: u64 root_rel_offset;
    $field: u64 schema_hash_u64;
    $field: u64 arena_bytes;
}

$struct: MarCodeObject {
    $field: string fn_name;
    $field: u32 arg_count;
    $field: u32 kwonly_count;
    $field: u32 local_slots;
    $field: u32 max_stack_depth;
    $field: u8 vmem_tier_req;
    $field: u64 bytecode_rel_offset;
    $field: u64 bytecode_len;
    $field: u64 exception_table_offset;
}
```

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
  - Single contiguous, little-endian relocatable slab starting at `payload_offset` (4 KiB aligned). All nested structs, strings, `Vector`, and `HashMap` values are stored as self-relative `RelPtr[T]` (`int64` byte delta from pointer slot) and `RelSlice[T]` (`offset + len`).

## 2.4 Format layout rules (normative details)

- **Endianness and alignment**: all multi-byte integers and floats in headers, `.vzbuf` slabs and fixed-layout `.vmar` records are little-endian; big-endian hosts byte-swap on access (the accessors generated by `$@derive(ZeroCopyView)` do this, `RelPtr` resolution is not affected). Each `.vzbuf` object is aligned to `max(align_of[T], 8)`; strings are `RelSlice[u8]` (no NUL, UTF-8 validated once by `validate_arena`); `Option[RelPtr[T]]` uses offset `0` as `None` (offset `0` is never a valid delta because a slot cannot point to itself); enums are a 4-byte tag + union payload padded to the largest variant; `bool` is one byte restricted to `0/1`; padding bytes are zero (checked in `canonical`).
- **Sections (`.vobj`, `.vmar`)**: a section is `u32 id`, `u32 flags`, `u64 length` followed by `length` bytes padded to 64 B; unknown section ids with the *critical* flag clear are skipped, with the flag set they are `ERR_SER_003`. Sections appear in ascending id order; duplicates are `ERR_SER_014`.
- **Integrity**: `payload_sha256_prefix` covers the *stored* payload (after compression/encryption); with `aead_alg != none` the AEAD tag authenticates header + metadata + payload (header bytes are additional authenticated data), so metadata tampering is `ERR_SER_006`. The trailing 48-byte footer holds the full SHA-256 and the 16-byte tag.
- **Compression order**: encode -> compress -> encrypt (never compress ciphertext); decode reverses. `Hyper4` is the Vetra block codec of [`std-compress-library.md`](std-compress-library.md); `ecc: 1` adds SECDED per 64-byte line to protect cold `$tier5_storage` artifacts.
- **Atomic publish**: `save_*` writes `<path>.tmp` in the same directory, performs the durability fence if requested, then renames; readers never observe a partial artifact.
- **Versioning**: `format_ver` major bumps are breaking (`ERR_SER_001`); minor bumps are forward-readable (unknown optional sections are skipped). A reader supports its own major and the previous major for `.vobj`/`.vzbuf`; `.vmar` is bound to `vetra_abi_ver` exactly (`ERR_SER_017`) and is a cache, never an interchange format.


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
    $var: limits: SerializeLimits <- SerializeLimits{};
    $var: durable: bool <- false;                # strict durability fence before the publishing rename (SYNC-GATE)
}

# Core decoupled traits (data model <-> format backend)
$trait: Serialize {
    $method: "serialize"[S: Serializer](mut &S ser) -> Result[$void, SerializeError];
}

$trait: Deserialize {
    $static $method: "deserialize"[D: Deserializer](mut &D de) -> Result[Self, SerializeError];
}

$trait: Marshal {
    $method: "marshal_bytes"(bool deterministic <- true) -> Result[Vector[uint8], SerializeError];
    $static $method: "unmarshal_bytes"(const &[uint8] raw) -> Result[Self, SerializeError];
}

$trait: ZeroCopyView {
    $static $method: "validate_arena"(const &[uint8] slab, uint64 root_off) -> Result[$void, SerializeError];
    $static $method: "view_at"(const &$vmem_slice slab, uint64 root_off) -> Result[&Self, SerializeError];
}

$trait: Serializer {
    $method: "write_bool"(bool v) -> Result[$void, SerializeError];
    $method: "write_i64"(int64 v) -> Result[$void, SerializeError];
    $method: "write_u64"(uint64 v) -> Result[$void, SerializeError];
    $method: "write_f64"(float64 v) -> Result[$void, SerializeError];
    $method: "write_str"(str v) -> Result[$void, SerializeError];
    $method: "write_bytes"(const &[uint8] v) -> Result[$void, SerializeError];
    $method: "begin_struct"(str name, uint32 field_count) -> Result[$void, SerializeError];
    $method: "write_field"[T: Serialize](uint16 id, str name, const &T val) -> Result[$void, SerializeError];
    $method: "end_struct"() -> Result[$void, SerializeError];
}

$trait: Deserializer {
    $method: "read_bool"() -> Result[bool, SerializeError];
    $method: "read_i64"() -> Result[int64, SerializeError];
    $method: "read_u64"() -> Result[uint64, SerializeError];
    $method: "read_f64"() -> Result[float64, SerializeError];
    $method: "read_str"() -> Result[string, SerializeError];
    $method: "read_bytes"() -> Result[Vector[uint8], SerializeError];
    $method: "read_struct"[T: Deserialize](str expected_name) -> Result[T, SerializeError];
}
```

### Compile-Time Derive & Field Decorators (`$@derive`, `$@ser`)
- `$@derive(Serialize, Deserialize)` generates zero-overhead static `Serializer`/`Deserializer` implementations at `$comptime`.
- `$@derive(ZeroCopyView)` validates `#[repr(C)]` / 64-byte alignment and synthesizes relocatable `RelPtr[T]` / `RelSlice[T]` accessors for `.vzbuf`.
- Field decorators: `$@ser(id: 1, rename: "user_id")`, `$@ser(skip)`, `$@ser(skip_if: "is_empty")`, `$@ser(default)`, `$@ser(flatten)`, `$@ser(since: "1.2")`, `$@ser(deprecated)`, `$@ser(redact)` (zeroizes/omits secrets on wire), `$@ser(align: 64)`.

## 3.1 Data model, execution classes and the full API surface

The data model seen by `Serializer`/`Deserializer` (serde-compatible in spirit) has 29 kinds: `bool`; `i8 i16 i32 i64 i128`; `u8 u16 u32 u64 u128`; `f32 f64`; `char32`; `str`; `bytes`; `unit`; `Option[T]`; `unit_struct`; `newtype_struct`; `struct` (named fields); `tuple_struct`; `tuple`; `enum` unit/newtype/tuple/struct variants; `seq` (known or unknown length); `map` (known or unknown length); `ref` (shared `ObjectId` back-reference). Floats serialize bit-exactly (including NaN payloads unless `canonical`); `usize/isize` serialize as `u64/i64` (the format never depends on pointer width).

**Execution classes.** Pure in-memory encode/decode (`to_bytes`, `from_bytes`, `ArenaBuilder` operations, `validate_arena`, `verify_vmar_bytecode`, codec `encode`/`decode` over a `&[u8]`) are pure-local `COMPUTE`. Everything that touches a file, socket or `mmap` is `ASYNC` and returns `$handle[Result[...]]` completing via `$intr`: `save_vobj`, `load_vobj`, `mmap_vobj`, `mmap_vzbuf`, `marshal_fn`, `unmarshal_fn`, `SerializerStream::flush`, `DeserializerStream::next`. The paths shown in the examples therefore use `.await`. The one SYNC-GATE in the library is the **strict durability fence** at the end of `save_*` when `SerializeOptions.durable == true` (data + metadata flushed before the rename that publishes the file); decryption/encryption key zeroization after use is the constant-time zeroization gate.

| Function | Signature | Class | Errors (`SerializeErrorKind`) | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `to_bytes` | `to_bytes[T: Serialize](&T v, &SerializeOptions o <- default) -> Result[Vector[u8], SerializeError]` | COMPUTE | `ERR_SER_009`, `ERR_SER_011`, `ERR_SER_021`, `ERR_SER_025` | allocates one growing buffer on `o.vmem_tier` |
| `from_bytes` | `from_bytes[T: Deserialize](&[u8] raw, Option[&TypeRegistry] reg <- None, &SerializeOptions o <- default) -> Result[T, SerializeError]` | COMPUTE | `ERR_SER_001`-`ERR_SER_017`, `ERR_SER_026` | never panics on malformed input |
| `to_writer` / `from_reader` | `to_writer[W: Writer, T: Serialize](&mut W, &T, &SerializeOptions) -> $handle[Result[u64, SerializeError]]` | ASYNC | I/O errors wrapped as `ERR_SER_020` | streaming encode, bounded memory (chunked sections) |
| `save_vobj` | `save_vobj[T: Serialize](&T obj, str path, &SerializeOptions o <- default) -> $handle[Result[$void, SerializeError]]` | ASYNC (+ durability fence when `durable`) | as `to_bytes` + `ERR_SER_020` | atomic: writes `path.tmp`, fences, renames |
| `load_vobj` | `load_vobj[T: Deserialize](str path, Option[&TypeRegistry], &SerializeOptions) -> $handle[Result[T, SerializeError]]` | ASYNC | as `from_bytes` | |
| `mmap_vobj` | `mmap_vobj(str path) -> $handle[Result[$vmem_handle, SerializeError]]` | ASYNC | `ERR_SER_001`, `ERR_SER_004`, `ERR_SER_022` | read-only `$tier5_storage` mapping, raw buffer sections borrowable |
| `mmap_vzbuf` | `mmap_vzbuf[T: ZeroCopyView](str path, u8 tier <- $vmem.$tier2_dram) -> $handle[Result[&T, SerializeError]]` | ASYNC (map + validate), returned `&T` reads are inline | `ERR_SER_004`, `ERR_SER_018`, `ERR_SER_022` | validate once, then reads are `O(1)` and check-free |
| `marshal_fn` / `unmarshal_fn` | see Section 4 | ASYNC (file) / COMPUTE (`marshal_const`) | `ERR_SER_015`, `ERR_SER_016`, `ERR_SER_017` | |
| `schema_of` | `schema_of[T: Serialize]() -> SchemaDescriptor` | `$comptime` | | fingerprint = SHA-256-64 of the canonical field list |
| `registry_from_allowlist` | `registry_from_allowlist(&[str] fqns) -> Result[TypeRegistry, SerializeError]` | COMPUTE | `ERR_SER_007` for unknown FQN | sealed on return |

### 3.1.1 Format comparison and defaults

| Property | `.vobj` | `.vmar` | `.vzbuf` | VBW | CBOR | MsgPack | BSON | Protobuf | FlatBuffers |
| :--- | :-: | :-: | :-: | :-: | :-: | :-: | :-: | :-: | :-: |
| Self-describing | no (type table) | no | no | optional (tags) | yes | yes | yes | no (schema) | no (schema) |
| Cycles / shared refs | yes (`ObjectId`) | n/a | no (acyclic arena) | yes | no | no | no | no | no |
| Zero-copy read | raw buffers only | no | yes | no | no | no | no | no | yes |
| Deterministic mode | yes | yes | yes (offsets sorted) | yes | RFC 8949 4.2 | partial (sorted maps) | no | partial | no |
| Schema evolution | field ids | ABI version | schema hash | field ids | by name | by name | by name | field numbers | vtable |
| Typical overhead vs raw | 1.1x | 1.0x | 1.0-1.3x (alignment) | 1.05x | 1.2x | 1.15x | 1.4x | 1.05x | 1.2x |

### 3.1.2 Vetra Binary Wire (VBW) encoding

VBW is the dense non-self-describing default for network/IPC: unsigned integers as ULEB128 (max 10 bytes for `u64`, 19 for `u128`), signed integers ZigZag then ULEB128, `f32`/`f64` as 4/8 little-endian bytes, `bool` 1 byte (`0x00`/`0x01`, anything else is `ERR_SER_014`), `str`/`bytes` length-prefixed (ULEB128 length), `Option` a 1-byte presence tag, enum variants a ULEB128 variant index followed by the payload, struct fields in ascending `field_id` order each as `ULEB128(id << 3 | wire_type)` + payload (wire types: `0` varint, `1` fixed32, `2` fixed64, `3` length-delimited, `4` begin-group, `5` end-group, `6` ref-id), so unknown fields are skippable by wire type alone. Overlong ULEB128 (non-minimal) encodings are rejected in `canonical` mode and tolerated otherwise; a varint longer than the maximum width is `ERR_SER_014`.

### 3.1.3 Additional field and container attributes

| Attribute | Effect | serde / Jackson / pydantic equivalent |
| :--- | :--- | :--- |
| `$@ser(rename: "x")`, `$@ser(rename_all: "snake_case"\|"camelCase"\|"SCREAMING_SNAKE_CASE"\|"kebab-case")` | wire names for self-describing codecs | `#[serde(rename/rename_all)]`, `@JsonProperty`, `alias` |
| `$@ser(alias: "old")` | additional accepted name on decode | `#[serde(alias)]`, `@JsonAlias` |
| `$@ser(tag: "type")`, `$@ser(tag: "t", content: "c")`, `$@ser(untagged)` | enum representation: internally tagged, adjacently tagged, untagged (first matching variant, ambiguity is `ERR_SER_014`) | `#[serde(tag, content, untagged)]`, `@JsonTypeInfo` |
| `$@ser(transparent)` | newtype serializes as its inner value | `#[serde(transparent)]` |
| `$@ser(deny_unknown)` | unknown fields are an error even under `ForwardCompatibleSkipUnknown` | `deny_unknown_fields`, `FAIL_ON_UNKNOWN_PROPERTIES` |
| `$@ser(with: "module")` | custom `serialize`/`deserialize` function pair for one field | `#[serde(with)]`, `@JsonSerialize(using)` |
| `$@ser(bound: ...)` | override inferred trait bounds | `#[serde(bound)]` |
| `$@ser(skip_ser)`, `$@ser(skip_de)` | one-direction skip (`skip` = both) | `skip_serializing`, `skip_deserializing` |
| `$@ser(max_len: N)` | decode-time limit for `seq`/`str`/`bytes` (resource guard) | pydantic `max_length` |
| `$@ser(secret)` | alias of `redact` plus zeroization of the decoded buffer on drop | |
| Java `transient` / `serialVersionUID` / `readObject` / `writeReplace` | **not provided**: `skip` replaces `transient`; `schema_hash` replaces `serialVersionUID`; custom hooks that run arbitrary code during decode do not exist | N-A (security) |

### 3.1.4 Safety limits (`SerializeLimits`)

```vetra
$struct: SerializeLimits {
    $var: max_total_bytes: u64 <- 1u64 << 32;          # decoded size of the whole artifact
    $var: max_objects: u64 <- 1u64 << 26;
    $var: max_string_bytes: u64 <- 1u64 << 28;
    $var: max_seq_len: u64 <- 1u64 << 28;
    $var: max_depth: u32 <- 256u;
    $var: max_decompression_ratio: u32 <- 1000u;       # expansion guard (zip-bomb)
    $var: max_type_table: u32 <- 65536u;
}
```

Decoders enforce every limit *before* allocating (`reserve` is requested only after `len <= max_seq_len` and `len * min_elem_size <= remaining input`), so a forged length prefix cannot trigger a large allocation. Any breach is `ERR_SER_012` (limit) or `ERR_SER_011` (depth). `SerializeOptions` gains `limits: SerializeLimits` and `durable: bool <- false`.


---

# 4. OBJECT GRAPH IDENTITY, POLYMORPHISM & CODE MARSHAL (`$std::marshal`)

```vetra
# Closed TypeRegistry for safe polymorphic $trait / $cls deserialization (never arbitrary code exec)
$cls: ($name <- "TypeRegistry") {
    $static $method: "new"() -> TypeRegistry;
    $method: "register"[T: Serialize + Deserialize](str type_fqn) -> void;
    $method: "is_registered"(str type_fqn) -> bool;
    $method: "seal"() -> void;        # Freezes registry before untrusted network decode
}

# Self-relative zero-copy arena types for .vzbuf
$struct: RelPtr[T] { $var: rel_offset: int64; }
$struct: RelSlice[T] { $var: rel_offset: int64; $var: len: uint64; }

$cls: ($name <- "ArenaBuilder") {
    $static $method: "new"(uint64 initial_cap <- 4096u, uint8 vmem_tier <- $vmem.$tier2_dram) -> ArenaBuilder;
    $method: "alloc_struct"[T: ZeroCopyView](const &T val) -> Result[RelPtr[T], SerializeError];
    $method: "alloc_slice"[T](const &[T] items) -> Result[RelSlice[T], SerializeError];
    $method: "write_vzbuf"(str path, const &SerializeOptions opts <- SerializeOptions{}) -> $handle[Result[$void, SerializeError]];
}

# High-level object, arena & marshal APIs
$fn:"save_vobj"[T: Serialize](const &T obj, str path, const &SerializeOptions opts <- SerializeOptions{}) -> $handle[Result[$void, SerializeError]];
$fn:"load_vobj"[T: Deserialize](str path, Option[&TypeRegistry] registry <- None, const &SerializeOptions opts <- SerializeOptions{}) -> $handle[Result[T, SerializeError]];
$fn:"mmap_vobj"(str path) -> $handle[Result[$vmem_handle, SerializeError]];
$fn:"mmap_vzbuf"[T: ZeroCopyView](str path, uint8 vmem_tier <- $vmem.$tier2_dram) -> $handle[Result[&T, SerializeError]];

# Deterministic bytecode / AST / constant-pool marshaling ($std::marshal)
$fn:"marshal_fn"(const &$fn_ref func, str path, bool deterministic_strip <- true) -> $handle[Result[$void, SerializeError]];
$fn:"unmarshal_fn"(str path, bool verify_bytecode <- true) -> $handle[Result[MarCodeObject, SerializeError]];
$fn:"marshal_const"[T: Marshal](const &T val) -> Result[Vector[uint8], SerializeError];
$fn:"unmarshal_const"[T: Marshal](const &[uint8] raw) -> Result[T, SerializeError];
$fn:"verify_vmar_bytecode"(const &[uint8] vmar_bytes) -> Result[VmarMetadata, SerializeError];
```

---

# 5. WIRE CODECS, STREAMING & POLYGLOT BRIDGES (`$std::serialize::wire` / `bridge`)

- **Wire Codecs (`$std::serialize::wire`)**: `VbwCodec` (Vetra Binary Wire), `CborCodec` (RFC 8949, leveraging [`$std::encoding`](std-encoding-library.md)), `MsgPackCodec`, `BsonCodec`, `ProtobufWireCodec`, `FlatBufCodec`, plus `SerializerStream` / `DeserializerStream` for length-prefixed QUIC / RDMA / IPC framing.
- **Text Format Delegation**: JSON/JSONL, YAML/TOML/INI, and XML codecs delegate directly to [`$std:$file::json`](../file/std-file-json-jsonl-library.md), [`$std:$file::config`](../file/std-file-yaml-toml-ini-library.md), and [`$std:$file::markup`](../file/std-file-xml-html-library.md) via `Serializer`/`Deserializer` adapters.
- **Legacy Sandbox Migration (`$std::serialize::bridge`)**: `from_pickle_sandboxed[T](str path, const &TypeRegistry allowlist)` and `from_py_marshal(str path)` wrap [`$std:$file:binaryfmt::codec`](../file/std-file-sqlite-hdf5-binary-library.md) (`RestrictedUnpickler`) to convert legacy `.pkl` / `.pyc` objects into `.vobj` / `.vmar` safely.

## 5.1 Codec details, streaming framing and the legacy-format sandbox

| Codec | Spec | Vetra mapping notes | Limits / determinism |
| :--- | :--- | :--- | :--- |
| `CborCodec` | RFC 8949 | major types 0-7; `bytes` -> major 2, `str` -> major 3, `seq` -> 4, `map` -> 5, `Option::None` -> `null` (`0xF6`), enum -> map with variant name (or tag/content per attributes); shared refs via tag 28/29; bignums (tag 2/3) for `i128/u128` beyond 64 bits; `canonical` selects *core deterministic encoding* (RFC 8949 4.2: shortest ints/floats, map keys sorted bytewise); indefinite-length items accepted on decode only when `allow_indefinite` | max nesting `max_depth`; duplicate map keys: `ERR_SER_014` in canonical mode |
| `MsgPackCodec` | MessagePack spec | smallest-fit ints, `str`/`bin` families, `ext` types for `ObjectId` refs (ext `-1` reserved: timestamp) | maps encoded in insertion order unless `canonical` (sorted) |
| `BsonCodec` | BSON 1.1 | documents only at top level (`struct`/`map`), 16 MiB document limit, `i128` as Decimal128 or 2 x i64 per option, `Vec[u8]` as binary subtype 0 | field order preserved |
| `ProtobufWireCodec` | proto3 wire format | field numbers = `$@ser(id)`; `sint32/64` = ZigZag, `fixed*` via `$@ser(fixed)`; unknown fields preserved in `UnknownFields` when `preserve_unknown` | `.proto` import/export belongs to [`std-file-external-store-formats-library.md`](../file/std-file-external-store-formats-library.md) |
| `FlatBufCodec` | FlatBuffers binary | vtable-based tables, 4-byte alignment, `root_type` from `root_type_fqn`; builds a `.vzbuf`-compatible arena when `as_vzbuf: true` | verifier pass mandatory in `from_bytes` (same bounds rules as `validate_arena`) |
| JSON/JSONL, YAML, TOML, INI, XML | delegated | `Serializer` adapter writes into the text codec's value tree; NaN/Inf and `i128` need `$@ser(with)` or string mapping | see the file-format libraries |

**Streaming (`SerializerStream` / `DeserializerStream`).** Frame = `u32 length (LE)` + `u8 codec (WireKind)` + `u8 flags` + payload + optional 16-byte AEAD tag. `DeserializerStream::next() -> $handle[Result[Option[T], SerializeError]]` yields `Ok(None)` at clean end of stream and `ERR_SER_024` for a frame truncated mid-payload or a codec byte that differs from the stream's declared `WireKind`. Backpressure: the writer exposes `try_send(T) -> Result[$void, CollectionError]` over a `BoundedQueue`; `send(T).await` suspends the `$routine`. Maximum frame size defaults to `limits.max_total_bytes`; larger length prefixes are `ERR_SER_012` before any allocation.

**Legacy sandbox (`bridge`).** `from_pickle_sandboxed[T](str path, &TypeRegistry allowlist)` runs a *restricted unpickler* over pickle protocols 0-5. Only data opcodes are interpreted (`NONE`, `NEWTRUE/NEWFALSE`, `INT/BININT*`, `LONG*`, `FLOAT/BINFLOAT`, `*STRING`/`*UNICODE`/`*BYTES*`, `EMPTY_LIST/TUPLE/DICT/SET`, `APPEND(S)`, `SETITEM(S)`, `ADDITEMS`, `TUPLE*`, `MARK`, `POP`, `BINPUT/BINGET/MEMOIZE` and framing). `GLOBAL`, `STACK_GLOBAL`, `REDUCE`, `BUILD`, `INST`, `OBJ`, `NEWOBJ(_EX)`, `PERSID`, `EXT*` are rejected unless the target class FQN is in the allowlist and maps to a registered `Deserialize` type (then the *constructor is the registered Vetra `deserialize`*, never Python code). Anything else is `ERR_SER_007`. `from_py_marshal(path)` accepts marshal versions 0-4 type codes (`0`, `N`, `F`, `T`, `i`, `l`, `f`, `g`, `y`, `x`, `s`, `t`, `u`, `a`, `A`, `(`, `)`, `[`, `{`, `<`, `>`, `c` code objects as opaque `.vmar` constants only) and refuses to produce executable bytecode unless the optional `PyBytecodeTranslator` is installed. Java `ObjectInputStream` streams and `.NET BinaryFormatter` payloads are **not** accepted (N-A: arbitrary-gadget deserialization).

**`Marshal` verification rules (`verify_vmar_bytecode`).** (1) every opcode byte is in the instruction set of the declared `vetra_abi_ver`; (2) operand indices are `< const_pool_count` / `< local_slots`; (3) every jump target lies inside the code object on an instruction boundary; (4) abstract stack depth is computed on all paths, never negative and `<= max_stack_depth`, and equal at merge points; (5) exception-table ranges nest properly; (6) calls reference constant-pool function descriptors, never raw addresses; (7) `vmem_tier_req` matches a tier present on the target. Any failure is `ERR_SER_015`; the check is `O(code size)` and runs before the first instruction can execute.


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

$stmac: ($name <- "ObjectSerializeFSM"; $model <- "finite-state-machines") {
    $current_state: &$state_ser_inspecting;

    $transition: ($from <- &$state_ser_inspecting, $to <- &$state_ser_resolving_refs, $guard <- (direction == "encode" && graph_has_shared_nodes == true)) {
        $current_state <- &$state_ser_resolving_refs;
    }
    $transition: ($from <- &$state_ser_inspecting, $to <- &$state_ser_encoding, $guard <- (direction == "encode" && graph_has_shared_nodes == false)) {
        $current_state <- &$state_ser_encoding;
    }
    $transition: ($from <- &$state_ser_inspecting, $to <- &$state_ser_decoding, $guard <- (direction == "decode")) {
        $current_state <- &$state_ser_decoding;
    }
    $transition: ($from <- &$state_ser_resolving_refs, $to <- &$state_ser_encoding, $guard <- (cycle_policy_ok == true)) {
        $current_state <- &$state_ser_encoding;
    }
    $transition: ($from <- &$state_ser_encoding, $to <- &$state_ser_compressing, $guard <- (compress != "none")) {
        $current_state <- &$state_ser_compressing;
    }
    $transition: ($from <- &$state_ser_encoding, $to <- &$state_ser_sealed, $guard <- (compress == "none" && aead_alg == "none")) {
        $current_state <- &$state_ser_sealed;
    }
    $transition: ($from <- &$state_ser_compressing, $to <- &$state_ser_encrypting, $guard <- (aead_alg != "none")) {
        $current_state <- &$state_ser_encrypting;
    }
    $transition: ($from <- &$state_ser_compressing, $to <- &$state_ser_sealed, $guard <- (aead_alg == "none")) {
        $current_state <- &$state_ser_sealed;
    }
    $transition: ($from <- &$state_ser_encrypting, $to <- &$state_ser_sealed, $guard <- (tag_written == true)) {
        $current_state <- &$state_ser_sealed;
    }
    $transition: ($from <- &$state_ser_resolving_refs, $to <- &$state_ser_failed, $guard <- (cycle_policy_ok == false)) {
        $current_state <- &$state_ser_failed;
    }
    $transition: ($from <- &$state_ser_decoding, $to <- &$state_ser_failed, $guard <- (verification_failed == true)) {
        $current_state <- &$state_ser_failed;
    }
    $transition: ($from <- &$state_ser_inspecting, $to <- &$state_ser_failed, $guard <- (header_invalid == true)) {
        $current_state <- &$state_ser_failed;
    }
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

$async $fn:"main"() -> Result[$void, SerializeError] {
    $var: snap = SessionSnapshot{ id: 42u, auth_token: "secret", payload_buf: ... };

    # 1. Safe object graph serialization (.vobj) with AEAD + Zstd
    $std::serialize::save_vobj(snap, "state/session.vobj", SerializeOptions{ compress: "zstd", aead_alg: "xchacha20" }).await?;
    $var: restored = $std::serialize::load_vobj[SessionSnapshot]("state/session.vobj").await?;

    # 2. Zero-copy relocatable $vmem arena (.vzbuf)
    $var: arena = ArenaBuilder::new(8192u, $vmem.$tier2_dram);
    $var: root_ptr = arena.alloc_struct(snap)?;
    arena.write_vzbuf("state/session.vzbuf").await?;
    $var: view_ref = $std::serialize::mmap_vzbuf[SessionSnapshot]("state/session.vzbuf").await?;

    # 3. Deterministic bytecode/constant marshaling (.vmar) + CBOR wire encoding
    $std::marshal::marshal_fn(compute_kernel, "cache/compute_kernel.vmar", deterministic_strip: true).await?;
    $var: cbor_bytes = $std::serialize::wire::CborCodec::encode(snap)?;
    $ret Ok(());
}
```

---

# 7. ERROR CODES (`SerializeErrorKind`, `ERR_SER_001`-`ERR_SER_030`)

The `ERR_SER_*` identifiers keep their historic numbering and are registered as the members of one error enum in the FILE band (serialization, `E8600`-`E8899`; this enum takes `E8820..E8859`, registry row logged as `R2-C3-01`). The code of `ERR_SER_n` is `8820 + n`. `SerializeError` (Section 8.1) carries one `SerializeErrorKind`.

```vetra
@error_band("E8820..E8859")
$enum: SerializeErrorKind : u16 {
    ERR_SER_001 = 8821,   # BAD_MAGIC_OR_VERSION
    ERR_SER_002 = 8822,   # INTEGRITY_FAILURE (header CRC32C / payload SHA-256)
    ERR_SER_003 = 8823,   # UNSUPPORTED_FLAGS (reserved header bits set, unknown codec id)
    ERR_SER_004 = 8824,   # MISALIGNED_PAYLOAD
    ERR_SER_005 = 8825,   # DECOMPRESSION_FAILED
    ERR_SER_006 = 8826,   # AEAD_TAG_MISMATCH
    ERR_SER_007 = 8827,   # TYPE_NOT_ALLOWLISTED
    ERR_SER_008 = 8828,   # UNKNOWN_TYPE_ID (type table index out of range)
    ERR_SER_009 = 8829,   # CYCLE_FORBIDDEN
    ERR_SER_010 = 8830,   # BAD_OBJECT_REFERENCE (dangling or forward-invalid ObjectId)
    ERR_SER_011 = 8831,   # DEPTH_EXCEEDED
    ERR_SER_012 = 8832,   # LIMIT_EXCEEDED (objects, bytes, length prefix, decompression ratio)
    ERR_SER_013 = 8833,   # SCHEMA_MISMATCH
    ERR_SER_014 = 8834,   # MALFORMED_VALUE (bad bool byte, overlong varint, invalid UTF-8, ambiguous untagged enum)
    ERR_SER_015 = 8835,   # BYTECODE_VERIFICATION_FAILED
    ERR_SER_016 = 8836,   # BAD_CONST_POOL_INDEX
    ERR_SER_017 = 8837,   # ABI_MISMATCH (vetra_abi_ver / target_arch)
    ERR_SER_018 = 8838,   # RELPTR_OUT_OF_BOUNDS
    ERR_SER_019 = 8839,   # KEY_UNAVAILABLE (AEAD key not provided or revoked)
    ERR_SER_020 = 8840,   # IO_ERROR
    ERR_SER_021 = 8841,   # CANONICAL_VIOLATION
    ERR_SER_022 = 8842,   # TIER_UNAVAILABLE (requested $vmem tier not mappable)
    ERR_SER_023 = 8843,   # UNSUPPORTED_TYPE (e.g. function pointer, raw pointer, $any)
    ERR_SER_024 = 8844,   # FRAME_TRUNCATED_OR_CODEC_MISMATCH
    ERR_SER_025 = 8845,   # ALLOCATION_FAILED
    ERR_SER_026 = 8846,   # TRAILING_BYTES (from_bytes input not fully consumed)
    ERR_SER_027 = 8847,   # FIELD_REQUIRED_MISSING
    ERR_SER_028 = 8848,   # UNKNOWN_FIELD_DENIED
    ERR_SER_029 = 8849,   # REGISTRY_NOT_SEALED (network decode with an unsealed registry)
    ERR_SER_030 = 8850    # LEGACY_FORMAT_REJECTED (pickle/ObjectInputStream gadget opcode)
}
```

| Error | Condition |
| :--- | :--- |
| `ERR_SER_001` | Invalid `VetraSerializeHeader` magic bytes (`VTRA_OBJ`/`VTRA_MAR`/`VTRA_ZBF`) or unsupported `format_ver` |
| `ERR_SER_002` | `header_crc32c` or payload `SHA-256` integrity verification failure |
| `ERR_SER_003` | reserved `flags` bits set, unknown compression/AEAD/ECC selector, nonzero reserved header bytes |
| `ERR_SER_004` | `payload_offset` or `.vzbuf` arena not 64 B / 4 KiB page-aligned for zero-copy `mmap` |
| `ERR_SER_005` | Zstd/LZ4/Hyper4 stream corrupt or decompressed size differs from the declared size |
| `ERR_SER_006` | `AEAD` authentication tag mismatch on encrypted `.vobj` / `.vmar` / `.vzbuf` (no plaintext is released) |
| `ERR_SER_007` | Security violation: unregistered `$cls`/`$trait` type rejected during `load_vobj` (`TypeRegistry` miss) |
| `ERR_SER_008` | `type_id` not present in `[SEC_TYPE_TABLE]` |
| `ERR_SER_009` | Cyclic object reference encountered while `CyclePolicy::ErrorOnCycle` is active |
| `ERR_SER_010` | `ObjectId` refers to no node, or to a node whose type is incompatible with the reference slot |
| `ERR_SER_011` | Recursion/nesting depth exceeded `max_depth` guard |
| `ERR_SER_012` | any `SerializeLimits` breach |
| `ERR_SER_013` | Schema fingerprint mismatch or missing required field under `SchemaEvolutionMode::Strict` |
| `ERR_SER_014` | value does not satisfy the wire type's validity rules |
| `ERR_SER_015` | `.vmar` bytecode verification failure (invalid opcode, stack underflow, or out-of-bounds jump) |
| `ERR_SER_016` | constant-pool index outside `[0, const_pool_count)` |
| `ERR_SER_017` | `.vmar` built for another `vetra_abi_ver` or `target_arch` |
| `ERR_SER_018` | `.vzbuf` `RelPtr[T]` / `RelSlice[T]` out-of-bounds or unaligned relative offset |
| `ERR_SER_019` | `aead_alg != none` and no key available from the key provider |
| `ERR_SER_020` | file/stream I/O failure (the `IoError` is attached as source) |
| `ERR_SER_021` | `CanonicalMode` violation (non-deterministic float NaN payload or unsorted map keys) |
| `ERR_SER_022` | `mmap_vzbuf(.., tier)` for a tier that cannot back a file mapping (`$tier0_cache`) or is absent |
| `ERR_SER_023` | value of a type with no serializable representation |
| `ERR_SER_024` | `SerializerStream` / `DeserializerStream` framed packet truncated or wire codec mismatch |
| `ERR_SER_025` | decode buffer allocation failed |
| `ERR_SER_026` | bytes remain after a complete top-level value in `from_bytes` (use `from_bytes_prefix` to allow) |
| `ERR_SER_027`, `ERR_SER_028` | required field absent (no default) / unknown field under `deny_unknown` |
| `ERR_SER_029` | `load_vobj` on untrusted input with a registry that has not been `seal()`ed |
| `ERR_SER_030` | gadget opcode in a legacy pickle / Java stream |


```vetra
$export: {
    $struct: {
        VetraSerializeHeader, VobjMetadata, VmarMetadata, VzbufMetadata, MarCodeObject,
        SerializeOptions, SerializeLimits, SerializeError, RelPtr, RelSlice,
        $state_ser_inspecting, $state_ser_resolving_refs, $state_ser_encoding,
        $state_ser_compressing, $state_ser_encrypting, $state_ser_sealed, $state_ser_decoding, $state_ser_failed
    };
    $enum: { WireKind, CyclePolicy, SchemaEvolutionMode, SerializeErrorKind };
    $trait: { Serialize, Deserialize, Marshal, ZeroCopyView, Serializer, Deserializer };
    $obj: {
        TypeRegistry, ArenaBuilder,
        VbwCodec, CborCodec, MsgPackCodec, BsonCodec, ProtobufWireCodec, FlatBufCodec,
        SerializerStream, DeserializerStream
    };
    $fn: {
        to_bytes, from_bytes, to_writer, from_reader, schema_of, registry_from_allowlist,
        save_vobj, load_vobj, mmap_vobj, mmap_vzbuf,
        marshal_fn, unmarshal_fn, marshal_const, unmarshal_const, verify_vmar_bytecode,
        from_pickle_sandboxed, from_py_marshal
    };
    $stmac: { ObjectSerializeFSM }
}
```

---

# 8. EXTENDED API REFERENCE: SECURITY, SCHEMA EVOLUTION, SAFETY & PARITY (`$std::serialize`)

## 8.1 `SerializeError` & Schema Evolution Rules

```vetra
$struct: SerializeError {
    $field: SerializeErrorKind kind;
    $field: u32 code;
    $field: string error_id;                # "E" + code, e.g. "E8827" for ERR_SER_007
    $field: u64 byte_offset;
    $field: string field_path;
    $field: string message;
}
```

- **Forward/backward compatibility (`ForwardCompatibleSkipUnknown`)**: fields carry explicit `id: uint16` tags (`$@ser(id: N)`). Readers skip unknown field IDs using wire length prefixes; missing optional/defaulted fields (`$@ser(default)`) populate their default value without error.
- **`.vzbuf` `validate_arena()` guarantees**: before `mmap_vzbuf[T]` returns `&T`, `validate_arena()` verifies in a single linear pass that every `RelPtr[U]` and `RelSlice[U]` resolves within `[0, arena_bytes)`, satisfies `align_of[U]()`, and contains no overlapping or cyclic relative offsets (`ERR_SER_018`).
- **Canonical deterministic mode (`canonical: true`)**: sorts `$dict`/`Map` keys by UTF-8/numeric order, canonicalizes IEEE-754 `-0.0` to `+0.0` and all NaNs to quiet `0x7FF8000000000000`, and strips debug line tables in `.vmar` so identical inputs produce bit-for-bit identical SHA-256 digests.
- **Secret redaction (`$@ser(redact)`)**: replaces annotated fields with empty/zeroed wire values on serialize, preventing accidental credential leakage in `.vobj` snapshots or wire logs.

## 8.2 Thread-Safety, Memory Ownership & Parity

- **Thread-safety**: a sealed `TypeRegistry` (`registry.seal()`) is immutable and `Send + Sync`. `mmap_vzbuf` mappings are `Send + Sync` for shared `&T` reads across `$worker_pool` threads. `ArenaBuilder` is `Send` (single-writer).
- **Zero-arbitrary-code-exec guarantee**: unlike Python `pickle`, `.vobj` and `.vmar` contain zero executable constructors (`__reduce__`-style gadgets do not exist); `.vmar` bytecode runs only after stack-effect & opcode verification (`verify_vmar_bytecode`).

| Feature | C++ | Python | Rust | Java | Vetra (`$std::serialize`) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Object graph | `Boost.Serialization` | `pickle` (unsafe) | `serde` + `bincode` | `ObjectOutputStream` | `.vobj` (`TypeRegistry`-safe) |
| Code / bytecode marshal | – | `marshal` / `.pyc` | – | `.class` | `.vmar` (`marshal_fn`) |
| Zero-copy arena | `FlatBuffers` / `Cap'n Proto` | – | `rkyv` | `FlatBuffers` | `.vzbuf` (`RelPtr`, `ZeroCopyView`) |
| Wire formats | `protobuf` | `json`, `cbor2` | `serde_json`, `ciborium` | Jackson | `VbwCodec`, `CborCodec`, `MsgPackCodec` |

## 8.3 Test & Benchmark Guidance

- **Fuzzing untrusted inputs**: fuzz `load_vobj`, `unmarshal_fn`, and `mmap_vzbuf` with truncated headers, forged `RelPtr` offsets, and unregistered type IDs; assert every invalid input returns `Err(ERR_SER_*)` with zero panics or OOB reads.
- **Zero-copy benchmark**: compare `load_vobj` vs `mmap_vzbuf` cold-read latency on a 100 MB struct array (`mmap_vzbuf` must be `O(1)` `< 1 us`).

## 8.4 Migration table: C / C++ / Java / Python / Rust to Vetra

| Upstream | Symbol | Vetra | Status |
| :--- | :--- | :--- | :--- |
| C | `fwrite/fread` of structs, `mmap`'d structs, `XDR`, `ASN.1 DER` libs | `.vzbuf` (`ZeroCopyView`) for raw layout; `bit_cast`-based `Pod` casts in memory ops; ASN.1 in the crypto/PKI libs | mapped |
| C++ | `Boost.Serialization`, `cereal`, `protobuf`, `FlatBuffers`, `Cap'n Proto`, `msgpack-c`, `nlohmann::json::to_cbor/to_msgpack/to_bson` | `Serialize`/`Deserialize` + `VbwCodec`/`ProtobufWireCodec`/`FlatBufCodec`/`CborCodec`/`MsgPackCodec`/`BsonCodec`; Cap'n Proto via `.vzbuf` (same relocatable-arena idea, different layout) | covered |
| Java | `Serializable`, `Externalizable`, `ObjectOutputStream/ObjectInputStream`, `readObject/writeObject`, `serialVersionUID`, `ObjectInputFilter`, Jackson `ObjectMapper`, Kryo, Avro | `.vobj` (+ `TypeRegistry` as the always-on `ObjectInputFilter`); `Serializable` hooks N-A; Jackson/Gson/Avro in the file libraries | covered / N-A |
| Python | `pickle.dump/load/dumps/loads` (protocols 0-5), `pickle.Pickler/Unpickler` (`persistent_id`, `dispatch_table`), `copyreg`, `marshal.dump/load/dumps/loads`, `shelve`, `json`, `cbor2`, `msgpack`, `dill`, `cloudpickle` | `.vobj` / `save_vobj` / `to_bytes`; `persistent_id` -> `$@ser(with)`; `.vmar` / `marshal_*`; `shelve` -> `$std::db` key-value store; `dill`/`cloudpickle` (closure/code pickling) **N-A**: code is shipped as `.vmar` after verification, never as data | covered / N-A |
| Rust | `serde` (`Serialize`, `Deserialize`, `Serializer`, `Deserializer`, `Visitor`, derive attributes), `bincode`, `postcard`, `rmp-serde`, `ciborium`, `rkyv` (`Archive`, `bytecheck`), `abomonation` | Section 3 traits (the `Visitor` pattern is internal to generated code), VBW (`bincode`/`postcard` role), `.vzbuf` (`rkyv` role, validation always on) | covered |

| Not provided | Reason |
| :--- | :--- |
| Native pickle of functions, lambdas, classes by reference | would require executing or resolving arbitrary code on load |
| Java-style custom `readObject` | arbitrary code at decode time |
| Unverified (`unsafe`) zero-copy access | `mmap_vzbuf` always validates; `$unsafe` access to a *validated and sealed* arena is the only fast path |
| Self-modifying archives | artifacts are immutable once published (rename); updates write a new artifact |

## 8.5 Tests and benchmarks

```vetra
$@derive(Serialize, Deserialize)
$struct: Node { $@ser(id: 1) $var: label: string; $@ser(id: 2) $var: next: Option[$arc[Node]]; }

$test: "cycle_roundtrip_preserves_identity" {
    $var: $arc[Node] a <- $arc::new(Node { label: "a", next: None });
    $var: $arc[Node] b <- $arc::new(Node { label: "b", next: Some(a.clone()) });
    a.set_next(Some(b.clone()));                                     # a <-> b cycle
    $var: Vector[u8] raw <- to_bytes(&a, &SerializeOptions { cycle_policy: CyclePolicy::PreserveRef })?;
    $var: $arc[Node] back <- from_bytes[$arc[Node]](&raw)?;
    $assert($arc::ptr_eq(&back, back.next().unwrap().next().unwrap()));   # identity restored, not duplicated
}

$test: "error_on_cycle_policy" {
    $var: $arc[Node] a <- make_self_loop();
    $assert(to_bytes(&a, &SerializeOptions { cycle_policy: CyclePolicy::ErrorOnCycle }).unwrap_err().kind == SerializeErrorKind::ERR_SER_009);
}

$test: "forged_length_prefix_is_rejected_before_allocation" {
    $var: Vector[u8] evil <- vbw_seq_header(u64::MAX / 2u64);       # claims 2^63 elements
    $var: SerializeError e <- from_bytes[Vector[u64]](&evil).unwrap_err();
    $assert(e.kind == SerializeErrorKind::ERR_SER_012);
    # the decoder reserved nothing: limits are checked before any reserve() call
}

$test: "canonical_encoding_is_bit_identical" {
    $var: HashMap[str, u64] m1 <- build_map(0u64); $var: HashMap[str, u64] m2 <- build_map(1u64);   # same content, different insertion order
    $var: SerializeOptions o <- SerializeOptions { canonical: true };
    $assert(to_bytes(&m1, &o)? == to_bytes(&m2, &o)?);
}

$test: "vzbuf_forged_relptr_rejected" {
    $var: Vector[u8] arena <- build_arena_with_relptr_delta(0x7FFF_FFFF_FFFFi64);
    $assert(validate_arena[SessionSnapshot](&arena, 0u64).unwrap_err().kind == SerializeErrorKind::ERR_SER_018);
}

$test: "aead_tamper_detected" {
    $var: Vector[u8] raw <- to_bytes(&sample(), &SerializeOptions { aead_alg: "xchacha20" })?;
    raw[100] <- raw[100] ^ 1u8;
    $assert(from_bytes[SessionSnapshot](&raw).unwrap_err().kind == SerializeErrorKind::ERR_SER_006);
}

$bench: "vbw_encode_1m_structs"(iterations: 20, warmup: 3) {
    $var: Vector[Sample] v <- make_samples(1_000_000u);
    black_box(to_bytes(&v, &SerializeOptions { compress: "none" })?);
}

$bench: "vzbuf_open_validate_100mb"(iterations: 10, warmup: 1) {
    black_box(mmap_vzbuf[BigRoot]("bench/100mb.vzbuf").await_blocking_in_test()?);
}
```

> **PENDING CONVENTION (R2-C3-02)**: `await_blocking_in_test()` (test-only blocking wait on a `$handle`) is the same proposal as in [`std-algorithms-library.md`](std-algorithms-library.md) Section 45.5.

Fuzzing: `load_vobj`, `from_bytes`, `unmarshal_fn`, `verify_vmar_bytecode`, `validate_arena`, the CBOR/MsgPack/BSON/Protobuf/FlatBuffers decoders and the sandboxed pickle reader are fuzz targets with the corpus seeded from valid artifacts plus structure-aware mutations (flip one header field, extend a length prefix, rewrite one `RelPtr`); invariants: no panic, no out-of-bounds read, no allocation above the configured limits, `Err` kind in the documented set. Property tests: `from_bytes(to_bytes(x)) == x` for all derive-able test types including generics, nested `Option`, enums with every variant shape, and cyclic graphs under `PreserveRef`.

# ADDENDUM (add-only): PYTHON `pickle` MISSING NAMES

Vetra never executes code on load; these names map to the closed-registry model above. New names PENDING numbers in the `SerializeError` band.

| Python | Vetra | Notes |
| :--- | :--- | :--- |
| `HIGHEST_PROTOCOL` `DEFAULT_PROTOCOL` | `$const OBJECT_FORMAT_HIGHEST: uint16`, `OBJECT_FORMAT_DEFAULT: uint16` | versions of `.vobj`; the legacy pickle protocols 0 to 5 are read only (`from_pickle_sandboxed`) |
| `PickleError` `PicklingError` `UnpicklingError` | `ERR_SER_PICKLE_ERROR`, `ERR_SER_PICKLING` (object cannot be encoded), `ERR_SER_UNPICKLING` (corrupt or disallowed stream) | `ERR_SER_030` stays for gadget opcodes |
| `dump(obj, file, protocol)` `dumps` `load(file)` `loads` | `dump_vobj`, `to_bytes`, `load_vobj`, `from_bytes` | existing |
| `Pickler(file, protocol)` | `$class: "ObjectWriter" { $method:"dump"[T](&T v) -> Result[void, SerializeError]; $method:"clear_memo"() -> void; $field: Option[Fn] persistent_id; $field: Option[Fn] reducer_override; }` | `persistent_id` returns an external reference token; `reducer_override` replaces the per-type encode hook for one writer (the typed `dispatch_table` of Python) |
| `Pickler.dispatch_table` | `ObjectWriter.type_encoders: $map[TypeId, EncodeFn]` | registered per type from the `TypeRegistry` |
| `Pickler.fast` | none | memo always on |
| `Pickler.persistent_id(obj)` | field above | |
| `Unpickler(file, fix_imports, encoding, errors, buffers)` | `$class: "ObjectReader" { $method:"load"[T]() -> Result[T, SerializeError]; $field: Option[Fn] persistent_load; $field: &TypeRegistry allowlist; }` | `find_class` is replaced by the allowlist: type outside it gives `ERR_SER_UNPICKLING` |
| `Unpickler.find_class` | `allowlist.resolve(str module, str name) -> Result[TypeId, SerializeError]` | |
| `PickleBuffer` | `$cls: "ObjectBuffer" { $method:"raw"() -> &$buf[u8]; $method:"release"() -> void; }` | out-of-band buffers (protocol 5 parity) |
| `reducer_override(obj)` | `ObjectWriter.reducer_override` | returns `Option[Reduction]`; `Reduction { TypeId t; $list[Value] args; }` rebuilt only through registered constructors |
| `copyreg` registry | existing | |

Tests: round trip with `reducer_override` for a custom type; `persistent_id`/`persistent_load` pair; allowlist rejection raises `ERR_SER_UNPICKLING`; `ObjectBuffer` zero-copy; format version constants.


## Additional source libraries: binary formats (add-only mapping rows)

Libraries of the same function that were not yet named in this document. Each maps to the existing public names of this module family; no new module is created.

| Source library | What it does | Vetra equivalent |
| :--- | :--- | :--- |
| `pyorc` | reads and writes ORC columnar files | columnar file readers of the parquet and arrow module (row group and stripe model) |
| `bitstruct` | bit level packing of fields to bytes | field packing with `bit_fields` (`bf_ibits`, `bf_mvbits`) over the byte buffer functions |
| `kaitaistruct` | runtime of declarative binary format descriptions | struct pack and unpack descriptions of the serialization module; descriptions as data tables |


## Added constant tables (add-only)

Integer constants that were listed as missing names, added as data tables in the module (`$pub $module`, Linux values taken from a CPython 3.14 run on Linux, names as in the source module; names already defined elsewhere in the library tree were skipped).

| Table file | Source module | Constants added |
| :--- | :--- | :--- |
| `core/serialization_marshal/pickle_opcodes.vtra` | pickle opcodes (prefix PICKLE_, byte values) | 68 |

## Value container mapping
The module's storage values map onto the unified value container (part `marshal_container` of the library):

* SerDoc value tree (null, bool, int, uint, float, str, bytes, numtext, array, map): one struct record; pre order nodes, each a uint kind then payload; floats as 64 bit float scalars; functions `ser_to_container`, `ser_from_container`.

The marshal dump bytes (VMAR) are unchanged. None is the kind number, not a void segment (the record helper has no void put). Non canonical NaN float patterns are refused; keep such payloads as bytes. Nested records are not used (flat pre order). Float data is passed as bit patterns; the container refuses non canonical NaN.
