# JSON, JSONL, JSON5, GEOJSON & SCHEMA FILES LIBRARY ($std:$file:json)

- **NOTE**: This specification defines the complete **JSON, JSON Lines (NDJSON), JSON5/JSONC, GeoJSON, Pointer, Patch & Schema Validation File Library** (`$std:$file:json`, `$default` scope), extending core SIMD codecs in [`std-encoding-library.md`](../core/std-encoding-library.md) for file-backed streaming, mmap DOM navigation, transactional log tailing, RFC 6901 Pointer, RFC 6902 Patch, and Draft-2020-12 Schema validation. For `DataFrame`/`Series` JSON ingestion (`read_json`, `json_normalize`) and orientation exports (`to_json`), see [`$std::dataframe`](../db/std-dataframe-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.

- **NOTE (round 2)**: receiver notation of the `$cls` bodies is the implicit-receiver form of this file (gap `R2-A5-02`); the file-backed methods are in awaited form (gap `R2-F4-02`, see section 8.1); errors are the typed enum `JsonError` (section 8.2).

> **PENDING CONVENTION (R2-F4-02)**: awaited-form signatures for file/network-backed methods written without `$async`/`$handle` (execution-class section of this file). Needs owner confirmation that a sync-looking `$method` that performs I/O is an implicit ASYNC call awaited at the call site.

## Table of contents

1. Architecture; 2. `json` parity, DOM, precision, JSON5/JSONC; 3. JSONL and SAX streaming; 4. Pointer, Patch, JSONPath, Schema; 5. JSONL appender FSM; 6. exports; 7. GeoJSON, SIMD tape pipeline, worked example; 7B. data model, numbers, conformance, JCS, pull reader/stream writer, typed derives, JSONPath, schema policy, config editor; 8. extended reference (8.1 execution classes, 8.2 `JsonError`, 8.3 ownership, 8.4 edge cases, 8.5 security, 8.6 platform, 8.7 migration, 8.8 tests, 8.9 links)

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
    JsoncComments = 2,   # line (double-slash) and block comments + trailing commas
    Json5Extended = 3,   # Unquoted keys, hex literals, multiline strings, comments
    GeoJsonRfc7946 = 4
}

$enum: DupKeyPolicy : uint8 { RejectError = 0, KeepFirst = 1, KeepLast = 2 }   # default KeepLast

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
    $field: bool i_json;                      # RFC 7493 I-JSON restrictions (see 7B.2)
    $field: bool lenient_surrogates;          # replace lone surrogates with U+FFFD instead of ERR_JSON_INVALID_UTF8
    $field: usize max_bytes;                  # 0 = unlimited
    $field: usize max_line_bytes;             # JSONL record limit, default 16 MiB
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
    $method: "encode"(const &JsonValue obj) -> Result[String, JsonError];
    $method: "iterencode"(const &JsonValue obj) -> JsonTokenChunkIter;
    $method: "default_fallback"(const &Any obj) -> Result[JsonValue, JsonError];
}

$cls: ($name <- "JsonFile") {
    $static $method: "load"[R: Reader](R fp, JsonReadOptions opts) -> Result[JsonValue, JSONDecodeError];
    $static $method: "loads"(str s, JsonReadOptions opts) -> Result[JsonValue, JSONDecodeError];
    $static $method: "dump"[W: Writer](const &JsonValue obj, W fp, JsonEncoderOptions opts) -> Result[void, AnyError];
    $static $method: "dumps"(const &JsonValue obj, JsonEncoderOptions opts) -> Result[String, JsonError];
    $static $method: "open_mmap"(str path, JsonReadOptions opts) -> Result[JsonDocument, JsonError];
    $static $method: "parse_typed"[T: JsonDeserialize](str path, JsonReadOptions opts) -> Result[T, JsonError];
    $static $method: "write_pretty"[T: JsonSerialize](str path, const &T obj, uint8 indent_spaces) -> Result[void, AnyError];
    $static $method: "write_compact"[T: JsonSerialize](str path, const &T obj) -> Result[void, AnyError];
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
    $static $method: "open"(str path, JsonReadOptions opts) -> Result[JsonlStreamReader, AnyError];
    $static $method: "resume_from"(str path, JsonlCheckpoint ckpt) -> Result[JsonlStreamReader, AnyError];
    $method: "next_line"[T: JsonDeserialize]() -> Result[Option[T], JsonError];
    $method: "next_value"() -> Result[Option[JsonValue], JsonError];
    $method: "checkpoint"() -> JsonlCheckpoint;
}

$cls: ($name <- "JsonlAppender") {
    $static $method: "open_append"(str path, bool fsync_per_batch) -> Result[JsonlAppender, AnyError];
    $method: "append"[T: JsonSerialize](const &T item) -> Result[uint64, AnyError];
    $method: "append_batch"[T: JsonSerialize](const &[T] items) -> Result[usize, AnyError];
    $method: "sync"() -> Result[void, AnyError];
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
    $static $method: "parse"(str rfc6901_ptr) -> Result[JsonPointer, JsonError];
    $method: "resolve"(const &JsonValue doc) -> Result[&JsonValue, JsonError];
    $method: "set"(mut &JsonValue doc, JsonValue val) -> Result[void, JsonError];
}

