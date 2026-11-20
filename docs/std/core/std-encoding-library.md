# STANDARD SERIALIZATION, TRANSCODING & FORMATS LIBRARY ($std::encoding)

- **NOTE**: This specification defines the complete Standard Serialization, Transcoding & Formats Library (`$std::encoding`, aliased as `$std::format`). It covers high-throughput SIMD JSON parsing and writing, binary Protocol Buffers, MessagePack, CBOR, BSON, Base16/32/58/64/85 text-to-binary encodings, percent-encoding, and Unicode UTF-8/16/32 and legacy charset transcoding with incremental codecs. For dedicated file-backed format handlers, streaming readers/writers, DOMs, and security-hardened container codecs, see the `$std:$file:*` modules (`std-file-*-library.md`: `$std:$file:csv`, `$std:$file:json`, `$std:$file:excel`, `$std:$file:textdoc`, `$std:$file:config`, `$std:$file:markup`, `$std:$file:columnar`, `$std:$file:office`, `$std:$file:archive`, `$std:$file:binaryfmt`, `$std:$file:media`); for object-graph serialization (`Serialize`/`Deserialize` derive, VBW, `.vzbuf`, pickle/marshal), see [`std-serialization-and-marshal-library.md`](std-serialization-and-marshal-library.md); for checksums (CRC, Adler-32) see [`std-hash-library.md`](std-hash-library.md); for compression see [`std-compress-library.md`](std-compress-library.md); for string types and formatting see [`std-strings-and-format-library.md`](std-strings-and-format-library.md).
- **NOTE (execution model)**: encode/decode/parse/validate functions operate on in-memory buffers and are pure-local `COMPUTE`: no blocking, no SYNC-GATE. `ASYNC` operations (returning `$handle[...]`, completing through `$intr` / `$intr_cycle`) are exactly: `JsonParser.parse_file_async`, `JsonStreamParser` (an `AsyncIterator` of `JsonEvent`), `NdjsonReader.next_async`, and `transcode_stream_async` (they read from files/sockets/far tiers). Errors: `EncodingErrorKind` (band `E14000..E14019`, Section 11.3).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden in user-facing code and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

## TABLE OF CONTENTS

1. Architecture & Sub-Namespace Layout
2. SIMD-Accelerated JSON (`$std::encoding::json`)
3. Binary Formats: Protocol Buffers, MessagePack, CBOR, BSON
4. Text-to-Binary Encodings: Base64/32/16/58/85, Quoted-Printable, Percent-Encoding, Codecs & Unicode
5. Formal State Machine: SIMD JSON Parser Lifecycle (`$stmac`)
6. Hardware SIMD JSON & Transcoding Pipeline (`$pl`)
7. Export Declarations (`$export`)
8. Practical Ingestion & Usage Examples
9. Limits, Security & Resource Policy
10. Platform, SIMD Dispatch & Numerics
11. Extended API Reference: BOM Constants, Edge Cases, Errors, Thread-Safety
12. Parity & Migration Tables
13. Tests & Benchmarks (`$test:` / `$bench:`)

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$std::encoding` bridges structured application data and binary network/disk streams:

| Sub-Namespace | Core Formats & Codecs | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$std::encoding::json`** | SIMD-accelerated 2-stage JSON parser (simdjson architecture), writer, number codec | `$vmem.$tier0_cache` / `$vmem.$tier2_dram` |
| **`$std::encoding::proto`**| Protocol Buffers binary encoder/decoder with varint optimization, wire reader/writer | `$vmem.$tier2_dram` |
| **`$std::encoding::msgpack`**| Zero-copy binary MessagePack serialization incl. ext types and timestamp | `$vmem.$tier2_dram` |
| **`$std::encoding::cbor`** | RFC 8949 CBOR incl. deterministic encoding, tags, indefinite lengths | `$vmem.$tier2_dram` |
| **`$std::encoding::bson`** | BSON documents (MongoDB wire types) | `$vmem.$tier2_dram` |
| **`$std::encoding::base64`** | AVX2/NEON SIMD-accelerated Base64 and Base64URL encoders, Base32, Base58, Base85 | `$vmem.$tier0_cache` |
| **`$std::encoding::hex`** | High-speed hexadecimal binary encoding and decoding, hexdump | `$vmem.$tier0_cache` |
| **`$std::encoding::percent`** | RFC 3986 percent-encoding, `application/x-www-form-urlencoded` | `$vmem.$tier0_cache` |
| **`$std::encoding::codec`** | charset codecs (WHATWG Encoding Standard set), incremental codecs, error policies | `$vmem.$tier0_cache` |
| **`$std::encoding::unicode`**| UTF-8 validation, UTF-16/UTF-32 transcoding, Byte Order Marks (BOM) | `$vmem.$tier0_cache` |

`$vmem` has six canonical tiers (`$tier0_cache` .. `$tier5_storage`); the documents/tapes produced by the JSON parser live on `$tier2_dram` unless the input exceeds the `$tier0_cache` budget, and `parse_file_async` can keep the tape on `$tier3_cxl`. Tier aliases follow [`containers-and-constants.md`](../../conventions/containers-and-constants.md).

---

# 2. SIMD-ACCELERATED JSON PARSING ($std::encoding::json)

Provides gigabyte-per-second JSON parsing via two distinct vector stages:
1. **Stage 1 (Structural Indexing)**: Scans 64 bytes per cycle with AVX-512 to build a bitmask of structural characters (`{`, `}`, `[`, `]`, `:`, `,`, quotes). A parallel pass validates UTF-8 (Section 4.4) and marks escaped quotes with the carry-less-multiply prefix-XOR trick (`PCLMULQDQ` / `PMULL`).
2. **Stage 2 (Tape Construction)**: Assembles a contiguous structural tape without heap-allocating DOM node trees. The walk is iterative (explicit depth-indexed stack of `u32`, no recursion), so the nesting limit is a policy limit, not a stack-exhaustion limit.

The parser conforms to RFC 8259: only UTF-8, no comments, no trailing commas, no `NaN`/`Infinity`, no leading zeros, no unescaped control bytes `< 0x20`. JSON5/JSONC dialects, JSON Lines files, Pointer/Patch/Schema are specified in [`std-file-json-jsonl-library.md`](../file/std-file-json-jsonl-library.md).

## 2.1 Data model

```vetra
$enum: JsonType {
    Null,
    Boolean(bool),
    Integer(i64),
    Float(f64),
    StringVal(string),
    ArrayVal($list[JsonValue]),
    ObjectVal($dict[string, JsonValue])
}

$class: "JsonValue" {
    $field: JsonType internal_val;

    $fn:"get"(string key) -> Option[&JsonValue];
    $fn:"at"(u64 index) -> Option[&JsonValue];
    $fn:"as_string"() -> Option[string];
    $fn:"as_i64"() -> Option[i64];
    $fn:"as_f64"() -> Option[f64];
    $fn:"as_bool"() -> Option[bool];
    $fn:"as_u64"() -> Option[u64];                                   # None for negatives and for numbers > u64::MAX
    $fn:"is_null"() -> bool;
    $fn:"kind"() -> JsonKind;
    $fn:"len"() -> u64;                                              # array length / object member count / string byte length
    $fn:"keys"() -> $list[string];                                   # object member order is the document order
    $fn:"get_path"(string pointer) -> Option[&JsonValue];            # RFC 6901 pointer ("/a/b/0"); "" is the root
    $fn:"to_owned"() -> JsonValue;                                   # detaches from the parser tape (deep copy)
}

$enum: JsonKind : u8 { Null = 0, Bool = 1, Int = 2, UInt = 3, Float = 4, Str = 5, Array = 6, Object = 7, BigNumber = 8 }
```

