# STANDARD SERIALIZATION, TRANSCODING & FORMATS LIBRARY ($std::encoding)

- **NOTE**: This specification defines the complete Standard Serialization, Transcoding & Formats Library (`$std::encoding`, aliased as `$std::format`). It covers high-throughput SIMD JSON parsing, binary Protocol Buffers, MessagePack, Base64/Hex encoding, and Unicode UTF-8/16/32 transcoding. For dedicated file-backed format handlers, streaming readers/writers, DOMs, and security-hardened container codecs, see the `$std:$file:*` modules (`std-file-*-library.md`: `$std:$file:csv`, `$std:$file:json`, `$std:$file:excel`, `$std:$file:textdoc`, `$std:$file:config`, `$std:$file:markup`, `$std:$file:columnar`, `$std:$file:office`, `$std:$file:archive`, `$std:$file:binaryfmt`, `$std:$file:media`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$std::encoding` bridges structured application data and binary network/disk streams:

| Sub-Namespace | Core Formats & Codecs | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$std::encoding::json`** | SIMD-accelerated 2-stage JSON parser (simdjson architecture) | `$vmem.$tier0_cache` / `$vmem.$tier2_dram` |
| **`$std::encoding::proto`**| Protocol Buffers binary encoder/decoder with varint optimization | `$vmem.$tier2_dram` |
| **`$std::encoding::msgpack`**| Zero-copy binary MessagePack serialization | `$vmem.$tier2_dram` |
| **`$std::encoding::base64`** | AVX2/NEON SIMD-accelerated Base64 and Base64URL encoders | `$vmem.$tier0_cache` |
| **`$std::encoding::hex`** | High-speed hexadecimal binary encoding and decoding | `$vmem.$tier0_cache` |
| **`$std::encoding::unicode`**| UTF-8 validation, UTF-16/UTF-32 transcoding, Byte Order Marks (BOM) | `$vmem.$tier0_cache` |

---

# 2. SIMD-ACCELERATED JSON PARSING ($std::encoding::json)

Provides gigabyte-per-second JSON parsing via two distinct vector stages:
1. **Stage 1 (Structural Indexing)**: Scans 64 bytes per cycle with AVX-512 to build a bitmask of structural characters (`{`, `}`, `[`, `]`, `:`, `,`, quotes).
2. **Stage 2 (Tape Construction)**: Assembles a contiguous structural tape without heap-allocating DOM node trees.

```vetra
$enum: JsonType {
    Null,
    Boolean(bool),
    Integer(i64),
    Float(f64),
    StringVal(string),
    ArrayVal($list<JsonValue>),
    ObjectVal($dict<string, JsonValue>)
}

$class: "JsonValue" {
    $field: JsonType internal_val;

    $fn:"get"(string key) -> Option<&JsonValue>;
    $fn:"at"(u64 index) -> Option<&JsonValue>;
    $fn:"as_string"() -> Option<string>;
    $fn:"as_i64"() -> Option<i64>;
    $fn:"as_f64"() -> Option<f64>;
    $fn:"as_bool"() -> Option<bool>;
}

$class: "JsonParser" {
    $fn:"parse"(string json_text) -> Result[JsonValue, string];
    $fn:"parse_simd"(&$buf[u8] json_bytes) -> Result[JsonValue, string];
    $fn:"stringify"(&JsonValue root_value, bool pretty_print) -> string;
}
```

---

# 3. BINARY FORMATS: PROTOBUF & MESSAGEPACK ($std::encoding::proto & msgpack)

## 1. Protocol Buffers Varint Engine
```vetra
$class: "ProtobufCodec" {
    $fn:"encode_varint_u64"(u64 value, &mut $buf[u8] output) -> u32;
    $fn:"decode_varint_u64"(&$buf[u8] input, &mut u64 cursor) -> Result[u64, string];
    $fn:"encode_zigzag_i64"(i64 value) -> u64;
    $fn:"decode_zigzag_i64"(u64 value) -> i64;
}
```

## 2. MessagePack Zero-Copy Codec
```vetra
$class: "MsgPackCodec" {
    $fn:"serialize"[T](&T object) -> Result[$buf[u8], string];
    $fn:"deserialize"[T](&$buf[u8] data) -> Result[T, string];
}
```

---

# 4. TRANSCODING, `base64`/`binascii`/`quopri`/`codecs` & UNICODE VALIDATION ($std::encoding::base64, codec, cbor & unicode)

Full parity with Python's `base64` (`b64`, `b32`, `b32hex`, `b16`, `b85`, `a85`, `z85`), `binascii` (`hexlify`/`unhexlify`, `crc32`, `crc_hqx`), `quopri`, `codecs` (`Codec`, `IncrementalEncoder`, `IncrementalDecoder`, error handlers `strict`/`ignore`/`replace`/`backslashreplace`/`surrogateescape`, BOM constants), plus RFC 8949 `CborCodec` and `BsonCodec`:

```vetra
@error_band("E13480..E13499", discr: "external")
$enum: CodecErrorPolicy : u8 { Strict = 0, Ignore = 1, Replace = 2, BackslashReplace = 3, SurrogateEscape = 4 }

$class: "Base64Codec" {
    $fn:"encode"(&$buf[u8] data, bool url_safe) -> string;
    $fn:"decode"(string base64_str) -> Result[$buf[u8], string];
    $fn:"b32encode"(&$buf[u8] data, bool hex_alphabet <- false) -> string;
    $fn:"b32decode"(string s, bool casefold <- false) -> Result[$buf[u8], string];
    $fn:"b85encode"(&$buf[u8] data, bool adobe_a85 <- false) -> string;
    $fn:"b85decode"(string s, bool adobe_a85 <- false) -> Result[$buf[u8], string];
    $fn:"z85encode"(&$buf[u8] data) -> string;
    $fn:"z85decode"(string s) -> Result[$buf[u8], string];
}

$class: "HexCodec" {
    $fn:"encode"(&$buf[u8] data) -> string;
    $fn:"decode"(string hex_str) -> Result[$buf[u8], string];
    $fn:"crc32"(&$buf[u8] data, u32 value <- 0) -> u32;
    $fn:"crc_hqx"(&$buf[u8] data, u16 init_crc <- 0) -> u16;
    $fn:"quopri_encode"(&$buf[u8] data, bool quotetabs <- false) -> $buf[u8];
    $fn:"quopri_decode"(&$buf[u8] data) -> $buf[u8];
}

$class: "CborCodec" {                          # RFC 8949 Concise Binary Object Representation (cbor2 parity)
    $fn:"dumps"[T](&T value) -> Result[$buf[u8], string];
    $fn:"loads"[T](&$buf[u8] data) -> Result[T, string];
}

$class: "UnicodeTranscoder" {                  # Python codecs module parity + BOM constants
    $fn:"encode_with_policy"(string text, string encoding, CodecErrorPolicy errors) -> Result[$buf[u8], string];
    $fn:"decode_with_policy"(&$buf[u8] bytes, string encoding, CodecErrorPolicy errors) -> Result[string, string];
    $fn:"validate_utf8"(&$buf[u8] bytes) -> bool;
    $fn:"utf8_to_utf16"(string utf8_str) -> $list<u16>;
    $fn:"utf16_to_utf8"(&$list<u16> utf16_words) -> string;
    $fn:"utf8_to_utf32"(string utf8_str) -> $list<u32>;
}
```

---

# 5. FORMAL STATE MACHINE: SIMD JSON PARSER LIFECYCLE ($stmac)

The two-stage parsing lifecycle is modeled by **`json_simd_parser_fsm`**.
- **Strict Invariant**: In all state machine models, **every individual state MUST strictly be defined as an individual `$struct`**.

```vetra
# Definition of individual state structs
$struct: $state_json_uninit {
    $id: 0;
    $name: "JSON_UNINITIALIZED";
    $desc: "Input buffer bound; parser state initialized";
}

$struct: $state_json_tape_allocated {
    $id: 1;
    $name: "TAPE_ALLOCATED";
    $desc: "Contiguous 64-bit structural tape allocated in fast DRAM";
}

$struct: $state_json_simd_indexing {
    $id: 2;
    $name: "SIMD_INDEXING_STAGE1";
    $desc: "AVX-512 vector scan identifying quotes, escapes, and delimiters";
}

$struct: $state_json_structural_parsing {
    $id: 3;
    $name: "STRUCTURAL_PARSING_STAGE2";
    $desc: "Walking structural bitmask to populate tape elements";
}

$struct: $state_json_dom_built {
    $id: 4;
    $name: "DOM_TREE_BUILT";
    $desc: "Valid JSON DOM object assembled; ready for navigation";
}

$struct: $state_json_syntax_error {
    $id: 5;
    $name: "SYNTAX_ERROR";
    $desc: "Malformed token, unmatched brace, or illegal escape character";
}

# State machine declaration
$stmac: ($name <- "json_simd_parser_fsm"; $model <- "simd-parser") {
    $current_state: &$state_json_uninit;

    $transition: ($from <- &$state_json_uninit, $to <- &$state_json_tape_allocated, $guard <- (buffer_ready == true)) {
        $current_state <- &$state_json_tape_allocated;
    }

    $transition: ($from <- &$state_json_tape_allocated, $to <- &$state_json_simd_indexing, $guard <- (stage1_begin == true)) {
        $current_state <- &$state_json_simd_indexing;
    }

    $transition: ($from <- &$state_json_simd_indexing, $to <- &$state_json_structural_parsing, $guard <- (bitmask_built == true)) {
        $current_state <- &$state_json_structural_parsing;
    }

    $transition: ($from <- &$state_json_structural_parsing, $to <- &$state_json_dom_built, $guard <- (parse_complete == true)) {
        $current_state <- &$state_json_dom_built;
    }

    $transition: ($from <- &$state_json_structural_parsing, $to <- &$state_json_syntax_error, $guard <- (invalid_syntax == true)) {
        $current_state <- &$state_json_syntax_error;
    }
}
```

---

# 6. HARDWARE SIMD JSON & TRANSCODING PIPELINE ($pl)

```vetra
$pl: ($name <- "simd_json_two_stage_pipeline"; $pipelining <- "parallel"; $parallelism <- "SIME") {
    $stage: "avx512_structural_scan" { $pico_routine: "build_quote_delim_bitmask"() -> void {} }
    $stage: "tape_materialization"   { $micro_routine: "emit_contiguous_tape_nodes"() -> void {} }
}
```

---

# 7. EXPORT DECLARATIONS ($export)

Public APIs conforming to the 22-category taxonomy:

```vetra
$export: {
    $obj: {
        JsonValue,
        JsonParser,
        ProtobufCodec,
        MsgPackCodec,
        Base64Codec,
        HexCodec,
        CborCodec,
        UnicodeTranscoder
    };
    $struct: {
        $state_json_uninit,
        $state_json_tape_allocated,
        $state_json_simd_indexing,
        $state_json_structural_parsing,
        $state_json_dom_built,
        $state_json_syntax_error
    };
    $enum: {
        JsonType,
        CodecErrorPolicy
    };
    $stmac: {
        json_simd_parser_fsm
    };
    $pl: {
        simd_json_two_stage_pipeline
    }
}
```

---

# 8. PRACTICAL INGESTION & USAGE EXAMPLES

## 1. High-Throughput SIMD JSON Parsing
```vetra
at $env:$path::$default <- "std.encoding" get { "JsonParser", "JsonValue" }

$fn:"process_telemetry_payload"(string json_payload) -> void {
    $var: Result[JsonValue, string] parse_result <- JsonParser.parse(json_payload);

    $match (parse_result) {
        Ok(dom) -> {
            string node_id <- dom.get("node_id").unwrap().as_string().unwrap();
            f64 temperature <- dom.get("metrics").unwrap().get("temp").unwrap().as_f64().unwrap();
            $std::io::println("Telemetry: Node {node_id} Temperature = {temperature} C");
        },
        Err(err) -> $std::io::println("JSON Parse Error: {err}")
    }
}
```

---

# 9. EXTENDED API REFERENCE: BOM CONSTANTS, EDGE CASES, ERRORS & PARITY (`$std::encoding`)

## 1. BOM Constants & Incremental Streaming Codecs

```vetra
$const: $arr[u8:3] BOM_UTF8     <- [0xEF, 0xBB, 0xBF];
$const: $arr[u8:2] BOM_UTF16_LE <- [0xFF, 0xFE];
$const: $arr[u8:2] BOM_UTF16_BE <- [0xFE, 0xFF];
$const: $arr[u8:4] BOM_UTF32_LE <- [0xFF, 0xFE, 0x00, 0x00];
$const: $arr[u8:4] BOM_UTF32_BE <- [0x00, 0x00, 0xFE, 0xFF];

$class: "IncrementalEncoder" {
    $fn:"new"(string encoding, CodecErrorPolicy errors <- CodecErrorPolicy::Strict) -> Result[IncrementalEncoder, EncodingError];
    $fn:"encode"(string chunk, bool final <- false) -> Result[$buf[u8], EncodingError];
    $fn:"reset"() -> void;
}

$class: "IncrementalDecoder" {
    $fn:"new"(string encoding, CodecErrorPolicy errors <- CodecErrorPolicy::Strict) -> Result[IncrementalDecoder, EncodingError];
    $fn:"decode"(&$buf[u8] chunk, bool final <- false) -> Result[string, EncodingError];
    $fn:"reset"() -> void;
}
```

## 2. Edge Cases & RFC Compliance

- **JSON (RFC 8259)**: `JsonParser` rejects trailing commas, comments, `NaN`/`Infinity`, and unescaped control bytes `< 0x20`. Maximum nesting depth defaults to `1024` (`ERR_ENC_003` on overflow) to prevent stack exhaustion. Surrogate pairs (`\uD800`..`\uDFFF`) are validated and combined into UTF-8; lone surrogates fail with `ERR_ENC_002`.
- **Protobuf Varint**: `decode_varint_u64` reads at most 10 bytes; an 11th byte or premature EOF fails with `ERR_ENC_005` (`VARINT_OVERFLOW_OR_TRUNCATED`).
- **Base64 / Base32 / Hex**: `Base64Codec.decode` accepts standard (`+/`) and URL-safe (`-_`) alphabets; invalid padding or non-alphabet bytes fail with `ERR_ENC_006`. `Z85Codec` requires input length divisible by 4 (encode) and 5 (decode).
- **UTF-8 Validation**: `UnicodeTranscoder.validate_utf8` rejects overlong encodings, UTF-16 surrogates (`U+D800..U+DFFF`), and code points `> U+10FFFF` in a single SIMD pass.

## 3. Error Codes (`ERR_ENC_001`–`ERR_ENC_010`)

```vetra
$struct: EncodingError {
    $field: u32 code;
    $field: string error_id;
    $field: u64 byte_offset;
    $field: string message;
}
```

| Code | Name | Trigger |
| :--- | :--- | :--- |
| `ERR_ENC_001` | `JSON_SYNTAX_ERROR` | Malformed token, unclosed string/array/object, or trailing garbage |
| `ERR_ENC_002` | `JSON_INVALID_ESCAPE_OR_SURROGATE` | Invalid `\uXXXX` escape or unpaired UTF-16 surrogate |
| `ERR_ENC_003` | `JSON_DEPTH_EXCEEDED` | Nesting depth exceeded configured limit (default 1024) |
| `ERR_ENC_004` | `INVALID_UTF8_SEQUENCE` | Truncated multi-byte sequence, overlong encoding, or code point `> U+10FFFF` |
| `ERR_ENC_005` | `VARINT_OVERFLOW_OR_TRUNCATED` | Protobuf varint exceeds 10 bytes or hits EOF mid-varint |
| `ERR_ENC_006` | `INVALID_BASE64_OR_HEX` | Non-alphabet character or invalid length/padding |
| `ERR_ENC_007` | `MSGPACK_OR_CBOR_TYPE_MISMATCH` | Deserialized tag does not match target type `T` |
| `ERR_ENC_008` | `UNKNOWN_CHARSET_ENCODING` | Unsupported encoding name passed to `UnicodeTranscoder` |
| `ERR_ENC_009` | `INCOMPLETE_MULTIBYTE_EOF` | `IncrementalDecoder.decode(chunk, final: true)` ends mid-codepoint |
| `ERR_ENC_010` | `OUTPUT_BUFFER_TOO_SMALL` | Caller-supplied destination buffer cannot hold encoded output |

## 4. Thread-Safety, Ownership & Platform Notes

- **Stateless codecs**: `JsonParser`, `ProtobufCodec`, `MsgPackCodec`, `Base64Codec`, `HexCodec`, `CborCodec`, and `UnicodeTranscoder` static methods are stateless, re-entrant, and `Send + Sync`.
- **Stateful incremental codecs**: `IncrementalEncoder` / `IncrementalDecoder` are `Send` only (hold internal partial-sequence buffer).
- **SIMD dispatch**: `JsonParser.parse_simd` and `Base64Codec` dynamically select AVX-512, AVX2, or AArch64 NEON via `__comp_isa__` / CPUID, falling back to 64-bit SWAR on scalar targets.

## 5. Parity with Other Standard Libraries & Test Guidance

| Feature | C | C++ | Python | Rust | Java | Vetra (`$std::encoding`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| SIMD JSON | `yyjson` | `simdjson` | `json` / `orjson` | `serde_json` | `Jackson` | `JsonParser` (2-stage SIMD) |
| Protobuf / MsgPack / CBOR | `protobuf-c` | `protobuf` | `cbor2`, `msgpack` | `prost`, `rmp`, `ciborium` | `protobuf-java` | `ProtobufCodec`, `MsgPackCodec`, `CborCodec` |
| Base64 / Base32 / Base85 | `libb64` | Boost.Beast | `base64` | `base64` | `java.util.Base64` | `Base64Codec` |
| Hex / CRC32 | – | – | `binascii`, `quopri` | `hex`, `crc32fast` | `HexFormat` | `HexCodec` |
| Unicode / Incremental | `iconv` | `<codecvt>` (depr.) | `codecs` | `encoding_rs` | `StandardCharsets` | `UnicodeTranscoder`, `Incremental*` |

- **Test guidance**: run the JSONTestSuite (`y_` / `n_` / `i_` corpus), fuzz `ProtobufCodec.decode_varint_u64` on 1..12-byte random inputs, and verify `IncrementalDecoder` fed 1 byte at a time matches one-shot `decode_with_policy`.

```vetra
at $env:$path::$default <- "std.encoding" get { "Base64Codec", "ProtobufCodec", "UnicodeTranscoder" }

$fn:"verify_varint_and_b64"() -> Result[bool, string] {
    $var: $buf[u8] raw <- $buf[u8].new(16u);
    $var: u32 written <- ProtobufCodec.encode_varint_u64(300u, &mut raw);
    $var: u64 cursor <- 0u;
    $var: u64 decoded <- ProtobufCodec.decode_varint_u64(&raw.slice(0u, written), &mut cursor)?;
    $var: string b64 <- Base64Codec.encode(&raw.slice(0u, written), true);
    $var: $buf[u8] unb64 <- Base64Codec.decode(b64)?;
    $ret Ok(decoded == 300u && unb64.len() == written);
}
```