$cls: ($name <- "JsonDocument") {
    $method: "pointer"(str rfc6901_ptr) -> Option[&JsonValue];
    $method: "jsonpath"(str jsonpath_expr) -> Result[Vec[&JsonValue], JsonError];
    $method: "apply_patch"(const &[JsonPatchOp] ops) -> Result[void, JsonError];
    $static $method: "make_diff"(const &JsonValue src, const &JsonValue dst) -> Vec[JsonPatchOp];
    $method: "merge_patch"(const &JsonValue rfc7396_patch) -> void;
    $static $method: "from_bytes"(const &$buf[u8] bytes, JsonReadOptions opts) -> Result[JsonDocument, JsonError];   # COMPUTE; copies into the tape arena
    $static $method: "from_value"(JsonValue v) -> JsonDocument;
    $method: "to_owned"() -> JsonValue;                                                                         # detaches from the tape
    $method: "root"() -> &JsonValue;
    $method: "as_big_decimal"(str pointer) -> Option[str];                                                       # exact text of a BigNumber leaf
}

$static $fn:"JsonEncoderOptions_compact"() -> JsonEncoderOptions;     # separators (",", ":"), no indent; spelled JsonEncoderOptions::compact() in examples
$static $fn:"JsonReadOptions_default"() -> JsonReadOptions;           # Rfc8259Strict, depth 256, KeepLast, no comments/spans; spelled JsonReadOptions::default()

$cls: ($name <- "JsonSchemaValidator") {
    $static $method: "compile_from_file"(str schema_path) -> Result[JsonSchemaValidator, JsonError];
    $static $method: "from_schema_value"(const &JsonValue schema) -> Result[JsonSchemaValidator, JsonError];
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
    $transition: ($from <- &$state_jsonl_synced, $to <- &$state_jsonl_ready, $guard <- (next_record_requested == true)) {
        $current_state <- &$state_jsonl_ready;
    }
    $transition: ($from <- &$state_jsonl_ready, $to <- &$state_jsonl_rotated_reopened, $guard <- (inode_changed == true)) {
        $current_state <- &$state_jsonl_rotated_reopened;   # $state_jsonl_rotated_reopened is defined in section 7
    }
    $transition: ($from <- &$state_jsonl_rotated_reopened, $to <- &$state_jsonl_ready, $guard <- (new_file_locked == true)) {
        $current_state <- &$state_jsonl_ready;
    }
    $transition: ($from <- &$state_jsonl_ready, $to <- &$state_jsonl_closed, $guard <- (close_requested == true)) {
        $current_state <- &$state_jsonl_closed;
    }
}
```

---

# 6. EXPORT DECLARATIONS ($export)

```vetra
$export: {
    $enum:   { JsonDialect, DupKeyPolicy, IJsonEventKind, JsonPatchOpKind, JsonError, JsonTokenKind, JsonPathDialect, SchemaDraft },
    $trait:  { JsonSerialize, JsonDeserialize },
    $struct: { JsonPathLimits, JsonSchemaOptions, $state_jsonl_rotated_reopened, JSONDecodeError, JsonReadOptions, JsonEncoderOptions, IJsonEvent, JsonlCheckpoint, JsonPatchOp, SchemaValidationError, GeoJsonFeatureCollection, $state_jsonl_closed, $state_jsonl_ready, $state_jsonl_simd_valid, $state_jsonl_synced, $state_jsonl_corrupt_eol },
    $obj:    { JsonCanonicalizer, JsonPullReader, JsonStreamWriter, JsonPath, JsonSchemaCompiler, JsonConfigEditor, JSONDecoder, JSONEncoder, JsonFile, IJsonParser, JsonlStreamReader, JsonlAppender, JsonPointer, JsonDocument, JsonSchemaValidator },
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
    $fn:"validate_rfc7946_right_hand_rule"() -> Result[void, JsonError];
}

# vmem tier placement: $tier0_cache (decorator form removed; not defined by conventions, R2-D5-02)
$fn: "parse_simd_json_tape_pipeline"($ref(&$vmem) json_bytes, JsonReadOptions opts) -> Result[JsonDocument, JsonError] {
    $pl: (serial, SIME) {
        $stage: "stage1_structural_index_bitmask" {
            # AVX-512 UTF-8 validation + backslash escape & structural character bitmask discovery
        }
        $stage: "stage2_tape_builder_and_number_parse" {
            # Eisel-Lemire fast float64 parsing + flat 64-bit structural tape assembly
        }
    }
    $ret JsonDocument::from_bytes(json_bytes, opts);
}