**Numbers**: integers that fit `i64` (or `u64` when positive) parse exactly; everything else is parsed as a correctly rounded `f64` (Eisel-Lemire fast path with exact big-decimal fallback; the result is the nearest binary64, ties-to-even, identical on every target). A number whose magnitude overflows `f64` (`1e400`) fails with `ERR_ENC_NUMBER_OUT_OF_RANGE` unless `JsonOptions.big_numbers` is set, in which case it is kept as `JsonKind::BigNumber` with its exact source text (`as_big_decimal() -> Option[string]`). `-0` parses as float `-0.0` (not integer 0). Printing a float uses the shortest round-trip representation (Ryu/Schubfach), so `parse(stringify(x)) == x` bit-for-bit for every finite `f64`; non-finite floats cannot be represented and fail `stringify` with `ERR_ENC_NUMBER_OUT_OF_RANGE`.

**Duplicate keys**: `JsonOptions.duplicate_keys` is `LastWins` (default; matches Python/JavaScript), `FirstWins`, `Error` (`ERR_ENC_JSON_SYNTAX_ERROR` with a duplicate-key message), or `KeepAll` (object stays a multimap in document order; `get` returns the last).

## 2.2 Parser, writer and options

```vetra
$enum: DuplicateKeyPolicy : u8 { LastWins = 0, FirstWins = 1, Error = 2, KeepAll = 3 }

$struct: JsonOptions {
    u32 max_depth <- 1024u;                 # ERR_ENC_JSON_DEPTH_EXCEEDED beyond
    u64 max_bytes <- 0u;                    # 0 = unlimited; else ERR_ENC_LIMIT_EXCEEDED
    u64 max_string_len <- 0u;
    u64 max_container_len <- 0u;            # elements per array / members per object
    DuplicateKeyPolicy duplicate_keys <- DuplicateKeyPolicy::LastWins;
    bool big_numbers <- false;
    bool allow_bom <- true;                 # a leading UTF-8 BOM (EF BB BF) is skipped; RFC 8259 permits parsers to ignore it
    bool allow_trailing_ws <- true;
}

$struct: JsonWriteOptions {
    bool pretty <- false;
    u8 indent <- 2u8;
    bool sort_keys <- false;
    bool ascii_only <- false;               # escape all non-ASCII as \uXXXX (surrogate pairs above U+FFFF)
    bool escape_solidus <- false;           # "\/" for "/"
    bool canonical <- false;                # RFC 8785 (JCS): sorted keys by UTF-16 code units, ES6 number format, minimal escapes
}

$class: "JsonParser" {
    $fn:"parse"(string json_text) -> Result[JsonValue, EncodingError];
    $fn:"parse_with"(string json_text, JsonOptions opts) -> Result[JsonValue, EncodingError];
    $fn:"parse_simd"(&$buf[u8] json_bytes) -> Result[JsonValue, EncodingError];
    $fn:"parse_file_async"(string path, JsonOptions opts) -> $handle[Result[JsonValue, EncodingError]];   # ASYNC: mmap or windowed read
    $fn:"validate"(&$buf[u8] json_bytes) -> Result[$void, EncodingError];        # Stage 1 + syntax only: no tape, ~2x faster than parse
    $fn:"stringify"(&JsonValue root_value, bool pretty_print) -> string;
    $fn:"stringify_with"(&JsonValue root_value, JsonWriteOptions opts) -> Result[string, EncodingError];
    $fn:"stringify_into"(&JsonValue root_value, &mut $buf[u8] out, JsonWriteOptions opts) -> Result[u64, EncodingError];   # ERR_ENC_OUTPUT_BUFFER_TOO_SMALL
}
```

`parse` consumes the whole input and rejects trailing non-whitespace (`ERR_ENC_JSON_SYNTAX_ERROR`, `byte_offset` points at it). Errors carry the byte offset, 1-based line and column (computed lazily from Stage-1 newline bits).

## 2.3 On-demand streaming and event API

`JsonStreamParser` (SAX/pull) yields `JsonEvent` without building a tape: `StartObject`, `Key(&str)`, `EndObject`, `StartArray`, `EndArray`, `Str(&str)`, `Int(i64)`, `UInt(u64)`, `Float(f64)`, `Bool(bool)`, `Null`. It is an `AsyncIterator[Result[JsonEvent, EncodingError]]`, accepts input in arbitrary chunk boundaries (a token split across chunks is carried in a `<= max_string_len` scratch buffer), and runs in `O(depth)` memory, which makes multi-GB documents processable:

```vetra
$class: "JsonStreamParser" {
    $fn:"new"(JsonOptions opts) -> JsonStreamParser;
    $fn:"feed"(&$buf[u8] chunk, bool final <- false) -> Result[$void, EncodingError];
    $fn:"next_event"() -> Option[Result[JsonEvent, EncodingError]];     # drains events produced by feed(); never blocks
    $fn:"from_reader_async"($handle[Reader] r) -> $handle[Result[$void, EncodingError]];   # ASYNC pump
}
```

`NdjsonReader` splits on `\n` (a `\r` before `\n` is stripped) and parses each line independently; one bad line yields `Err` for that line only and iteration continues (`skip_invalid` option). Full file-oriented behaviour (checkpointed tailing) is in the file JSON doc.

---

# 3. BINARY FORMATS: PROTOBUF, MESSAGEPACK, CBOR & BSON

## 3.1 Protocol Buffers

Wire types: `0` varint, `1` 64-bit, `2` length-delimited, `5` 32-bit (`3`/`4` start/end group are legacy; decoders skip groups only in `proto2` compatibility mode). A field key is `(field_number << 3) | wire_type` encoded as a varint; field numbers `1..=2^29-1` (`19000..19999` reserved by the spec).

```vetra
$class: "ProtobufCodec" {
    $fn:"encode_varint_u64"(u64 value, &mut $buf[u8] output) -> u32;
    $fn:"decode_varint_u64"(&$buf[u8] input, &mut u64 cursor) -> Result[u64, EncodingError];
    $fn:"encode_zigzag_i64"(i64 value) -> u64;
    $fn:"decode_zigzag_i64"(u64 value) -> i64;
    $fn:"encode_zigzag_i32"(i32 value) -> u32;
    $fn:"decode_zigzag_i32"(u32 value) -> i32;
    $fn:"varint_len"(u64 value) -> u32;                                    # 1..=10, branch-free (leading_zeros based)
    $fn:"encode_fixed32"(u32 v, &mut $buf[u8] out) -> void;                # little-endian
    $fn:"encode_fixed64"(u64 v, &mut $buf[u8] out) -> void;
}

$struct: ProtoField { u32 number; u8 wire_type; }

$class: "ProtoReader" {                                                    # zero-copy wire reader
    $fn:"new"(&$buf[u8] data) -> ProtoReader;
    $fn:"next_field"() -> Option[Result[ProtoField, EncodingError]];
    $fn:"read_varint"() -> Result[u64, EncodingError];
    $fn:"read_fixed32"() -> Result[u32, EncodingError];
    $fn:"read_fixed64"() -> Result[u64, EncodingError];
    $fn:"read_bytes"() -> Result[&$buf[u8], EncodingError];       # borrowed slice into the input: len prefix validated against remaining
    $fn:"skip_field"(ProtoField f) -> Result[$void, EncodingError];
    $fn:"remaining"() -> u64;
}
$class: "ProtoWriter" {
    $fn:"new"() -> ProtoWriter;
    $fn:"write_varint_field"(u32 number, u64 v) -> void;
    $fn:"write_bytes_field"(u32 number, &$buf[u8] data) -> void;
    $fn:"write_packed_u32"(u32 number, &$buf[u32] vs) -> void;   # proto3 default packed repeated scalars
    $fn:"finish"() -> $buf[u8];
}
```
Worked wire examples: field 1 = varint 150 encodes to `08 96 01`; `300` varint = `AC 02`; zigzag maps `0,-1,1,-2` to `0,1,2,3`. Typed messages (`.proto` schema, `$@derive(Message)`, `oneof`, `map<K,V>`, services) belong to the gRPC/protobuf layer in the backend docs; this codec is the wire layer. Unknown fields are preserved by the reader's `skip_field` into an `UnknownFields` list when the derive requests it.

