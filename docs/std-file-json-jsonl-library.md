# JSON, JSONL, JSON5, GEOJSON & SCHEMA FILES LIBRARY ($std:$file:json)

- **NOTE**: This specification defines the complete **JSON, JSON Lines (NDJSON), JSON5/JSONC, GeoJSON, Pointer, Patch & Schema Validation File Library** (`$std:$file:json`, `$default` scope), extending core SIMD codecs in [`std-encoding-library.md`](std-encoding-library.md) for file-backed streaming, mmap DOM navigation, transactional log tailing, RFC 6901 Pointer, RFC 6902 Patch, and Draft-2020-12 Schema validation.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

| Sub-Namespace | Formats & Standards | `$vmem` Tier Affinity |
| :--- | :--- | :--- |
| **`$std:$file:json::dom`** | `.json`, `.geojson`, On-Demand SIMD tape DOM, `Decimal128`/`BigInt` numbers, `DupKeyPolicy` | `$vmem.$tier0_cache` / `$tier2_dram` |
| **`$std:$file:json::jsonl`** | `.jsonl`, `.ndjson` streaming line reader, byte-offset checkpointed tailer & append journal | `$vmem.$tier2_dram` -> `$tier5_storage` |
| **`$std:$file:json::config`** | `.json5`, `.jsonc` comment-, trailing-comma- & span-preserving editor | `$vmem.$tier2_dram` |
| **`$std:$file:json::query`** | RFC 6901 Pointer (`/a/b/0`), RFC 6902 JSON Patch (`add`/`remove`/`replace`/`test`), Merge Patch (RFC 7396) | Stack / Zero-copy views |
| **`$std:$file:json::schema`** | JSON Schema Draft-2020-12 compiled validator + `$std::generics` Serde derives | `.rodata` / Compiled matcher |

---

# 2. FILE DOM, NUMBER PRECISION & JSON5/JSONC COMMENTS (`$std:$file:json::dom` & `config`)

```vetra
$enum: JsonDialect : uint8 {
    Rfc8259Strict = 0,   # Standard strict JSON
    JsonLines     = 1,   # One valid JSON value per '\n' line (.jsonl / .ndjson)
    JsoncComments = 2,   # '//' and '/* */' comments + trailing commas
    Json5Extended = 3,   # Unquoted keys, hex literals, multiline strings, comments
    GeoJsonRfc7946 = 4
}

$enum: DupKeyPolicy : uint8 { RejectError = 0, KeepFirst = 1, KeepLast = 2 }

$struct: JsonReadOptions {
    $field: JsonDialect dialect;
    $field: usize max_nesting_depth;          # Default 256 (stack/DoS bomb protection)
    $field: DupKeyPolicy duplicate_keys;
    $field: bool preserve_comments_and_spans; # Enables lossless round-trip on tsconfig/settings files
    $field: bool arbitrary_precision_numbers;
}

$cls: ($name <- "JsonFile") {
    $static $method: "open_mmap"(str path, JsonReadOptions opts) -> Result[JsonDocument, FileFormatError];
    $static $method: "parse_typed"[T: JsonDeserialize](str path, JsonReadOptions opts) -> Result[T, FileFormatError];
    $static $method: "write_pretty"[T: JsonSerialize](str path, const &T obj, uint8 indent_spaces) -> Result[void, SystemError];
    $static $method: "write_compact"[T: JsonSerialize](str path, const &T obj) -> Result[void, SystemError];
}
```

---

# 3. STREAMING `.jsonl` READER, TAILER & CHECKPOINTED APPENDER (`$std:$file:json::jsonl`)

Designed for multi-gigabyte ML training corpora, audit trails, and structured log streams without loading the whole file into memory:

```vetra
$struct: JsonlCheckpoint {
    $field: uint64 file_inode;
    $field: uint64 byte_offset;
    $field: uint64 line_number;
}

$cls: ($name <- "JsonlStreamReader") {
    $static $method: "open"(str path, JsonReadOptions opts) -> Result[JsonlStreamReader, SystemError];
    $static $method: "resume_from"(str path, JsonlCheckpoint ckpt) -> Result[JsonlStreamReader, SystemError];
    $method: "next_line"[T: JsonDeserialize]() -> Result[Option[T], FileFormatError];
    $method: "checkpoint"() -> JsonlCheckpoint;
}

$cls: ($name <- "JsonlAppender") {
    $static $method: "open_append"(str path, bool fsync_per_batch) -> Result[JsonlAppender, SystemError];
    $method: "append"[T: JsonSerialize](const &T item) -> Result[uint64, IoFailure];
    $method: "append_batch"[T: JsonSerialize](const &[T] items) -> Result[usize, IoFailure];
    $method: "sync"() -> Result[void, IoFailure];
}
```

---

# 4. JSON POINTER (RFC 6901), PATCH (RFC 6902) & SCHEMA VALIDATION (`$std:$file:json::query` & `schema`)