$fn: "entry_json_jsonl_worked_example"() -> i32 {
    $var: JsonlAppender log <- JsonlAppender::open_append("logs/events.jsonl", true).unwrap();
    $var: JsonlCheckpoint ckpt <- JsonlCheckpoint { file_inode: 1u64, byte_offset: 0u64, line_number: 0u64 };
    log.sync().unwrap();
    $ret 0;
}
```

---

# 7B. DATA MODEL, NUMBERS, CONFORMANCE, JCS, PULL/STREAM WRITER, TYPED DERIVES, JSONPATH (RFC 9535), SCHEMA POLICY & CONFIG EDITOR

## 7B.1 Data model and number rules

The value type is `JsonValue` of [`std-encoding-library.md`](../core/std-encoding-library.md) section 2.1 (`Null`, `Boolean`, `Integer(i64)`, `Float(f64)`, `StringVal`, `ArrayVal`, `ObjectVal`, plus `JsonKind::UInt` and `BigNumber`); `JsonDocument` of this file is the immutable tape view over a parsed buffer and `JsonValue` the owning tree (`JsonDocument::to_owned`). Rules that this library adds on top of the encoding library:

| Topic | Rule |
| :--- | :--- |
| Integers | exact when they fit `i64` (negative) or `u64` (non-negative); otherwise nearest `f64`, ties-to-even; with `arbitrary_precision_numbers` the exact source text is kept as `BigNumber` (`as_big_decimal()`); integers beyond 2^53 are never silently rounded when the target type is `i64`/`u64` (typed deserialisation fails with `ERR_JSON_INVALID_NUMBER`) |
| `-0`, `-0.0` | float `-0.0`; typed `i64` target accepts `-0` as `0` |
| Exponent range | `1e400` -> `ERR_JSON_INVALID_NUMBER` (or `BigNumber`); `1e-400` -> `0.0` with sign preserved; subnormals preserved |
| NaN / Infinity | only when `allow_nan` (Python `json` compatible tokens `NaN`, `Infinity`, `-Infinity`) or `Json5Extended`; encoder refuses non-finite unless `allow_nan` (then emits the same tokens) |
| Strings | UTF-8 only; `\uD83D\uDE00` pairs combine; a lone surrogate escape is `ERR_JSON_INVALID_UTF8` (RFC 8259 permits it, I-JSON forbids it; Vetra is strict by default, `lenient_surrogates` replaces with U+FFFD); raw control characters < 0x20 rejected when `strict_control_chars`; BOM at file start is skipped on read (RFC 8259 section 8.1 permits ignoring), never written |
| Object member order | document order is preserved in the tape and in `JsonValue::ObjectVal` (insertion-ordered dict); `sort_keys` sorts by UTF-8 byte order (JCS sorts by UTF-16 code units: use `JsonCanonicalizer`) |
| Depth | `max_nesting_depth` default 256; exceeding it is `ERR_JSON_DEPTH_EXCEEDED` (the parser is iterative, never recurses on the native stack) |
| Size | `max_bytes` (default unlimited for files, 64 MiB for `loads` on network input) -> `ERR_JSON_SIZE_LIMIT` |

## 7B.2 Conformance

| Standard / suite | Status |
| :--- | :--- |
| RFC 8259 / ECMA-404 (JSON) | full; `Rfc8259Strict` accepts exactly the grammar |
| RFC 7493 (I-JSON) | `JsonReadOptions.i_json = true`: rejects duplicate keys, lone surrogates, numbers outside IEEE-754 double range or precision |
| JSONTestSuite (`y_*` must parse, `n_*` must fail, `i_*` implementation-defined) | CI gate: all `y_` accepted, all `n_` rejected with `ERR_JSON_SYNTAX`/`ERR_JSON_INVALID_UTF8`; every `i_` outcome is documented in the table of the test log |
| JSON5 1.0 / JSONC (VS Code dialect) | `Json5Extended`, `JsoncComments` |
| JSON Lines / NDJSON | `jsonl` sub-namespace; LF or CRLF terminators accepted, a final line without terminator is a valid record |
| RFC 6901 pointer, RFC 6902 patch, RFC 7396 merge patch | section 4 |
| RFC 8785 JCS canonical form | `JsonCanonicalizer` below |
| RFC 9535 JSONPath | `JsonPath` below (the older Goessner dialect is accepted with `JsonPathDialect::Goessner`) |
| JSON Schema 2020-12 (core, applicator, unevaluated, validation, format-annotation, content, meta-data vocabularies; `format-assertion` optional) | `JsonSchemaValidator`; Draft 7 / 2019-09 selectable via `$schema` |
| RFC 7946 GeoJSON | `GeoJsonFeatureCollection` + validators |
| RFC 7159 historic top-level scalars | allowed (RFC 8259 rule) |
| BSON / CBOR / MessagePack / UBJSON / Smile | N-A here: binary JSON codecs live in [`std-serialization-and-marshal-library.md`](../core/std-serialization-and-marshal-library.md); `JsonValue` converts losslessly to their data models |
| JWT / JWS / JWE | N-A here: see [`std-crypto-secure-transport-library.md`](../crypto/std-crypto-secure-transport-library.md) / [`std-crypto-library.md`](../crypto/std-crypto-library.md) |

## 7B.3 Canonicalisation (RFC 8785), pull reader/writer, typed derives, JSONPath, schema options, config editor

```vetra
# ---------- RFC 8785 canonical JSON ----------
$cls: "JsonCanonicalizer" {
    $static $method: "canonicalize"(const &JsonValue v) -> Result[$buf[u8], JsonError];         # COMPUTE; no insignificant whitespace; members sorted by UTF-16 code units; ECMAScript number serialisation
    $static $method: "digest_sha256"(const &JsonValue v) -> Result[$buf[u8, 32], JsonError];   # SHA-256 of the canonical bytes (signing / content addressing)
}

# ---------- pull reader (Jackson JsonParser / Gson JsonReader) ----------
$enum: JsonTokenKind : uint8 { StartObject = 0, EndObject = 1, StartArray = 2, EndArray = 3, FieldName = 4, StringValue = 5, NumberInt = 6, NumberFloat = 7, True = 8, False = 9, Null = 10, EndOfInput = 11 }
$cls: ($name <- "JsonPullReader") {
    $static $method: "new"[R: Reader](R stream, JsonReadOptions opts) -> JsonPullReader;
    $async $method: "next_token"() -> Result[JsonTokenKind, JsonError];                  # ASYNC only when the buffer needs refilling from the Reader
    $method: "current_name"() -> Option[str];
    $method: "text"() -> Option[str];
    $method: "as_i64"() -> Result[i64, JsonError];
    $method: "as_u64"() -> Result[u64, JsonError];
    $method: "as_f64"() -> Result[f64, JsonError];
    $method: "skip_children"() -> Result[void, JsonError];                              # fast-skip a sub-tree without materialising it
    $method: "location"() -> (usize, usize, usize);                                    # (byte offset, line, column)
}