## 3.2 MessagePack Zero-Copy Codec

```vetra
$class: "MsgPackCodec" {
    $fn:"serialize"[T](&T object) -> Result[$buf[u8], EncodingError];
    $fn:"deserialize"[T](&$buf[u8] data) -> Result[T, EncodingError];
    $fn:"deserialize_borrowed"[T](&$buf[u8] data) -> Result[T, EncodingError];   # str/bin fields borrow from `data` (zero copy)
    $fn:"encode_ext"(i8 type_code, &$buf[u8] payload) -> $buf[u8];               # ext types -128..127; -1 is reserved for timestamp
    $fn:"encode_timestamp"(i64 seconds, u32 nanos) -> $buf[u8];                  # timestamp32/64/96 chosen by magnitude
}
```
Format selection is canonical-minimal: the smallest `fixint`/`uint8..64`/`int8..64`/`fixstr`/`str8..32`/`array16/32`/`map16/32` that fits; floats use `float32` only when the `f64` converts losslessly (`MsgPackOptions.float_precision = Preserve`, default). `[1, 2, 3]` encodes to `93 01 02 03`; `nil = C0`, `false = C2`, `true = C3`.

## 3.3 CBOR (RFC 8949)

```vetra
$class: "CborCodec" {                          # RFC 8949 Concise Binary Object Representation (cbor2 parity)
    $fn:"dumps"[T](&T value) -> Result[$buf[u8], EncodingError];
    $fn:"loads"[T](&$buf[u8] data) -> Result[T, EncodingError];
    $fn:"dumps_canonical"[T](&T value) -> Result[$buf[u8], EncodingError];     # RFC 8949 section 4.2: shortest ints, shortest floats, map keys sorted bytewise
    $fn:"loads_value"(&$buf[u8] data) -> Result[CborValue, EncodingError];     # dynamic tree incl. tags and simple values
}
$enum: CborValue {
    Uint(u64), Nint(u64), Bytes($buf[u8]), Text(string), Array($list[CborValue]), Map($list[(CborValue, CborValue)]),
    Tag(u64, Box[CborValue]), Simple(u8), Float(f64), Bool(bool), Null, Undefined
}
```
Major types `0..7` per the RFC; half/single/double floats are decoded exactly (`F9 3E 00` = `1.5`, `F9 7B FF` = `65504.0`, `1A 00 0F 42 40` = `1000000`, `64 49 45 54 46` = `"IETF"`); indefinite-length strings/arrays/maps (`5F/7F/9F/BF ... FF`) are accepted by `loads` and never produced by `dumps_canonical`. Tags 0/1 (date/time), 2/3 (bignum), 24 (embedded CBOR) are decoded to native types; unknown tags are preserved as `CborValue::Tag`. Decoding enforces `max_depth` (default 256) and rejects reserved additional-info values 28..30 and truncated items.

## 3.4 BSON

`BsonCodec.dumps[T]` / `loads[T]` / `loads_document` implement the BSON 1.1 element set (double, string, document, array, binary with subtype, ObjectId, bool, UTC datetime `i64` ms, null, regex, int32, int64, Decimal128, timestamp, min/max key). The 4-byte length prefix and the trailing `0x00` of every document are validated; element names must not contain NUL; documents are limited to `16 MiB + 16 KiB` by default (`ERR_ENC_LIMIT_EXCEEDED`). Document order is preserved. See the MongoDB driver doc (`std-db-nosql-library.md`) for wire-protocol use.

---

# 4. TEXT-TO-BINARY ENCODINGS, CODECS & UNICODE ($std::encoding::base64, hex, percent, codec, unicode)

Full parity with Python's `base64` (`b64`, `b32`, `b32hex`, `b16`, `b85`, `a85`, `z85`), `binascii` (`hexlify`/`unhexlify`, `crc32`, `crc_hqx`, `b2a_uu`), `quopri`, `codecs` (`Codec`, `IncrementalEncoder`, `IncrementalDecoder`, error handlers `strict`/`ignore`/`replace`/`backslashreplace`/`surrogateescape`, BOM constants), plus RFC 8949 `CborCodec` and `BsonCodec`:

## 4.1 Base64, Base32, Base85, Z85, Base58

```vetra
# classification enum — exempt from @error_band (registry §8.13)
$enum: CodecErrorPolicy : u8 { Strict = 0, Ignore = 1, Replace = 2, BackslashReplace = 3, SurrogateEscape = 4 }

$enum: Base64Variant : u8 { Standard = 0, UrlSafe = 1, Mime = 2, Imap = 3 }     # Standard: +/ with '=' ; UrlSafe: -_ ; Mime: 76-column CRLF wrap ; Imap: +, (RFC 3501)

$class: "Base64Codec" {
    $fn:"encode"(&$buf[u8] data, bool url_safe) -> string;
    $fn:"encode_with"(&$buf[u8] data, Base64Variant v, bool pad <- true) -> string;
    $fn:"decode"(string base64_str) -> Result[$buf[u8], EncodingError];
    $fn:"decode_with"(string s, Base64Variant v, bool strict <- false) -> Result[$buf[u8], EncodingError];   # strict: canonical (trailing bits zero), exact padding, no whitespace
    $fn:"decode_ct"(string s) -> Result[$buf[u8], EncodingError];      # constant-time (table-free) decode for secrets: time independent of content
    $fn:"encoded_len"(u64 n, bool pad <- true) -> u64;                 # 4*ceil(n/3) padded, ceil(4n/3) unpadded
    $fn:"decoded_len_upper"(u64 n) -> u64;
    $fn:"decode_into"(string s, &mut $buf[u8] out) -> Result[u64, EncodingError];   # ERR_ENC_OUTPUT_BUFFER_TOO_SMALL
    $fn:"b32encode"(&$buf[u8] data, bool hex_alphabet <- false) -> string;
    $fn:"b32decode"(string s, bool casefold <- false) -> Result[$buf[u8], EncodingError];
    $fn:"b85encode"(&$buf[u8] data, bool adobe_a85 <- false) -> string;
    $fn:"b85decode"(string s, bool adobe_a85 <- false) -> Result[$buf[u8], EncodingError];
    $fn:"z85encode"(&$buf[u8] data) -> string;
    $fn:"z85decode"(string s) -> Result[$buf[u8], EncodingError];
    $fn:"b58encode"(&$buf[u8] data) -> string;                         # Bitcoin alphabet; leading 0x00 bytes map to leading '1'
    $fn:"b58decode"(string s) -> Result[$buf[u8], EncodingError];
    $fn:"b58check_encode"(u8 version, &$buf[u8] payload) -> string;    # + 4-byte double-SHA-256 checksum (via $std::crypto::hash)
    $fn:"b58check_decode"(string s) -> Result[(u8, $buf[u8]), EncodingError];
}
```

