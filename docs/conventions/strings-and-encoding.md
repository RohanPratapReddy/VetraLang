# END-TO-END STRINGS, ENCODINGS & ESCAPE SEQUENCES SPECIFICATION

- **NOTE**: This specification defines the complete syntax, character bit-widths, memory representations, escape characters, typed formatting specifiers, Unicode model, and string manipulation conventions of **Vetra**.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.
- **NOTE (execution class)**: Every operation in this document that only touches memory (slicing, searching, case mapping, validation, transcoding, formatting into a buffer) is **pure, non-blocking, inline compute**: it has no `$handle[T]` and no suspension point, and it is neither `ASYNC` nor a `SYNC-GATE`. Operations that cross a device boundary (reading a text corpus from `$tier5_storage`, `print` to a terminal) are `ASYNC` and are specified in [`std-io-library.md`](../std/core/std-io-library.md); constant-time comparison and secret-string zeroization are the only `SYNC-GATE`-class operations (constant-time zeroization, Section 12.4).

---

## Table of Contents

1. [Escape Characters & Typed Format Specifiers](#1-escape-characters--typed-format-specifiers)
2. [Character Data-Types & Unicode Encodings (`char8`, `char16`, `char32`)](#2-character-data-types--unicode-encodings-char8-char16-char32)
3. [String Data-Type (`str`) & Memory Architecture](#3-string-data-type-str--memory-architecture)
4. [String Literals: Plain, Raw, Multi-Line, `f""`, `b""`, `c""` & Regex Integration](#4-string-literals-plain-raw-multi-line-f-b-c--regex-integration)
5. [String Operations & Hardware-Accelerated Encoding](#5-string-operations--hardware-accelerated-encoding)
6. [Pipelined SIMD UTF-8 Validation & Formatter (`$pl` / `$tc`)](#6-pipelined-simd-utf-8-validation--formatter-pl--tc)
7. [Einstein Equation String Parsing (`$einsum`) & Tensor String Formatting](#7-einstein-equation-string-parsing-einsum--tensor-string-formatting)
8. [Mathematical String Parsing & Formatting for `$vec`, `$mat`, `$tensor`, `$poly`](#8-mathematical-string-parsing--formatting-for-vec-mat-tensor-poly)
9. [Core `str` API Reference (Complete Method & Function Surface)](#9-core-str-api-reference-complete-method--function-surface)
10. [Unicode Model: Normalization, Case Mapping, Collation, Segmentation & Width](#10-unicode-model-normalization-case-mapping-collation-segmentation--width)
11. [Formatting Mini-Language, `Display`/`Debug` & Number Parsing](#11-formatting-mini-language-displaydebug--number-parsing)
12. [Errors, Security, Edge Cases & Determinism](#12-errors-security-edge-cases--determinism)
13. [Cross-Language String Model Comparison & Migration Tables](#13-cross-language-string-model-comparison--migration-tables)
14. [Platform, Performance, Testing & Cross-Links](#14-platform-performance-testing--cross-links)

---

# 1. ESCAPE CHARACTERS & TYPED FORMAT SPECIFIERS

Vetra standardizes 9 core escape sequences serving dual roles: standard whitespace/layout formatting and typed data-type interpolation specifiers. A further 11 control, literal and character-class escapes complete the **17-escape** inventory (see [`containers-and-constants.md`](containers-and-constants.md) §2.6 and the datatypes spec §2.3).

## 1.1 Complete Escape Sequences Table (the 9 core escapes)

| Escape Sequence | Semantic Name | Category | Description | Hardware / Byte Representation |
| :--- | :--- | :--- | :--- | :--- |
| `\n` | Line Feed / Newline | Layout | Moves cursor/stream to the beginning of the next line | ASCII `0x0A` (`LF`) |
| `\S` | Explicit Space-Bar | Layout / Token | Explicit non-collapsing whitespace symbol | ASCII `0x20` (`SPACE`) |
| `\t` | Horizontal Tab | Layout | Advances cursor to the next horizontal tab-stop (default 4 columns) | ASCII `0x09` (`HT`) |
| `\d` | Integer Specifier | Format Specifier | Formats and interpolates signed integer values (`int4`–`int8k`) | Value-to-string decimal formatting |
| `\f` | Float Specifier | Format Specifier | Formats and interpolates floating-point values (`float4`–`float16k`) | IEEE-754 decimal / scientific notation |
| `\c` | Character Specifier | Format Specifier | Formats and interpolates single character values (`char8`, `char16`, `char32`) | Unicode scalar code-point |
| `\s` | String Specifier | Format Specifier | Formats and interpolates string slices and text sequences (`str`) | UTF-8 byte stream copy |
| `\u` | Unsigned Specifier | Format Specifier | Formats and interpolates unsigned integers (`uint4`–`uint16k`) | Unsigned decimal / hexadecimal formatting |
| `\j` | Complex Specifier | Format Specifier | Formats and interpolates complex numbers (`cmplx-int*`, `cmplx-float*`) | Cartesian string formatting ($a + bj$) |

## 1.2 The Remaining 11 Escapes (Control, Literal, Class)

| Escape | Name | Meaning | Byte / Class |
| :--- | :--- | :--- | :--- |
| `\r` | Carriage Return | Cursor to start of line | `0x0D` |
| `\b` | Backspace | Move back one position | `0x08` |
| `\v` | Vertical Tab | Vertical tab stop | `0x0B` |
| `\a` | Alert / Bell | Audible/visual bell | `0x07` |
| `\\` | Backslash | Literal `\` | `0x5C` |
| `\'` | Single Quote | Literal `'` | `0x27` |
| `\"` | Double Quote | Literal `"` | `0x22` |
| `\0` | Null Character | Zero byte (allowed in `str`; **forbidden** in `c"..."`) | `0x00` |
| `\D` | Non-Digit | Regex class: any character that is not `0`–`9` | class |
| `\w` | Word Character | Regex class: `[a-zA-Z0-9_]` (ASCII); `\w` is Unicode-aware under `$unicode` regex flag | class |
| `\W` | Non-Word Character | Regex class: complement of `\w` | class |

Byte escapes: inside `b"..."`/`br"..."` the form `\xNN` (two hex digits, `00`–`FF`) writes an arbitrary byte; inside a plain `str` literal `\xNN` is accepted only for `NN <= 7F` (a value above `7F` would create invalid UTF-8 and is a lexical error, `E0001`-range).

## 1.3 Layout Escape Sequences (`\n`, `\S`, `\t`)
- `\n`: Inserts a platform-independent newline sequence (`LF` in the language; the I/O layer translates to `CRLF` only on explicit text-mode streams that request it).
- `\S`: Explicitly designates an intentional whitespace character. In string templates, parsers, and regular expressions, `\S` prevents whitespace stripping or minifier compression.
- `\t`: Inserts a horizontal tab-stop boundary.

```vetra
# Layout formatting example
str report_header = "ID\t\tMetric_Name\t\tStatus\n";
str spaced_output = "Field1\S\SField2\S\SField3\n";
```

## 1.4 Typed Data-Type Interpolation Specifiers (`\d`, `\f`, `\c`, `\s`, `\u`, `\j`)
Vetra utilizes inline typed escape characters for type-safe string interpolation:
- `\d`: Ingests any signed integer operand (`int8`, `int32`, `int64`, `int512`).
- `\f`: Ingests any floating-point operand (`float16`, `float32`, `float64`, `float128`).
- `\c`: Ingests any single character operand (`char8`, `char16`, `char32`).
- `\s`: Ingests any string slice (`str`).
- `\u`: Ingests any unsigned integer operand (`uint8`, `uint32`, `uint64`).
- `\j`: Ingests any complex number operand (`cmplx-float32`, `cmplx-float64`).

```vetra
int32 sensor_id = 42;
float64 temperature = 98.65;
char8 unit = 'C';
uint32 packets = 1048576;
cmplx-float64 impedance = 50.0 + 12.5j;

# Typed string interpolation using escape formatters
str log_entry = format("Sensor [\d]: Temp = \f\c, Total Packets = \u, Impedance = \j\n",
                       sensor_id, temperature, unit, packets, impedance);
```

Rules for typed specifiers:
1. **Arity and type are checked at compile time.** The number of typed specifiers in a literal passed to `format`/`print`/`println`/`printf` must equal the number of trailing arguments, and each argument's type must belong to the specifier's family; a mismatch is a compile-time type error (`E1000`-range). At run time a malformed dynamically built specifier string yields `ERR_STR_006` (`FORMAT_SPEC_INVALID`).
2. **Width of the family, not of the operand.** `\d` formats `int4`..`int8k` with the same decimal rules; the operand width never changes the output text.
3. **No locale.** Typed specifiers are locale-free: decimal separator is always `.`, no digit grouping, `\n` is never translated. Locale-aware output goes through `$std::locale` formatters explicitly.
4. **Escape tokens are opaque to the lexer.** `\d`, `\f`, `\c`, `\s`, `\u`, `\j` are kept as two-character escape tokens inside the `str` value and interpreted by the *consumer*: the format engine treats them as typed specifiers, the regex engine treats `\d`/`\s`/`\w` as character classes (Section 4.5). In raw strings (`r"..."`) they are never interpreted by the lexer.

> **PENDING CONVENTION (R2-A6-04)**: the rule that selects between the *specifier* and the *regex class* reading of `\d`, `\s` (and the casing of `\S` as "space" vs "non-whitespace") is stated here by consumer (format-API parameter vs regex-API parameter); conventions do not define a dedicated literal type for either. Proposed Vetra form: `$fmt_str` and `$regex_str` parameter types that tag the consumer. See `gaps/A6.md`.

## 1.5 Unicode Scalar Escape

Because `\u` is the unsigned specifier, the Unicode code-point escape of C (`\uXXXX`/`\UXXXXXXXX`), Java (`\uXXXX`), Python (`\uXXXX`/`\U........`/`\N{name}`) and Rust (`\u{XXXX}`) cannot be reused unchanged.

> **PENDING CONVENTION (R2-A6-03)**: Proposed Vetra Unicode scalar escape: **`\U{h...h}`** (1–6 hex digits, value `<= 0x10FFFF`, not a surrogate), valid in `str`, `char8/16/32` literals and `f"..."`; it encodes as UTF-8 in `str` and as one scalar in a `char32` literal. Surrogate or out-of-range values are lexical errors (`E0001`-range). `\x{...}` is **not** a Unicode escape. Named escapes (`\N{...}`) are not provided (the Unicode name table is not part of the core).

```vetra
$var: str rocket <- "\U{1F680} launch";          # PENDING CONVENTION R2-A6-03
$var: char32 omega <- '\U{03A9}';
```

---

# 2. CHARACTER DATA-TYPES & UNICODE ENCODINGS (`char8`, `char16`, `char32`)

Vetra defines 3 distinct character primitives providing precise control over memory footprint and Unicode code-point widths.

## 2.1 Character Type Hierarchy

| Type | Bit-Width | Standard Encoding | Memory Size | Valid Range | Use Cases |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `char8` / `utf-8` | 8 bits | UTF-8 Scalar Unit | 1 byte | `0x00`–`0xFF` (ASCII & multi-byte UTF-8 units) | High-density text streams, ASCII protocols, network packets |
| `char16` / `utf-16` | 16 bits | UTF-16 Code Unit | 2 bytes | `0x0000`–`0xFFFF` (BMP code points & surrogate pairs) | Windows API interoperability, Java / C# runtime bridges |
| `char32` / `utf-32` | 32 bits | UTF-32 Code Point | 4 bytes | `0x00000000`–`0x0010FFFF` (Full Unicode code space) | Direct constant-time code-point indexing, glyph processing |

Invariants:
- A `char32` always holds a **Unicode scalar value**: `0..=0xD7FF` or `0xE000..=0x10FFFF`. A bit pattern outside that set can only arise through FFI or `$unsafe` casts; `$ubsan` traps it on read and the safe constructor `char32::from_u32` returns `None`.
- `char8` and `char16` are **code units**, not code points: a `char8` may be a lead or continuation byte, a `char16` may be half of a surrogate pair. Only `char32` is a character in the Unicode sense.
- All three are `Copy`, total-ordered by numeric value (which for `char32` equals code-point order and for UTF-8 byte sequences equals code-point order too), and hashable.

## 2.2 Character Declarations & Code-Point Literals

```vetra
char8  ascii_char   = 'A';
char16 wide_char    = 'Ω';
char32 unicode_char = '🚀';

# Numeric code-point conversions
uint32 codepoint = (uint32)unicode_char; # yields 0x1F680
```

## 2.3 Character API

All functions are pure and inline. `c` is a `char32` unless stated; the `char8`/`char16` forms exist only for the ASCII subset and for unit-level predicates.

| Operation | Signature | Behavior | Complexity |
| :--- | :--- | :--- | :--- |
| Checked construction | `char32::from_u32(v: uint32) -> Option[char32]` | `None` for surrogates and `> 0x10FFFF` | $O(1)$ |
| Digit conversion | `char32::from_digit(d: uint32, radix: uint32) -> Option[char32]`; `to_digit(c, radix) -> Option[uint32]` | `radix` in `2..=36`, else `$panic` (contract violation) | $O(1)$ |
| Classification | `is_alphabetic`, `is_numeric`, `is_alphanumeric`, `is_whitespace`, `is_control`, `is_uppercase`, `is_lowercase`, `is_punctuation`, `is_symbol`, `is_mark` (`c: char32) -> bool` | Unicode `General_Category`/`White_Space`/`Alphabetic` properties of the pinned Unicode version | $O(1)$ table lookup (two-stage trie) |
| ASCII fast paths | `is_ascii`, `is_ascii_digit`, `is_ascii_alphabetic`, `is_ascii_hexdigit`, `is_ascii_punctuation`, `is_ascii_uppercase`, `eq_ignore_ascii_case(a, b)` | Branch-free; available for `char8` | $O(1)$ |
| Simple case mapping | `to_ascii_uppercase`, `to_ascii_lowercase` | ASCII only | $O(1)$ |
| Full case mapping | `to_uppercase(c) -> CaseIter`, `to_lowercase(c) -> CaseIter` | Iterator of 1–3 `char32` (`'ß'` upper-cases to `"SS"`) | $O(1)$ |
| Encoded length | `len_utf8(c) -> uint8` (`1..=4`), `len_utf16(c) -> uint8` (`1..=2`) | | $O(1)$ |
| Encode | `encode_utf8(c, &mut [uint8]) -> &str`, `encode_utf16(c, &mut [uint16]) -> &[uint16]` | Buffer too small: `ERR_STR_002` (`BUFFER_TOO_SMALL`) | $O(1)$ |
| Width | `display_width(c) -> uint8` (`0`, `1`, `2`) | UAX #11 East Asian Width + zero-width marks | $O(1)$ |
| Properties | `unicode_script(c)`, `general_category(c)`, `canonical_combining_class(c)` | Unicode Character Database lookups | $O(1)$ |

The Unicode data version is a build-time constant (`$std::unicode::VERSION`); the same compiler release always uses the same version so that case mapping, normalization and segmentation are reproducible.

## 2.4 Conversions Between Character Widths

| From → To | Rule | Failure |
| :--- | :--- | :--- |
| `char32` → `char8`/`char16` | Not a cast. Encode with `encode_utf8`/`encode_utf16` into a unit sequence | – |
| `char8` ASCII (`< 0x80`) → `char32` | Exact (`(char32)c`) | – |
| `char8` ≥ `0x80` → `char32` | Forbidden as a cast (a lone byte is not a scalar); decode a UTF-8 sequence | `Utf8Error` |
| `char16` BMP non-surrogate → `char32` | Exact | – |
| `char16` surrogate → `char32` | Pair-wise decode; lone surrogate is an error | `Utf16Error` |
| `uint32` → `char32` | `char32::from_u32` (checked) or `(char32)v` under `$unsafe` | `None` / UB-free trap under `$ubsan` |

---

# 3. STRING DATA-TYPE (`str`) & MEMORY ARCHITECTURE

## 3.1 The `str` Memory Representation
A string (`str`) in Vetra is a verified, fat pointer slice allocated within Unified Virtual Memory (`$vmem`):
- `data_ptr`: 64-bit reference into `$vmem` pointing to a contiguous sequence of `char8` (UTF-8 bytes).
- `length`: 64-bit integer representing the number of valid UTF-8 bytes.
- `capacity`: 64-bit integer representing allocated buffer capacity in `$vmem`.

```vetra
$struct: $string_descriptor {
    $data_ptr: &$vmem.char8;
    $length: uint64;
    $capacity: uint64;
    $encoding: uint8;                # 0 = UTF-8, 1 = UTF-16, 2 = UTF-32
}
```

Two ownership forms share this descriptor:

| Form | Declared as | Fields live | `capacity` | Mutation |
| :--- | :--- | :--- | :--- | :--- |
| Borrowed view (slice) | `&str` / `$ref(&str)` | `data_ptr`, `length` | not stored (`0` in the descriptor) | read-only; lifetime bound to the owner by the borrow checker (`E2000`-range on a dangling view) |
| Owned string | `$own str` | all four | allocated bytes | `$mut` required; growth is amortized $O(1)$ (capacity doubles, minimum `16` bytes, rounded to a `64`-byte cache line above `256` bytes) |
| Literal | `str` literal in `$rodata` | `data_ptr`, `length` | `0` | immutable for the program lifetime (`$static`) |

Invariants (checked in `$dev`, assumed in `$release`):
1. `length <= capacity` for owned strings; `data_ptr[0..length]` is **valid UTF-8** (`$encoding == 0`).
2. Maximum length is `2^63 - 1` bytes; larger requests return the allocation `Err` (`ERR_STR_007`).
3. No NUL termination is stored or required; the bytes after `length` are unspecified (zeroized on `$drop` for `$secret` strings).
4. An empty string has `length == 0` and `capacity == 0` and never allocates.
5. `$encoding` values `1`/`2` describe `UTF-16`/`UTF-32` buffers owned by `$list[char16]`/`$list[char32]`; `str` itself is always UTF-8.

## 3.2 Memory Tier Placement in `$vmem`
- **Read-Only String Literals**: Stored in immutable `$vmem.$tier0_cache` or `$rodata`.
- **Dynamic Resizable Strings**: Allocated in `$vmem.$tier2_dram` or `$vmem.$tier1_vram` with automatic borrow-check tracking.
- **Persistent Text Corpora**: Mapped via kernel-bypass direct I/O into `$vmem.$tier5_storage`.

| Tier (canonical) | Typical string content | Notes |
| :--- | :--- | :--- |
| `$tier0_cache` | Hot literals, interned identifiers, SSO-sized scratch | Tier-0 residency is advisory; literals are re-fetched from `$rodata` on eviction |
| `$tier1_vram` | Token strings for GPU text kernels (tokenizers, regex-on-GPU) | Device-side access only; host reads go through `cohere` |
| `$tier2_dram` | Default placement of owned strings | `@tier_hint(dram)` is the explicit form |
| `$tier3_cxl` | Large pooled text buffers (logs shared across nodes) | Access via the fabric pointer fields |
| `$tier4_zram` | Compressed cold text | Transparent to the `str` API; reads decompress pages on demand |
| `$tier5_storage` | Memory-mapped text corpora | Reads are page-faulting `ASYNC` in the I/O layer; the `str` view itself is a plain slice |

Because `__vetragot__` deduplicates identical `$vmem` values into one physical `Origin` and encodes similar values as `Origin ± delta`, equal strings stored in different containers share storage until one is written (copy-on-write); the `str` API never exposes this.

```vetra
# Allocating string in specific memory tier
$own str telemetry_log @tier_hint(dram) = "System telemetry stream ignited.\n";
```

## 3.3 String Slicing & Zero-Copy Substrings
- Slicing a string produces a borrowed sub-slice without allocating new memory:

```vetra
$own str full_message = "ERROR: Sensor fault detected at cycle 1084\n";

# Zero-copy borrowed slice with explicit lifetime
$ref(&str) prefix = full_message[0..5]; # references "ERROR"
```

Slicing rules:
- Indices are **byte offsets** and must fall on UTF-8 code-point boundaries; a boundary violation traps with `$panic` (`ERR_STR_005`, `INVALID_UTF8_BOUNDARY`). `get_slice` is the checked form returning `Option`.
- Open ranges are allowed: `s[..n]`, `s[n..]`, `s[..]`, inclusive `s[a..=b]` (see [`constants,notations-and-operators.md`](constants,notations-and-operators.md) §13).
- A slice of a slice is a slice of the original owner; the borrow checker keeps the owner immutable while any slice is live.

## 3.4 Interning & Symbol Strings
- Compile-time identical literals are folded into one `$rodata` entry (string pooling); equality of two literals is a pointer-and-length compare.
- `$intern(s: &str) -> Symbol` returns a process-wide `uint32` symbol id with $O(1)$ equality and hashing; interned bytes live in `$tier2_dram` for the program lifetime and are never freed. Interning is for identifiers and map keys, never for unbounded external input (it is a memory-growth vector; see Section 12.4).

---

# 4. STRING LITERALS: PLAIN, RAW, MULTI-LINE, `f""`, `b""`, `c""` & REGEX INTEGRATION

## 4.1 Literal Inventory

| Literal | Type | Escapes processed | Interpolation | Newlines | Notes |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `"..."` | `&str` (`$rodata`) | all 17 + `\xNN` (≤ `7F`) | no (typed specifiers `\d`... are consumed by `format`) | no | Single-line |
| `r"..."` | `&str` | none | no | no | Raw: backslashes literal; a double quote cannot be written inside |
| `'''...'''` / `"""..."""` | `&str` | all (as `"..."`) | no | yes | Multi-line text block; as the **first statement** of a module/fn/mtd/cls/struct/trait/enum/stmac it is a **docstring** (see [`constants,notations-and-operators.md`](constants,notations-and-operators.md) §9.2); unterminated = `E0813` |
| `f"..."` | `$own str` (`$rodata` if folded) | all | `{expr}`, `{expr:spec}`, `{{`/`}}` | no | Compile-time checked |
| `b"..."` / `br"..."` | `&[uint8]` | `\xNN`, ASCII only | no | no | `br` disables escapes |
| `c"..."` / `cr"..."` | `&CStr` | UTF-8 or `\xNN` ≠ 0 | no | no | Auto-appended `\0`; interior `\0` forbidden |
| `'x'` | `char8`/`char16`/`char32` | all single-char escapes | no | no | Type chosen by annotation, default `char32` for non-ASCII, `char8` for ASCII |

## 4.2 Raw String Literals (`r"..."`)
- Raw strings preserve escape sequences literally without parsing backslashes:

```vetra
# Raw string preserves backslashes for regex patterns and file paths
str regex_pattern = r"(\S+)\s*=\s*(\d+)";
str windows_path  = r"C:\Registrar\Language\Runtimes";
```

A raw string ends at the first `"`. There is no hash-delimited form (`r#"..."#` is not part of Vetra); text containing `"` uses a plain or multi-line literal.

## 4.3 Multi-Line Text Blocks
- Multi-line strings preserve formatting and line breaks cleanly:

```vetra
str sql_query = '''
    SELECT sensor_id, temperature, voltage
    FROM telemetry_table
    WHERE cycle_count > \d
    ORDER BY timestamp ASC;
''';
```

Rules: the literal contains every byte between the delimiters including the first newline and all leading indentation (no implicit dedent). Use `dedent()` and `trim_start_matches` (Section 9) to normalize. Line endings in the source file are normalized to `LF` by the lexer. A `'''` block that is the first statement of a definition is a docstring, not a value.

## 4.4 `f"..."`, `b"..."` and `c"..."` Literals (see also Section 9.3)
Specialized literal prefixes are fully specified in Section 9.3 (types, storage, compile-time checks, edge cases).

## 4.5 Integration with Regular Expressions (`regular-expressions`)
- The `regular-expressions` state machine model compiles regex strings into deterministic finite automata (DFA), where every state is strictly defined as an individual `$struct`:

```vetra
$struct: $state_match_start {
    $id: 0;
    $expected_char: 'E';
}

$struct: $state_match_error {
    $id: 1;
    $expected_char: 'R';
}

$struct: $state_utf8_lead_byte {
    $id: 2;
    $expected_len: uint8;
}

$struct: $state_utf8_continuation {
    $id: 3;
    $remaining_bytes: uint8;
}

$struct: $state_format_specifier_parsed {
    $id: 4;
    $specifier_code: char8;
}

$struct: $state_string_interned {
    $id: 5;
    $rodata_hash: uint64;
}

$stmac: ($name <- "error_regex_dfa"; $model <- "regular-expressions"){
    $current_state: &$state_match_start;

    $transition: ($from <- &$state_match_start, $to <- &$state_utf8_lead_byte, $guard <- (byte_val >= 0x80)) {
        $current_state <- &$state_utf8_lead_byte;
    }
    $transition: ($from <- &$state_utf8_lead_byte, $to <- &$state_utf8_continuation, $guard <- (cont_valid == true)) {
        $current_state <- &$state_utf8_continuation;
    }
    $transition: ($from <- &$state_utf8_continuation, $to <- &$state_string_interned, $guard <- (codepoint_complete == true)) {
        $current_state <- &$state_string_interned;
    }
}
```

Regex-literal conventions: patterns are written as raw strings (`r"\d+"`) or as plain strings with doubled backslashes (`"\\d+"`); the engine ([`regex-parser-engine.md`](../engines/regex-parser-engine.md), library [`std-regex-library.md`](../std/core/std-regex-library.md)) operates on UTF-8 bytes (classes are Unicode-aware by default, `AsciiOnly` restricts them; PENDING R3-RGX-04 for the older "only with `$unicode`" wording of table row 1.2), and its default engine, the counting divergent automaton, matches a fixed pattern in `O(len(target))` time and `O(m + n_div * k)` space with **no backtracking anywhere**; back-references and look-around exist only in the opt-in recurrent-memory matcher under a cost and memory budget. A Python `re` compatibility dialect exists ([`regex-rules.md`](../others/regex-rules.md) Section 14).

---

# 5. STRING OPERATIONS & HARDWARE-ACCELERATED ENCODING

## 5.1 SIMD-Accelerated String Operations
- Hardware vector units (AVX-512 / ARM NEON) accelerate string operations across `$vmem`:
  - `c_strlen` (on `&CStr` / `*const char8` only): 64-byte parallel null-terminator search via AVX-512 mask registers (`K0`). `str::len` never scans.
  - `strcmp` / `compare`: 64-byte vector comparison producing instant similarity masks.
  - `to_upper` / `to_lower` (ASCII fast path): Vectorized ASCII bit-flipping across 512-bit registers; non-ASCII input falls to the Unicode table path.
  - `find` / `contains`: two-way search with a SIMD first/last-byte filter (`vpcmpeqb`).
  - `char_count`: population count of non-continuation bytes (`(b & 0xC0) != 0x80`).

## 5.2 UTF-8 Validation & Transcoding
- The runtime verifies UTF-8 byte sequences in parallel:
  - Validates leading byte masks (`110xxxxx`, `1110xxxx`, `11110xxx`) and continuation bytes (`10xxxxxx`).
  - Converts between `char8` (UTF-8), `char16` (UTF-16), and `char32` (UTF-32) with zero memory allocations when writing into pre-sized buffers.

### 5.2.1 Well-Formed UTF-8 (RFC 3629 / Unicode Table 3-7)

| Scalar range | Byte 1 | Byte 2 | Byte 3 | Byte 4 |
| :--- | :--- | :--- | :--- | :--- |
| `U+0000`–`U+007F` | `00`–`7F` | | | |
| `U+0080`–`U+07FF` | `C2`–`DF` | `80`–`BF` | | |
| `U+0800`–`U+0FFF` | `E0` | `A0`–`BF` | `80`–`BF` | |
| `U+1000`–`U+CFFF` | `E1`–`EC` | `80`–`BF` | `80`–`BF` | |
| `U+D000`–`U+D7FF` | `ED` | `80`–`9F` | `80`–`BF` | |
| `U+E000`–`U+FFFF` | `EE`–`EF` | `80`–`BF` | `80`–`BF` | |
| `U+10000`–`U+3FFFF` | `F0` | `90`–`BF` | `80`–`BF` | `80`–`BF` |
| `U+40000`–`U+FFFFF` | `F1`–`F3` | `80`–`BF` | `80`–`BF` | `80`–`BF` |
| `U+100000`–`U+10FFFF` | `F4` | `80`–`8F` | `80`–`BF` | `80`–`BF` |

Everything else is ill-formed: overlong encodings (`C0`, `C1`, `E0 80..9F`, `F0 80..8F`), surrogates (`ED A0..BF`), values above `10FFFF` (`F4 90..`, `F5`–`FF`), stray continuation bytes, and truncated sequences. `from_utf8` reports `Utf8Error { valid_up_to: uint64, error_len: Option[uint8] }` (`error_len == None` means an incomplete sequence at end of input, which a streaming decoder may resume with more bytes).

### 5.2.2 Ill-Formed Input Handling Policies

| Policy | Behavior | API |
| :--- | :--- | :--- |
| `strict` (default) | Return `Err(Utf8Error)` | `from_utf8` |
| `replace` | Substitute `U+FFFD` per maximal ill-formed subpart (Unicode "best practice"; one `U+FFFD` per truncated/invalid prefix) | `from_utf8_lossy(&[uint8]) -> $own str` |
| `ignore` | Drop invalid bytes | `from_utf8_ignore` |
| `escape` | Substitute `\xNN` text for each invalid byte (round-trippable) | `from_utf8_escape` |
| `unchecked` | Caller guarantees validity; `$unsafe` | `from_utf8_unchecked` |

```vetra
$fn:"decode_log_line"(&[uint8] raw) -> Result[$own str, Utf8Error] {
    $match: from_utf8(raw) {
        Ok(view) => { $ret Ok(view.to_owned()); },
        Err(e)   => {
            # keep the valid prefix, report where it broke
            $var: &str good <- from_utf8_unchecked(raw[0..e.valid_up_to]);
            $ret Err(e);
        }
    }
}
```

### 5.2.3 Streaming Decoders
`Utf8Decoder` keeps at most 3 pending bytes between chunks so a multi-byte scalar split across two network or file reads is never reported as an error; `finish()` returns `Utf8Error { error_len: None }` if input ended mid-sequence. BOM handling: `strip_bom` removes a leading `EF BB BF` (UTF-8), `FF FE`/`FE FF` (UTF-16 LE/BE) or `FF FE 00 00`/`00 00 FE FF` (UTF-32) and reports which encoding it implies.

---

# 6. PIPELINED SIMD UTF-8 VALIDATION & FORMATTER (`$pl` / `$tc`)

```vetra
$pl: SimdUtf8TranscodePipeline ($mode: $parallel, $topology: $SIME, $tc: "utf8_simd_tc") {
    $stage: LeadMaskStage ($routine: $pico_routine) -> uint64;
    $stage: SurrogateDecodeStage ($routine: $nano_routine) -> char32;
    $stage: FormatInterpolateStage ($routine: $micro_routine) -> str;
}
```

Stage contract: `LeadMaskStage` classifies 64 bytes per step into ASCII / lead / continuation masks (one `uint64` per block); `SurrogateDecodeStage` combines lead + continuation lanes into `char32` (and pairs UTF-16 surrogates on the reverse path); `FormatInterpolateStage` appends the results into an owned `str`. The `$tc` (`utf8_simd_tc`) throttles the pipeline by buffer fill so a slow consumer applies backpressure to the validating producer.

---

# 7. EINSTEIN EQUATION STRING PARSING (`$einsum`) & TENSOR STRING FORMATTING

The string subsystem works closely with the [Regex Parser Engine](../engines/regex-parser-engine.md) (`regex-parser-engine.md`) and the [Tensor Engine](../engines/tensor-engine.md) (`tensor-engine.md`) to parse algebraic equations and format multi-dimensional arrays:

1. **Einstein Summation Equation Parsing (`$einsum`)**:
   - Equation strings (e.g., `"bij,bjk->bik"`, `"i,j->ij"`, `"...ij,...jk->...ik"`) are scanned using a SIMD-accelerated regex pattern matching subscript tokens `[a-zA-Z]+|\.\.\.`, operand separators `,`, and the output projection arrow `->`.
   - Whitespace is stripped zero-copy, and malformed equations emit `E9005` (`ERR_TENSOR_EINSUM_PARSE_ERROR`) with exact column error indicators.
2. **Matrix, Tensor & Diagonal View Formatting**:
   - Tensors, eigenvalues (`$eigval`), eigenvectors (`$eigvec`), and virtual diagonal tensors (`$diagconv`) support pretty-printing via `format()`, `$fmt`, `println()`, and LaTeX export:

```vetra
# Parsing einsum equation string
$var: Tensor[float32:3] Y <- $einsum("bij,bjk->bik", A, B);

# Formatting tensor matrices & virtual diagonal views
$var: Mat[float32] D <- $diagconv(u);
println("Virtual Diagonal Matrix:\n{}", D.to_string(precision: 4));
println("LaTeX Export:\n{}", D.to_latex());
```

Formatting limits for large tensors: `to_string` elides the middle of any axis longer than `$fmt_edge_items * 2` (default edge items `3`, threshold `1000` elements) with `...`; `to_string(full: true)` disables elision. Numeric formatting inside tensors follows Section 11 (shortest round-trip floats unless `precision` is given).

---

# 8. MATHEMATICAL STRING PARSING & FORMATTING FOR `$vec`, `$mat`, `$tensor`, `$poly`

The string subsystem provides native serialization, pretty-printing, and algebraic equation parsing for mathematical containers ([`containers-vector,matrix,tensor-and-polynomials.md`](containers-vector,matrix,tensor-and-polynomials.md)):

```vetra eol
# 1. Vector Formatting
$var: v <- $vec[f64, 3][1.5, -2.25, 0.0]
$var: str_v <- v.to_string(precision: 2)           # "[1.50, -2.25, 0.00]"

# 2. Matrix Formatting & LaTeX Generation
$var: M <- $mat[f64, 2, 2][[1.0, 2.0], [3.0, 4.0]]
$var: str_m <- M.to_string()                       # "[[1.0, 2.0], [3.0, 4.0]]"
$var: ltx_m <- M.to_latex()                        # "\begin{bmatrix} 1.0 & 2.0 \\ 3.0 & 4.0 \end{bmatrix}"

# 3. Polynomial Algebraic String Parsing & Formatting
$var: p <- $poly[f64][2.0, -3.0, 1.0]              # x^2 - 3x + 2
$var: str_p <- p.to_algebraic_string()             # "x^2 - 3x + 2"

# Parsing polynomial string representation into $poly container
$var: parsed_p <- $poly[f64]::parse("3x^3 - 5x + 4")
$var: deg <- parsed_p.degree()                     # 3
```

Parsing contract: `$poly[T]::parse(&str) -> Result[$poly[T], ParseError]` accepts terms `c`, `cx`, `x^n`, `cx^n` joined by `+`/`-`, optional spaces, integer exponents `>= 0`; `ParseError { column: uint64, expected: str }` points at the first offending column. `$vec`/`$mat`/`$tensor` provide `from_str` for the exact format `to_string` emits (round-trip guarantee for finite values; `NaN`/`Inf` round-trip as `nan`/`inf`/`-inf`).

---

# 9. CORE `str` API REFERENCE (COMPLETE METHOD & FUNCTION SURFACE)

`s` is `&str` unless noted; owned-mutation methods take `&mut $own str`. Index/length results are `uint64` byte offsets. **Execution class for the whole table: pure inline compute** (no suspension). Allocation, where noted, is from `$vmem.$tier2_dram`; allocation failure returns/raises `ERR_STR_007`. All search/compare functions are **thread-safe** on shared reads; mutation requires exclusive `&mut` (the borrow checker rejects data races).

## 9.1 Construction, Inspection & Conversion

| Operation | Signature | Return / Error Behavior | Complexity | Ownership & Thread-Safety |
| :--- | :--- | :--- | :--- | :--- |
| **Byte length / emptiness** | `len(s: &str) -> uint64`, `is_empty(s: &str) -> bool` | Exact UTF-8 byte count (never scans for NUL) | $O(1)$ | Read-only borrow `&str`; thread-safe |
| **Code-point count** | `char_count(s: &str) -> uint64` | Counts valid Unicode scalar values (`char32`) | $O(N)$ SIMD | Read-only borrow `&str`; thread-safe |
| **Capacity** | `capacity(s: &$own str) -> uint64`, `reserve(s: &mut $own str, extra: uint64)`, `shrink_to_fit(s: &mut $own str)`, `clear(s: &mut $own str)` | `reserve` grows geometrically; `clear` keeps capacity | $O(1)$ / $O(N)$ copy on growth | Exclusive |
| **Validated construction** | `from_utf8(bytes: &[uint8]) -> Result[&str, Utf8Error]` | Returns `Err(Utf8Error)` with failing byte offset on invalid UTF-8 | $O(N)$ SIMD | Zero-copy borrow over `bytes` |
| **Lossy / unchecked construction** | `from_utf8_lossy(bytes) -> $own str`, `from_utf8_unchecked(bytes) -> &str` (`$unsafe`) | Lossy never fails (`U+FFFD`); unchecked is UB-free only if the caller proves validity (`$ubsan` can trap in `$dev`) | $O(N)$ / $O(1)$ | Lossy allocates |
| **From UTF-16/32** | `from_utf16(units: &[uint16]) -> Result[$own str, Utf16Error]`, `from_utf32(cps: &[char32]) -> Result[$own str, Utf32Error]` | Lone surrogate or non-scalar is an error; `_lossy` forms substitute `U+FFFD` | $O(N)$ SIMD | Allocates |
| **Bytes view** | `as_bytes(s: &str) -> &[uint8]`, `into_bytes(s: $own str) -> $own $list[uint8]` | Zero-copy; `into_bytes` moves the buffer | $O(1)$ | Borrow / move |
| **Checked slicing** | `get_slice(s: &str, start: uint64, end: uint64) -> Option[&str]` | `None` if `start`/`end` out of bounds or not on a UTF-8 code-point boundary; `s[start..end]` traps with `$panic` | $O(1)$ | Zero-copy sub-slice in `$vmem` |
| **Boundary test** | `is_char_boundary(s, i: uint64) -> bool`, `floor_char_boundary(s, i)`, `ceil_char_boundary(s, i)` | `i == len` is a boundary | $O(1)$ | Read-only |
| **Code-point access** | `chars(s) -> Iter[char32]`, `char_indices(s) -> Iter[(uint64, char32)]`, `bytes(s) -> Iter[uint8]`, `nth_char(s, n) -> Option[char32]` | Decodes lazily | $O(1)$ per step; `nth_char` $O(n)$ | Borrow |
| **Lines** | `lines(s) -> Iter[&str]` | Splits on `\n`, strips a trailing `\r`; no empty last line for terminal newline | $O(1)$ init | Borrow |
| **Conversion** | `to_owned(s) -> $own str`, `to_string(v: T) -> $own str` (`T: Display`), `into_boxed_str` | Allocates and copies | $O(N)$ | New owner |

## 9.2 Search, Split, Trim, Case, Compare & Mutate

| Operation | Signature | Return / Error Behavior | Complexity | Ownership & Thread-Safety |
| :--- | :--- | :--- | :--- | :--- |
| **Search & predicates** | `contains(s: &str, pat: &str) -> bool`, `starts_with(...)`, `ends_with(...)`, `find(...) -> Option[uint64]` | Byte index of first match or `None` | $O(N)$ SIMD Two-Way / `vpcmpeqb` | Read-only borrow |
| **Pattern generality** | `pat` may be `&str`, `char32`, `&[char32]`, or a predicate `Fn(char32) -> bool`; also `rfind`, `find_iter`, `matches`, `match_indices`, `count_matches` | Non-overlapping matches left to right; empty pattern matches at every boundary | $O(N + M)$ | Borrow |
| **Character-set search** | `find_any_of(s, set: &str) -> Option[uint64]`, `span(s, set) -> uint64` (≈ `strspn`), `cspan(s, set) -> uint64` (≈ `strcspn`) | | $O(N)$ | Borrow |
| **Splitting & trimming** | `split(s: &str, sep: &str) -> Iter[&str]`, `trim(s: &str) -> &str` | Lazy zero-copy slice iterator; `trim` strips Unicode `White_Space` | $O(1)$ init, $O(N)$ iter | Zero-copy borrows |
| **Split variants** | `split_n(s, sep, n)`, `rsplit`, `rsplit_n`, `split_once(s, sep) -> Option[(&str, &str)]`, `rsplit_once`, `split_terminator`, `split_inclusive`, `split_whitespace`, `split_ascii_whitespace`, `splitlines`, `partition(s, sep) -> (&str, &str, &str)`, `rpartition` | `split_once` is the `partition` analogue that returns `None` when absent | $O(N)$ | Zero-copy |
| **Trim variants** | `trim_start`, `trim_end`, `trim_matches(pat)`, `trim_start_matches`, `trim_end_matches`, `strip_prefix(s, p) -> Option[&str]`, `strip_suffix` | | $O(k)$ | Zero-copy |
| **Join & repeat** | `join(parts: Iter[&str], sep: &str) -> $own str`, `concat(parts) -> $own str`, `repeat(s, n: uint64) -> $own str` | `repeat` overflow beyond `2^63-1` bytes: `ERR_STR_007` | $O(\text{total})$ one allocation (length pre-computed) | Allocates |
| **Padding & alignment** | `pad_start(s, width, fill: char32) -> $own str`, `pad_end`, `center`, `zfill(s, width)` | Width counts **display columns** unless `bytes: true` | $O(N)$ | Allocates |
| **Mutation & allocation** | `push_str(s: &mut str, rhs: &str)`, `push(s, c: char32)`, `insert(s, i, rhs)`, `insert_char`, `remove(s, i) -> char32`, `truncate(s, len)`, `pop(s) -> Option[char32]`, `retain(s, pred)`, `drain(s, range) -> Iter[char32]`, `replace(s: &str, old: &str, new: &str) -> $own str`, `replace_n`, `replace_range(s, range, rhs)` | Amortized growth in `$vmem.$tier2_dram`; panics only on OOM; `insert`/`remove` at a non-boundary trap with `ERR_STR_005` | Amortized $O(\|\text{rhs}\|)$ / $O(N)$ | Requires `$mut` or allocates new `$own str` |
| **Case & folding** | `to_upper(s) -> $own str`, `to_lower(s) -> $own str`, `to_ascii_upper`, `to_ascii_lower`, `casefold(s) -> $own str`, `eq_ignore_case(a, b) -> bool`, `title_case(s)`, `swap_case(s)`, `make_ascii_uppercase(&mut s)` | Full Unicode mapping (`'ß'`→`"SS"`, final-sigma rule applied by `to_lower`, locale-free; Turkish dotless-i only via `to_lower_locale`); `eq_ignore_case` compares `casefold` forms | $O(N)$ SIMD for ASCII | Allocates |
| **Comparison** | `compare(a, b) -> Ordering` (bytewise = code-point order), `eq(a, b)`, `a <=> b`, `==`, `===`, `compare_ignore_ascii_case`, `compare_collated(a, b, locale) -> Ordering` | Bytewise compare of valid UTF-8 equals code-point order; `==` on `str` is exact (no normalization); `===` additionally requires identical encoding/capacity-independent bytes (same as `==` for `str`) | $O(N)$ SIMD | Read-only |
| **Constant-time compare** | `ct_eq(a: &str, b: &str) -> bool` (`$const_time`) | Time independent of the first differing index; lengths compared first in constant time over the padded max | $O(\max(N, M))$ | `SYNC-GATE`-class discipline (no early exit) |
| **Escaping** | `escape_debug(s) -> $own str`, `escape_default(s)`, `escape_unicode(s)` | `escape_debug` is what `{:?}` prints (quotes, `\n`, `\t`, `\\`, `\xNN` for controls, `\U{...}` for non-printable) | $O(N)$ | Allocates |
| **Tab & indentation** | `expand_tabs(s, width <- 4) -> $own str`, `dedent(s) -> $own str`, `indent(s, prefix)` | `dedent` removes the common leading whitespace of non-blank lines | $O(N)$ | Allocates |
| **Translate** | `translate(s, table: &$dict[char32, Option[str]]) -> $own str`, `remove_chars(s, set)` | `None` deletes the character | $O(N)$ | Allocates |
| **Transcoding** | `to_utf16(s: &str) -> $list[char16]`, `to_utf32(s: &str) -> $list[char32]` | Emits U+FFFD replacement or `Result` error on unpaired surrogates | $O(N)$ SIMD | Allocates target container in `$vmem` |
| **Encode/decode to named charsets** | `encode(s, charset: &str, errors: ErrorPolicy) -> Result[$list[uint8], EncodeError]`, `decode(bytes, charset, errors) -> Result[$own str, DecodeError]` | Charsets: `utf-8`, `utf-16le/be`, `utf-32le/be`, `latin-1`, `windows-1252`, `ascii`, `shift_jis`, `gbk`, ... (table in [`std-encoding-library.md`](../std/core/std-encoding-library.md)); policies `strict`/`replace`/`ignore`/`escape` | $O(N)$ | Allocates |
| **C string interop** | `to_cstr(s) -> Result[$own CString, NulError]`, `CStr::from_ptr(p: *const char8) -> &CStr` (`$unsafe`), `CStr::to_str() -> Result[&str, Utf8Error]` (read-only method), `c_strlen(p)` | `to_cstr` fails if `s` contains `\0` | $O(N)$ | `CString` owns a NUL-terminated copy |
| **Hash** | `hash(s, hasher)`, `hash_ignore_ascii_case(s)` | Hashes the bytes (not the capacity) so equal strings hash equal; default hasher is SipHash-1-3-keyed per process (HashDoS-safe) | $O(N)$ | Read-only |

## 9.3 Specialized String & Byte Literal Forms (`GAP-CONV-03`)

In addition to standard UTF-8 literals (`"..."`), raw strings (`r"..."`), and multi-line strings (`'''...'''`), Vetra defines three specialized literal prefixes:

| Literal Form | Resulting Type | Storage & Lifetime | Encoding & Escape Rules | Primary Use Case |
| :--- | :--- | :--- | :--- | :--- |
| **`f"..."`** | `$own str` (or static `&str` if `$comptime`-pure) | `$vmem.$tier2_dram` (or `$rodata` if folded) | Full UTF-8; `{expr}` and `{expr:fmt}` interpolation; `{{`/`}}` literal braces | Compile-time checked formatting & CLI/log output |
| **`b"..."` / `br"..."`** | `&[uint8]` (coerces to `Arr[uint8:N]`) | `$rodata` (program lifetime, `$static`) | ASCII (`0x00`–`0x7F`) + `\xNN` byte escapes only; `br"..."` disables escapes | Binary protocols, magic headers, SIMD byte tables |
| **`c"..."` / `cr"..."`** | `&CStr` (`$std::ffi::CStr`) | `$rodata` (program lifetime, auto-appended `\0`) | Valid UTF-8 or non-zero `\xNN`; **interior `\0` forbidden** | Zero-copy NUL-terminated C FFI (`*const char8`) |

1. **Compile-Time Checked `f"..."` Interpolation**:
   - Every `{expr}` placeholder inside `f"..."` is type-checked at compile time: `{expr}` requires `Display`, `{expr:?}` requires `Debug`, and numeric format specifiers (`:08x`, `:.4f`, `:b`) are validated against the expression's type.
   - Unbalanced braces, invalid format specifiers, or missing `Display`/`Debug` implementations fail compilation (`E0001`–`E0999` syntax / `E1000`-range type error).
   - Placeholder expressions are evaluated **once, left to right**, and may not contain a bare `}` or an unparenthesized `:` (use parentheses around ternary/slice expressions).
2. **Byte-String `b"..."` Edge Cases**:
   - Non-ASCII scalar values (`> 0x7F`) written directly inside `b"..."` are rejected by the lexer (`E0001`–`E0999`); arbitrary raw bytes MUST use `\xNN` (e.g., `b"\xFF\x00"`).
3. **C-String `c"..."` Edge Cases**:
   - The compiler appends a single trailing `0x00` byte in `$rodata` without allocating at runtime. Any explicit `\0` or `\x00` inside the literal body triggers a compile-time interior-NUL error (`E0001`–`E0999`) to prevent silent truncation across C FFI boundaries.

```vetra
$import: $std::ffi::CStr;

# 1. Compile-time checked f-string interpolation
$var: str host <- "node-07";
$var: uint16 port <- 9000u16;
$var: $own str endpoint <- f"tcp://{host}:{port:04}";
$var: $own str escaped  <- f"literal braces: {{ok}} -> {endpoint}";

# 2. Byte-string literals (&[uint8] in $rodata)
$var: &[uint8] elf_magic <- b"\x7FELF\x02\x01\x01\x00";
$var: &[uint8] raw_regex <- br"\d+\.\d+";

# 3. NUL-terminated C-string literal (&CStr in $rodata)
$var: &CStr lib_name <- c"libvetra_rt.so";
$var: *const char8 c_ptr <- lib_name.as_ptr();
```

## 9.4 Worked Example: Word Frequency With Normalization and Zero-Copy Tokens

```vetra
$import: { $std::strings; $std::unicode; $std::collections; }

$fn:"word_frequencies"(&str text) -> $dict[$own str, uint64] {
    $var: $dict[$own str, uint64] counts <- {};
    $var: $own str normalized <- $std::unicode::nfc(text);      # Section 10.1
    for token in normalized.split_whitespace() {
        $var: &str word <- token.trim_matches($lambda(c): !c.is_alphanumeric());
        $if (word.is_empty()) { $continue; }
        $var: $own str key <- word.casefold();                  # Unicode-correct, not to_lower
        counts[key] <- counts.get(key).unwrap_or(0) + 1;
    }
    $ret counts;
}

$test: "word_frequencies_folds_case_and_normalizes" {
    $var: counts <- word_frequencies("Straße STRASSE strasse, e\U{0301}le\U{0301}phant éléphant");
    assert_eq(counts["strasse"], 3);          # "ß".casefold() == "ss"
    assert_eq(counts["éléphant"], 2);         # NFC makes the two spellings equal
}
```

## 9.5 Worked Example: Streaming Network Text With Resumable Decoding

```vetra
$import: { $std::strings; $std::net; $std::io; }

$fn:"read_lines"(&mut TcpStream sock, uint64 max_line) -> Result[$list[$own str], StreamError] {
    $var: $list[$own str] lines <- [];
    $var: Utf8Decoder dec <- Utf8Decoder::new();
    $var: $own str pending <- "";
    $var: Arr[uint8:4096] buf;
    $loop {
        $var: n <- await sock.read(&mut buf)?;                 # ASYNC: returns $handle[uint64]
        $if (n == 0) { $break; }
        pending.push_str(dec.feed(buf[0..n])?);                # keeps <= 3 pending bytes across reads
        $loop {
            $var: Option[uint64] nl <- pending.find("\n");
            $if (nl.is_none()) { $break; }
            lines.push(pending[0..nl.unwrap()].trim_end().to_owned());
            pending <- pending[nl.unwrap() + 1..].to_owned();
        }
        $if (pending.len() > max_line) { $ret Err(StreamError::LineTooLong); }
    }
    dec.finish()?;                                              # Err if input ended mid-scalar
    $ret Ok(lines);
}
```

---

# 10. UNICODE MODEL: NORMALIZATION, CASE MAPPING, COLLATION, SEGMENTATION & WIDTH

All algorithms follow the Unicode Standard version pinned by `$std::unicode::VERSION` (Section 2.3). Results are deterministic across targets (no locale, no OS table).

## 10.1 Normalization (UAX #15)

| Form | Function | Meaning |
| :--- | :--- | :--- |
| NFC | `nfc(s: &str) -> $own str` | Canonical decomposition then canonical composition (default interchange form) |
| NFD | `nfd(s)` | Canonical decomposition |
| NFKC | `nfkc(s)` | Compatibility decomposition + composition (`ﬁ` → `fi`, `²` → `2`) |
| NFKD | `nfkd(s)` | Compatibility decomposition |
| Quick check | `is_nfc(s) -> bool` etc. | $O(N)$, short-circuits on `YES`/`NO` before the `MAYBE` slow path |
| Streaming | `NormalizeIter[Form]` | Segment-wise (stops at stable code points), $O(1)$ extra memory |

Rule of thumb: store and compare text in NFC; use NFKC only for identifiers/search keys (it is lossy). `==` never normalizes implicitly (`"é" == "e\U{0301}"` is `false`); use `eq_normalized(a, b)`.

## 10.2 Case Mapping & Case Folding
- `to_upper`/`to_lower` implement the full (multi-character) Unicode `SpecialCasing` mappings; `'İ'` lower-cases to `"i̇"` (`i` + `U+0307`) in locale-free mode.
- `casefold` implements `CaseFolding.txt` full folding; `eq_ignore_case(a, b) == (casefold(a) == casefold(b))`.
- Locale-tailored variants (`to_lower_locale(s, "tr")`) are provided by `$std::locale`; core functions never read the environment.

## 10.3 Collation & Locale Comparison (UCA / UTS #10)
- `compare` is bytewise (code-point order): fast and total but **not** linguistically sorted.
- `compare_collated(a, b, locale)` / `Collator::new(locale, strength)` implements the Unicode Collation Algorithm with CLDR tailoring; strengths `Primary` (base letters), `Secondary` (accents), `Tertiary` (case), `Identical`. `sort_key(s) -> $list[uint8]` yields a bytewise-comparable key for indexing. Collation data is loaded from `$std::locale`, not baked into the core.

## 10.4 Segmentation (UAX #29, #14) & Width (UAX #11)

| Boundary | Function | Notes |
| :--- | :--- | :--- |
| Grapheme cluster | `graphemes(s) -> Iter[&str]`, `grapheme_count(s)` | Extended grapheme clusters: combining marks, Hangul syllable sequences, regional-indicator pairs (flags), ZWJ emoji sequences |
| Word | `words(s)`, `word_indices(s)` | UAX #29 word boundaries (not the same as `split_whitespace`) |
| Sentence | `sentences(s)` | UAX #29 sentence boundaries |
| Line break opportunities | `line_breaks(s) -> Iter[(uint64, BreakKind)]` | UAX #14 `Mandatory`/`Allowed` |
| Display width | `display_width(s) -> uint64` | UAX #11 `Wide`/`Fullwidth` = 2, combining marks and ZWJ = 0, emoji presentation = 2, controls = 0 |

`char_count` ≠ `grapheme_count` ≠ `display_width` in general (`"👨‍👩‍👧"` is 5 `char32`, 1 grapheme, width 2).

## 10.5 Identifier & Security Properties
- Source identifiers follow UAX #31 (`XID_Start`/`XID_Continue`) after NFC; the compiler rejects non-NFC identifiers and flags mixed-script confusables (UTS #39) as a warning.
- Bidirectional control characters (`U+202A`–`U+202E`, `U+2066`–`U+2069`) in string literals and comments are a lexical error unless escaped (guards against "Trojan Source"); `$allow_bidi` lifts this per literal.
- `skeleton(s)`/`is_confusable(a, b)` implement the UTS #39 confusable skeleton for lookalike-name checks.

---

# 11. FORMATTING MINI-LANGUAGE, `Display`/`Debug` & NUMBER PARSING

## 11.1 Brace Format Specification
`{[arg][:spec]}` where `arg` is empty (next positional), an index (`{0}`), or a name (`{host}`), and

```text
spec   := [[fill]align][sign]['#']['0'][width]['.' precision][type]
fill   := any char32 other than '{' or '}'
align  := '<' | '>' | '^'
sign   := '+' | '-' | ' '
width  := integer | arg_name '$' | arg_index '$'
precision := integer | arg_name '$' | arg_index '$' | '*'
type   := '' | '?' | 'x' | 'X' | 'o' | 'b' | 'e' | 'E' | 'g' | 'G' | 'f' | 'F' | 's' | 'c' | 'd' | 'u' | 'p'
```

| Type | Applies to | Output |
| :--- | :--- | :--- |
| `` (empty) | any `Display` | default `Display` |
| `?` | any `Debug` | `escape_debug` for strings/chars, structural form for containers; `{:#?}` pretty-prints with indentation |
| `d`, `u` | integers | decimal (`d` signed, `u` unsigned; equivalent to `\d`, `\u`) |
| `x`, `X`, `o`, `b` | integers | hex lower/upper, octal, binary; `#` adds `0x`, `0X`, `0o`, `0b` |
| `f`, `F` | floats | fixed-point; default precision is the shortest round-trip, **not** 6 |
| `e`, `E` | floats | scientific, `1.5e3` / `1.5E3` |
| `g`, `G` | floats | shortest of fixed/scientific |
| `s` | `str` | string with width/precision (precision truncates at a code-point boundary) |
| `c` | `char32` | the character |
| `p` | pointers | logical `$vmem` address in hex |

Rules:
- `fill`/`align` count **display columns** (Section 10.4), not bytes; `'0'` flag is sign-aware zero padding for numbers.
- Width/precision from arguments (`{:>width$.prec$}`) must be `uint64`; wrong type is a compile-time error.
- `{{` and `}}` are literal braces. Escapes of Section 1 are processed by the lexer first, so `"\n{x}"` works as expected; typed specifiers `\d \f ...` and brace placeholders may be mixed in one literal, but arguments are consumed in left-to-right order of appearance across both kinds.
- Float output is **shortest round-trip** (Ryū) unless `precision` is given; with `precision`, correctly rounded (round-half-even on the exact binary value). `-0.0` prints `-0.0`; `NaN` prints `NaN` (`nan` under `{:e}`/lowercase types), infinities print `inf`/`-inf`.
- User types implement `Display`/`Debug` through `Formatter[T]` (see [`std-strings-and-format-library.md`](../std/core/std-strings-and-format-library.md) §5); formatting writes into a caller-provided sink and never allocates unless the sink grows.

```vetra
$fn:"table_row"(&str name, float64 value, uint32 count) -> $own str {
    $ret f"{name:<12}|{value:>10.3f}|{count:#010x}|{count:08b}";
}

$test: "format_spec_matrix" {
    assert_eq(f"{42:+}", "+42");
    assert_eq(f"{255:#x}", "0xff");
    assert_eq(f"{3.14159:8.2f}", "    3.14");
    $var: str ab <- "ab";
    assert_eq(f"{ab:*^7}", "**ab***");
    assert_eq(f"{0.1 + 0.2}", "0.30000000000000004");
    $var: str nl_text <- "a\nb";
    assert_eq(f"{nl_text:?}", "\"a\\nb\"");
}
```

## 11.2 Parsing Numbers From Strings
| Function | Behavior |
| :--- | :--- |
| `parse[T](s: &str) -> Result[T, ParseError]` | `T` an integer, float, `bool`, `char32`, or any `FromStr` type; **no whitespace skipping**, no locale, optional leading `+`/`-` for signed integers, `_` digit separators accepted only with `parse_with(allow_underscores: true)` |
| `parse_radix[T](s, radix: uint32)` | `radix` in `2..=36`; wrong radix is `ERR_STR_003` |
| `parse_prefixed[T](s)` | Accepts `0x`/`0o`/`0b` prefixes like source literals |
| `from_chars_*` / `to_chars_*` | Allocation-free forms in `$std::strings::charconv` |

Errors: `ParseError { kind: Empty \| InvalidDigit \| Overflow \| Underflow \| InvalidSyntax, offset: uint64 }` (kind names are shown for the struct; the library error id is `ERR_STR_004`, `PARSE_OVERFLOW_OR_SYNTAX`). Float parsing uses Eisel-Lemire with a correct slow path (exactly rounded for every finite decimal input); `"nan"`, `"inf"`, `"infinity"` are accepted case-insensitively.

---

# 12. ERRORS, SECURITY, EDGE CASES & DETERMINISM

## 12.1 Error Surface
String errors are carried by structs (`Utf8Error`, `Utf16Error`, `Utf32Error`, `ParseError`, `NulError`, `EncodeError`, `DecodeError`) inside `Result[T, E]`; library-level symbolic ids are the `ERR_STR_001`–`ERR_STR_007` set of [`std-strings-and-format-library.md`](../std/core/std-strings-and-format-library.md) §8.2 (`INDEX_OUT_OF_BOUNDS`, `BUFFER_TOO_SMALL`, `INVALID_BASE`, `PARSE_OVERFLOW_OR_SYNTAX`, `INVALID_UTF8_BOUNDARY`, `FORMAT_SPEC_INVALID`, `ALLOCATION_FAILED`). Compile-time failures use the lexical `E0001`-range and type `E1000`-range diagnostics; no new numeric registry code is introduced by this document. Contract violations (`s[i..j]` off a boundary, `radix` out of range) are `$panic`; every one has a fallible twin returning `Result`/`Option`.

## 12.2 Mid-Codepoint & Surrogate Rules
1. **Mid-Codepoint Slicing**: Indexing or slicing `s[i..j]` where `i` or `j` falls inside a multi-byte UTF-8 sequence (continuation byte `10xxxxxx`) is a runtime contract violation (`$panic` in debug/release); use `get_slice()` for fallible slicing or `as_bytes()` for raw byte access.
2. **Surrogate Code Points (`U+D800`–`U+DFFF`)**: Valid in `char16` (UTF-16 surrogate pairs) for Windows/JVM interop, **forbidden** in UTF-8 `str` and `char32` scalar values (rejected by `from_utf8` with `Utf8Error`). A "WTF-8" superset for lone-surrogate OS strings exists only as `$std::os::OsString`, never as `str`.
3. **Grapheme Clusters vs. Code Points**: `char32` represents a single Unicode scalar value, not a user-perceived grapheme cluster (e.g., `"e\U{0301}"` or ZWJ emoji sequences have multiple `char32` values). Use `graphemes` (Section 10.4) or `$std::text` / `$std::unicode` for grapheme segmentation.
4. **Empty String & SSO**: An empty `$own str` has `$length == 0` and `$capacity == 0` with zero heap allocation; `$rodata` literals have immutable lifetime for the entire program duration. Short owned strings (`<= 23` bytes) may use the inline small-string layout of `$std::strings::owned` (`ERR_STR` boundary tests at lengths `22, 23, 24, 25`); this is invisible to the `str` API.
5. **NUL bytes**: `\0` is an ordinary character in `str`; only `CString`/`c"..."` treat it as a terminator and reject it in the body.
6. **Line endings**: `lines` handles `\n` and `\r\n`; lone `\r` is **not** a line break in `lines` (use `splitlines` for the full UAX #14 mandatory-break set including `\r`, `U+0085`, `U+2028`, `U+2029`).

## 12.3 Determinism & Numerics
- Float formatting and parsing are exactly specified (Section 11) and bit-identical on x86-64, ARM64, RISC-V and GPU host code.
- Case mapping, folding, normalization, segmentation and width are table-driven from the pinned Unicode version; none depends on `LANG`/`LC_*`.
- Hashing uses a per-process random key by default; `StableHasher` (fixed-key, specified algorithm) is available when cross-process determinism is needed.

## 12.4 Security & Resource Limits
- **Constant-time comparison**: use `ct_eq` for secrets/MACs; `==` short-circuits. Strings that hold secrets are declared `$secret str`, allocated in `$vmem.$tier1_secure_sram` (alias of `$tier1_vram` secure region), zeroized in constant time on `$drop` (**`SYNC-GATE`**: constant-time zeroization) and excluded from checkpoints/core dumps.
- **Injection**: never build SQL/shell/HTML by `f"..."`; use parameterized APIs. `f"..."` literals are tagged `$tainted` when any interpolated value is tainted external input, and `$sanitized` APIs reject tainted strings at compile time.
- **Trojan Source / homoglyphs**: Section 10.5.
- **Memory growth**: `$intern` is for bounded vocabularies only; `repeat`, `join` and `format` pre-compute the final length and fail with `ERR_STR_007` before allocating when it would exceed the available `$vmem`.
- **Regex DoS**: the default regex engine is linear-time and never backtracks; back-reference/look-around features are opt-in (`RegexFlags::RecurrentMemory`) and run in the recurrent-memory matcher under a `cost_budget` and a `memory_budget`; there is no backtracking engine.

---

# 13. CROSS-LANGUAGE STRING MODEL COMPARISON & MIGRATION TABLES

## 13.1 Model Comparison

| Feature | Vetra | C | C++ | Python | Rust | Java |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Default encoding | UTF-8 (`char8` / `str`) | Encoding-agnostic `char*` | `char` / `char8_t` (UTF-8) | Unicode (UCS-1/2/4) | UTF-8 (`String`/`&str`) | UTF-16 / Compact Latin-1 |
| Mutability | `$own str` mutable; `&str` immutable view | Mutable `char*` | `std::string` mutable; `string_view` immutable | Immutable `str` | `String` mutable; `&str` immutable | Immutable `String`; mutable `StringBuilder` |
| NUL termination | Length-prefixed (`$length`), not NUL-terminated | NUL-terminated (`\0`) | Length-prefixed + `\0` | Length-prefixed | Length-prefixed (separate `CStr`) | Length-prefixed |
| Indexing unit | Byte-range slice on code-point boundaries; `char32` for code points | Byte (`char`) | Byte (`char`) | Code point (`O(1)`) | Byte (`u8`), must be char boundary | UTF-16 code unit (`char`) |
| Literal storage | `$rodata` / `$vmem.$tier0_cache` | `.rodata` | `.rodata` | Interned constants | `.rodata` (program lifetime `&str`) | String pool |
| Invalid-encoding policy | `Result` / explicit lossy | UB / silent | UB / silent (`std::string` is bytes) | `errors=` handler | `Result` / lossy | replacement char on decode |
| Normalization in `==` | none (explicit `eq_normalized`) | none | none | none | none | none (`Normalizer`) |
| Format strings | `f"..."`, `format`, `\d`-style typed, `printf` | `printf` family | `std::format`, iostreams | f-strings, `%`, `str.format` | `format!` | `String.format`, text blocks |
| Interpolation checked | compile time | `-Wformat` (warning) | compile time (`std::format`) | run time | compile time | run time |

## 13.2 C `<string.h>` / `<ctype.h>` / `<stdlib.h>` → Vetra

| C | Vetra | Notes |
| :--- | :--- | :--- |
| `strlen` | `len(s)` ($O(1)$) / `c_strlen(p)` for `*const char8` | |
| `strcpy`, `strncpy`, `strlcpy` | `push_str` / `to_owned` / `copy_from_slice` | No overflow possible; `strncpy` padding semantics not reproduced |
| `strcat`, `strncat` | `push_str`, `+` | |
| `strcmp`, `strncmp`, `strcasecmp` | `compare`, `compare_prefix(a, b, n)`, `compare_ignore_ascii_case` | |
| `strcoll`, `strxfrm` | `compare_collated`, `sort_key` | locale object, not global state |
| `strchr`, `strrchr`, `strstr` | `find(char32)`, `rfind`, `find(&str)` | return `Option[uint64]` |
| `strspn`, `strcspn`, `strpbrk` | `span`, `cspan`, `find_any_of` | |
| `strtok`, `strtok_r` | `split` / `split_whitespace` | no hidden state |
| `strdup`, `strndup` | `to_owned`, `to_owned_n` | |
| `strerror` | `$std::errors` `describe(code)` | |
| `memcpy`, `memmove`, `memcmp`, `memchr`, `memset` | `$std::mem` (`copy`, `move`, `compare`, `find_byte`, `fill`) | bytes, not strings |
| `isalpha` ... `isxdigit`, `toupper`, `tolower` | `char32::is_alphabetic` ..., `to_ascii_uppercase` | Unicode-aware by default; `is_ascii_*` for C locale behavior |
| `atoi`, `atol`, `strtol`, `strtod` | `parse[T]`, `parse_radix[T]` | errors are values, no `errno` |
| `wchar_t`, `wcslen`, `mbstowcs` | `$list[char32]`/`to_utf32`, `from_utf32` | `wchar_t` is 16-bit on Windows and 32-bit elsewhere; Vetra never uses it |
| `char8_t`, `mbrtoc8`, `c16rtomb`, `mbrtoc32` | `char8`, `encode_utf8`, `encode_utf16`, `Utf8Decoder` | |

## 13.3 C++ / Java / Python / Rust → Vetra (selected)

| Upstream | Vetra |
| :--- | :--- |
| C++ `std::string`/`string_view`, `substr`, `find`, `rfind`, `find_first_of`, `compare`, `starts_with`, `ends_with`, `contains` | `$own str`/`&str`, `s[a..b]`, `find`, `rfind`, `find_any_of`, `compare`, `starts_with`, `ends_with`, `contains` |
| C++ `std::format`, `std::to_chars`, `std::from_chars`, `std::stoi` | `format`/`f"..."`, `to_chars`, `from_chars`, `parse[T]` |
| C++ `std::u8string`/`u16string`/`u32string`, `<codecvt>` (deprecated) | `str`, `to_utf16`/`to_utf32`, `from_utf16`/`from_utf32`, `encode`/`decode` |
| C++ `<locale>` `std::collate`, `std::toupper(locale)` | `$std::locale` `Collator`, `to_upper_locale` |
| Java `String.length/charAt/substring/indexOf/split/join/strip/repeat/lines/chars/codePoints/format/formatted/isBlank/toUpperCase/equalsIgnoreCase/compareTo/matches/replaceAll` | `len`/`nth_char`/`s[a..b]`/`find`/`split`/`join`/`trim`/`repeat`/`lines`/`bytes`+`chars`/`chars`/`format`/`f"..."`/`is_blank`/`to_upper`/`eq_ignore_case`/`compare`/`$std::regex` `matches`/`regex_replace` |
| Java `StringBuilder`/`StringBuffer` | `$own str` with `push_str` (single type; no thread-safe variant; share via `$sync`) |
| Java text blocks (`"""`), `Character.*`, `Normalizer`, `Collator`, `Charset` | `'''...'''`/`"""..."""`, `char32::*`, `nfc`..., `Collator`, `encode`/`decode` |
| Python `str.upper/lower/casefold/title/capitalize/swapcase/strip/lstrip/rstrip/split/rsplit/splitlines/partition/rpartition/join/replace/find/rfind/index/rindex/count/startswith/endswith/zfill/center/ljust/rjust/expandtabs/translate/maketrans/isalpha/isdigit/isalnum/isspace/isupper/islower/istitle/isnumeric/isdecimal/isidentifier/isprintable/encode/format/format_map/removeprefix/removesuffix` | `to_upper/to_lower/casefold/title_case/capitalize/swap_case/trim/trim_start/trim_end/split/rsplit/splitlines/partition/rpartition/join/replace/find/rfind/find (index errors → Option)/count_matches/starts_with/ends_with/zfill/center/pad_end/pad_start/expand_tabs/translate/(table literal)/chars().all(is_alphabetic)/all(is_ascii_digit)/is_alphanumeric/is_whitespace/is_uppercase/is_lowercase/is_title_case/is_numeric/is_decimal_digit/is_identifier/is_printable/encode/format/format_map/strip_prefix/strip_suffix` |
| Python `bytes`, `bytearray`, `str.encode/bytes.decode`, `codecs`, `unicodedata.normalize/category/name`, `string.Template`, `textwrap.wrap/dedent/indent/fill/shorten` | `&[uint8]`/`$list[uint8]`, `encode`/`decode`, `$std::encoding::codec`, `nfc`/`general_category`, `Template` (`$std::strings`), `wrap`/`dedent`/`indent`/`fill`/`shorten` (`$std::text`) |
| Rust `str::{len,is_empty,chars,char_indices,bytes,lines,split*,rsplit*,splitn,trim*,strip_prefix/suffix,find,rfind,matches,match_indices,replace,replacen,to_uppercase,to_lowercase,to_ascii_*,eq_ignore_ascii_case,repeat,parse,is_char_boundary,as_bytes,escape_*}` | same-named functions in Section 9 (Vetra uses `casefold`/`eq_ignore_case` for Unicode folding) |
| Rust `String::{push,push_str,insert,insert_str,pop,remove,truncate,retain,drain,clear,capacity,reserve,shrink_to_fit,into_bytes,from_utf8,from_utf8_lossy,from_utf16}` | Section 9.1 / 9.2 |
| Rust `char::{is_alphabetic,to_digit,from_u32,len_utf8,encode_utf8,to_uppercase}` | Section 2.3 |
| Rust crates `unicode-normalization`, `unicode-segmentation`, `unicode-width`, `unicode-xid`, `bstr`, `memchr`, `encoding_rs` | Sections 10.1, 10.4, 10.4, 10.5, `&[uint8]` helpers in `$std::bytes`, SIMD `find`, `decode`/`encode` |

## 13.4 Not Provided (with reason)

| Upstream feature | Status | Reason |
| :--- | :--- | :--- |
| C `gets`, unbounded `strcpy`/`sprintf` | Not provided | Unsafe by construction; `gets_s`/`push_str`/`snprintf` equivalents only |
| `wchar_t` / `std::wstring` | Not provided | Platform-width-dependent; use `char16`/`char32` containers |
| Python `str` O(1) code-point indexing | Not provided | `str` is UTF-8 bytes; use `char32` lists or `nth_char` ($O(n)$) |
| Java `String.intern()` global pool mutability | Replaced by `$intern` (symbols) | Explicit, bounded use |
| Java/Python string identity (`is`/`==` on references) | Not applicable | `===` compares exact value bytes, not references |
| Python `str.format` attribute/index traversal (`{a.b[0]}`) | Not provided | Arbitrary-expression placeholders are available in `f"..."` instead |
| Rust `r#"..."#` hash-delimited raw strings | Not provided | Use plain or multi-line literals when `"` is needed |
| C adjacent-literal concatenation (`"a" "b"`) | Not provided | Use `+`, `f"..."`, or a multi-line literal |
| Implicit locale-dependent `toupper`/`strcoll` | Not provided | Locale is an explicit argument (`$std::locale`) |

---

# 14. PLATFORM, PERFORMANCE, TESTING & CROSS-LINKS

## 14.1 Platform & SIMD
- **Platform Interop**: POSIX/Linux syscalls consume UTF-8 `char8` directly; Windows Win32 `*W` APIs require UTF-16 `char16` transcoding at the FFI boundary (`to_utf16` into a stack buffer for paths `<= 260` units, heap otherwise); macOS file names are normalized to NFD by HFS+ (APFS preserves) so path comparison uses `eq_normalized`.
- **SIMD Acceleration**: AVX-512 (`VPTERNLOG` / `VPCMPEQB` with `k0`–`k7` 64-byte masks) on `x86_64`, NEON 16-byte vector loads on `aarch64`, SVE2 predicate-driven loops, and RVV on `riscv64` accelerate `from_utf8`, `c_strlen`, `find`, and ASCII case folding. A scalar fallback with identical results exists for every kernel (used when `$cpu_features` lacks the vector set, and in the bootstrap Stage 0/1 compilers).
- **GPU**: `$tier1_vram` strings are processed by tokenizer/regex kernels; host/device sync is the `cohere` operation of [`operations.md`](operations.md) §12.4 and is `ASYNC` unless followed by a stream barrier.

## 14.2 Performance Targets (informative)
| Operation | Target throughput (x86-64 AVX-512, warm cache) |
| :--- | :--- |
| `from_utf8` validation, ASCII-dominant | `>= 30 GB/s` |
| `from_utf8`, mixed 2/3/4-byte | `>= 8 GB/s` |
| `find` (single byte / short literal) | `>= 20 GB/s` / `>= 6 GB/s` |
| `to_upper` ASCII | `>= 25 GB/s` |
| `nfc` on already-NFC text | `>= 2 GB/s` (quick-check path) |

## 14.3 Testing Guidance
- Include empty strings, 1-byte ASCII, 2/3/4-byte UTF-8 (`Ω`, `🚀`), 63/64/65-byte SIMD boundary strings, invalid UTF-8 (`0xFF`, overlong encodings, truncated sequences), and mid-codepoint slice panic tests.
- Run the Unicode conformance suites: `NormalizationTest.txt`, `GraphemeBreakTest.txt`, `WordBreakTest.txt`, `CaseFolding`/`SpecialCasing` golden vectors, and UTF-8 well-formedness vectors from Unicode Table 3-7.
- Differential fuzz: SIMD kernels vs. scalar reference on random bytes of length `0..=4096` with injected ill-formed sequences.

```vetra
$test: "utf8_validation_boundaries" {
    assert_true(from_utf8(b"\xC3\xA9").is_ok());                    # é
    assert_true(from_utf8(b"\xC0\x80").is_err());                   # overlong NUL
    assert_true(from_utf8(b"\xED\xA0\x80").is_err());               # surrogate
    assert_true(from_utf8(b"\xF4\x90\x80\x80").is_err());           # > U+10FFFF
    $var: Utf8Error e <- from_utf8(b"abc\xE2\x82").unwrap_err();
    assert_eq(e.valid_up_to, 3);
    assert_true(e.error_len.is_none());                             # truncated, resumable
}

$bench: "find_literal_in_64mib"(iterations: 50, warmup: 5) {
    $var: $own str hay <- "ab".repeat(33_554_432) + "needle";
    black_box(hay.find("needle"));
}
```

## 14.4 Cross-Links
- Escape sequences & literal matrix: [`containers-and-constants.md`](containers-and-constants.md) (§2)
- Operators on strings (`+`, `*`, ranges, `<=>`), comments and docstrings: [`constants,notations-and-operators.md`](constants,notations-and-operators.md)
- Primitive types and escape inventory: [`datatypes,buffers,registers-and-containers.md`](datatypes,buffers,registers-and-containers.md)
- Regex DFA & `$einsum` parsing: [`regex-parser-engine.md`](../engines/regex-parser-engine.md)
- Character & string standard library: [`std-io-library.md`](../std/core/std-io-library.md)
- Strings, views, charconv & formatting library: [`std-strings-and-format-library.md`](../std/core/std-strings-and-format-library.md)
- Encodings, BOM and codecs: [`std-encoding-library.md`](../std/core/std-encoding-library.md)
- Error model: [`error-handling-and-diagnostics.md`](error-handling-and-diagnostics.md)

> **RESOLVED (owner decision 2026-11-19): non-atomic dtype layout.** `$cmplx`, `$byte`, `$frac`, `$decimal`, `$str` and `$stack` are specified by [`complex-dtype-and-operations.md`](complex-dtype-and-operations.md), [`byte-dtype-and-operations.md`](byte-dtype-and-operations.md), [`fraction-and-decimal-dtypes-and-operations.md`](fraction-and-decimal-dtypes-and-operations.md), [`string-dtype-and-operations.md`](string-dtype-and-operations.md) and [`stack-container-and-operations.md`](stack-container-and-operations.md); summary of layout and dynamic allocation rules (empty never allocates, geometric growth, owned vs borrowed, `$vmem` elastic and SoA storage) in `.dmp/.fmt/vetra-dtypes.md` §7 and `.dmp/.fmt/vetra-containers.md` §9. Where this file omits or differs, those files win until the owner decides.

> **Decision (owner, 2026-11-19)**: small strings follow `string-dtype-and-operations.md` (no 23-byte small-string optimisation; empty never allocates); minimum capacity `str` 16, `$list` 8, `$stack` 8; `$stack` header 32 bytes (`top`, `limit` and the buffer fields), `$list` header 24 bytes, each per its own spec; scalar dtypes (`$cmplx`, `$byte`, `$frac`, `$decimal`), `$stack` and `$str` live in `std/core` (`std/dsa` re-exports `$stack`); VBF and DCVBF tags `0xB_` for `$frac` and `0xC_` for `$decimal` (`$decimal` moves to the next free block if it clashes with the `float256` .. `float16k` family); `byte` alignment 1, owned buffers 8-aligned at allocation.

> **RESOLVED (owner decision 2026-11-19): small-string layout vs the string dtype spec.** [`string-dtype-and-operations.md`](string-dtype-and-operations.md) §1.2 describes only borrowed / owned / `$rodata` forms with empty strings never allocating; the `<= 23` byte inline layout above (and `R2-C3-03` in `std-strings-and-format-library.md`) is not part of it. Minimum owned capacity is `16` bytes here and in the dtype spec, but `8` elements for `DynamicArray[T]`.

> **Decision (owner, 2026-11-19)**: small strings follow `string-dtype-and-operations.md` (no 23-byte small-string optimisation; empty never allocates); minimum capacity `str` 16, `$list` 8, `$stack` 8; `$stack` header 32 bytes (`top`, `limit` and the buffer fields), `$list` header 24 bytes, each per its own spec; scalar dtypes (`$cmplx`, `$byte`, `$frac`, `$decimal`), `$stack` and `$str` live in `std/core` (`std/dsa` re-exports `$stack`); VBF and DCVBF tags `0xB_` for `$frac` and `0xC_` for `$decimal` (`$decimal` moves to the next free block if it clashes with the `float256` .. `float16k` family); `byte` alignment 1, owned buffers 8-aligned at allocation.