# ---------- incremental writer (Jackson JsonGenerator / Gson JsonWriter) ----------
$cls: ($name <- "JsonStreamWriter") {
    $static $method: "new"[W: Writer](W sink, JsonEncoderOptions opts) -> JsonStreamWriter;
    $method: "begin_object"() -> Result[void, JsonError];
    $method: "end_object"() -> Result[void, JsonError];
    $method: "begin_array"() -> Result[void, JsonError];
    $method: "end_array"() -> Result[void, JsonError];
    $method: "name"(str key) -> Result[void, JsonError];
    $method: "value_str"(str s) -> Result[void, JsonError];
    $method: "value_i64"(i64 v) -> Result[void, JsonError];
    $method: "value_u64"(u64 v) -> Result[void, JsonError];
    $method: "value_f64"(f64 v) -> Result[void, JsonError];                             # ERR_JSON_ENCODE for NaN/Inf unless allow_nan
    $method: "value_bool"(bool v) -> Result[void, JsonError];
    $method: "value_null"() -> Result[void, JsonError];
    $method: "value_raw"(str pre_encoded_json) -> Result[void, JsonError];              # validated before splice
    $async $method: "flush"() -> Result[void, AnyError];
    $async $method: "finish"() -> Result[void, AnyError];                               # ERR_JSON_ENCODE if containers are unbalanced
}

# ---------- typed derive (reuses $@ser decorators of std-serialization) ----------
$trait: JsonSerialize   { $fn:"to_json"() -> Result[JsonValue, JsonError]; }          # blanket impl for every T: $std::serialize::Serialize
$trait: JsonDeserialize { $fn:"from_json"(const &JsonValue v) -> Result[Self, JsonError]; } # blanket impl for every T: $std::serialize::Deserialize
# Field decorators honoured: $@ser(rename: "x"), rename_all, skip, skip_if, default, flatten, deny_unknown, with, redact.
# Missing required field -> ERR_JSON_MISSING_FIELD; wrong JSON type for the field -> ERR_JSON_TYPE_MISMATCH (path of the field in the error).

# ---------- JSONPath RFC 9535 ----------
$enum: JsonPathDialect : uint8 { Rfc9535 = 0, Goessner = 1 }
$struct: JsonPathLimits { u32 max_query_len; u32 max_nodes_visited; u32 max_recursion; }     # defaults 4096 / 1_000_000 / 64: protects against `$..*..*` blow-ups
$cls: ($name <- "JsonPath") {
    $static $method: "compile"(str query, JsonPathDialect dialect) -> Result[JsonPath, JsonError];     # ERR_JSON_PATH_SYNTAX
    $method: "select"(const &JsonValue root, JsonPathLimits limits) -> Result[$list[&JsonValue], JsonError];
    $method: "select_paths"(const &JsonValue root) -> Result[$list[str], JsonError];                    # normalized paths "$['a'][0]"
    $method: "is_singular"() -> bool;
}
# RFC 9535 selectors: name `.a`/`['a']`, wildcard `*`, index `[0]`/`[-1]`, slice `[1:5:2]`, descendant `..`, filter `?(@.price < 10 && $.ok)`;
# function extensions: length(), count(), match() (I-Regexp RFC 9485), search(), value().  Regexes in match/search are RE2-class (no backtracking): see regex-parser-engine.md.

# ---------- JSON Schema policy ----------
$enum: SchemaDraft : uint8 { Draft7 = 7, Draft2019_09 = 19, Draft2020_12 = 20 }
$struct: JsonSchemaOptions {
    SchemaDraft default_draft;               # used when "$schema" is absent; Draft2020_12
    bool validate_formats;                   # format-assertion for email, uri, date-time, uuid, ipv4, ipv6, hostname, regex, json-pointer; default false (annotation only, per spec)
    bool allow_remote_refs;                  # default false: remote $ref -> ERR_JSON_REF_FORBIDDEN (no SSRF through schemas)
    $list[str] local_ref_roots;              # directories that file: refs may resolve into
    $dict[str, JsonValue] preloaded;         # URI -> schema resource (offline registry)
    u32 max_ref_depth;                       # default 64 (cycle guard, ERR_JSON_SCHEMA_COMPILE)
    bool collect_annotations;                # evaluated properties/items needed by unevaluated*; default true
}
$cls: ($name <- "JsonSchemaCompiler") {
    $static $method: "compile"(const &JsonValue schema, JsonSchemaOptions opts) -> Result[JsonSchemaValidator, JsonError];
    $static $method: "check_metaschema"(const &JsonValue schema, SchemaDraft draft) -> Result[void, $list[SchemaValidationError]];
}