Known answers (RFC 4648 section 10): `Base64("") = ""`, `"f" -> "Zg=="`, `"fo" -> "Zm8="`, `"foo" -> "Zm9v"`, `"foobar" -> "Zm9vYmFy"`; `Base32("foobar") = "MZXW6YTBOI======"`, `Base32hex("foobar") = "CPNMUOJ1E8======"`, `Base16("foobar") = "666F6F626172"`; `Base58("Hello World!") = "2NEpo7TZRRrLZSi2U"`; Z85 of bytes `86 4F D2 6F B5 59 F7 5B` is `"HelloWorld"`. The default `decode` is lenient about ASCII whitespace (`\n`, `\r`, space, tab) and accepts both alphabets, matching Python `base64.b64decode(validate=False)`-style leniency; `strict = true` implements RFC 4648 section 3.5 (canonical encoding). Whitespace-lenient decoding is a documented hazard for signature verification: canonical forms must be compared after `decode_with(.., strict: true)`.

Performance: encode/decode run at ~memory bandwidth on AVX2/AVX-512-VBMI/NEON (shuffle + multiply-add formulation, Muła/Lemire); scalar fallback uses a 256-entry table (decode) and 4-char-per-3-byte stepping (encode). Complexity `O(n)`, zero heap beyond the output; `decode_ct` ~1 B/cycle.

## 4.2 Hex, hexdump, quoted-printable, uuencode, percent-encoding

```vetra
$class: "HexCodec" {
    $fn:"encode"(&$buf[u8] data) -> string;                            # lowercase
    $fn:"encode_upper"(&$buf[u8] data) -> string;
    $fn:"decode"(string hex_str) -> Result[$buf[u8], EncodingError];   # either case; odd length or non-hex char -> ERR_ENC_INVALID_BASE_N
    $fn:"hexdump"(&$buf[u8] data, u32 width <- 16u) -> string;         # offset | hex columns | ASCII gutter (xxd -g1 style)
    $fn:"crc32"(&$buf[u8] data, u32 value <- 0) -> u32;                # delegates to $std::hash::Crc32
    $fn:"crc_hqx"(&$buf[u8] data, u16 init_crc <- 0) -> u16;           # delegates to $std::hash::Crc16Xmodem
    $fn:"quopri_encode"(&$buf[u8] data, bool quotetabs <- false) -> $buf[u8];
    $fn:"quopri_decode"(&$buf[u8] data) -> $buf[u8];
    $fn:"b2a_uu"(&$buf[u8] data) -> string;                            # binascii.b2a_uu: 45 bytes/line, length char + 4 chars/3 bytes
    $fn:"a2b_uu"(string s) -> Result[$buf[u8], EncodingError];
}

$class: "PercentCodec" {                                               # RFC 3986
    $fn:"encode"(&str s, PercentSet set) -> string;                    # UTF-8 bytes of non-set characters become %XX (uppercase hex)
    $fn:"decode"(&str s) -> Result[$buf[u8], EncodingError];           # bad %XX -> ERR_ENC_INVALID_BASE_N
    $fn:"decode_utf8"(&str s) -> Result[string, EncodingError];
    $fn:"form_encode"(&$list[(string, string)] pairs) -> string;       # application/x-www-form-urlencoded: space -> '+'
    $fn:"form_decode"(&str s) -> Result[$list[(string, string)], EncodingError];
}
$enum: PercentSet : u8 { Unreserved = 0, Path = 1, Query = 2, Userinfo = 3, FormUrlEncoded = 4 }   # Unreserved = ALPHA DIGIT - . _ ~
```
Full URL parsing/IDNA/Punycode live in the networking docs (`std-net-library.md`), not here.

## 4.3 Charset codecs, incremental codecs and error policies

`UnicodeTranscoder` supports the WHATWG Encoding Standard label set: `utf-8`, `utf-16le/be`, `utf-32le/be`, `us-ascii`, `iso-8859-1..16` (not 12), `windows-1250..1258`, `koi8-r/u`, `macintosh`, `ibm866`, `gbk`, `gb18030`, `big5`, `euc-jp`, `iso-2022-jp`, `shift_jis`, `euc-kr`. `UTF-7`, `UTF-1` and `utf-8-sig` as a separate label are not provided (UTF-7 is a long-standing XSS vector; `utf-8-sig` behaviour is `allow_bom` / `detect_bom`).

```vetra
$class: "UnicodeTranscoder" {                  # Python codecs module parity + BOM constants
    $fn:"encode_with_policy"(string text, string encoding, CodecErrorPolicy errors) -> Result[$buf[u8], EncodingError];
    $fn:"decode_with_policy"(&$buf[u8] bytes, string encoding, CodecErrorPolicy errors) -> Result[string, EncodingError];
    $fn:"validate_utf8"(&$buf[u8] bytes) -> bool;
    $fn:"utf8_valid_prefix"(&$buf[u8] bytes) -> u64;                   # length of the longest valid prefix (Utf8Error.valid_up_to)
    $fn:"utf8_to_utf16"(string utf8_str) -> $list[u16];
    $fn:"utf16_to_utf8"(&$list[u16] utf16_words) -> Result[string, EncodingError];   # lone surrogate -> ERR_ENC_INVALID_UTF8_SEQUENCE
    $fn:"utf8_to_utf32"(string utf8_str) -> $list[u32];
    $fn:"utf32_to_utf8"(&$list[u32] scalars) -> Result[string, EncodingError];       # > U+10FFFF or surrogate -> ERR_ENC_INVALID_UTF8_SEQUENCE
    $fn:"detect_bom"(&$buf[u8] bytes) -> Option[(string, u64)];        # (encoding label, BOM length); longest match first (UTF-32LE before UTF-16LE)
    $fn:"transcode_stream_async"($handle[Reader] src, string from, string to, CodecErrorPolicy errors) -> $handle[Result[$handle[Reader], EncodingError]];   # ASYNC pipeline stage
    $fn:"lookup"(string label) -> Result[&CodecInfo, EncodingError];   # case/space-insensitive label match; unknown -> ERR_ENC_UNKNOWN_CHARSET
}
```

| Policy | Decode behaviour on malformed input | Encode behaviour on unmappable character |
| :--- | :--- | :--- |
| `Strict` | `Err(ERR_ENC_INVALID_UTF8_SEQUENCE)` at the first bad byte | `Err(ERR_ENC_UNREPRESENTABLE_CHAR)` |
| `Ignore` | drops bad bytes | drops the character |
| `Replace` | emits U+FFFD (maximal-subpart rule of Unicode 15.1 section 3.9: one U+FFFD per maximal invalid subsequence) | emits `?` |
| `BackslashReplace` | emits `\xNN` per bad byte | emits `\xNN`, `\uNNNN`, `\UNNNNNNNN` |
| `SurrogateEscape` | maps bad byte `0x80..0xFF` to lone surrogate `U+DC80..U+DCFF` (round-trips filesystem names; the resulting `string` is not valid UTF-8 and cannot be passed to JSON/network APIs) | maps `U+DC80..U+DCFF` back to the byte |

---

## 4.4 UTF-8 validation and transcoding algorithms

