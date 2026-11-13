# STRINGS, NON-OWNING VIEWS, CHARCONV & FORMATTING STANDARD LIBRARY ($std::strings / $std::format)

- **NOTE**: This specification defines the complete Strings & Formatting Standard Library providing C++ Standard Library equivalents for `<string>` (`String` with 23-byte SSO, `WString`, `U8String`, `U16String`, `U32String`), `<string_view>` (`StringView` / `BasicStringView`), `<charconv>` (`to_chars` / `from_chars`), `<format>` (`format`, `format_to`, `vformat`, `Formatter`), and seamless integration with `<regex>` ([`std-regex-library.md`](std-regex-library.md)) and [`strings-and-encoding.md`](../../conventions/strings-and-encoding.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

| Sub-Namespace | C++ Header Mapping | Core Constructs | Memory Tier Binding |
| :--- | :--- | :--- | :--- |
| **`$std::strings::owned`** | `<string>` | `BasicString[CharT]`, `String` (`char8`), `WString`, `U8String`, `U16String`, `U32String`, numeric parse/encode | Stack 23B SSO / `$vmem.$tier2_dram` |
| **`$std::strings::view`** | `<string_view>` | `BasicStringView[CharT]`, `StringView`, zero-copy borrow `'a`, `npos` | Zero-allocation fat slice `{ptr, len}` |
| **`$std::strings::charconv`** | `<charconv>` | `to_chars`, `from_chars`, `ToCharsResult`, `FromCharsResult`, `CharsFormat` | Stack / In-place buffer (`0` heap) |
| **`$std::format`** | `<format>` | `format`, `format_to`, `formatted_size`, `vformat`, `FormatContext`, `Formatter[T]` | `$vmem.$tier0_cache` staging |
| **`$std::strings::regex`** | `<regex>` (bridge) | Re-exports `$std::regex::{Regex, Match, findall, split, grep}` | Delegates to D-FSA `$std::regex` |

---

# 2. MANAGED OWNED STRINGS & SSO (`$std::strings::owned` — `<string>`)

## 1. Small-String Optimization (SSO) Memory Representation
Every `String` occupies 24 bytes: strings `<= 23` bytes live inline inside the stack struct without `$vmem` heap allocation; longer strings spill seamlessly to `$vmem.$tier2_dram`.

```vetra
$const: u64 npos <- 0xFFFFFFFF_FFFFFFFF;

$class: "BasicString"[CharT <- char8] {
    $field: $arr[u8, 24]: sso_or_heap;

    # Constructors & Conversion
    $fn:"new"() -> BasicString[CharT];
    $fn:"from_literal"(str s) -> BasicString[CharT];
    $fn:"with_capacity"(u64 cap) -> BasicString[CharT];
    $fn:"to_string"[Num](Num value) -> String;

    # Size & Buffer Management
    $fn:"len"() -> u64;
    $fn:"capacity"() -> u64;
    $fn:"empty"() -> bool;
    $fn:"is_sso_inline"() -> bool;
    $fn:"reserve"(u64 new_cap) -> void;
    $fn:"shrink_to_fit"() -> void;
    $fn:"clear"() -> void;

    # Modification & Search
    $fn:"push_back"(CharT ch) -> void;
    $fn:"pop_back"() -> Option<CharT>;
    $fn:"append"(StringView sv) -> &mut BasicString[CharT];
    $fn:"insert"(u64 pos, StringView sv) -> &mut BasicString[CharT];
    $fn:"erase"(u64 pos, u64 count <- npos) -> &mut BasicString[CharT];
    $fn:"replace"(u64 pos, u64 count, StringView sv) -> &mut BasicString[CharT];
    $fn:"substr"(u64 pos, u64 count <- npos) -> BasicString[CharT];
    $fn:"find"(StringView needle, u64 pos <- 0) -> u64;
    $fn:"rfind"(StringView needle, u64 pos <- npos) -> u64;
    $fn:"starts_with"(StringView prefix) -> bool;
    $fn:"ends_with"(StringView suffix) -> bool;
    $fn:"contains"(StringView sub) -> bool;
    $fn:"as_view"() -> BasicStringView[CharT];
}

# Standard width type aliases
$type: String    <- BasicString[char8];
$type: U8String  <- BasicString[char8];
$type: U16String <- BasicString[char16];
$type: U32String <- BasicString[char32];
$type: WString   <- BasicString[char16];

# Checked string-to-number parsing
$fn:"stoi"(StringView s, u32 base <- 10) -> Result[i32, string];
$fn:"stoll"(StringView s, u32 base <- 10) -> Result[i64, string];
$fn:"stoul"(StringView s, u32 base <- 10) -> Result[u64, string];
$fn:"stod"(StringView s) -> Result[f64, string];
```

---

# 3. NON-OWNING VIEWS (`$std::strings::view` — `<string_view>`)

Borrow-checked, immutable `16`-byte `{ data_ptr, length }` descriptor enabling zero-copy slicing over string literals, `String`, or stack byte arrays:

```vetra
$struct: BasicStringView[CharT <- char8] {
    $field: *const CharT ptr;
    $field: u64 len_bytes;

    $fn:"from_str"(str s) -> BasicStringView[CharT];
    $fn:"size"() -> u64;
    $fn:"empty"() -> bool;
    $fn:"at"(u64 idx) -> Result[CharT, string];
    $fn:"substr"(u64 pos, u64 count <- npos) -> BasicStringView[CharT];
    $fn:"remove_prefix"(u64 n) -> void;
    $fn:"remove_suffix"(u64 n) -> void;
    $fn:"starts_with"(BasicStringView[CharT] prefix) -> bool;
    $fn:"ends_with"(BasicStringView[CharT] suffix) -> bool;
    $fn:"contains"(BasicStringView[CharT] sub) -> bool;
    $fn:"find"(BasicStringView[CharT] needle, u64 pos <- 0) -> u64;
    $fn:"to_owned"() -> BasicString[CharT];
}

$type: StringView <- BasicStringView[char8];
```

---

# 4. FAST LOCALE-FREE CHARACTER CONVERSIONS (`$std::strings::charconv` — `<charconv>`)

Zero-allocation, deterministic, locale-independent numeric $\leftrightarrow$ ASCII serialization and parsing using Ryū float formatting and Eisel-Lemire exact float parsing:

```vetra
$enum: CharsFormat : uint8 {
    General    = 0x00,
    Scientific = 0x01,
    Fixed      = 0x02,
    Hex        = 0x04
}

$struct: ToCharsResult {
    $field: *mut u8 next_ptr;
    $field: bool ok;
    $field: u16 error_code;            # 0 on success, Errc::ValueTooLarge on truncated buffer
}

$struct: FromCharsResult {
    $field: *const u8 next_ptr;
    $field: bool ok;
    $field: u16 error_code;            # InvalidArgument or ResultOutOfRange
}

$fn:"to_chars_int"[T: Integral](*mut u8 first, *mut u8 last, T value, i32 base <- 10) -> ToCharsResult;
$fn:"to_chars_float"[F: FloatingPoint](*mut u8 first, *mut u8 last, F value, CharsFormat fmt <- CharsFormat::General, i32 precision <- -1) -> ToCharsResult;
$fn:"from_chars_int"[T: Integral](*const u8 first, *const u8 last, &mut T out_val, i32 base <- 10) -> FromCharsResult;
$fn:"from_chars_float"[F: FloatingPoint](*const u8 first, *const u8 last, &mut F out_val, CharsFormat fmt <- CharsFormat::General) -> FromCharsResult;
```

---

# 5. TYPE-SAFE FORMATTING ENGINE (`$std::format` — `<format>`)

Compile-time checked Python/C++20 brace formatting (`"{:>8.2f}"`, `"{:#010x}"`) unified with native typed escapes (`\d`, `\f`, `\c`, `\s`, `\u`, `\j`):

```vetra
$struct: FormatSpec {
    $field: char32 fill_char;          # Default ' '
    $field: char8  align;              # '<' left, '>' right, '^' center
    $field: char8  sign;               # '+', '-', ' '
    $field: bool   alt_form;           # '#' prefix (0x, 0b)
    $field: bool   zero_pad;           # '0' zero fill
    $field: u32    width;
    $field: i32    precision;
    $field: char8  type_spec;          # 'd','x','X','b','f','e','g','s','c','?'
}

$struct: FormatContext {
    $field: *mut String out_buf;
    $fn:"advance_to"(u64 written) -> void;
}

# Extensible user formatting hook (analogous to std::formatter<T>)
$cls: ($name <- "Formatter")[T] {
    $field: FormatSpec spec;
    $method: "parse"(StringView spec_str) -> Result[void, string];
    $method: "format"(&T value, &mut FormatContext ctx) -> Result[void, string];
}

$fn:"format"(str fmt, *args) -> String;
$fn:"format_to"[OutIter](OutIter dst, str fmt, *args) -> OutIter;
$fn:"formatted_size"(str fmt, *args) -> u64;
$fn:"vformat"(StringView fmt, *args) -> String;

# Unified C '%'-specifier / Brace '{}' / Typed-Escape Compile-Time Parser & Scan Bridge
$struct: PrintfFormatSpec {
    $field: u8     flags_mask;         # '-', '+', ' ', '#', '0'
    $field: i32    width;              # -1 unset, >=0 width, -2 dynamic '*'
    $field: i32    precision;          # -1 unset, >=0 prec, -2 dynamic '.*'
    $field: char8  length_mod;         # 'l', 'L', 'z', 'h', 'j', 't', '\0'
    $field: char8  conv_spec;          # 'd','i','u','o','x','X','f','F','e','E','g','G','a','c','s','p'
}

$struct: ScanSpec {
    $field: bool   suppress_assign;    # '%*' assignment suppression
    $field: i32    max_width;          # Max bytes/chars (required best practice for '%s' / '%[...]')
    $field: String scanset_chars;      # Charset for '%[...]' / '%[^...]'
    $field: char8  conv_spec;          # 'd','i','u','o','x','f','e','g','c','s','['
}

$fn:"parse_printf_spec"(StringView spec_str) -> Result[PrintfFormatSpec, string];
$fn:"parse_scan_spec"(StringView spec_str) -> Result[ScanSpec, string];
$fn:"sscan"(StringView input_src, str fmt, ...&mut any targets) -> Result[u32, string];
```

---

# 6. FORMAL STATE MACHINE: STRING SSO PROMOTION & FORMAT VALIDATION ($stmac)

- **Strict Invariant**: Every individual state is defined as an individual `$struct`.

```vetra
$struct: $state_str_sso_inline   { $id: 0; $name: "STR_SSO_INLINE_23B"; }
$struct: $state_str_heap_buffer  { $id: 1; $name: "STR_HEAP_VMEM_ALLOCATED"; $cap: uint64; }
$struct: $state_str_view_borrowing { $id: 2; $name: "STR_VIEW_ZERO_COPY_BORROWED"; }
$struct: $state_str_format_error { $id: 3; $name: "STR_FORMAT_PARSE_FAULT"; }
$struct: $state_str_charconv_ok  { $id: 4; $name: "STR_RYU_CHARCONV_EMITTED"; }
$struct: $state_str_shrunk_sso   { $id: 5; $name: "STR_SHRUNK_BACK_TO_SSO"; }

$stmac: ($name <- "string_sso_and_format_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_str_sso_inline;

    $transition: ($from <- &$state_str_sso_inline, $to <- &$state_str_heap_buffer, $guard <- (required_len > 23)) {
        $current_state <- &$state_str_heap_buffer;
    }
    $transition: ($from <- &$state_str_sso_inline, $to <- &$state_str_view_borrowing, $guard <- (view_created == true)) {
        $current_state <- &$state_str_view_borrowing;
    }
    $transition: ($from <- &$state_str_heap_buffer, $to <- &$state_str_view_borrowing, $guard <- (view_created == true)) {
        $current_state <- &$state_str_view_borrowing;
    }
    $transition: ($from <- &$state_str_sso_inline, $to <- &$state_str_format_error, $guard <- (invalid_format_spec == true)) {
        $current_state <- &$state_str_format_error;
    }
    $transition: ($from <- &$state_str_sso_inline, $to <- &$state_str_charconv_ok, $guard <- (to_chars_completed == true)) {
        $current_state <- &$state_str_charconv_ok;
    }
    $transition: ($from <- &$state_str_heap_buffer, $to <- &$state_str_shrunk_sso, $guard <- (shrink_to_fit_le_23 == true)) {
        $current_state <- &$state_str_shrunk_sso;
    }
}
```

---

# 7. EXPORT DECLARATIONS ($export) & USAGE EXAMPLE

```vetra
$export: {
    $const: { npos },
    $enum:  { CharsFormat },
    $struct: { BasicStringView, StringView, ToCharsResult, FromCharsResult, FormatSpec, FormatContext, PrintfFormatSpec, ScanSpec, $state_str_sso_inline, $state_str_heap_buffer, $state_str_view_borrowing, $state_str_format_error, $state_str_charconv_ok, $state_str_shrunk_sso },
    $obj:   { BasicString, String, U8String, U16String, U32String, WString, Formatter },
    $fn:    { stoi, stoll, stoul, stod, to_chars_int, to_chars_float, from_chars_int, from_chars_float, format, format_to, formatted_size, vformat, parse_printf_spec, parse_scan_spec, sscan },
    $stmac: { string_sso_and_format_fsm }
}
```

```vetra
at $env:$path::$default <- "std.strings" get { "String", "StringView", "to_chars_int", "format" }

$fn:"format_telemetry_line"(i64 node_id, f64 ratio) -> String {
    $var: $arr[u8, 32] raw_id_buf;
    $var: ToCharsResult res <- to_chars_int(&raw_id_buf[0], &raw_id_buf[32], node_id, 16);
    $var: StringView id_view <- StringView::from_str("node_hex");
    $ret format("[{}] latency_ratio={:.4f}", id_view, ratio);
}
```

---

# 8. EXTENDED API REFERENCE: SSO INVARIANTS, ERRORS, SAFETY & PARITY (`$std::strings`)

## 1. UTF-8, SSO & `charconv` Edge Cases

- **23-byte SSO layout**: `String` (`24 B`) stores strings with `len <= 23` inline in stack/struct memory (`is_sso_inline() == true`), incurring zero `$vmem` heap allocations. Calling `shrink_to_fit()` on a heap-allocated `String` whose `len() <= 23` demotes it back to inline SSO.
- **Byte vs Codepoint indexing**: `len()` and `substr(pos, count)` operate in `CharT` units (bytes for `String`); `String` maintains valid UTF-8 invariant on `format` / `from_literal` and traps on mid-codepoint slicing in `debug` profile (`ERR_STR_005`).
- **`charconv` (`to_chars_*` / `from_chars_*`)**:
  - `base` must be in `[2, 36]` (`ERR_STR_003` otherwise).
  - `from_chars` does **NOT** skip leading whitespace and stops at the first non-digit character, setting `next_ptr` to the unconsumed suffix.
  - `to_chars_float` (Ryū) produces the shortest decimal string that round-trips back to the exact IEEE-754 bit pattern under `from_chars_float` (Eisel-Lemire).
- **`stoi` / `stoll` / `stod`**: skip leading whitespace, accept `base == 0` auto-detection (`0x`, `0`), and return `Err` on overflow or unparsed trailing characters.

## 2. Error Codes (`ERR_STR_001`–`ERR_STR_007`)

| Code | Name | Trigger |
| :--- | :--- | :--- |
| `ERR_STR_001` | `INDEX_OUT_OF_BOUNDS` | `StringView.at(idx)` or `substr(pos, ...)` with `pos > len` |
| `ERR_STR_002` | `BUFFER_TOO_SMALL` | `to_chars_*` destination `[first, last)` cannot hold output |
| `ERR_STR_003` | `INVALID_BASE` | `base < 2` or `base > 36` in `to_chars_int` / `from_chars_int` |
| `ERR_STR_004` | `PARSE_OVERFLOW_OR_SYNTAX` | `from_chars_*` or `stoi`/`stod` invalid digits or numeric out-of-range |
| `ERR_STR_005` | `INVALID_UTF8_BOUNDARY` | Slice/insert splits a multi-byte UTF-8 scalar value |
| `ERR_STR_006` | `FORMAT_SPEC_INVALID` | Malformed `{...}` or `%` format specifier or argument type mismatch |
| `ERR_STR_007` | `ALLOCATION_FAILED` | `$vmem.$tier2_dram` string buffer growth exceeded available memory |

## 3. Thread-Safety, Memory Ownership & Parity

- **Thread-safety**: `String` and `StringView` are `Send + Sync` for shared `&self` reads; `StringView` borrows its backing buffer under `$borrow_checker` lifetime `'a` so dangling views after `String` mutation/drop are rejected at compile time.

| Feature | C | C++20 | Python | Rust | Java | Vetra (`$std::strings`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Owned SSO string | `char*` | `std::string` | `str` (imm.) | `String` | `StringBuilder` | `String` (23B SSO) |
| Non-owning view | – | `std::string_view` | `memoryview` | `&str` | `CharSequence` | `StringView` |
| Locale-free numconv | `strtol` (locale) | `<charconv>` | `int()` / `float()` | `parse()` / `ryu` | `Integer.parseInt` | `to_chars_*`, `from_chars_*` |
| Brace formatting | `snprintf` | `std::format` | `str.format` / f-string | `format!` | `String.format` | `format`, `format_to` |

- **Test guidance**: round-trip test `from_chars_float(to_chars_float(x)) == x` across 10⁶ finite `f32`/`f64` values including subnormals, `-0.0`, `Inf`, and `NaN`; test SSO boundary at lengths `22, 23, 24, 25`.