# ---------- JSON5 / JSONC span-preserving config editor ----------
$cls: ($name <- "JsonConfigEditor") {
    $static $method: "parse"(str source, JsonDialect dialect) -> Result[JsonConfigEditor, JsonError];       # keeps comments, whitespace, key order, trailing commas
    $method: "get"(str pointer) -> Option[&JsonValue];
    $method: "set"(str pointer, JsonValue value) -> Result[void, JsonError];                                  # rewrites only the value span; indentation inferred from siblings
    $method: "remove"(str pointer) -> Result[void, JsonError];                                                # removes member + its trailing comma/comment on the same line
    $method: "insert_after"(str pointer, str key, JsonValue value) -> Result[void, JsonError];
    $method: "set_comment"(str pointer, str text) -> Result[void, JsonError];                                 # `#`-free: writes // line comment in JSONC/JSON5, rejected in strict JSON
    $method: "to_string"() -> str;                                                                            # byte-identical to the input when no edit was made
    $async $method: "save_atomic"(str path, bool durable) -> Result[void, AnyError];                         # tmp + fence (SYNC-GATE only if durable) + rename
}
```

---

# 8. EXTENDED API REFERENCE: EXECUTION CLASSES, ERRORS, OWNERSHIP, EDGE CASES, PARITY & TESTS (`$std:$file:json`)

## 8.1 Execution classes

| Class | APIs | Rule |
| :-: | :--- | :--- |
| **COMPUTE** | `JSONDecoder.decode/raw_decode`, `JsonFile.loads/dumps`, `JsonDocument.pointer/jsonpath/apply_patch/make_diff/merge_patch`, `JsonPointer.*`, `JsonSchemaValidator.is_valid/validate/iter_errors`, `JsonCanonicalizer.*`, `JsonConfigEditor` edits, `JsonPullReader` over an in-memory buffer | pure CPU on the caller; yields (`$yield`) every 2^20 input bytes so a 1 GiB `loads` cannot starve peers under `$tc` |
| **ASYNC** | everything touching a file/socket/`Reader`/`Writer`: `JsonFile.load/dump/open_mmap/parse_typed/write_pretty/write_compact`, `JsonlStreamReader.open/resume_from/next_line/next_value`, `JsonlAppender.open_append/append/append_batch/sync`, `IJsonParser` pulls, `JsonPullReader.next_token` on refill, `JsonStreamWriter.flush/finish`, `JsonConfigEditor.save_atomic`, `JsonSchemaCompiler` when resolving `file:` refs | return `$handle[Result[T, AnyError]]` completing via `$intr_cycle` of the I/O ring; examples use `.await` (the file-backed signatures in sections 2-4 are shown in awaited form; the concrete error is recovered with `downcast_ref[JsonError]()` / `downcast_ref[IoError]()`) |
| **SYNC-GATE** | `JsonlAppender.sync` and `save_atomic(durable: true)`: the strict durability fence (data + metadata) before the publishing rename | every other operation has no gate |

`mmap`-backed `JsonDocument` pins its pages `$tier5_storage` -> `$tier2_dram` read-only; a concurrent truncation of the file raises `ERR_JSON_SIZE_LIMIT` on access instead of faulting (the mapping holds an advisory lease; platform notes in 8.6).

## 8.2 Error enum `JsonError` (`E8600..E8619`)

> **Convention (`ERR-RANGE`)**: `JsonError` -> `@error_band("E8600..E8619")` (slot of [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) section 8.12, prefix `ERR_JSON_`). All 20 slots are used. The Python-parity struct `JSONDecodeError` is the *detail record* (message, position, line, column) attached to `ERR_JSON_SYNTAX` / `ERR_JSON_INVALID_UTF8` / `ERR_JSON_INVALID_NUMBER` / `ERR_JSON_DEPTH_EXCEEDED`; it has no code of its own (`JsonError` is the registry identity).

```vetra
@error_band("E8600..E8619")
$enum: JsonError : u16 {
    ERR_JSON_SYNTAX               = 8600,   # unexpected token, trailing comma in strict RFC 8259, unclosed string, comment in strict mode
    ERR_JSON_INVALID_UTF8         = 8601,   # non-UTF-8 byte or unpaired \uD800..\uDFFF surrogate
    ERR_JSON_DEPTH_EXCEEDED       = 8602,   # nesting depth > max_nesting_depth (default 256)
    ERR_JSON_DUPLICATE_KEY        = 8603,   # repeated key under DupKeyPolicy::RejectError or I-JSON mode
    ERR_JSON_INVALID_NUMBER       = 8604,   # NaN/Infinity in strict mode, overflow, integer does not fit target type, leading zeros
    ERR_JSON_POINTER_NOT_FOUND    = 8605,   # RFC 6901 target missing or "-" used to read
    ERR_JSON_PATCH_TEST_FAILED    = 8606,   # RFC 6902 "test" operation mismatch (patch aborted atomically)
    ERR_JSON_SCHEMA_VIOLATION     = 8607,   # instance failed JSON Schema validation
    ERR_JSON_SIZE_LIMIT           = 8608,   # max_bytes exceeded or mapped file truncated
    ERR_JSON_TORN_LINE            = 8609,   # JSONL last line unterminated / invalid after crash (recoverable by truncation)
    ERR_JSON_PATCH_INVALID        = 8610,   # unknown op, missing path/from/value, move into own child, index out of range
    ERR_JSON_PATH_SYNTAX          = 8611,   # JSONPath (RFC 9535) query does not parse or exceeds JsonPathLimits
    ERR_JSON_SCHEMA_COMPILE       = 8612,   # invalid schema, unresolvable or cyclic $ref, unsupported dialect keyword
    ERR_JSON_REF_FORBIDDEN        = 8613,   # remote $ref / file: ref outside local_ref_roots
    ERR_JSON_ENCODE               = 8614,   # unrepresentable value (NaN/Inf, cycle, non-string key, unbalanced stream writer)
    ERR_JSON_CHECKPOINT_MISMATCH  = 8615,   # JsonlCheckpoint inode/offset no longer valid for the file
    ERR_JSON_DIALECT_VIOLATION    = 8616,   # JSON5/JSONC-only construct (single quotes, hex, comments) in a stricter dialect
    ERR_JSON_TYPE_MISMATCH        = 8617,   # typed deserialisation: JSON type differs from field type
    ERR_JSON_MISSING_FIELD        = 8618,   # typed deserialisation: required field absent / unknown field under deny_unknown
    ERR_JSON_GEOJSON_INVALID      = 8619    # RFC 7946 rule violated (ring not closed, winding order, coordinate range)
}
```

| Legacy variant (round 1) | Now | Note |
| :--- | :--- | :--- |
| `SyntaxError`=8600, `InvalidUtf8`=8601, `DepthExceeded`=8602, `DuplicateKey`=8603, `InvalidNumber`=8604, `PointerNotFound`=8605, `PatchTestFailed`=8606, `SchemaViolation`=8607 | `ERR_JSON_*` of the same numbers | default depth is 256 (round 1 text said 128 in the table but 256 in the struct; fixed) |

I/O failures (`ENOENT`, `EIO`, ...) are `IoError` ([`std-io-library.md`](../core/std-io-library.md)) carried in `AnyError`; allocation failure is the allocator's `BadAlloc`.

## 8.3 Ownership, tiers, thread-safety & complexity

| Type / Class | Ownership & memory | Thread-safety | Complexity | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `JsonDocument` | owns structural tape (8 B/node) + string arena in `$tier2_dram`; mmap variant borrows pages | `Sync` for reads; patch/merge need mutating operations | parse O(bytes) (~2-4 GB/s with AVX-512 / ~1.5 GB/s NEON); `pointer` O(depth x keys) object / O(1) array; object key lookup O(log k) over sorted-key side index built lazily after 16 members | zero-copy string views valid while the document lives |
| `JsonValue` tree | owns heap nodes | `Send`; `Sync` if immutable (`$frozen`) | build O(n) | `JsonDocument::to_owned` O(n) |
| `IJsonParser` / `JsonPullReader` | bounded ring buffer (default 64 KiB, `$tier0_cache`-sized chunks) | mutating operations | O(1) RAM, O(bytes) I/O | `skip_children` is O(subtree bytes) with no allocation |
| `JsonlStreamReader` / `JsonlAppender` | owns fd + checkpoint (inode, offset, line) | mutating operations; advisory `flock` for single writer | O(line bytes) | crash recovery truncates a torn final line |
| `JsonSchemaValidator` | compiled keyword program, `.rodata`-like immutable | `Sync`; `validate` is read-only | O(instance nodes x applicable keywords); `$ref` resolved at compile time | share across routines; no per-validation allocation except error collection |
| `JsonConfigEditor` | owns the original source text + span table | mutating operations | edit O(span) + O(n) re-index of following spans | `to_string` is O(n) |

## 8.4 Edge cases & normative behaviours

| Case | Required behaviour |
| :--- | :--- |
| Duplicate object keys | `DupKeyPolicy::KeepLast` (default; Python/JS semantics), `KeepFirst`, or `RejectError` (`ERR_JSON_DUPLICATE_KEY`); I-JSON mode implies `RejectError` |
| `NaN` / `Infinity` | rejected in `Rfc8259Strict` (`ERR_JSON_INVALID_NUMBER`); allowed with `allow_nan` or `Json5Extended` |
| Very deep `[[[[...` | iterative parser aborts at `max_nesting_depth` with `ERR_JSON_DEPTH_EXCEEDED`; never overflows the native stack |
| Leading zeros (`012`), `+1`, `.5`, `1.` | `ERR_JSON_INVALID_NUMBER` in strict dialects; accepted in `Json5Extended` for `+1`, `.5`, `1.` and hex |
| Empty input / whitespace only | `ERR_JSON_SYNTAX` (position 0); empty JSONL file yields zero records |
| Trailing garbage after the value | `loads` -> `ERR_JSON_SYNTAX`; `raw_decode` returns the end index instead |
| `JsonlAppender` torn write after power loss | `jsonl_stream_appender_fsm` truncates the final incomplete line to the last `\n` before appending; the reader reports `ERR_JSON_TORN_LINE` when `repair: false` |
| JSONL line > `max_line_bytes` (default 16 MiB) | `ERR_JSON_SIZE_LIMIT` for that record; the reader can `skip_line()` and continue |
| `JsonlCheckpoint` after log rotation | inode differs -> reader reopens the new file from offset 0 and reports the rotation (`$state_jsonl_rotated_reopened`); an offset beyond EOF -> `ERR_JSON_CHECKPOINT_MISMATCH` |
| RFC 6901 `~0` and `~1` | decoded in order `~1` -> `/`, then `~0` -> `~`; any other `~x` is `ERR_JSON_POINTER_NOT_FOUND`; leading zeros in array indices are invalid |
| RFC 6902 patch failure mid-way | patch application is atomic: the document is unchanged on any error (copy-on-write of touched nodes) |
| RFC 6902 `move` from a path into its own descendant | `ERR_JSON_PATCH_INVALID` |
| RFC 7396 merge patch with `null` | deletes the member; a non-object patch replaces the target; arrays are replaced wholesale |
| JSON Schema `$ref` cycles | detected at compile time (`max_ref_depth`); a recursive schema that terminates by `type`/`properties` is allowed |
| JSON Schema `format` | annotation-only unless `validate_formats`; `regex` format uses the same dialect as `pattern` (ECMA-262 subset executed by the non-backtracking engine; lookaround/backreferences -> `ERR_JSON_SCHEMA_COMPILE`) |
| GeoJSON | RFC 7946 right-hand rule enforced for exterior rings (counter-clockwise) and holes (clockwise); antimeridian-crossing geometries are valid only when split; positions are `[lon, lat, alt?]` in WGS 84 |
| Encoding a cyclic `JsonValue` | impossible by construction (tree); `check_circular` guards `default_fallback` conversions of foreign graphs -> `ERR_JSON_ENCODE` |
| `ensure_ascii = true` | non-ASCII emitted as `\uXXXX` (surrogate pairs above U+FFFF); output is always valid UTF-8 / ASCII |

## 8.5 Security notes

- Hostile-input budgets (`max_nesting_depth`, `max_bytes`, `max_line_bytes`, `JsonPathLimits`, schema `max_ref_depth`) are on by default and are the only defence needed against billion-node, deep-nesting and regex-ReDoS inputs; every pattern runs on the linear-time engine.
- Schemas can never trigger network access unless `allow_remote_refs`; `file:` refs are confined to `local_ref_roots` (symlinks resolved before the check).
- `JsonConfigEditor.save_atomic` preserves file mode and ownership and never follows a symlink at the target path replace step.
- Numbers are parsed locale-independently (`.` decimal point always).

## 8.6 Platform & numerics notes

| Topic | Note |
| :--- | :--- |
| x86-64 | stage 1 uses AVX-512 (VBMI2 when present) or AVX2 pclmulqdq-based quote/escape mask; SSE4.2 fallback; scalar fallback bit-identical |
| ARM64 | NEON 128-bit stage 1; SVE2 path with `svmatch`/`svhistseg`; results identical to x86 |
| GPU/TPU | not used for parsing; `JsonDocument` column extraction feeds [`std-dataframe-library.md`](../db/std-dataframe-library.md) which uploads Arrow buffers |
| Float printing | shortest round-trip (Ryu/Schubfach) independent of target; `1e21` and above use exponent form like ECMAScript in `JsonCanonicalizer` |
| mmap | Linux/macOS `mmap(MAP_PRIVATE)` + `madvise(SEQUENTIAL)`; Windows file mapping; NFS/SMB mounts fall back to buffered read (no truncation lease) |
| Endianness | tape is native-endian and never persisted |

## 8.7 Migration table (upstream -> Vetra)

| Concept | Vetra | C (`yyjson`/`cJSON`/`json-c`) | C++ (`simdjson`/`nlohmann`/`RapidJSON`) | Java (`Jackson`/`Gson`/`JSON-P`) | Python (`json`/`orjson`/`ijson`/`jsonpointer`/`jsonschema`/`jsonlines`) | Rust (`serde_json`/`simd-json`/`json-patch`/`jsonschema`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| DOM | `JsonDocument`, `JsonValue` | `yyjson_doc`, `cJSON` | `ondemand::document`, `json` | `JsonNode`, `JsonElement` | `json.loads`, `orjson.loads` | `serde_json::Value` |
| Pull / SAX | `JsonPullReader`, `IJsonParser` | `yajl` | `ondemand`, SAX handler | `JsonParser`, `JsonReader` | `ijson.parse` | `Deserializer::from_reader` + `StreamDeserializer` |
| Writer | `JsonStreamWriter`, `JSONEncoder` | `yyjson_mut` | `Writer<StringBuffer>` | `JsonGenerator`, `JsonWriter` | `json.dump`, `JSONEncoder.iterencode` | `serde_json::Serializer` |
| Typed binding | `JsonSerialize/JsonDeserialize` + `$@ser` | none | `NLOHMANN_DEFINE_TYPE_*` | `ObjectMapper.readValue`, `@JsonProperty` | `dataclasses` + hooks, `pydantic` | `#[derive(Serialize, Deserialize)]` |
| Pointer / Patch / Merge | `JsonPointer`, `apply_patch`, `merge_patch` | `yyjson_ptr_*` | `json_pointer`, `json::patch` | `javax.json.JsonPointer`/`JsonPatch` | `jsonpointer`, `jsonpatch` | `json_patch`, `Value::pointer` |
| JSONPath | `JsonPath` (RFC 9535) | none | `jsoncons::jsonpath` | `Jayway JsonPath` | `jsonpath-ng` | `serde_json_path` |
| Schema | `JsonSchemaValidator` | none | `valijson`, `json-schema-validator` | `networknt`, `everit` | `jsonschema` | `jsonschema`, `valico` |
| JSONL | `JsonlStreamReader/Appender` | none | line loop | `MappingIterator` | `jsonlines`, `ndjson` | `serde_json::Deserializer::into_iter` |
| Canonical | `JsonCanonicalizer` | none | `jcs` ports | `erdtman/java-json-canonicalization` | `canonicaljson`, `rfc8785` | `serde_jcs` |
| Not provided | Python `object_pairs_hook` (use `decode_with_hooks`); `jq` filter language (use JSONPath/Pointer); JSON-LD, JSON-RPC (belong to `$std::web`); Jackson polymorphic default typing (security hazard, use tagged enums with `$@ser(tag)`) | | | | | |

## 8.8 Test & benchmark guidance

```vetra
$test: "json_pointer_resolve_and_escape_order" {
    $var: JsonValue doc <- JSONDecoder::new(JsonReadOptions::default()).decode("{\"a/b\":{\"m~n\":[10,20]}}").unwrap();
    $var: JsonPointer p <- JsonPointer::parse("/a~1b/m~0n/1").unwrap();
    assert_eq(p.resolve(&doc).unwrap().as_i64(), Some(20I64));
    assert_eq(JsonPointer::parse("/a~2").unwrap().resolve(&doc).unwrap_err(), JsonError::ERR_JSON_POINTER_NOT_FOUND);
}

$test: "rfc6902_patch_is_atomic" {
    $var: JsonValue doc <- JSONDecoder::new(JsonReadOptions::default()).decode("{\"a\":1}").unwrap();
    $var: $list[JsonPatchOp] ops <- [
        JsonPatchOp { op: JsonPatchOpKind::Replace, path: "/a", from_path: None, value: Some(JsonValue::from(2I64)) },
        JsonPatchOp { op: JsonPatchOpKind::Test, path: "/a", from_path: None, value: Some(JsonValue::from(99I64)) }
    ];
    $var: JsonDocument d <- JsonDocument::from_value(doc.clone());
    assert_eq(d.apply_patch(&ops).unwrap_err(), JsonError::ERR_JSON_PATCH_TEST_FAILED);
    assert_eq(d.pointer("/a").unwrap().as_i64(), Some(1I64));        # unchanged
}

$test: "float_roundtrip_is_bit_exact" {
    for ($var: u64 i in 0u64..1_000_000u64) {                         # 10^6 pseudo-random bit patterns (splitmix64) + subnormal edges
        $var: f64 x <- f64::from_bits(splitmix64(i));
        $var: String s <- JsonFile::dumps(&JsonValue::from(x), JsonEncoderOptions::compact()).unwrap();
        assert_eq(JsonFile::loads(&s, JsonReadOptions::default()).unwrap().as_f64().unwrap().to_bits(), x.to_bits());
    }
}

$test: "jcs_matches_rfc8785_vectors" {
    $var: JsonValue v <- JSONDecoder::new(JsonReadOptions::default()).decode("{\"b\":1.0,\"a\":[1e30,4.5,\"\\u20ac\"]}").unwrap();
    assert_eq(String::from_utf8(JsonCanonicalizer::canonicalize(&v).unwrap()).unwrap(), "{\"a\":[1e+30,4.5,\"\u{20ac}\"],\"b\":1}");
}

$bench: "simd_json_parse_1mib"(iterations: 200, warmup: 10) {
    $var: $buf[u8] payload <- read_file_bytes("testdata/1mib.json").await.unwrap();
    black_box(parse_simd_json_tape_pipeline(&payload, JsonReadOptions::default()));
}

$bench: "jsonl_append_batch_fsync_per_batch"(iterations: 20, warmup: 2) {
    $var: JsonlAppender log <- JsonlAppender::open_append("bench/events.jsonl", true).await.unwrap();
    black_box(log.append_batch(&sample_events(1000usize)).await);
}
```

Fuzz targets: strict parser (differential against the JSONTestSuite verdicts), JSONL reader with random truncation (assert recovery invariant: every complete line is preserved), patch applier (assert atomicity), schema compiler (no panics, `ERR_JSON_SCHEMA_COMPILE` only). Property test: `canonicalize(parse(canonicalize(x))) == canonicalize(x)`.

## 8.9 Cross-links

[`std-encoding-library.md`](../core/std-encoding-library.md) (SIMD codecs, `JsonValue`), [`std-serialization-and-marshal-library.md`](../core/std-serialization-and-marshal-library.md) (`$@ser`), [`std-dataframe-library.md`](../db/std-dataframe-library.md) (`read_json`), [`std-io-library.md`](../core/std-io-library.md), [`regex-parser-engine.md`](../../engines/regex-parser-engine.md), [`std-file-yaml-toml-ini-library.md`](std-file-yaml-toml-ini-library.md) (other config formats).



## Additional source libraries: config formats (add-only mapping rows)

Libraries of the same function that were not yet named in this document. Each maps to the existing public names of this module family; no new module is created.

| Source library | What it does | Vetra equivalent |
| :--- | :--- | :--- |
| `ujson` | fast json encoder and decoder | json module (same api shape: dumps, loads) |
| `msgspec` | typed fast encoding of json and message formats | json module plus serialization module with typed structs |
| `go-toml` | toml reader and writer for Go | yaml toml ini module (toml part); `tomllib` stub tracks the reader |
| `yaml.v3` | yaml reader and writer for Go | yaml toml ini module (yaml part) |
| `nlohmann/json` | json value type for C++ | json module value tree |
| `Moshi` | json adapters for Java and Kotlin | json module typed adapters (struct to json mapping) |

## Value container mapping

Storage format: the unified value container (docs/conventions/unified-value-container-format.md section 15), never used for in-memory values. Tier one `json_to_container` / `json_from_container` wraps the image unchanged and checks its sha256 on decode (ERR_VALUE_CONTAINER_INVALID_VALUE on mismatch).

| Stored | Domain and subtype |
| :--- | :--- |
| Whole image bytes (unchanged) | byte run, domain scalar subtype byte |
| Image content hash | address, content hash (sha256 and length) |
| Schema name "json_text_image", version one, kind "json_document_image" | text, uint |
| Value tree (null, bool, int, uint, float bits, text, number text, bytes, array, map) | struct record in preorder; uint kind then scalar, text or byte run, child counts (json_tree_to_container) |

Remaining: JSON Lines as a list of trees; floats are kept as bit patterns in uint scalars, not float elements.