UTF-8 validation is the 3-lookup SIMD algorithm (Keiser-Lemire): classify each byte pair through nibble lookup tables, detecting overlong 2/3/4-byte forms, surrogates (`ED A0..BF`), values `> U+10FFFF` (`F4 90..` / `F5..FF`), missing/extra continuation bytes; ASCII-only 64-byte blocks short-circuit to a single compare. Throughput is 20-30 GB/s on AVX-512, 8-12 GB/s on NEON, 1-2 GB/s scalar. Encoded lengths: U+0000..007F 1 byte, ..07FF 2, ..FFFF 3 (excluding surrogates), ..10FFFF 4: `U+20AC` encodes to `E2 82 AC`, `U+1F600` to `F0 9F 98 80` (UTF-16 `D83D DE00`).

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

    $transition: ($from <- &$state_json_simd_indexing, $to <- &$state_json_syntax_error, $guard <- (invalid_utf8 == true)) {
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

Stage 1 operates on 64-byte blocks with one `u64` of bitmask state carried between blocks (escape carry, in-string carry); Stage 2 reads the bitmask via `tzcnt` iteration and is branch-light. For inputs `> 4 MiB` the stages overlap in a producer/consumer pipeline (Stage 1 runs ahead in 256 KiB windows); scheduling is internal and ASYNC-free from the caller's view.

---

# 7. EXPORT DECLARATIONS ($export)

Public APIs conforming to the 22-category taxonomy:

```vetra
$export: {
    $obj: {
        JsonValue,
        JsonParser,
        JsonStreamParser,
        ProtobufCodec,
        ProtoReader,
        ProtoWriter,
        MsgPackCodec,
        Base64Codec,
        HexCodec,
        PercentCodec,
        CborCodec,
        BsonCodec,
        UnicodeTranscoder,
        IncrementalEncoder,
        IncrementalDecoder
    };
    $struct: {
        JsonOptions,
        JsonWriteOptions,
        ProtoField,
        EncodingError,
        $state_json_uninit,
        $state_json_tape_allocated,
        $state_json_simd_indexing,
        $state_json_structural_parsing,
        $state_json_dom_built,
        $state_json_syntax_error
    };
    $enum: {
        JsonType,
        JsonKind,
        DuplicateKeyPolicy,
        CborValue,
        Base64Variant,
        PercentSet,
        CodecErrorPolicy,
        EncodingErrorKind
    };
    $const: { BOM_UTF8, BOM_UTF16_LE, BOM_UTF16_BE, BOM_UTF32_LE, BOM_UTF32_BE };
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

## 8.1 High-Throughput SIMD JSON Parsing
```vetra
at $env:$path::$default <- "std.encoding" get { "JsonParser", "JsonValue" }

$fn:"process_telemetry_payload"(string json_payload) -> void {
    $var: Result[JsonValue, EncodingError] parse_result <- JsonParser.parse(json_payload);

    $match (parse_result) {
        Ok(dom) => {
            string node_id <- dom.get("node_id").unwrap().as_string().unwrap();
            f64 temperature <- dom.get("metrics").unwrap().get("temp").unwrap().as_f64().unwrap();
            $std::io::println("Telemetry: Node {node_id} Temperature = {temperature} C");
        },
        Err(err) => $std::io::println("JSON Parse Error at byte {err.byte_offset}: {err.message}")
    }
}
```

## 8.2 Streaming a multi-gigabyte array with bounded memory
```vetra
at $env:$path::$default <- "std.encoding" get { "JsonStreamParser", "JsonOptions", "EncodingError" }

$async $fn:"sum_prices"($handle[Reader] src) -> Result[f64, EncodingError] {
    $var: JsonStreamParser p <- JsonStreamParser.new(JsonOptions { max_depth: 8u, max_string_len: 1u << 20 });
    $var: f64 total <- 0.0;
    $var: bool in_price <- false;
    $await p.from_reader_async(src)?;                      # ASYNC pump; events drain below
    $var: Option[Result[JsonEvent, EncodingError]] next <- p.next_event();
    while (next.is_some()) {
        $match (next.unwrap()?) {
            JsonEvent::Key(k)   => { in_price <- (k == "price"); },
            JsonEvent::Float(x) => { if (in_price) { total <- total + x; in_price <- false; } },
            JsonEvent::Int(x)   => { if (in_price) { total <- total + (x as f64); in_price <- false; } },
            _ => {}
        }
        next <- p.next_event();
    }
    $ret Ok(total);
}
```

## 8.3 Wire-level protobuf decode of `{ 1: varint, 2: string }`
```vetra
at $env:$path::$default <- "std.encoding" get { "ProtoReader", "EncodingError" }

$fn:"decode_user"(&$buf[u8] wire) -> Result[(u64, string), EncodingError] {
    $var: ProtoReader r <- ProtoReader.new(wire);
    $var: u64 id <- 0u;
    $var: string name <- "";
    $var: Option[Result[ProtoField, EncodingError]] nf <- r.next_field();
    while (nf.is_some()) {
        $var: ProtoField fld <- nf.unwrap()?;
        if (fld.number == 1u && fld.wire_type == 0u8) { id <- r.read_varint()?; }
        else if (fld.number == 2u && fld.wire_type == 2u8) { name <- String::from_utf8(r.read_bytes()?)?; }
        else { r.skip_field(fld)?; }                        # unknown fields skipped, wire type honoured
        nf <- r.next_field();
    }
    $ret Ok((id, name));
}
```

---

# 9. LIMITS, SECURITY & RESOURCE POLICY

| Threat | Mitigation (default) | Knob |
| :--- | :--- | :--- |
| Deeply nested documents | iterative parser, `max_depth = 1024` (JSON), `256` (CBOR/MsgPack), `ERR_ENC_JSON_DEPTH_EXCEEDED` | `JsonOptions.max_depth` |
| Amplification (a 10-byte varint claiming a 4 GiB length) | every length prefix is checked against the *remaining input* before allocation; allocation is never sized from an unchecked prefix | `max_bytes` |
| Hash-flooding of object keys | `$dict` uses the randomized `DefaultBuildHasher` ([`std-hash-library.md`](std-hash-library.md)) | none (always on) |
| Billion-laughs style repeated references | none exist: JSON/CBOR/MsgPack/BSON have no references (CBOR tag 28/29 shared references are *not* resolved) | n/a |
| Invalid UTF-8 smuggling | Stage 1 validates the whole input; `StringVal` is always valid UTF-8; `surrogateescape` strings never leave `$std::encoding` | `UnicodeTranscoder` |
| Number DoS | numbers are bounded to 1,000,000 digits unless `big_numbers`; exact big-decimal fallback is `O(n^2)` capped | `max_bytes` |
| Base64 canonicality / timing | `strict` decode; `decode_ct` constant-time | `Base64Codec` |

Memory ownership: `JsonValue` values returned by `parse*` own their tape slab (reference-counted per document, freed when the last borrowed view is dropped); `parse_simd` borrows string bytes from the input only when the input outlives the value (`$borrow_checker` enforced), otherwise strings are copied lazily on first `as_string`. Zero hidden global state: no thread-local caches, no static buffers.

---

# 10. PLATFORM, SIMD DISPATCH & NUMERICS

- **SIMD dispatch**: `JsonParser.parse_simd`, `Base64Codec`, `HexCodec`, and `validate_utf8` select AVX-512 (VBMI where available), AVX2, SSE4.2, AArch64 NEON/SVE2 or a 64-bit SWAR fallback once at program start from the CPU-capability table (the same table used by `$std::hash`); the choice never changes results (equivalence tests in Section 13).
- **Endianness**: all multi-byte wire fields are explicit little-endian (protobuf fixed, BSON, MessagePack/CBOR big-endian as the formats mandate) and are byte-swapped on big-endian hosts.
- **Floating point**: shortest-round-trip printing and correctly-rounded parsing make `f64` encode/decode lossless; `f32` goes through `f64` only when requested (`FloatWidth::F32`), printing the shortest `f32` representation. NaN is rejected by JSON, preserved by CBOR/MsgPack (canonical NaN `F9 7E 00` under `dumps_canonical`).
- **Allocation**: the encoders write into caller-visible `$buf[u8]`; `*_into` variants allocate nothing.

---

# 11. EXTENDED API REFERENCE: BOM CONSTANTS, EDGE CASES, ERRORS & PARITY (`$std::encoding`)

## 11.1 BOM Constants & Incremental Streaming Codecs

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
    $fn:"decode"(&$buf[u8] chunk, bool final <- false) -> Result[string, EncodingError];   # incomplete trailing sequence is buffered until the next chunk
    $fn:"reset"() -> void;
    $fn:"pending_bytes"() -> u32;                                  # 0..=3 buffered bytes of a partial code point (UTF-8), up to 7 for stateful CJK encodings
}
```
UTF-16/32 decoders without a BOM and without an explicit endianness default to little-endian (`utf-16` label) per the WHATWG standard; with a BOM the BOM is consumed and selects endianness.

## 11.2 Edge Cases & RFC Compliance

- **JSON (RFC 8259)**: `JsonParser` rejects trailing commas, comments, `NaN`/`Infinity`, leading zeros (`01`), a lone `-`, `+1`, `.5`, `1.`, and unescaped control bytes `< 0x20`. Maximum nesting depth defaults to `1024` (`ERR_ENC_JSON_DEPTH_EXCEEDED` on overflow) to bound tape size. Surrogate pairs (`\uD800`..`\uDFFF`) are validated and combined into UTF-8; lone surrogates fail with `ERR_ENC_JSON_INVALID_ESCAPE_OR_SURROGATE`. An empty input and whitespace-only input are errors (a JSON text needs one value). `\u0000` is allowed in strings (the `string` type is length-prefixed, NUL-safe).
- **Protobuf Varint**: `decode_varint_u64` reads at most 10 bytes; an 11th byte, a 10th byte `> 0x01`, or premature EOF fails with `ERR_ENC_VARINT_OVERFLOW_OR_TRUNCATED`. Non-minimal (padded) varints such as `80 00` are accepted (the wire format allows them) but flagged by `ProtoReader.strict_minimal`.
- **Base64 / Base32 / Hex**: `Base64Codec.decode` accepts standard (`+/`) and URL-safe (`-_`) alphabets in lenient mode; invalid padding or non-alphabet bytes fail with `ERR_ENC_INVALID_BASE_N`. Z85 requires input length divisible by 4 (encode) and 5 (decode); Base85 `a85` supports the `z` (4 zero bytes) and `y` (4 spaces) shortcuts.
- **UTF-8 Validation**: `UnicodeTranscoder.validate_utf8` rejects overlong encodings, UTF-16 surrogates (`U+D800..U+DFFF`), and code points `> U+10FFFF` in a single SIMD pass.
- **MessagePack**: `str` family must be valid UTF-8 (`ERR_ENC_INVALID_UTF8_SEQUENCE` otherwise); map keys need not be strings (decoded into `$dict` only when the target key type is `Hashable`); integers decode into the narrowest target (`ERR_ENC_NUMBER_OUT_OF_RANGE` on overflow, never silent truncation).
- **CBOR canonical**: duplicate map keys are an error in `dumps_canonical` and `loads` with `strict = true`.

## 11.3 Error Codes: `EncodingErrorKind` and `EncodingError`

The legacy ordinals `ERR_ENC_001`..`ERR_ENC_010` are named variants of one registered enum (ordinals are names only, error doc 8.9); four variants are new.

```vetra
@error_band("E14000..E14019")
$enum: EncodingErrorKind : u16 {
    ERR_ENC_JSON_SYNTAX_ERROR                 = 14000,   # legacy ERR_ENC_001
    ERR_ENC_JSON_INVALID_ESCAPE_OR_SURROGATE  = 14001,   # legacy ERR_ENC_002
    ERR_ENC_JSON_DEPTH_EXCEEDED               = 14002,   # legacy ERR_ENC_003
    ERR_ENC_INVALID_UTF8_SEQUENCE             = 14003,   # legacy ERR_ENC_004
    ERR_ENC_VARINT_OVERFLOW_OR_TRUNCATED      = 14004,   # legacy ERR_ENC_005
    ERR_ENC_INVALID_BASE_N                    = 14005,   # legacy ERR_ENC_006 (Base16/32/58/64/85, percent, uu)
    ERR_ENC_TYPE_MISMATCH                     = 14006,   # legacy ERR_ENC_007 (MsgPack/CBOR/BSON tag vs target type)
    ERR_ENC_UNKNOWN_CHARSET                   = 14007,   # legacy ERR_ENC_008
    ERR_ENC_INCOMPLETE_MULTIBYTE_EOF          = 14008,   # legacy ERR_ENC_009
    ERR_ENC_OUTPUT_BUFFER_TOO_SMALL           = 14009,   # legacy ERR_ENC_010
    ERR_ENC_PROTO_WIRE_ERROR                  = 14010,   # bad wire type/tag, length-delimited overrun, field number 0
    ERR_ENC_UNREPRESENTABLE_CHAR              = 14011,   # Strict encode of a character the charset cannot represent
    ERR_ENC_NUMBER_OUT_OF_RANGE               = 14012,   # float overflow, integer narrowing, NaN/Inf in JSON writer
    ERR_ENC_LIMIT_EXCEEDED                    = 14013    # max_bytes / max_string_len / max_container_len / BSON 16 MiB
}

$struct: EncodingError {
    $field: EncodingErrorKind kind;
    $field: u32 code;               # registry number (e.g. 14000)
    $field: string error_id;        # "E14000"
    $field: u64 byte_offset;
    $field: u32 line;               # 1-based, JSON/text formats; 0 when not applicable
    $field: u32 column;
    $field: string message;
}
```

| Legacy | Variant | Trigger |
| :--- | :--- | :--- |
| `ERR_ENC_001` | `ERR_ENC_JSON_SYNTAX_ERROR` | Malformed token, unclosed string/array/object, trailing garbage, duplicate key under `Error` policy |
| `ERR_ENC_002` | `ERR_ENC_JSON_INVALID_ESCAPE_OR_SURROGATE` | Invalid `\uXXXX` escape or unpaired UTF-16 surrogate |
| `ERR_ENC_003` | `ERR_ENC_JSON_DEPTH_EXCEEDED` | Nesting depth exceeded configured limit (default 1024) |
| `ERR_ENC_004` | `ERR_ENC_INVALID_UTF8_SEQUENCE` | Truncated multi-byte sequence, overlong encoding, surrogate, or code point `> U+10FFFF` |
| `ERR_ENC_005` | `ERR_ENC_VARINT_OVERFLOW_OR_TRUNCATED` | Protobuf varint exceeds 10 bytes or hits EOF mid-varint |
| `ERR_ENC_006` | `ERR_ENC_INVALID_BASE_N` | Non-alphabet character or invalid length/padding |
| `ERR_ENC_007` | `ERR_ENC_TYPE_MISMATCH` | Deserialized tag does not match target type `T` |
| `ERR_ENC_008` | `ERR_ENC_UNKNOWN_CHARSET` | Unsupported encoding name passed to `UnicodeTranscoder` |
| `ERR_ENC_009` | `ERR_ENC_INCOMPLETE_MULTIBYTE_EOF` | `IncrementalDecoder.decode(chunk, final: true)` ends mid-codepoint |
| `ERR_ENC_010` | `ERR_ENC_OUTPUT_BUFFER_TOO_SMALL` | Caller-supplied destination buffer cannot hold encoded output |

## 11.4 Thread-Safety, Ownership & Platform Notes

- **Stateless codecs**: `JsonParser`, `ProtobufCodec`, `MsgPackCodec`, `Base64Codec`, `HexCodec`, `PercentCodec`, `CborCodec`, `BsonCodec`, and `UnicodeTranscoder` static methods are stateless, re-entrant, and `Send + Sync`.
- **Stateful incremental codecs**: `IncrementalEncoder` / `IncrementalDecoder`, `JsonStreamParser`, `ProtoReader`/`ProtoWriter` are `Send` only (hold internal partial-sequence buffers or a cursor).
- **`JsonValue`**: immutable after parse and `Sync`; `to_owned()` detaches a value from the tape.

---

# 12. PARITY & MIGRATION TABLES

| Feature | C | C++ | Python | Rust | Java | Vetra (`$std::encoding`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| SIMD JSON | `yyjson` | `simdjson` | `json` / `orjson` | `serde_json`, `simd-json` | `Jackson` | `JsonParser` (2-stage SIMD) |
| JSON streaming | `yajl` | `simdjson` on-demand | `ijson` | `serde_json::StreamDeserializer` | Jackson `JsonParser` | `JsonStreamParser`, `NdjsonReader` |
| Protobuf / MsgPack / CBOR | `protobuf-c` | `protobuf` | `cbor2`, `msgpack` | `prost`, `rmp`, `ciborium` | `protobuf-java` | `ProtobufCodec`, `MsgPackCodec`, `CborCodec` |
| BSON | `libbson` | `bsoncxx` | `bson` | `bson` | `org.bson` | `BsonCodec` |
| Base64 / Base32 / Base85 | `libb64` | Boost.Beast | `base64` | `base64` | `java.util.Base64` | `Base64Codec` |
| Base58 / Base58Check | `libbase58` | - | `base58` | `bs58` | Bitcoinj | `Base64Codec.b58*` |
| Hex / CRC32 | - | - | `binascii`, `quopri` | `hex`, `crc32fast` | `HexFormat` | `HexCodec` |
| Percent-encoding | `curl_easy_escape` | Boost.URL | `urllib.parse.quote` | `percent-encoding` | `URLEncoder` | `PercentCodec` |
| Unicode / charsets | `iconv`, `libicu` | `<codecvt>` (deprecated), ICU | `codecs` | `encoding_rs` | `Charset`, `CharsetDecoder` | `UnicodeTranscoder`, `Incremental*` |

Not provided: UTF-7, Python `idna`/`punycode` codecs (networking docs), `pickle`/`marshal` (see the serialization doc), `xdrlib` (removed in Python 3.13), BER/DER ASN.1 (see [`std-crypto-secure-transport-library.md`](../crypto/std-crypto-secure-transport-library.md)), YAML/TOML/XML (file docs).

---

# 13. TESTS & BENCHMARKS (`$test:` / `$bench:`)

- **Conformance corpora**: JSONTestSuite (`y_` must parse, `n_` must fail, `i_` implementation-defined documented), `nst/JSONTestSuite` transcript of our choices; RFC 4648 vectors; RFC 8949 Appendix A examples for CBOR; Google protobuf `conformance_test_runner` wire cases; MessagePack spec vectors; WHATWG encoding index for legacy charsets.
- **Fuzzing**: fuzz `ProtobufCodec.decode_varint_u64` on 1..12-byte random inputs; fuzz every decoder with structure-aware mutation (flip one length prefix); invariant: no panic, no out-of-bounds, no allocation above `max_bytes`.
- **Streaming equivalence**: verify `IncrementalDecoder` fed 1 byte at a time matches one-shot `decode_with_policy`; `JsonStreamParser` fed at every split point yields the same event sequence as one chunk.
- **Dispatch equivalence**: all SIMD paths produce identical output to the scalar path on 0..4096-byte inputs at every alignment.

```vetra
at $env:$path::$default <- "std.encoding" get { "Base64Codec", "ProtobufCodec", "UnicodeTranscoder", "JsonParser", "CborCodec", "EncodingErrorKind", "CodecErrorPolicy" }

$fn:"verify_varint_and_b64"() -> Result[bool, EncodingError] {
    $var: $buf[u8] raw <- $buf[u8].new(16u);
    $var: u32 written <- ProtobufCodec.encode_varint_u64(300u, &mut raw);
    $var: u64 cursor <- 0u;
    $var: u64 decoded <- ProtobufCodec.decode_varint_u64(&raw.slice(0u, written), &mut cursor)?;
    $var: string b64 <- Base64Codec.encode(&raw.slice(0u, written), true);
    $var: $buf[u8] unb64 <- Base64Codec.decode(b64)?;
    $ret Ok(decoded == 300u && unb64.len() == written);
}

$test: "rfc4648_vectors" {
    $assert(Base64Codec.encode_with("foobar".as_bytes(), Base64Variant::Standard, true) == "Zm9vYmFy");
    $assert(Base64Codec.encode_with("fo".as_bytes(), Base64Variant::Standard, true) == "Zm8=");
    $assert(Base64Codec.b32encode("foobar".as_bytes(), false) == "MZXW6YTBOI======");
    $assert(HexCodec.encode_upper("foobar".as_bytes()) == "666F6F626172");
    $assert(Base64Codec.decode_with("Zm9=", Base64Variant::Standard, true).is_err());     # non-canonical trailing bits
}

$test: "json_number_edge_cases" {
    $assert(JsonParser.parse("01").is_err());
    $assert(JsonParser.parse("1e400").is_err());
    $assert(JsonParser.parse("9223372036854775807").unwrap().as_i64() == Some(9223372036854775807i64));
    $assert(JsonParser.parse("-0").unwrap().as_f64() == Some(-0.0));
    $assert(JsonParser.parse("[1,]").is_err());
}

$test: "utf8_validation_boundaries" {
    $assert(UnicodeTranscoder.validate_utf8(&[0xE2u8, 0x82u8, 0xACu8]));                 # U+20AC
    $assert(!UnicodeTranscoder.validate_utf8(&[0xC0u8, 0x80u8]));                        # overlong NUL
    $assert(!UnicodeTranscoder.validate_utf8(&[0xEDu8, 0xA0u8, 0x80u8]));                # surrogate U+D800
    $assert(!UnicodeTranscoder.validate_utf8(&[0xF4u8, 0x90u8, 0x80u8, 0x80u8]));        # > U+10FFFF
}

$test: "cbor_rfc8949_appendix_a" {
    $assert(CborCodec.dumps_canonical(&1000000u64).unwrap() == [0x1Au8, 0x00u8, 0x0Fu8, 0x42u8, 0x40u8]);
    $assert(CborCodec.loads_value(&[0xF9u8, 0x3Eu8, 0x00u8]).unwrap() == CborValue::Float(1.5));
}

$bench: "json_parse_twitter_631KB"(iterations: 200, warmup: 20) {
    black_box(JsonParser.parse_simd(&TWITTER_JSON_BYTES).unwrap());
}

$bench: "base64_encode_1MiB"(iterations: 100, warmup: 10) {
    black_box(Base64Codec.encode(&MEGABYTE_BUF, false));
}
```

# ADDENDUM (add-only): PYTHON `base64`, `binascii`, `codecs` MISSING NAMES

Error type `EncodingError` (`ERR_ENC_*`); new names PENDING numbers.

## A.1 base64

| Python | Vetra signature | Notes |
| :--- | :--- | :--- |
| `b64encode(s, altchars)` / `b64decode(s, altchars, validate)` | `b64_encode(&$buf[u8] s, Option[(u8, u8)] altchars) -> $buf[u8]` / `b64_decode(&$buf[u8] s, Option[(u8, u8)] altchars, bool validate <- false) -> Result[$buf[u8], EncodingError]` | bytes in, bytes out |
| `standard_b64encode` `standard_b64decode` | `b64_encode_standard`, `b64_decode_standard` | |
| `urlsafe_b64encode` `urlsafe_b64decode` | `b64_encode_urlsafe`, `b64_decode_urlsafe` | `-_` alphabet |
| `b32encode` `b32decode(s, casefold, map01)` | `b32_encode`, `b32_decode(..., bool casefold, Option[u8] map_zero_one)` | |
| `b32hexencode` `b32hexdecode(s, casefold)` | `b32_hex_encode`, `b32_hex_decode` | extended hex alphabet |
| `b16encode` `b16decode(s, casefold)` | `b16_encode`, `b16_decode` | |
| `a85encode(b, foldspaces, wrapcol, pad, adobe)` `a85decode(b, foldspaces, adobe, ignorechars)` | `a85_encode(&$buf[u8] b, A85Options o) -> $buf[u8]`, `a85_decode(&$buf[u8] b, A85Options o) -> Result[$buf[u8], EncodingError]` | `A85Options { bool fold_spaces; uint32 wrap_col; bool pad; bool adobe; }` |
| `b85encode(b, pad)` `b85decode(b)` | `b85_encode(&$buf[u8] b, bool pad <- false)`, `b85_decode` | RFC 1924 alphabet |
| `z85encode` `z85decode` | already present | |
| `encodebytes(s)` `decodebytes(s)` | `b64_encode_lines(&$buf[u8] s) -> $buf[u8]` (76-column lines, `\n`), `b64_decode_lines` | MIME form |
| `encode(input, output)` `decode(input, output)` | `b64_encode_stream(&mut Reader in, &mut Writer out) -> Result[u64, EncodingError]`, `b64_decode_stream` | streaming file form |

## A.2 binascii

| Python | Vetra signature | Notes |
| :--- | :--- | :--- |
| `a2b_uu` `b2a_uu(data, backtick)` | present; add `backtick` parameter | |
| `a2b_base64(data, strict_mode)` `b2a_base64(data, newline)` | `a2b_base64(&$buf[u8] d, bool strict <- false) -> Result[$buf[u8], EncodingError]`, `b2a_base64(&$buf[u8] d, bool newline <- true) -> $buf[u8]` | |
| `a2b_qp(data, header)` `b2a_qp(data, quotetabs, istext, header)` | `a2b_qp(&$buf[u8] d, bool header <- false)`, `b2a_qp(&$buf[u8] d, QpOptions o) -> $buf[u8]` | `QpOptions { bool quote_tabs; bool is_text; bool header; }` |
| `a2b_hex(hexstr)` `b2a_hex(data, sep, bytes_per_sep)` | `a2b_hex(&$buf[u8] h) -> Result[$buf[u8], EncodingError]`, `b2a_hex(&$buf[u8] d, Option[u8] sep, int32 bytes_per_sep) -> $buf[u8]` | `unhexlify`/`hexlify` aliases already present |
| `crc32` `crc_hqx` | present | |
| `Error` `Incomplete` | `ERR_ENC_BINASCII_ERROR`, `ERR_ENC_INCOMPLETE` | |

## A.3 codecs

| Python | Vetra signature | Notes |
| :--- | :--- | :--- |
| `lookup(encoding)` | present (`UnicodeTranscoder::lookup`) | returns `CodecInfo { name, encode, decode, incremental_encoder, incremental_decoder, stream_reader, stream_writer }` |
| `getencoder(e)` `getdecoder(e)` | `get_encoder(str e) -> Result[Fn[(str, CodecErrorPolicy) -> Result[$buf[u8], EncodingError]], EncodingError]`, `get_decoder` | |
| `getincrementalencoder(e)` `getincrementaldecoder(e)` | `get_incremental_encoder(str e) -> Result[IncrementalEncoder, EncodingError]`, `get_incremental_decoder` | classes `IncrementalEncoder { $method:"encode"(str s, bool final) -> $buf[u8]; reset; getstate; setstate }`, `IncrementalDecoder { decode(&$buf[u8], bool final) -> Result[str, EncodingError]; reset; getstate; setstate }` |
| `getreader(e)` `getwriter(e)` | `get_reader(str e, $handle[Reader] src) -> Result[StreamReader, EncodingError]`, `get_writer` | |
| `StreamReader` | `$class: "StreamReader" { $method:"read"(Option[uint64] size) -> Result[str, EncodingError]; read_line; read_lines; reset; seek; }` | |
| `StreamWriter` | `$class: "StreamWriter" { $method:"write"(str s) -> Result[void, EncodingError]; write_lines; reset; }` | |
| `StreamReaderWriter` `StreamRecoder` | `StreamReaderWriter`, `StreamRecoder` (re-encoding wrapper) | |
| `Codec` `IncrementalEncoder` `IncrementalDecoder` `BufferedIncrementalEncoder` `BufferedIncrementalDecoder` | trait `Codec`, classes above, buffered variants as `$cls` | |
| `register(search_function)` `unregister` | `register_codec(Fn[(str) -> Option[CodecInfo]] f) -> void`, `unregister_codec` | |
| `register_error(name, handler)` `lookup_error(name)` | `register_error_handler(str name, Fn[(&CodecErrorContext) -> Result[(str, uint64), EncodingError]] h) -> void`, `lookup_error_handler(str name) -> Result[Fn, EncodingError]` | built-ins: `strict ignore replace backslashreplace xmlcharrefreplace namereplace surrogateescape surrogatepass` (maps to `CodecErrorPolicy` plus `XmlCharRefReplace`, `NameReplace`, `SurrogatePass`) |
| `strict_errors ignore_errors replace_errors backslashreplace_errors xmlcharrefreplace_errors namereplace_errors` | same snake names, handler functions | |
| `encode(obj, encoding, errors)` `decode(obj, encoding, errors)` | `codec_encode`, `codec_decode` | |
| `open(filename, mode, encoding, errors, buffering)` | `open_encoded(&Path p, OpenMode m, str encoding, CodecErrorPolicy e) -> Result[StreamReaderWriter, EncodingError]` | |
| `iterencode` `iterdecode` | `iter_encode`, `iter_decode` | lazy iterator adapters |
| `BOM BOM_BE BOM_LE BOM_UTF8 BOM_UTF16 BOM_UTF16_BE BOM_UTF16_LE BOM_UTF32 BOM_UTF32_BE BOM_UTF32_LE` | present in 11.1 (`BOM_*` constants) | verify full list |
| `charmap_build` `charmap_encode` `charmap_decode` `utf_8_encode` `utf_8_decode` `latin_1_*` `ascii_*` `escape_encode/decode` `unicode_escape_*` `raw_unicode_escape_*` `utf_16_*` `utf_32_*` `utf_7_*` `readbuffer_encode` | `charmap_build`, `charmap_encode`, `charmap_decode`, `utf_eight_encode`/`utf_eight_decode` shown as `utf8_encode`/`utf8_decode` (exemption token), `latin_one_*` as `latin1_*`, `ascii_encode/decode`, `escape_encode/decode`, `unicode_escape_*`, `raw_unicode_escape_*`, `utf16_*`, `utf32_*`, `utf7_*`, `readbuffer_encode` | low-level `(bytes, consumed)` pairs: `-> Result[($buf[u8], uint64), EncodingError]` |

## A.4 encodings package

Public: `search_function`, `normalize_encoding`, `aliases` table, `CodecRegistryError`; Vetra: `normalize_encoding_name(str) -> str`, `ENCODING_ALIASES: $map[str, str]`, `ERR_ENC_UNKNOWN_CHARSET`. Per-codec module names (`utf_8`, `cp1252`, `idna`, `punycode`, `rot_13`, `hex_codec`, `base64_codec`, `zlib_codec`, `bz2_codec`, `quopri_codec`, `uu_codec`, `mbcs`, `oem`) are labels resolved by `lookup`; bytes-to-bytes labels (`hex`, `base64`, `zlib`, `bz2`, `quopri`, `uu`) are served by the matching module through `codec_encode`/`codec_decode` on `$buf[u8]`.

## A.5 Tests

Known answers per RFC 4648 for each base64 family function; `a85`/`b85` vectors; `b2a_qp` line folding; `b2a_hex` separators; incremental decoder split across multi-byte boundaries; `register_error_handler` custom handler replaces a bad byte; `StreamReader` read-line over split input.