```vetra
$enum: JsonPatchOpKind : uint8 { Add = 0, Remove = 1, Replace = 2, Move = 3, Copy = 4, Test = 5 }

$struct: JsonPatchOp {
    $field: JsonPatchOpKind op;
    $field: String path;             # RFC 6901 pointer e.g. "/spec/replicas"
    $field: Option[String] from_path;
    $field: Option[JsonValue] value;
}

$cls: ($name <- "JsonDocument") {
    $method: "pointer"(str rfc6901_ptr) -> Option[&JsonValue];
    $method: "apply_patch"(const &[JsonPatchOp] ops) -> Result[void, FileFormatError];
    $method: "merge_patch"(const &JsonValue rfc7396_patch) -> void;
}

$cls: ($name <- "JsonSchemaValidator") {
    $static $method: "compile_from_file"(str schema_path) -> Result[JsonSchemaValidator, FileFormatError];
    $method: "validate"(const &JsonDocument doc) -> Result[void, Vec[DiagnosticReport]];
}
```

---

# 5. FORMAL STATE MACHINE: CHECKPOINTED JSONL APPENDER (`jsonl_stream_appender_fsm`)

- **Strict Invariant**: Every individual state MUST strictly be defined as an individual `$struct: $state_*`.

```vetra
$struct: $state_jsonl_closed      { $id: 0; $name: "JSONL_HANDLE_CLOSED"; }
$struct: $state_jsonl_ready       { $id: 1; $name: "JSONL_READY_APPEND"; $cursor_bytes: uint64; }
$struct: $state_jsonl_simd_valid  { $id: 2; $name: "JSONL_SIMD_VALIDATED_LINE"; }
$struct: $state_jsonl_synced      { $id: 3; $name: "JSONL_FSYNC_COMMITTED"; }
$struct: $state_jsonl_corrupt_eol { $id: 4; $name: "JSONL_TORN_LINE_TRUNCATED"; }

$stmac: ($name <- "jsonl_stream_appender_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_jsonl_closed;

    $transition: ($from <- &$state_jsonl_closed, $to <- &$state_jsonl_ready, $guard <- (file_locked == true)) {
        $current_state <- &$state_jsonl_ready;
    }
    $transition: ($from <- &$state_jsonl_ready, $to <- &$state_jsonl_simd_valid, $guard <- (single_line_json_ok == true)) {
        $current_state <- &$state_jsonl_simd_valid;
    }
    $transition: ($from <- &$state_jsonl_ready, $to <- &$state_jsonl_corrupt_eol, $guard <- (torn_tail_detected == true)) {
        $current_state <- &$state_jsonl_corrupt_eol;
    }
    $transition: ($from <- &$state_jsonl_corrupt_eol, $to <- &$state_jsonl_ready, $guard <- (truncated_to_last_nl == true)) {
        $current_state <- &$state_jsonl_ready;
    }
    $transition: ($from <- &$state_jsonl_simd_valid, $to <- &$state_jsonl_synced, $guard <- (nvme_flush_ok == true)) {
        $current_state <- &$state_jsonl_synced;
    }
}
```

---

# 6. EXPORT DECLARATIONS ($export)

```vetra
$export: {
    $enum:   { JsonDialect, DupKeyPolicy, JsonPatchOpKind },
    $struct: { JsonReadOptions, JsonlCheckpoint, JsonPatchOp, $state_jsonl_closed, $state_jsonl_ready, $state_jsonl_simd_valid, $state_jsonl_synced, $state_jsonl_corrupt_eol },
    $obj:    { JsonFile, JsonlStreamReader, JsonlAppender, JsonDocument, JsonSchemaValidator },
    $stmac:  { jsonl_stream_appender_fsm }
}
```

---

# 7. RFC 7946 GEOJSON SPATIAL INDEXING, SIMD TAPE PIPELINE & END-TO-END WORKED EXAMPLE

```vetra
$struct: $state_jsonl_rotated_reopened {
    $id: 5;
    $name: "JSONL_INODE_ROTATION_REOPENED";
    $new_inode: uint64;
}

$struct: GeoJsonFeatureCollection {
    $field: Arr[float64:4] bbox_wgs84;
    $field: usize feature_count;
    $fn:"validate_rfc7946_right_hand_rule"(&self) -> Result[void, FileFormatError];
}

$@Hod: "vmem_tier"($tier0_cache)
$fn: "parse_simd_json_tape_pipeline"($ref(&$vmem) json_bytes, JsonReadOptions opts) -> Result[JsonDocument, FileFormatError] {
    $pl: (serial, SIME) {
        $stage: "stage1_structural_index_bitmask" {
            # AVX-512 UTF-8 validation + backslash escape & structural character bitmask discovery
        }
        $stage: "stage2_tape_builder_and_number_parse" {
            # Eisel-Lemire fast float64 parsing + flat 64-bit structural tape assembly
        }
    }
    $ret JsonFile::open_mmap("in_memory.json", opts);
}

$fn: "entry_json_jsonl_worked_example"() -> i32 {
    $var: JsonlAppender log <- JsonlAppender::open_append("logs/events.jsonl", true).unwrap();
    $var: JsonlCheckpoint ckpt <- JsonlCheckpoint { file_inode: 1u64, byte_offset: 0u64, line_number: 0u64 };
    log.sync().unwrap();
    $ret 0;
}
```
