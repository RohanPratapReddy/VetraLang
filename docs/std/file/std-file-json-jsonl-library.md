# JSON, JSONL, JSON5, GEOJSON & SCHEMA FILES LIBRARY ($std:$file:json)

- **NOTE**: This specification defines the complete **JSON, JSON Lines (NDJSON), JSON5/JSONC, GeoJSON, Pointer, Patch & Schema Validation File Library** (`$std:$file:json`, `$default` scope), extending core SIMD codecs in [`std-encoding-library.md`](../core/std-encoding-library.md) for file-backed streaming, mmap DOM navigation, transactional log tailing, RFC 6901 Pointer, RFC 6902 Patch, and Draft-2020-12 Schema validation. For `DataFrame`/`Series` JSON ingestion (`read_json`, `json_normalize`) and orientation exports (`to_json`), see [`$std::dataframe`](../db/std-dataframe-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

| Sub-Namespace | Formats & Standards | `$vmem` Tier Affinity |
| :--- | :--- | :--- |
| **`$std:$file:json::dom`** | `.json`, `.geojson`, Python `json` parity (`load`/`loads`, `dump`/`dumps`, `JSONDecoder`, `JSONEncoder`, `JSONDecodeError`), SIMD tape DOM | `$vmem.$tier0_cache` / `$tier2_dram` |
| **`$std:$file:json::jsonl`** | `.jsonl`, `.ndjson` streaming reader (`jsonlines`), `ijson` SAX event parser (`IJsonParser`), byte-offset checkpointed tailer & appender | `$vmem.$tier2_dram` -> `$tier5_storage` |
| **`$std:$file:json::config`** | `.json5`, `.jsonc` comment-, trailing-comma- & span-preserving editor | `$vmem.$tier2_dram` |
| **`$std:$file:json::query`** | RFC 6901 Pointer (`/a/b/0`), RFC 6902 JSON Patch (`add`/`remove`/`replace`/`test`), Merge Patch (RFC 7396), JSONPath | Stack / Zero-copy views |
| **`$std:$file:json::schema`** | JSON Schema Draft-2020-12 compiled validator (`Draft202012Validator`, `FormatChecker`, `ValidationError`) + Serde derives | `.rodata` / Compiled matcher |

---

# 2. PYTHON `json` STDLIB PARITY, FILE DOM, PRECISION & JSON5/JSONC (`$std:$file:json::dom` & `config`)

Full parity with Python's `json` stdlib (`load`, `loads`, `dump`, `dumps`, `JSONDecoder`, `JSONEncoder`, `raw_decode`, `JSONDecodeError`, hooks) plus SIMD memory-mapped tape DOM (`orjson` / `simdjson` speed), `Decimal128` / `BigInt` arbitrary precision, `Json5Extended`, and GeoJSON RFC 7946:

```vetra
$enum: JsonDialect : uint8 {
    Rfc8259Strict = 0,   # Standard strict JSON
    JsonLines     = 1,   # One valid JSON value per '\n' line (.jsonl / .ndjson)
    JsoncComments = 2,   # '//' and '/* */' comments + trailing commas
    Json5Extended = 3,   # Unquoted keys, hex literals, multiline strings, comments
    GeoJsonRfc7946 = 4
}

$enum: DupKeyPolicy : uint8 { RejectError = 0, KeepFirst = 1, KeepLast = 2 }

$struct: JSONDecodeError {
    $field: String msg;
    $field: String doc;
    $field: usize pos;
    $field: usize lineno;
    $field: usize colno;
}

$struct: JsonReadOptions {
    $field: JsonDialect dialect;
    $field: usize max_nesting_depth;          # Default 256 (stack/DoS bomb protection)
    $field: DupKeyPolicy duplicate_keys;
    $field: bool preserve_comments_and_spans; # Enables lossless round-trip on tsconfig/settings files
    $field: bool arbitrary_precision_numbers;
    $field: bool allow_nan;                   # Python json allow_nan (NaN, Infinity, -Infinity)
    $field: bool strict_control_chars;        # Python JSONDecoder strict flag (reject unescaped control chars)
}

$struct: JsonEncoderOptions {
    $field: bool skipkeys;                    # Python json skipkeys
    $field: bool ensure_ascii;                # Python json ensure_ascii (default true / configurable false)
    $field: bool check_circular;              # Python json check_circular cycle guard
    $field: bool allow_nan;
    $field: bool sort_keys;
    $field: Option[usize] indent;
    $field: (String, String) separators;      # Default (", ", ": ") or compact (",", ":")
}

$cls: ($name <- "JSONDecoder") {
    $attr: strict: bool;
    $attr: opts: JsonReadOptions;

    $static $method: "new"(JsonReadOptions opts) -> JSONDecoder;
    $method: "decode"(str s) -> Result[JsonValue, JSONDecodeError];
    $method: "raw_decode"(str s, usize idx) -> Result[(JsonValue, usize), JSONDecodeError];
    $method: "decode_with_hooks"(str s, Fn[(Map[String, JsonValue]) -> JsonValue] object_hook, Fn[(str) -> JsonValue] parse_float, Fn[(str) -> JsonValue] parse_int, Fn[(str) -> JsonValue] parse_constant) -> Result[JsonValue, JSONDecodeError];
}

$cls: ($name <- "JSONEncoder") {
    $attr: opts: JsonEncoderOptions;

    $static $method: "new"(JsonEncoderOptions opts) -> JSONEncoder;
    $method: "encode"(const &JsonValue obj) -> Result[String, FileFormatError];
    $method: "iterencode"(const &JsonValue obj) -> JsonTokenChunkIter;
    $method: "default_fallback"(const &Any obj) -> Result[JsonValue, FileFormatError];
}

$cls: ($name <- "JsonFile") {
    $static $method: "load"[R: Reader](R fp, JsonReadOptions opts) -> Result[JsonValue, JSONDecodeError];
    $static $method: "loads"(str s, JsonReadOptions opts) -> Result[JsonValue, JSONDecodeError];
    $static $method: "dump"[W: Writer](const &JsonValue obj, W fp, JsonEncoderOptions opts) -> Result[void, IoFailure];
    $static $method: "dumps"(const &JsonValue obj, JsonEncoderOptions opts) -> Result[String, FileFormatError];
    $static $method: "open_mmap"(str path, JsonReadOptions opts) -> Result[JsonDocument, FileFormatError];
    $static $method: "parse_typed"[T: JsonDeserialize](str path, JsonReadOptions opts) -> Result[T, FileFormatError];
    $static $method: "write_pretty"[T: JsonSerialize](str path, const &T obj, uint8 indent_spaces) -> Result[void, SystemError];
    $static $method: "write_compact"[T: JsonSerialize](str path, const &T obj) -> Result[void, SystemError];
}
```

---

# 3. STREAMING `.jsonl` & `ijson` SAX EVENT PARSER (`$std:$file:json::jsonl`)

Designed for multi-gigabyte ML training corpora, audit trails, and incremental SAX event streaming without loading the whole document into memory:

```vetra
$enum: IJsonEventKind : uint8 { StartMap = 0, EndMap = 1, MapKey = 2, StartArray = 3, EndArray = 4, Null = 5, Boolean = 6, Number = 7, StringVal = 8 }

$struct: IJsonEvent {
    $field: String prefix;
    $field: IJsonEventKind event;
    $field: JsonValue value;
}

$struct: JsonlCheckpoint {
    $field: uint64 file_inode;
    $field: uint64 byte_offset;
    $field: uint64 line_number;
}

$cls: ($name <- "IJsonParser") {
    $static $method: "parse"[R: Reader](R stream) -> IJsonEventIter;                    # ijson.parse(f)
    $static $method: "items"[R: Reader](R stream, str prefix) -> IJsonItemIter;         # ijson.items(f, "rows.item")
    $static $method: "kvitems"[R: Reader](R stream, str prefix) -> IJsonKvIter;         # ijson.kvitems(f, "meta")
}

$cls: ($name <- "JsonlStreamReader") {
    $static $method: "open"(str path, JsonReadOptions opts) -> Result[JsonlStreamReader, SystemError];
    $static $method: "resume_from"(str path, JsonlCheckpoint ckpt) -> Result[JsonlStreamReader, SystemError];
    $method: "next_line"[T: JsonDeserialize]() -> Result[Option[T], FileFormatError];
    $method: "next_value"() -> Result[Option[JsonValue], FileFormatError];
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

# 4. JSON POINTER (RFC 6901), PATCH (RFC 6902), JSONPATH & DRAFT-2020-12 SCHEMA (`$std:$file:json::query` & `schema`)

```vetra
$enum: JsonPatchOpKind : uint8 { Add = 0, Remove = 1, Replace = 2, Move = 3, Copy = 4, Test = 5 }

$struct: JsonPatchOp {
    $field: JsonPatchOpKind op;
    $field: String path;             # RFC 6901 pointer e.g. "/spec/replicas"
    $field: Option[String] from_path;
    $field: Option[JsonValue] value;
}

$struct: SchemaValidationError {
    $field: String message;
    $field: Vec[String] instance_path;
    $field: Vec[String] schema_path;
    $field: String validator;
}

$cls: ($name <- "JsonPointer") {
    $static $method: "parse"(str rfc6901_ptr) -> Result[JsonPointer, FileFormatError];
    $method: "resolve"(const &JsonValue doc) -> Result[&JsonValue, FileFormatError];
    $method: "set"(mut &JsonValue doc, JsonValue val) -> Result[void, FileFormatError];
}

$cls: ($name <- "JsonDocument") {
    $method: "pointer"(str rfc6901_ptr) -> Option[&JsonValue];
    $method: "jsonpath"(str jsonpath_expr) -> Result[Vec[&JsonValue], FileFormatError];
    $method: "apply_patch"(const &[JsonPatchOp] ops) -> Result[void, FileFormatError];
    $static $method: "make_diff"(const &JsonValue src, const &JsonValue dst) -> Vec[JsonPatchOp];
    $method: "merge_patch"(const &JsonValue rfc7396_patch) -> void;
}

$cls: ($name <- "JsonSchemaValidator") {
    $static $method: "compile_from_file"(str schema_path) -> Result[JsonSchemaValidator, FileFormatError];
    $static $method: "from_schema_value"(const &JsonValue schema) -> Result[JsonSchemaValidator, FileFormatError];
    $method: "is_valid"(const &JsonValue instance) -> bool;
    $method: "validate"(const &JsonDocument doc) -> Result[void, Vec[SchemaValidationError]];
    $method: "iter_errors"(const &JsonValue instance) -> Vec[SchemaValidationError];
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
    $enum:   { JsonDialect, DupKeyPolicy, IJsonEventKind, JsonPatchOpKind },
    $struct: { JSONDecodeError, JsonReadOptions, JsonEncoderOptions, IJsonEvent, JsonlCheckpoint, JsonPatchOp, SchemaValidationError, GeoJsonFeatureCollection, $state_jsonl_closed, $state_jsonl_ready, $state_jsonl_simd_valid, $state_jsonl_synced, $state_jsonl_corrupt_eol },
    $obj:    { JSONDecoder, JSONEncoder, JsonFile, IJsonParser, JsonlStreamReader, JsonlAppender, JsonPointer, JsonDocument, JsonSchemaValidator },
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

---

# 8. SUPPLEMENTAL REFERENCE: ERROR TAXONOMY, OWNERSHIP, EDGE CASES, CROSS-LANGUAGE MAP & TEST/BENCH GUIDANCE (`$std::$file::json`)

## 1. Error Taxonomy (`JsonError`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `JsonError` -> `@error_band("E8600..E8619")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E8600..E8619")
$enum: JsonError : u16 {
    SyntaxError         = 8600,   # Unexpected token, trailing comma in strict RFC 8259, or unclosed string
    InvalidUtf8         = 8601,   # Non-UTF-8 byte or unpaired UTF-16 surrogate (\uD800..\uDFFF)
    DepthExceeded       = 8602,   # Nesting depth > max_depth (default 128)
    DuplicateKey        = 8603,   # Repeated object key under DupKeyPolicy::RejectError
    InvalidNumber       = 8604,   # NaN/Infinity in strict RFC 8259 or integer overflow
    PointerNotFound     = 8605,   # RFC 6901 JsonPointer target missing
    PatchTestFailed     = 8606,   # RFC 6902 "test" operation mismatch
    SchemaViolation     = 8607    # Instance failed JsonSchemaValidator draft 2020-12 check
}
```

## 2. Ownership, Thread-Safety & Complexity

| Type / Class | Ownership & Memory | Thread-Safety | Complexity | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `JsonDocument` | Owns SIMD structural tape + string arena in `$vmem.$tier2_dram` | `Send + Sync` (immutable read); `&mut self` for patch | Parse O(bytes) (~2–4 GB/s AVX-512); lookup O(1) array / O(keys) object | Eisel-Lemire fast float64 parsing |
| `IJsonParser` | Streaming pull parser over bounded ring buffer | `&mut self` | O(1) RAM, O(bytes) I/O | Suitable for multi-GB JSON files |
| `JsonlStreamReader` / `JsonlAppender` | Owns file descriptor + checkpoint inode/offset | `&mut self` | O(line_bytes) | Truncates torn trailing line on crash recovery |
| `JsonSchemaValidator` | Compiled DFA/AST schema | `Send + Sync`; `validate` takes `&self` | O(instance_nodes) | Share across worker threads |

## 3. Edge Cases & Normative Behaviors

| Case | Required Behavior |
| :--- | :--- |
| Duplicate object keys | `DupKeyPolicy::LastWins` (RFC 8259 default), `FirstWins`, or `RejectError` |
| `NaN` / `Infinity` floats | Rejected in `Rfc8259Strict`; allowed only in `Json5` / `AllowNan` dialect |
| Deeply nested `[[[[...` | Aborts at `max_depth` (default 128) with `DepthExceeded` (prevents stack overflow) |
| `JsonlAppender` torn write after power loss | `jsonl_stream_appender_fsm` truncates incomplete trailing line to last `\n` before appending |
| RFC 6901 `~0` and `~1` escapes | Decoded in order: `~1` -> `/`, then `~0` -> `~` |

## 4. Cross-Language Equivalence Map

| Concept | Vetra (`$std::$file::json`) | C (`yyjson` / `cJSON`) | C++ (`simdjson` / `nlohmann::json`) | Python (`json` / `orjson` / `ijson`) | Rust (`serde_json` / `simd-json`) | Java (`Jackson` / `Gson`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| DOM / Tape | `JsonDocument` | `yyjson_doc` | `simdjson::ondemand::document` | `orjson.loads` | `serde_json::Value` | `JsonNode` |
| Streaming SAX/pull | `IJsonParser` | `yajl` | `simdjson::ondemand` | `ijson.parse` | `serde_json::Deserializer` | `JsonParser` |
| JSON Pointer / Patch | `JsonPointer`, `apply_patch` | `yyjson_ptr_get` | `nlohmann::json_pointer` | `jsonpointer` / `jsonpatch` | `json_patch` | `JsonPointer` |
| JSON Schema | `JsonSchemaValidator` | N/A | `json-schema-validator` | `jsonschema` | `jsonschema` | `networknt/json-schema-validator` |

## 5. Test & Benchmark Guidance

```vetra
$test: "json_pointer_and_rfc6902_patch" {
    $var: JsonDocument doc <- JSONDecoder::decode_str("{\"a\":{\"b\":1}}")?;
    $var: JsonPointer ptr <- JsonPointer::parse("/a/b")?;
    assert_true(ptr.resolve(&doc.root())?.as_i64() == Some(1i64));
}

$bench: "simd_json_parse_1mib" {
    $var: $buf[u8] payload <- read_file_bytes("testdata/1mib.json")?;
    $var: JsonDocument _ <- parse_simd_json_tape_pipeline(&payload, JsonReadOptions::default())?;
}
```
