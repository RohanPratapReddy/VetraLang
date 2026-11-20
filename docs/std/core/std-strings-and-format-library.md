# STRINGS, NON-OWNING VIEWS, CHARCONV & FORMATTING STANDARD LIBRARY ($std::strings / $std::format)

- **NOTE**: This specification defines the complete Strings & Formatting Standard Library providing C++ Standard Library equivalents for `<string>` (`String` with 23-byte SSO, `WString`, `U8String`, `U16String`, `U32String`), `<string_view>` (`StringView` / `BasicStringView`), `<charconv>` (`to_chars` / `from_chars`), `<format>` (`format`, `format_to`, `vformat`, `Formatter`), and seamless integration with `<regex>` ([`std-regex-library.md`](std-regex-library.md)) and [`strings-and-encoding.md`](../../conventions/strings-and-encoding.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.
- **NOTE (see also)**: the Python `str`/`bytes`/`string`/`textwrap`/`unicodedata` method semantics and every C string library function (`<string.h>`, Annex K, `<ctype.h>`, `<wchar.h>`, `<uchar.h>`, `strto*`) are specified, with verified edge cases, in [`std-string-methods-library.md`](std-string-methods-library.md) (`$std::strmethods`), which extends this library without redefining it.
- **NOTE (execution model)**: string, view, `charconv` and in-memory `format*` operations are pure-local `COMPUTE` (no blocking, no SYNC-GATE except constant-time zeroization of `$secret` strings, which lives in conventions 12.4). Formatting *to a sink that does I/O* (`print`, `fprintf`, `scan`) is `ASYNC`. Errors: `StrError` (`E13320..E13349`), Section 8.2; the symbolic ids `ERR_STR_001`-`ERR_STR_007` used by the conventions documents are its first members. `$vmem` has six tiers; owned strings default to `$tier2_dram`, aliases per [`containers-and-constants.md`](../../conventions/containers-and-constants.md).

## Table of Contents

1. Architecture & sub-namespace layout
2. Owned strings & SSO (2.1), relationship to `str` and full `String`/`StringView` method surface (2.2), wide types (2.2.2)
3. Non-owning views
4. `charconv` (4), full specification (4.1), `stoi` family (4.1.1)
5. Formatting engine (5), library API reference (5.1), `printf`/`scanf` family (5.1.1)
6. State machine
7. Export & usage
8. Extended reference: edge cases (8.1), errors (8.2), thread-safety & parity (8.3), migration (8.4), tests (8.5)
9. Freestanding formatted-output engine (`printf` without libc): pipeline (9.1), conversions and the seed subset (9.2), why `%d` is 32 bit (9.3), return value and error semantics (9.4)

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

## 2.1 Small-String Optimization (SSO) Memory Representation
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
    $fn:"pop_back"() -> Option[CharT];
    $fn:"append"(StringView sv) -> &$cslf;
    $fn:"insert"(u64 pos, StringView sv) -> &$cslf;
    $fn:"erase"(u64 pos, u64 count <- npos) -> &$cslf;
    $fn:"replace"(u64 pos, u64 count, StringView sv) -> &$cslf;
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
$fn:"stoi"(StringView s, u32 base <- 10) -> Result[i32, StrError];
$fn:"stoll"(StringView s, u32 base <- 10) -> Result[i64, StrError];
$fn:"stoul"(StringView s, u32 base <- 10) -> Result[u64, StrError];
$fn:"stod"(StringView s) -> Result[f64, StrError];
```

## 2.2 Relationship to the language-level `str` and the full `String` method surface

> **RESOLVED (owner decision 2026-11-19; was R2-C3-03)**: [`strings-and-encoding.md`](../../conventions/strings-and-encoding.md) 3.1 defines the language string as `$own str` (`{data_ptr, length, capacity, encoding}`, 16-byte minimum capacity, empty string never allocates) and does not mention a small-string optimisation. This library's `String` adds a 23-byte inline representation. Proposed resolution (documented here): `String` is the library name of `$own str` whose descriptor is stored in one of two physical forms (heap `{ptr, len, cap}`, or inline `{bytes[23], len_tag}` in the same 24 bytes, discriminated by the top bit of the last byte); every `str` free function of conventions Section 9 accepts `&String` through deref, and `$own str` values constructed by the compiler for literals/`f""` interpolation use the same representation. C: `char[]` + `malloc`; C++: `std::string` SSO (libstdc++ 15 B, libc++ 22 B, MSVC 15 B); Java: `String` immutable + `StringBuilder`; Python: immutable `str`; Rust: `String` (no SSO, `compact_str` crate provides 24-byte SSO).

> **Decision (owner, 2026-11-19)**: no 23-byte small-string optimisation; `$str` follows `string-dtype-and-operations.md` (16-byte minimum capacity, empty never allocates).

Method-call syntax `s.len()` and the free-function form `len(s)` of conventions Section 9 are the same function. Unless a row says otherwise every method is pure-local `COMPUTE`, never blocks, allocates only from `$vmem.$tier2_dram` and reports allocation failure as `ERR_STR_007` (`try_*` forms return it; the plain forms `$panic`). Index arguments are byte offsets and must lie on UTF-8 boundaries for `String`/`StringView` (`CharT == char8`); violating that is `ERR_STR_005` (`$panic` in plain forms, `Result` in `try_*`/`get_*` forms). `npos` (`u64::MAX`) is returned by C++-style `find*` members and corresponds to `None` of the `Option`-returning Rust-style members (`find_opt`).

| Group | Signature (C++ name -> Vetra name) | Returns / errors | Complexity | Notes |
| :--- | :--- | :--- | :--- | :--- |
| Construct | `String::new()`, `with_capacity(u64)`, `from_literal(str)`, `from_utf8(&[u8]) -> Result[String, Utf8Error]`, `from_utf8_lossy(&[u8]) -> String`, `from_utf16`, `from_utf32`, `repeat(StringView, u64 n)`, `from_chars(char32 c, u64 n)` (`basic_string(n, ch)`), `from_iter[I: Iterator[char32]]` | `Utf8Error { valid_up_to, error_len }` | `O(n)` | `String::from_cstr(&CStr) -> Result[String, Utf8Error]` |
| Assign | `assign(StringView)`, `assign_chars(c, n)`, `swap(&mut other)`, `clone()`, `take()` (leaves empty) | | `O(n)` / `O(1)` swap | `swap` of two SSO strings copies 24 B |
| Access | `at(u64 i) -> Result[CharT, StrError]` (`ERR_STR_001`), `index(u64 i)` (`$panic`), `front()`, `back()`, `as_bytes() -> &[u8]`, `as_view()`, `data() -> *const CharT` (not NUL terminated), `c_str() -> Result[CString, NulError]` (allocates), `get_slice(a, b) -> Option[StringView]` | | `O(1)` | no implicit NUL: `c_str()` copies |
| Size | `len()`, `capacity()`, `empty()`, `max_size()` (`2^63 - 1`), `is_sso_inline()`, `char_count()` (`O(n)` SIMD), `reserve(u64)`, `try_reserve(u64) -> Result[$void, StrError]`, `shrink_to_fit()`, `resize(u64 n, CharT fill)`, `truncate(u64 n)`, `clear()` | `try_reserve` -> `ERR_STR_007` | `O(1)` / `O(n)` | |
| Append | `push_back(CharT)`, `push(char32)`, `append(StringView)`, `append_chars(c, n)`, `append_range(it)`, `operator+`/`+=` (`concat`), `join(parts, sep)` | amortised `O(1)` per byte | | `+` allocates a new `String`, `+=` appends |
| Insert/erase | `insert(pos, StringView)`, `insert_char`, `erase(pos, count <- npos)`, `pop_back()`, `remove(pos) -> char32`, `retain(pred)`, `drain(range)`, `replace(pos, count, StringView)`, `replace_all(old, new)`, `replace_n(old, new, n)`, `replace_range` | boundary-checked | `O(n)` | |
| Search (C++ style) | `find(StringView, pos <- 0)`, `rfind`, `find_first_of(set, pos)`, `find_last_of`, `find_first_not_of`, `find_last_not_of` | `npos` if absent | `O(n + m)` Two-Way; set variants `O(n)` with 256-bit ASCII bitmap or sorted code-point table | |
| Search (Rust/Python style) | `find_opt -> Option[u64]`, `contains`, `starts_with`, `ends_with`, `count_matches`, `matches`, `match_indices`, `index_of` (Java), `last_index_of` | | | accepts `StringView`, `char32`, predicate |
| Substring | `substr(pos, count <- npos) -> String` (copies), `view_substr -> StringView` (zero-copy), `split*`, `trim*`, `strip_prefix`, `strip_suffix`, `partition`, `rpartition` (conventions 9.2) | `pos > len` -> `ERR_STR_001` | `O(n)` copy / `O(1)` view | C++ `substr` throws `out_of_range`; Vetra returns `Result` in `try_substr` |
| Compare | `compare(StringView) -> Ordering`, `==`, `<=>`, `compare_ignore_ascii_case`, `eq_ignore_case`, `ct_eq` (constant time) | bytewise = code-point order | `O(n)` SIMD | locale-free |
| Case | `to_upper`, `to_lower`, `casefold`, `to_ascii_upper/lower`, `title_case`, `swap_case`, `capitalize` | full Unicode mappings | `O(n)` | Python `str.upper/lower/casefold/title/capitalize/swapcase` |
| Python-only | `zfill(w)`, `center(w, fill)`, `ljust`, `rjust`, `expandtabs`, `isdigit/isalpha/isalnum/isspace/isupper/islower/isascii/isidentifier/isprintable/isnumeric/isdecimal`, `format_map`, `translate`/`maketrans`, `splitlines(keepends)`, `removeprefix/removesuffix` | | | names follow conventions 9.2 (`pad_start`, `pad_end`, `center`, `zfill`, `strip_prefix`, ...); `is_*` predicates are on `char32` and `all_chars(pred)` |
| Java-only | `String.valueOf(x)` = `to_string`, `String.join` = `join`, `isBlank`, `strip`, `chars()`, `codePoints()`, `repeat`, `lines()`, `intern()` = `intern()` (conventions 3.4), `StringBuilder.reverse()` = `reverse_graphemes()`, `setLength` = `truncate`/`resize`, `deleteCharAt` = `remove`, `StringJoiner(sep, prefix, suffix)` = `join_with(sep, prefix, suffix)` | | | `String` is already the mutable builder: there is no separate `StringBuilder`/`StringBuffer` |
| Rust-only | `into_boxed_str`, `leak`, `as_mut_str`, `char_indices`, `bytes`, `escape_debug/default/unicode`, `into_bytes`, `from_utf8_unchecked` (`$unsafe`), `Cow` | | | see `CowStr` below |
| Numeric | `to_string[Num](Num) -> String` (shortest round-trip floats, base 10), `stoi/stoll/stoul/stoull/stof/stod/stold` (below), `parse[T]() -> Result[T, ParseError]` | | | |

```vetra
# Copy-on-write string: borrows a view until mutation is needed (Rust Cow[str], Java String reuse).
$enum: CowStr {
    Borrowed(StringView),
    Owned(String)
}
# Methods: into_owned() -> String, to_mut() -> &mut String (clones on first call), as_view() -> StringView, is_borrowed() -> bool.

# Worked example: normalise a path only when it needs it (zero allocation on the common case).
$fn:"normalise_slashes"(StringView p) -> CowStr {
    if (!p.contains("\\")) { $ret CowStr::Borrowed(p); }
    $var: String out <- String::with_capacity(p.len());
    for (c in p.chars()) { out.push(if (c == '\\') { '/' } else { c }); }
    $ret CowStr::Owned(out);
}
```

### 2.2.1 `StringView` full surface

| Signature | Notes |
| :--- | :--- |
| `from_str(str)`, `from_bytes(&[u8]) -> Result[StringView, Utf8Error]`, `from_raw_parts(*const CharT, u64)` (`$unsafe`), `new()` (empty) | the view type is `Copy`, 16 bytes |
| `size()`, `len()`, `empty()`, `at(i) -> Result[CharT, StrError]`, `front()`, `back()`, `data()` | `at` out of range -> `ERR_STR_001` |
| `remove_prefix(n)`, `remove_suffix(n)`, `swap`, `substr(pos, count) -> Result[StringView, StrError]` | `remove_*` with `n > len` is `$panic` (C++: UB) |
| `compare`, `==`, `<=>`, `starts_with`, `ends_with`, `contains`, `find`, `rfind`, `find_first_of`, `find_last_of`, `find_first_not_of`, `find_last_not_of` | as `String` |
| `copy_to(&mut [CharT]) -> u64` (`copy` member) | returns count copied |
| `to_owned() -> String`, `to_string()`, `chars()`, `bytes()`, `lines()`, `split*`, `trim*` | zero-copy where possible |
| literal suffix `sv` | `"abc"sv` is not a Vetra literal form; a `str` literal coerces to `StringView` |

Lifetime: a view borrows its source under `$borrow_checker` (`'a`); mutating or dropping the owning `String` while a view is live is a compile error (`E2000` range). Views of `$rodata` literals are `'static`-lifetime (conventions 3.3).

### 2.2.2 Wide string types

| Type | Code unit | Encoding | Converters |
| :--- | :--- | :--- | :--- |
| `String`/`U8String` | `char8` | UTF-8 | `to_utf16()`, `to_utf32()` |
| `U16String` | `char16` | UTF-16 (surrogate pairs) | `to_utf8() -> Result[String, Utf16Error]`, `from_wide_lossy` |
| `U32String` | `char32` | UTF-32 (scalar values only) | `to_utf8() -> Result[String, Utf32Error]` |
| `WString` | `char16` | alias of `U16String` on all targets (Vetra fixes `wchar_t` to 16 bits, never platform-dependent) | Windows API bridge in `$std::sys::win` |
| `CString`/`CStr` | `char8` | NUL-terminated bytes (FFI) | conventions 9.2 |

Conversions are SIMD-validated (`vpshufb`/`tbl`), `O(n)`, and lossless or `Result`-typed; the `_lossy` forms substitute `U+FFFD`. Mixed-width comparison is not provided (convert explicitly).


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
    $fn:"at"(u64 idx) -> Result[CharT, StrError];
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
    $field: u16 error_code;            # 0 on success, E13322 (ERR_STR_002) on truncated buffer
    $fn:"written"(*const u8 first) -> u64;      # next_ptr - first
}

$struct: FromCharsResult {
    $field: *const u8 next_ptr;
    $field: bool ok;
    $field: u16 error_code;            # E13324 (ERR_STR_004) syntax or range; E13323 (ERR_STR_003) bad base
}

$fn:"to_chars_int"[T: Integral](*mut u8 first, *mut u8 last, T value, i32 base <- 10) -> ToCharsResult;
$fn:"to_chars_float"[F: FloatingPoint](*mut u8 first, *mut u8 last, F value, CharsFormat fmt <- CharsFormat::General, i32 precision <- -1) -> ToCharsResult;
$fn:"from_chars_int"[T: Integral](*const u8 first, *const u8 last, &mut T out_val, i32 base <- 10) -> FromCharsResult;
$fn:"from_chars_float"[F: FloatingPoint](*const u8 first, *const u8 last, &mut F out_val, CharsFormat fmt <- CharsFormat::General) -> FromCharsResult;
```

## 4.1 `charconv` full specification

All `to_chars_*` / `from_chars_*` functions are pure-local `COMPUTE`, allocation-free, locale-independent, reentrant and thread-safe (they touch only the caller's buffer). They never raise: failure is reported in the result struct (`ok == false`, `error_code` = the numeric registry code of the `ERR_STR_*` / `Errc` value, `next_ptr` as specified).

| Function | Accepted types | Output format | Failure |
| :--- | :--- | :--- | :--- |
| `to_chars_int[T](first, last, value, base <- 10)` | all signed/unsigned integers incl. `i128/u128`, `char8` as integer, `bool` rejected (compile error, like C++) | `-` sign for negatives, lowercase digits `a-z` for bases `11..36`, no prefix, no padding | buffer too small: `ok == false`, `ERR_STR_002`, `next_ptr == last`; `base` outside `[2, 36]`: `ERR_STR_003` |
| `to_chars_float[F](first, last, value, fmt <- General, precision <- -1)` | `f16`, `bf16`, `f32`, `f64`, `f128` | no `precision`: **shortest** decimal (Ryu) that round-trips under `from_chars_float`; `General` picks fixed vs scientific by length, `Scientific` is `d.ddde+XX` (at least two exponent digits), `Fixed` has no exponent, `Hex` is `[-]h.hhhp+d` (no `0x` prefix) | `ERR_STR_002`; `NaN` -> `nan`, infinities -> `inf` / `-inf`, `-0.0` -> `-0` (General) |
| `from_chars_int[T](first, last, &mut out, base <- 10)` | as above | accepts optional leading `-` (signed targets only; unsigned targets reject it), **no** leading `+`, no whitespace, no `0x` prefix, no `_` separators | no digits: `ERR_STR_004` with `next_ptr == first`, `out` untouched; overflow: `ERR_STR_004` (`ResultOutOfRange`), `next_ptr` past the digits, `out` untouched |
| `from_chars_float[F](first, last, &mut out, fmt <- General)` | floats | optional `-`, digits, `.`, exponent; also `inf`, `infinity`, `nan`, `nan(payload)` (case-insensitive); `Hex` requires no `0x`; correctly rounded to nearest-even (Eisel-Lemire with exact big-integer fallback); denormal results are produced, not flushed | syntax: `ERR_STR_004`; out of range: `out` is left unchanged and `ERR_STR_004` (range) is reported, as in C++ |

Float rendering of the shortest form is the specification used by `format`/`to_string` (conventions 11.1): 17 significant digits are never printed unless needed. Round-trip invariant: for every finite `x` of type `F`, `from_chars_float(to_chars_float(x)) == x` bit-for-bit (including subnormals and `-0.0`).

```vetra
# Worked example: allocation-free decimal and hex dump of a header into a stack buffer.
$fn:"render_flow_key"(u64 flow, f64 weight) -> Result[$arr[u8, 64], StrError] {
    $var: $arr[u8, 64] buf <- [0u8; 64];
    $var: ToCharsResult r1 <- to_chars_int(&buf[0], &buf[64], flow, 16);
    if (!r1.ok) { $ret Err(StrError::ERR_STR_002); }
    $var: u64 n1 <- r1.written(&buf[0]);            # bytes produced = next_ptr - first
    buf[n1] <- ':' as u8;
    $var: ToCharsResult r2 <- to_chars_float(&buf[n1 + 1u], &buf[64], weight, CharsFormat::Fixed, 3);
    if (!r2.ok) { $ret Err(StrError::ERR_STR_002); }
    $ret Ok(buf);
}
```

### 4.1.1 `stoi` family and `parse`

The checked helpers are thin layers over `from_chars_*`: `stoi/stoll/stoul/stoull/stof/stod/stold(StringView s, u32 base <- 10) -> Result[T, StrError]` skip leading ASCII whitespace (C `strto*` parity), accept an optional sign and, for `base == 0`, auto-detect `0x`/`0` prefixes, and require the whole input consumed unless the `_prefix` form (`stoi_prefix -> Result[(i32, u64 consumed), StrError]`) is used. The language-level `parse[T](str)` (conventions 11.2) does **not** skip whitespace; use `parse_trimmed[T]`. Errors map: empty/invalid digit/syntax -> `ERR_STR_004`; overflow -> `ERR_STR_004` with `ParseError.kind == Overflow`.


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
    $method: "parse"(StringView spec_str) -> Result[$void, StrError];
    $method: "format"(&T value, &mut FormatContext ctx) -> Result[$void, StrError];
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

$fn:"parse_printf_spec"(StringView spec_str) -> Result[PrintfFormatSpec, StrError];
$fn:"parse_scan_spec"(StringView spec_str) -> Result[ScanSpec, StrError];
$fn:"sscan"(StringView input_src, str fmt, ...&mut any targets) -> Result[u32, StrError];
```

## 5.1 Formatting API reference

The brace mini-language, typed escapes (`\d \f \c \s \u \j`), `f"..."` literals and the `Display`/`Debug` traits are specified in [`strings-and-encoding.md`](../../conventions/strings-and-encoding.md) Sections 1 and 11; this section specifies the library entry points. Execution class: pure-local `COMPUTE` into an in-memory sink; a sink that performs I/O (`print`, `write` to a file/socket writer) is `ASYNC` and returns `$handle[Result[$void, IoError]]` (the in-memory `format*` family never suspends). Argument count and types are checked at compile time when the format string is a literal (`E1000` range); a dynamically built format string is checked at run time and reports `ERR_STR_006`.

| Function | Signature | Returns | Notes |
| :--- | :--- | :--- | :--- |
| `format` | `format(str fmt, *args) -> String` | owned string; capacity pre-sized from `formatted_size` when cheap | `std::format`, Python `str.format`, Rust `format!`, Java `String.format` |
| `format_to` | `format_to[Out: OutputIterator[char8]](Out out, str fmt, *args) -> Out` | iterator past the last byte | no allocation unless `out` allocates |
| `format_to_n` | `format_to_n(&mut [u8] buf, str fmt, *args) -> FormatToNResult { out_len: u64, truncated: bool }` | writes at most `buf.len()` bytes, never splits a code point | `snprintf` parity; truncation at a scalar boundary |
| `formatted_size` | `formatted_size(str fmt, *args) -> u64` | exact byte count | `std::formatted_size`, `_scprintf` |
| `vformat`, `vformat_to` | `vformat(StringView fmt, FormatArgs args) -> Result[String, StrError]` | dynamic format string; `ERR_STR_006` on mismatch | `FormatArgs` built by `make_format_args(*args)` (type-erased, borrows the arguments) |
| `print`, `println`, `eprint`, `eprintln` | `print(str fmt, *args) -> $handle[Result[$void, IoError]]` | ASYNC to stdout/stderr | line-buffered when attached to a terminal; `$std::io` owns the sink |
| `write_fmt` | `Writer::write_fmt(str fmt, *args)` (`Writer` is `$std::io::Writer`) | | Rust `write!` |
| `to_string` | `to_string[T: Display](T v) -> String` | | shortest round-trip floats |
| `format_debug` | `format_debug[T: Debug](&T v, bool pretty) -> String` | `{:?}` / `{:#?}` | |
| `padded` | `padded(StringView s, u32 width, char32 fill, Align a) -> String` | display-column aware | Python `str.ljust/rjust/center`, Java `%-10s` |
| (error payload) | `ERR_STR_006` carries `FormatError { byte_offset, argument_index, reason }` | | |

```vetra
$struct: FormatToNResult { $field: u64 out_len; $field: bool truncated; }
$struct: FormatError { $field: u64 byte_offset; $field: u32 argument_index; $field: str reason; }
```

`Formatter[T]` contract (user types): `parse(spec_str)` runs once per placeholder, at compile time when the literal is known (the parsed `FormatSpec` is baked into the call site), `format(&T, &mut FormatContext)` writes through `ctx.write_str`/`ctx.write_char`/`ctx.pad_integral`/`ctx.pad`; it must not retain `ctx`. `Formatter` implementations are `Send + Sync` (stateless after `parse`). `@derive(Debug)` generates a `Formatter` printing `Name { field: value, .. }`, `#` pretty-printing with 4-space indentation and a trailing comma.

| Spec feature | Mini-language form | Library-level equivalent |
| :--- | :--- | :--- |
| fill/align/sign/`#`/`0`/width/precision/type | conventions 11.1 | `FormatSpec` struct (above) |
| dynamic width/precision | `{:>w$.p$}`, `{:>1$}`, `{:.*}` | arguments of type `u64` |
| named arguments | `{host}`, `{0}` | `format("{host}:{port}", host: h, port: p)` (named trailing args) |
| inline expression | `f"{a + b:>8}"` | compile-time parsed; not available for dynamic strings |
| locale grouping | `{:L}` (C++), `{:,}` (Python) | `{:,}` inserts `,` every 3 digits with no locale; locale-aware grouping only through `$std::locale::Formatter` (`{:L}`) |
| range formatting (C++23) | `{:n}`, `{::x}` | `{:n}` prints a container without brackets, the element spec follows the second colon: `format("{:n:#04x}", bytes)` |
| escape in debug | `{:?}` | `escape_debug` |
| chrono | `{:%Y-%m-%d}` | `$std::time` registers `Formatter[DateTime]` |

### 5.1.1 `printf` and `scanf` family

| C function | Vetra | Notes |
| :--- | :--- | :--- |
| `printf`, `fprintf`, `sprintf`, `snprintf`, `vprintf`, `vsnprintf`, `dprintf` | `printf(str fmt, *args)`, `fprintf(&mut Writer, ...)`, `snprintf(&mut [u8], str fmt, *args) -> Result[u64, StrError]` (returns the would-be length), `vsnprintf`; `sprintf` is **not provided** (no bounded form) | `fmt` is parsed by `parse_printf_spec`: flags `-+ #0`, width/`*`, precision/`.*`, length modifiers `hh h l ll j z t L` (accepted and checked against the argument type), conversions `d i u o x X f F e E g G a A c s p %`; `%n` is rejected (`ERR_STR_006`) |
| `scanf`, `fscanf`, `sscanf`, `vsscanf` | `sscan(StringView, str fmt, ...&mut any targets) -> Result[u32, StrError]`, `scan` (stdin, ASYNC), `fscan(&mut Reader, ...)` (ASYNC) | `%*d` suppression (`ScanSpec.suppress_assign`), mandatory max width for `%s`/`%[`, scansets, `%n` (chars consumed) allowed in scan only; returns the number of assigned targets, or the `Err` before any assignment |
| `strtol/strtoul/strtod/atoi/atof` | `stoi_prefix`, `stoul`, `stod`; `atoi`/`atof` not provided (no error reporting) | 4.1.1 |
| `strerror`, `perror` | `Errc::message()` ([`std-errors-and-exceptions-library.md`](std-errors-and-exceptions-library.md)) | |

```vetra
# Worked example: bounded-width scan and formatted echo of a "host:port" pair.
$fn:"parse_endpoint"(StringView line) -> Result[(String, u16), StrError] {
    $var: $arr[u8, 64] host_buf <- [0u8; 64];
    $var: u32 port <- 0u32;
    $var: u32 got <- sscan(line, "%63[^:]:%u", &mut host_buf, &mut port)?;
    if (got != 2u32 || port > 65535u32) { $ret Err(StrError::ERR_STR_004); }
    $ret Ok((String::from_utf8(&host_buf[0..cstr_len(&host_buf)])?, port as u16));
}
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
    $enum:  { CharsFormat, StrError, CowStr },
    $struct: { FormatToNResult, BasicStringView, StringView, ToCharsResult, FromCharsResult, FormatSpec, FormatContext, PrintfFormatSpec, ScanSpec, $state_str_sso_inline, $state_str_heap_buffer, $state_str_view_borrowing, $state_str_format_error, $state_str_charconv_ok, $state_str_shrunk_sso },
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

## 8.1 UTF-8, SSO & `charconv` Edge Cases

- **23-byte SSO layout**: `String` (`24 B`) stores strings with `len <= 23` inline in stack/struct memory (`is_sso_inline() == true`), incurring zero `$vmem` heap allocations. Calling `shrink_to_fit()` on a heap-allocated `String` whose `len() <= 23` demotes it back to inline SSO.
- **Byte vs Codepoint indexing**: `len()` and `substr(pos, count)` operate in `CharT` units (bytes for `String`); `String` maintains valid UTF-8 invariant on `format` / `from_literal` and traps on mid-codepoint slicing in `debug` profile (`ERR_STR_005`).
- **`charconv` (`to_chars_*` / `from_chars_*`)**:
  - `base` must be in `[2, 36]` (`ERR_STR_003` otherwise).
  - `from_chars` does **NOT** skip leading whitespace and stops at the first non-digit character, setting `next_ptr` to the unconsumed suffix.
  - `to_chars_float` (Ryū) produces the shortest decimal string that round-trips back to the exact IEEE-754 bit pattern under `from_chars_float` (Eisel-Lemire).
- **`stoi` / `stoll` / `stod`**: skip leading whitespace, accept `base == 0` auto-detection (`0x`, `0`), and return `Err` on overflow or unparsed trailing characters.

## 8.2 Error codes (`StrError`)

The `ERR_STR_001`-`ERR_STR_007` identifiers are referenced by [`strings-and-encoding.md`](../../conventions/strings-and-encoding.md); they are kept verbatim as the members of the registered enum below (band `E13320..E13349`, core-std block; registry row logged as `R2-C3-01`), with additional variants numbered from `ERR_STR_008`.

```vetra
@error_band("E13320..E13349")
$enum: StrError : u16 {
    ERR_STR_001 = 13321,   # INDEX_OUT_OF_BOUNDS
    ERR_STR_002 = 13322,   # BUFFER_TOO_SMALL
    ERR_STR_003 = 13323,   # INVALID_BASE
    ERR_STR_004 = 13324,   # PARSE_OVERFLOW_OR_SYNTAX
    ERR_STR_005 = 13325,   # INVALID_UTF8_BOUNDARY
    ERR_STR_006 = 13326,   # FORMAT_SPEC_INVALID
    ERR_STR_007 = 13327,   # ALLOCATION_FAILED
    ERR_STR_008 = 13328,   # INVALID_UTF8 (from_utf8 on ill-formed input)
    ERR_STR_009 = 13329,   # NUL_IN_CSTRING
    ERR_STR_010 = 13330,   # FORMAT_ARG_COUNT_MISMATCH (dynamic format string)
    ERR_STR_011 = 13331,   # FORMAT_ARG_TYPE_MISMATCH (dynamic format string)
    ERR_STR_012 = 13332    # SCAN_MATCH_FAILURE / input exhausted before first assignment
}
```

(`Utf8Error`, `ParseError`, `NulError`, `FormatError` are structs inside `Result`; `error_id` equals `"E"` + the code.)

| Id | Name | Trigger | Returns or panics |
| :--- | :--- | :--- | :--- |
| `ERR_STR_001` | `INDEX_OUT_OF_BOUNDS` | `StringView.at`, `substr(pos > len)`, `String.at` | `Result` (`try_*`/`at`); `index`/`[]` `$panic` |
| `ERR_STR_002` | `BUFFER_TOO_SMALL` | `to_chars_*`, `format_to_n` (flag), `snprintf` | result struct / `Result` |
| `ERR_STR_003` | `INVALID_BASE` | `base < 2` or `> 36` | result struct / `Result` |
| `ERR_STR_004` | `PARSE_OVERFLOW_OR_SYNTAX` | `from_chars_*`, `stoi`, `parse`, `sscan` | result struct / `Result` |
| `ERR_STR_005` | `INVALID_UTF8_BOUNDARY` | slice/insert/erase splitting a scalar | `$panic` (plain) / `Result` (`get_*`, `try_*`) |
| `ERR_STR_006` | `FORMAT_SPEC_INVALID` | malformed placeholder, `%n` in printf | `Result` (dynamic), compile error (literal) |
| `ERR_STR_007` | `ALLOCATION_FAILED` | growth beyond available `$vmem` or `2^63 - 1` | `try_*` returns; plain `$panic` |
| `ERR_STR_008` | `INVALID_UTF8` | `String::from_utf8` on bad bytes | `Result[String, Utf8Error]` carries `valid_up_to` |
| `ERR_STR_009` | `NUL_IN_CSTRING` | `c_str()`/`to_cstr` on a string containing `\0` | `Result` |
| `ERR_STR_010`, `ERR_STR_011` | arg count / type mismatch | `vformat` | `Result` |
| `ERR_STR_012` | `SCAN_MATCH_FAILURE` | `sscan` before the first assignment | `Result` |

## 8.3 Thread-Safety, Memory Ownership & Parity

- **Thread-safety**: `String` and `StringView` are `Send + Sync` for shared read-only operations; `StringView` borrows its backing buffer under `$borrow_checker` lifetime `'a` so dangling views after `String` mutation/drop are rejected at compile time.

| Feature | C | C++20 | Python | Rust | Java | Vetra (`$std::strings`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Owned SSO string | `char*` | `std::string` | `str` (imm.) | `String` | `StringBuilder` | `String` (23B SSO) |
| Non-owning view | – | `std::string_view` | `memoryview` | `&str` | `CharSequence` | `StringView` |
| Locale-free numconv | `strtol` (locale) | `<charconv>` | `int()` / `float()` | `parse()` / `ryu` | `Integer.parseInt` | `to_chars_*`, `from_chars_*` |
| Brace formatting | `snprintf` | `std::format` | `str.format` / f-string | `format!` | `String.format` | `format`, `format_to` |

- **Test guidance**: round-trip test `from_chars_float(to_chars_float(x)) == x` across 10⁶ finite `f32`/`f64` values including subnormals, `-0.0`, `Inf`, and `NaN`; test SSO boundary at lengths `22, 23, 24, 25`.

## 8.4 Migration table: C / C++ / Java / Python / Rust to Vetra

| Upstream | Symbol | Vetra | Status |
| :--- | :--- | :--- | :--- |
| C `<string.h>` | `strlen strnlen strcpy strncpy strcat strncat strcmp strncmp strcoll strxfrm strchr strrchr strstr strspn strcspn strpbrk strtok strdup memcpy memmove memset memcmp memchr strerror` | conventions 13.2 table: `len`, `String`/`StringView` ops, `find`, `span`/`cspan`, `find_any_of`, `split`; `memcpy`-family in [`std-memory-ops-and-casting-library.md`](std-memory-ops-and-casting-library.md); `strcpy`/`strcat`/`strtok`/`sprintf` not provided (unbounded / hidden state) | mapped / N-A |
| C `<ctype.h>`, `<wchar.h>`, `<uchar.h>` | `isalpha isdigit isspace toupper tolower`, `wcs*`, `mbrtoc8/16/32`, `c8rtomb` | `char32` predicates (conventions 2.3), `WString`, `String::from_utf16`, `to_utf8/16/32` | mapped |
| C `<stdlib.h>` / `<stdio.h>` | `atoi atol atof strtol strtoul strtod`, `printf` family, `scanf` family | 4.1.1, 5.1.1 | covered |
| C++ `<string>` | `basic_string` (all members), `operator""s`, `std::to_string`, `stoi..stold`, `std::pmr::string` | 2.2 table (`pmr::string` = `String` with an allocator parameter `String[A]`) | covered |
| C++ `<string_view>` | `basic_string_view` (all members), `operator""sv` | 2.2.1 (literal suffix N-A, coerces) | covered |
| C++ `<charconv>` | `to_chars`, `from_chars`, `chars_format`, `to_chars_result`, `from_chars_result` | 4, 4.1 | covered |
| C++ `<format>` / `<print>` | `format`, `format_to`, `format_to_n`, `formatted_size`, `vformat`, `vformat_to`, `formatter<T>`, `format_args`, `make_format_args`, `basic_format_context`, `print`, `println`, range/tuple/chrono formatters | 5, 5.1 | covered / added |
| C++ `<locale>`/`<codecvt>`/iostreams | `locale`, `facets`, `codecvt` (deprecated), `ostringstream`/`istringstream` | N-A in core strings: locale in `$std::locale`; string streams: `String` + `Writer` over `Vec[u8]` ([`std-streams-library.md`](std-streams-library.md)) | N-A (reason) |
| Java `String` | `length charAt codePointAt substring indexOf lastIndexOf contains startsWith endsWith replace replaceAll split join strip trim isEmpty isBlank repeat lines chars codePoints compareTo equalsIgnoreCase toUpperCase toLowerCase format formatted valueOf matches intern getBytes new String(bytes, charset)` | 2.2 and conventions 9; `getBytes`/`new String(bytes, cs)` = `encode`/`decode` ([`std-encoding-library.md`](std-encoding-library.md)); `charAt` is N-A as `O(1)` code-unit access (UTF-8): use `at` (byte) or `nth_char` (`O(n)`) | covered |
| Java `StringBuilder`/`StringBuffer`/`StringJoiner`/`Formatter`/`MessageFormat`/`Scanner` | | `String` as builder, `join_with`, `format`, `sscan`/`$std::io` line readers; `MessageFormat` choice/plural forms in `$std::locale` | covered / N-A |
| Python `str` | all methods (`capitalize casefold center count encode endswith expandtabs find format format_map index isalnum..isupper join ljust lower lstrip maketrans partition removeprefix removesuffix replace rfind rindex rjust rpartition rsplit rstrip split splitlines startswith strip swapcase title translate upper zfill`) | conventions 9.2 + 2.2 table | covered |
| Python `string`, `textwrap`, `shlex`, `fnmatch`, `difflib`, `unicodedata` | `ascii_letters`, `Template`, `wrap/dedent/fill`, `split`, `fnmatch`, `SequenceMatcher`, `normalize/category/name` | `$std::text` (wrap/dedent/diff), `nfc/nfd/nfkc/nfkd` (conventions 10); `string.Template` -> typed `format` | cross-linked / N-A |
| Rust `String`/`&str` | all inherent methods listed in the 2.2 table; `ToString`, `FromStr`, `Display`, `Debug`, `write!`, `format_args!`, `char::to_digit/from_digit` | 2.2, 4.1, 5.1 | covered |
| Rust crates | `itoa`, `ryu`, `lexical-core`, `compact_str`, `smol_str`, `beef` (Cow), `bstr`, `unicode-width`, `unicode-segmentation` | `to_chars_int`, `to_chars_float`, `from_chars_*`, SSO `String`, `CowStr`, `StringView` over bytes (`bstr` N-A: `&[u8]` ops in `$std::bytes`), conventions 10.4 | covered |

## 8.5 Tests and benchmarks

```vetra
$test: "sso_boundary_22_23_24_25" {
    for (n in [22u64, 23u64, 24u64, 25u64]) {
        $var: String s <- String::repeat("a", n);
        $assert(s.len() == n);
        $assert(s.is_sso_inline() == (n <= 23u));
    }
    $var: String h <- String::repeat("a", 64u);
    h.truncate(10u); h.shrink_to_fit();
    $assert(h.is_sso_inline());
}

$test: "float_roundtrip_shortest" {
    for (bits in [0x0000000000000001u64, 0x8000000000000000u64, 0x7FEFFFFFFFFFFFFFu64, 0x3FF0000000000001u64, 0x3FB999999999999Au64]) {
        $var: f64 x <- f64::from_bits(bits);
        $var: $arr[u8, 40] buf <- [0u8; 40];
        $var: ToCharsResult r <- to_chars_float(&buf[0], &buf[40], x);
        $assert(r.ok);
        $var: f64 y <- 0.0f64;
        $var: FromCharsResult p <- from_chars_float(&buf[0], r.next_ptr, &mut y);
        $assert(p.ok && y.to_bits() == x.to_bits());
    }
}

$test: "from_chars_rejects_plus_and_whitespace" {
    $var: i32 v <- 7i32;
    $var: $arr[u8, 3] txt <- [0x2Bu8, 0x31u8, 0x32u8];             # "+12"
    $var: FromCharsResult r <- from_chars_int(&txt[0], &txt[3], &mut v, 10);
    $assert(!r.ok && v == 7i32);
}

$test: "mid_codepoint_slice_is_error" {
    $var: String s <- String::from_literal("h\U{00E9}llo");           # 'e acute' = 2 bytes
    $assert(s.get_slice(1u, 2u).is_none());
    $assert(s.try_substr(2u, 1u).is_err());
}

$test: "format_to_n_truncates_on_scalar_boundary" {
    $var: $arr[u8, 4] buf <- [0u8; 4];
    $var: FormatToNResult r <- format_to_n(&mut buf, "{}", "a\U{00E9}\U{00E9}");   # needs 5 bytes
    $assert(r.truncated && r.out_len == 3u);
}

$bench: "to_chars_f64_shortest_1m"(iterations: 50, warmup: 5) {
    $var: $arr[u8, 32] buf <- [0u8; 32];
    $var: u64 acc <- 0u;
    for (i in 0..1000000u) {
        $var: ToCharsResult r <- to_chars_float(&buf[0], &buf[32], (i as f64) * 0.1f64);
        acc <- acc + r.written(&buf[0]);
    }
    black_box(acc);
}

$bench: "string_find_two_way_1mib"(iterations: 100, warmup: 5) {
    $var: String hay <- String::repeat("abcdefghij", 104858u);
    black_box(hay.find("jabcdefghiX", 0u));
}
```

Additional guidance: fuzz `from_utf8`, `from_chars_*`, `vformat` and `sscan` with arbitrary bytes (no panics, no OOB, `Err` or valid result only); run the Ryu/Eisel-Lemire parity test against a bignum reference for `10^6` random bit patterns per float width; differential-test `String` against a `Vector[u8]` oracle for random edit scripts (insert/erase/replace at valid boundaries) including SSO transitions at `23 <-> 24` bytes.

---

# 9. FREESTANDING FORMATTED-OUTPUT ENGINE (`printf` WITHOUT LIBC)

- **NOTE**: this section fixes the design of the engine that renders the `printf` family (5.1.1) when no C library exists: it is the engine under `printf`/`fprintf`/`dprintf`/`snprintf` in the `$bootstrap` profile and the reference behaviour that the full engine (`{}` mini-language, floats, `%a`) must reproduce for the C `%` subset. Its transport (raw `write`, buffering, per-architecture system calls) is [`std-io-library.md`](std-io-library.md) section 9. The x86-64 realisation is a tested routine, `vt_dprintf`, in [`../../vetra/x86_64/4-std-core-file-others.md`](../../vetra/x86_64/4-std-core-file-others.md) section 5.12 (assembled, run, and compared byte for byte and by returned count with the coreutils `printf` command and the C library `snprintf`: results in its section 6). The AArch64 and RISC-V 64 variadic-spill rules are tables in [`../../vetra/vetra-bootstrap-arch-aarch64.md`](../../vetra/vetra-bootstrap-arch-aarch64.md) section 2.5 and were **not assembled on the host**.
- **NOTE**: no new error code: every outcome below reuses `StrError` (section 8.2), the `Errc` values of `std-errors-and-exceptions-library.md` section 4.1 and `IoError`/`IoCause` (io section 8.3).

## 9.1 Pipeline

| Stage | Work | Data it uses | Fails with |
| :-: | :--- | :--- | :--- |
| 1 spill | place every variadic value into one indexable array (registers spilled, stack arguments after them; layouts per ABI in io 9.5) | `VaArgs { pack_ptr, count }` (io 2.3) | none |
| 2 walk | copy literal bytes to the sink; on `%` parse one specification | format cursor | none |
| 3 parse | flags, width (`*`), `.precision`, length class, conversion | `PrintfFormatSpec` (5), `parse_printf_spec` | `ERR_STR_006` (malformed, `%n`) |
| 4 fetch | take the next value; width/precision `*` consume an `int` first | argument index against `VaArgs.count` | `ERR_STR_010` (too few), `ERR_STR_011` (class mismatch) when the pack is typed |
| 5 convert | integer to digits (`to_chars_int` rules: unsigned magnitude, base 10/16/8, upper/lower), string to bytes with precision truncation, character to one byte | charconv (4.1) | none (a stack digit buffer of 24 bytes holds 64-bit values: 20 decimal digits, 16 hex digits) |
| 6 pad | width minus content, left or right, spaces or zeros (zeros after the sign or `0x`) | `FormatSpec` fill rules | none |
| 7 emit | append to the sink: an `L3` buffer flushed through `write_all` (io 9.3) or a memory sink (`snprintf`) | sink | latched `IoError` / `ERR_STR_002` for a full memory sink |
| 8 return | bytes produced, even for a truncated `snprintf` (would-be length) | counter | see 9.4 |

The walker never reads an argument it was not given when the pack is typed: stage 4 compares the index with `count`. A raw register-based seed engine has no count (the C ABI carries none), so a format with more conversions than values reads whatever the caller left in the registers or on the stack; `vetrac` therefore lowers every call in the `$bootstrap` profile through the typed pack and only the foreign (`$extern`) path stays unchecked.

## 9.2 Conversions and the seed subset

| Spec | Value consumed | Output | Seed subset (tested) |
| :--- | :--- | :--- | :-: |
| `%d` `%i` | `int` (32 bit) without a length class, 64 bit with `l ll z j t` | optional `-`, decimal; the magnitude is formed as an unsigned negate so `INT_MIN` and `i64::MIN` print correctly | yes |
| `%u` | unsigned of the same width | decimal | yes |
| `%x` `%X` | unsigned of the same width | hex digits, lowercase or uppercase, no prefix | yes |
| `%o` | unsigned | octal | no (full engine) |
| `%c` | `int`, low byte | one byte, no UTF-8 encoding (a `char32` goes through `{}`) | yes |
| `%s` | pointer to NUL-terminated bytes (FFI) or `str` | bytes up to NUL or precision; a null pointer prints `(null)` (empty when precision is 0..5) | yes |
| `%p` | pointer | `0x` and lowercase hex; a null pointer prints `(nil)` | yes |
| `%%` | none | one `%` | yes |
| `%f %F %e %E %g %G %a %A` | `f64` | via `to_chars_float` (Ryu for the shortest form, exact digit generation for a precision) | no (needs no x87; Stage 2) |
| `%n` | any | rejected | rejected |

| Modifier | Rule | Seed subset |
| :--- | :--- | :-: |
| `-` | left-justify; overrides `0` | yes |
| `0` | zero fill after the sign or `0x`; ignored for `%s`, `%c` and with `-` | yes |
| `+`, space, `#` | sign / alternate form | no: rejected (`ERR_STR_006` / `-22`) |
| width | decimal, `*` takes an `int` (a negative `*` value means `-` and its magnitude); the seed caps a literal width at 65535 to bound the padding loop | digits only |
| precision | `%s`: maximum bytes; integers: minimum digits (and `0` flag ignored); floats: digits | `%s` only; on integers rejected |
| `hh h l ll z j t L` | length classes; `l ll z j t` select 64 bit | `l ll z j t` |

## 9.3 Why `%d` is 32 bit

The variadic ABI promotes `char` and `short` to `int` and passes `int` in a full register whose upper half is unspecified: reading `%d` as 64 bit would print garbage for a negative `int` in a register that was filled by a 32-bit move. The engine therefore sign-extends the low 32 bits (`movsxd` on x86-64) unless a 64-bit length class is present, and `%u`/`%x` zero-extend them. A textbook mini-printf that always reads 64 bits is correct only when every caller passes `long`.

## 9.4 Return value and error semantics

| Outcome | Return (C-parity `i32` form; seed `int64`) | Carried condition | Notes |
| :--- | :--- | :--- | :--- |
| success | number of bytes produced (not counting a terminator) | none | equals the length of the output, so `format_to_n` / `snprintf` report the would-be length |
| count exceeds `i32::MAX` | `-75` | `Errc::ValueTooLarge` | C `EOVERFLOW` rule |
| malformed or unsupported specification (literal format) | compile error | `ERR_STR_006` | a literal is checked at compile time (io 2.3) |
| malformed specification (dynamic format, `vformat`) | `Err(ERR_STR_006)` | `StrError` | the call is not partially emitted in the full engine |
| malformed specification (`i32` entry, seed) | `-22` after the bytes before the specification were written | `Errc::InvalidArgument` with `IoCause::InvalidInput` (io 8.3) | the tested `vt_dprintf` returns `-22` for `%y`, a trailing `%`, `%.3d`, `%+d` |
| too few or mistyped arguments (typed pack) | `Err(ERR_STR_010)` / `Err(ERR_STR_011)` | `StrError` | not detectable on the raw C ABI |
| memory sink too small | would-be length, `truncated = true` | `ERR_STR_002` flag | `format_to_n` never splits a code point |
| first failed `write` (`ENOSPC`, `EPIPE`, `EBADF`, ...) | that `-errno`; later output is dropped | `IoError { cause: Os, errc }` | tested: `/dev/full` returns `-28`, a closed stdout `-9` |
| zero-byte write for a non-empty buffer | `-5` | `IoCause::WriteZero` (carrier `Errc::IoError`) | loop must not spin |

> **PENDING CONVENTION (R4-IO-01)**: io section 2.3 declares `printf -> i32` and `fprintf -> i32` without saying how a failure is reported. The seed and this section use the C carrier (a negative `-errno` as the `i32`/`int64`). Proposal: keep it for the C-parity names only; the `Result[u64, IoError]` forms (`Writer.write_fmt`, `print`) are the checked API, and the `i32` value converts into an `IoError` through `Errc` (`error_code = -value`). Until the owner decides, new code must call `write_fmt`.

> **PENDING CONVENTION (R4-IO-02)**: the freestanding engine in the `$bootstrap` profile omits `%o`, the `+`/space/`#` flags, integer precision, `*` width and every floating-point conversion (they need `to_chars_float` or an `$extern`-free big-integer path that is Stage 2). The full engine must implement them with identical output to the C library; decide whether an unsupported specification in the seed profile is `ERR_STR_006` at compile time (proposed, since a literal format is visible to `vetrac`) or a run-time `-22` (what the tested assembly does for a dynamic format).

```vetra
# Language-1 walker over the typed pack (stages 2-8): COMPUTE into a memory sink; an I/O sink drains it with write_all.
$fn:"render_printf"(&mut String out, str fmt, VaArgs ap) -> Result[u64, StrError] {
    $var: u64 produced <- 0u;
    $var: u32 arg_index <- 0u32;
    $var: StringView rest <- StringView::from_str(fmt);
    $while (!rest.empty()) {
        $var: u64 pct <- rest.find("%", 0u);                                          # npos when no specification remains
        $if (pct == npos) { out.push_str(rest); produced <- produced + rest.len(); $break; }
        out.push_str(rest.substr(0u, pct)?);                                            # stage 2: literal run
        produced <- produced + pct;
        $var: Tuple[PrintfFormatSpec, u64] parsed <- parse_printf_spec_prefix(rest.substr(pct + 1u, rest.len() - pct - 1u)?)?;   # stage 3 (ERR_STR_006)
        $if (parsed.0.conv_spec == '%' as char8) { out.push_str("%"); produced <- produced + 1u; }
        $else {
            $if (arg_index >= ap.count) { $ret Err(StrError::ERR_STR_010); }            # stage 4
            produced <- produced + render_one(out, parsed.0, ap, arg_index)?;           # stages 5-7
            arg_index <- arg_index + 1u32;
        }
        rest <- rest.substr(pct + 1u + parsed.1, rest.len() - pct - 1u - parsed.1)?;
    }
    $ret Ok(produced);                                                                        # stage 8
}
```

> **PENDING CONVENTION (R4-IO-03)**: the walker uses two helpers that the library does not yet specify, `parse_printf_spec_prefix(StringView) -> Result[Tuple[PrintfFormatSpec, u64], StrError]` (a prefix form of `parse_printf_spec` that also returns the consumed length) and `render_one(...)`. Proposal: add both to 5 as the formal split of `vformat` for the C subset; the seed assembly implements their union.

> **RESOLVED (owner decision 2026-11-19): alignment with `$str` dtype.** `String` here must keep `$own str` semantics of [`string-dtype-and-operations.md`](../../conventions/string-dtype-and-operations.md) (empty never allocates, `16` byte minimum capacity, borrowed view `capacity == 0`); the `23` byte inline form is not in the dtype spec. No signature changes found. `\j` formatting of `cmplx-*` is unchanged; `$frac` / `$decimal` have no format specifier yet (PENDING).

> **Decision (owner, 2026-11-19)**: small strings follow `string-dtype-and-operations.md` (no 23-byte small-string optimisation; empty never allocates); minimum capacity `str` 16, `$list` 8, `$stack` 8; `$stack` header 32 bytes (`top`, `limit` and the buffer fields), `$list` header 24 bytes, each per its own spec; scalar dtypes (`$cmplx`, `$byte`, `$frac`, `$decimal`), `$stack` and `$str` live in `std/core` (`std/dsa` re-exports `$stack`); VBF and DCVBF tags `0xB_` for `$frac` and `0xC_` for `$decimal` (`$decimal` moves to the next free block if it clashes with the `float256` .. `float16k` family); `byte` alignment 1, owned buffers 8-aligned at allocation.
