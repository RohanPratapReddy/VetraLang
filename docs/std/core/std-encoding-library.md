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
    $fn:"parse"(string json_text) -> Result<JsonValue, string>;
    $fn:"parse_simd"(&$buf[u8] json_bytes) -> Result<JsonValue, string>;
    $fn:"stringify"(&JsonValue root_value, bool pretty_print) -> string;
}
```

---

# 3. BINARY FORMATS: PROTOBUF & MESSAGEPACK ($std::encoding::proto & msgpack)

## 1. Protocol Buffers Varint Engine
```vetra
$class: "ProtobufCodec" {
    $fn:"encode_varint_u64"(u64 value, &mut $buf[u8] output) -> u32;
    $fn:"decode_varint_u64"(&$buf[u8] input, &mut u64 cursor) -> Result<u64, string>;
    $fn:"encode_zigzag_i64"(i64 value) -> u64;
    $fn:"decode_zigzag_i64"(u64 value) -> i64;
}
```

## 2. MessagePack Zero-Copy Codec
```vetra
$class: "MsgPackCodec" {
    $fn:"serialize"[T](&T object) -> Result<$buf[u8], string>;
    $fn:"deserialize"[T](&$buf[u8] data) -> Result<T, string>;
}
```

---

# 4. TRANSCODING, `base64`/`binascii`/`quopri`/`codecs` & UNICODE VALIDATION ($std::encoding::base64, codec, cbor & unicode)

Full parity with Python's `base64` (`b64`, `b32`, `b32hex`, `b16`, `b85`, `a85`, `z85`), `binascii` (`hexlify`/`unhexlify`, `crc32`, `crc_hqx`), `quopri`, `codecs` (`Codec`, `IncrementalEncoder`, `IncrementalDecoder`, error handlers `strict`/`ignore`/`replace`/`backslashreplace`/`surrogateescape`, BOM constants), plus RFC 8949 `CborCodec` and `BsonCodec`:

```vetra
$enum: CodecErrorPolicy : u8 { Strict = 0, Ignore = 1, Replace = 2, BackslashReplace = 3, SurrogateEscape = 4 }

$class: "Base64Codec" {
    $fn:"encode"(&$buf[u8] data, bool url_safe) -> string;
    $fn:"decode"(string base64_str) -> Result<$buf[u8], string>;
    $fn:"b32encode"(&$buf[u8] data, bool hex_alphabet <- false) -> string;
    $fn:"b32decode"(string s, bool casefold <- false) -> Result<$buf[u8], string>;
    $fn:"b85encode"(&$buf[u8] data, bool adobe_a85 <- false) -> string;
    $fn:"b85decode"(string s, bool adobe_a85 <- false) -> Result<$buf[u8], string>;
    $fn:"z85encode"(&$buf[u8] data) -> string;
    $fn:"z85decode"(string s) -> Result<$buf[u8], string>;
}

$class: "HexCodec" {
    $fn:"encode"(&$buf[u8] data) -> string;
    $fn:"decode"(string hex_str) -> Result<$buf[u8], string>;
    $fn:"crc32"(&$buf[u8] data, u32 value <- 0) -> u32;
    $fn:"crc_hqx"(&$buf[u8] data, u16 init_crc <- 0) -> u16;
    $fn:"quopri_encode"(&$buf[u8] data, bool quotetabs <- false) -> $buf[u8];
    $fn:"quopri_decode"(&$buf[u8] data) -> $buf[u8];
}

$class: "CborCodec" {                          # RFC 8949 Concise Binary Object Representation (cbor2 parity)
    $fn:"dumps"[T](&T value) -> Result<$buf[u8], string>;
    $fn:"loads"[T](&$buf[u8] data) -> Result<T, string>;
}

$class: "UnicodeTranscoder" {                  # Python codecs module parity + BOM constants
    $fn:"encode_with_policy"(string text, string encoding, CodecErrorPolicy errors) -> Result<$buf[u8], string>;
    $fn:"decode_with_policy"(&$buf[u8] bytes, string encoding, CodecErrorPolicy errors) -> Result<string, string>;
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
    $var: Result<JsonValue, string> parse_result <- JsonParser.parse(json_payload);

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
