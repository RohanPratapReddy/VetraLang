# VETRA STRING DTYPE (`$str($_char_dtype)`) & OPERATIONS SPECIFICATION

- **Source Conventions & References:** [`strings-and-encoding.md`](strings-and-encoding.md), [`datatypes,buffers,registers-and-containers.md`](datatypes,buffers,registers-and-containers.md), [`struct,classes-and-functions.md`](struct,classes-and-functions.md), [`oop-and-meta-programming.md`](oop-and-meta-programming.md), [`vetra-dtypes.md`](../../.dmp/.fmt/vetra-dtypes.md), [`vmem-compressed-succinct-store-note.md`](../engines/vmem-compressed-succinct-store-note.md)
- **NOTE (purpose):** This convention defines Vetra's non-atomic elementary `string` (`0x9`) type in canonical `$struct` + `$impl` + `$cls` form and catalogs its complete construction, ownership, slicing, searching, formatting, Unicode normalization, transcoding, and FFI operation surface.
- **NOTE (execution class):** Memory-only string operations (slicing, search, case mapping, validation, normalization, formatting into a buffer) are pure inline `COMPUTE`. Cross-device I/O returns `$handle[T]` (`ASYNC`); constant-time comparisons (`ct_eq`) and `$secret` zeroization follow `SYNC-GATE` discipline.

---

## 1. Canonical `$struct: $str($_char_dtype)`, DCVBF Encoding & `$cls: $str` Composition

### 1.1 Struct Layout, Inherent `$impl` & Class Composition

Per [`struct,classes-and-functions.md`](struct,classes-and-functions.md) (Sections 2.5 & 4) and [`oop-and-meta-programming.md`](oop-and-meta-programming.md) (`R3-1`), all methods use implicit `$cslf` with no explicit `self` receiver:

```vetra
$struct: $str($_char_dtype = char8) {
    &$vmem.$_char_dtype data_ptr;
    uint64              length;
    uint64              capacity;
    uint8               encoding;   # 0 = UTF-8 (str/str8), 1 = UTF-16 (str16), 2 = UTF-32 (str32), 8 = cstr, 9 = bstr
}

$impl: $str {
    # All string instance methods, $static constructors & $operator overloads (Sections 2–8)
    # Receiver rule (R3-1): no explicit `self` parameter; instance is `$cslf`.
    # In-place mutating methods return `-> &$cslf`; value/copying methods return `-> $own str`.

    $mtd: len() -> uint64              { $ret $cslf.length; }
    $mtd: is_empty() -> bool           { $ret $cslf.length == 0; }
    $mtd: push_str(&str rhs) -> &$cslf { /* ... */ $ret $cslf; }

    $static $fn: "from_utf8"(bytes: &[uint8]) -> Result[&str, Utf8Error] { /* ... */ }
    $operator: "+"(other: &str) -> $own str { /* ... */ }
    $operator: "=="(other: &str) -> bool    { /* ... */ }
}

$cls: $str(*args, **kwargs) {
    $struct: $str($_char_dtype);
    $impl:   $str;
}
```

### 1.2 Variants, DCVBF 1-Byte Tags & Ownership Forms

| Variant | DCVBF 1-Byte Tag (`vetra-dtypes.md`) | Code Unit / Layout | Notes |
| :--- | :---: | :--- | :--- |
| `str` / `str8` *(canonical)* | `0x90` (`MSB=0x9, tag0=0b000`) | `char8` (UTF-8) | Default length-prefixed UTF-8 string; no NUL required |
| `str16` | `0x91` (`MSB=0x9, tag0=0b001`) | `char16` (UTF-16) | `char16` max ceiling; ASCII fits `char8` in `$vmem` until wider BMP scalar assigned |
| `str32` | `0x92` (`MSB=0x9, tag0=0b010`) | `char32` (UTF-32) | `char32` max ceiling; elastically widens only when needed |
| `cstr` *(special FFI)* | `0x98` (`MSB=0x9, tag1=0b1000`) | NUL-terminated `&CStr` (`*const char8`) | Zero interior `\0` allowed; trailing `0x00` in `$rodata` / `CString` |
| `bstr` *(special raw)* | `0x99` (`MSB=0x9, tag1=0b1001`) | Raw byte-string (`&[uint8]`) | Arbitrary `0x00`–`0xFF` octets without UTF-8 constraint |

- **Ownership Forms:**
  - **Borrowed view (`&str` / `$ref(&str)`):** `data_ptr` + `length` (`capacity == 0`), read-only, borrow-checked.
  - **Owned (`$own str`):** all 4 fields (`capacity >= length`), `$mut` growth (doubles geometrically from min `16` bytes; aligned to `64`-byte cache lines above `256` bytes). Maximum length `2^63 - 1` (`ERR_STR_007`).
  - **Literal (`$rodata`):** static immutable pooled string (`capacity == 0`); identical compile-time literals fold to one `$rodata` entry.
- **`$vmem` Elastic Compression & `HybridStore` Synergy:** Large read-mostly strings (`str` / `str16` / `str32`) support frequency-ranked nibble/`uint8`/`uint16` quantization + Wavelet Tree / FM-Index search without full decompression ([`vmem-compressed-succinct-store-note.md`](../engines/vmem-compressed-succinct-store-note.md)). Empty strings never allocate (`length == 0, capacity == 0`).

---

## 2. Construction, Capacity & Conversion (`$impl: $str`)

| Operation | Signature | Behavior / Complexity |
| :--- | :--- | :--- |
| `len` / `is_empty` | `len(&str) -> uint64`, `is_empty(&str) -> bool` | $O(1)$ exact byte count (never scans for NUL) |
| `char_count` | `char_count(&str) -> uint64` | $O(N)$ SIMD count of valid Unicode scalars (`char32`) |
| `capacity` / `reserve` / `shrink_to_fit` / `clear` | `capacity(&$own str) -> uint64`, `reserve(&mut $own str, extra: uint64)`, `shrink_to_fit`, `clear` | Geometric buffer reservation in `$vmem.$tier2_dram`; `clear` keeps capacity |
| `from_utf8` | `from_utf8(bytes: &[uint8]) -> Result[&str, Utf8Error]` | $O(N)$ SIMD UTF-8 validation; zero-copy borrow on success |
| `from_utf8_lossy` / `from_utf8_unchecked` | `from_utf8_lossy(bytes) -> $own str`, `from_utf8_unchecked(bytes) -> &str` (`$unsafe`) | Lossy substitutes `U+FFFD`; unchecked assumes caller-proven UTF-8 |
| `from_utf16` / `from_utf32` *(+ `_lossy`)* | `from_utf16(units: &[uint16]) -> Result[$own str, Utf16Error]`, `from_utf32(cps: &[char32])` | $O(N)$ SIMD transcoding to UTF-8 |
| `as_bytes` / `into_bytes` | `as_bytes(&str) -> &[uint8]`, `into_bytes($own str) -> $own $list[uint8]` | $O(1)$ zero-copy borrow or move of underlying buffer |
| `to_owned` / `to_string` / `into_boxed_str` | `to_owned(&str) -> $own str`, `to_string(v: T) -> $own str`, `into_boxed_str` | Allocates owned copy in `$vmem` |
| `$intern` | `$intern(&str) -> Symbol` (`uint32`) | Process-wide interned ID with $O(1)$ equality/hash in `$tier2_dram` |

---

## 3. Slicing, Boundary Checks & Iterators

| Operation | Signature | Semantics |
| :--- | :--- | :--- |
| `get_slice` / `s[start..end]` / `s[a..=b]` | `get_slice(&str, start: uint64, end: uint64) -> Option[&str]` | $O(1)$ zero-copy sub-slice in `$vmem`; indexing traps with `ERR_STR_005` (`INVALID_UTF8_BOUNDARY`) if offset splits a code point |
| `is_char_boundary` / `floor_char_boundary` / `ceil_char_boundary` | `(&str, i: uint64) -> bool \| uint64` | $O(1)$ checks or snaps byte index to nearest UTF-8 scalar boundary |
| `chars` / `char_indices` / `bytes` / `nth_char` | `Iter[char32]`, `Iter[(uint64, char32)]`, `Iter[uint8]`, `Option[char32]` | Lazy iteration (`O(1)` per step) |
| `lines` | `lines(&str) -> Iter[&str]` | Lazy iterator splitting on `\n` and stripping optional trailing `\r` |

---

## 4. Search, Pattern Matching & Character-Set Scans

| Operation | Signature | Semantics |
| :--- | :--- | :--- |
| `contains` / `starts_with` / `ends_with` | `(&str, pat) -> bool` | $O(N)$ SIMD (`vpcmpeqb` / Two-Way); `pat` may be `&str`, `char32`, `&[char32]`, or `Fn(char32) -> bool` |
| `find` / `rfind` | `(&str, pat) -> Option[uint64]` | First or last matching byte offset |
| `find_iter` / `matches` / `match_indices` / `count_matches` | `(&str, pat) -> Iter[...] \| uint64` | Non-overlapping left-to-right matches (`O(N + M)`) |
| `find_any_of` / `span` / `cspan` | `find_any_of(s, set: &str) -> Option[uint64]`, `span(s, set) -> uint64`, `cspan(s, set) -> uint64` | Character-set match (`strspn` / `strcspn` equivalents) |

---

## 5. Splitting, Trimming, Joining, Repeating & Padding

| Operation Group | Methods | Notes |
| :--- | :--- | :--- |
| **Splitting** | `split`, `split_n`, `rsplit`, `rsplit_n`, `split_once`, `rsplit_once`, `split_terminator`, `split_inclusive`, `split_whitespace`, `split_ascii_whitespace`, `splitlines`, `partition`, `rpartition` | Zero-copy `&str` slice iterators or tuples (`split_once` returns `Option[(&str, &str)]`; `partition` returns `(&str, &str, &str)`) |
| **Trimming** | `trim`, `trim_start`, `trim_end`, `trim_matches(pat)`, `trim_start_matches`, `trim_end_matches`, `strip_prefix(p)`, `strip_suffix(p)` | $O(k)$ zero-copy sub-slice stripping Unicode `White_Space` or `pat` |
| **Joining & Repeating** | `join(parts: Iter[&str], sep: &str) -> $own str`, `concat(parts)`, `repeat(s, n: uint64)` | Single pre-computed allocation; overflow raises `ERR_STR_007` |
| **Padding & Layout** | `pad_start(width, fill: char32)`, `pad_end`, `center`, `zfill(width)`, `expand_tabs(width <- 4)`, `dedent()`, `indent(prefix)` | Width counts display columns (`display_width`) unless `bytes: true` |

---

## 6. In-Place Mutation & Replacement (`&mut $own str`)

| Method | Signature / Semantics |
| :--- | :--- |
| `push_str` / `push` | Appends `&str` (`push_str`) or `char32` (`push`) amortized $O(\|\text{rhs}\|)$ in `$vmem.$tier2_dram` |
| `insert` / `insert_char` / `remove` / `pop` / `truncate` | Mutates at UTF-8 scalar boundaries (non-boundary traps `ERR_STR_005`) |
| `retain` / `drain` | `retain(&mut str, pred)` filters in-place; `drain(&mut str, range) -> Iter[char32]` removes and yields range |
| `replace` / `replace_n` / `replace_range` | Returns new `$own str` (`replace`, `replace_n`) or mutates byte range in-place (`replace_range`) |
| `translate` / `remove_chars` | `translate(s, &$dict[char32, Option[str]]) -> $own str` (`None` deletes char); `remove_chars(s, set)` |
| `make_ascii_uppercase` / `make_ascii_lowercase` | In-place $O(N)$ SIMD ASCII case conversion on `&mut str` |

---

## 7. Case Mapping, Unicode Normalization, Comparison & Hashing

| Category | Methods & Rules |
| :--- | :--- |
| **Case Mapping & Folding** | `to_upper`, `to_lower` (locale-free full `SpecialCasing`, e.g. `'ß'` → `"SS"`), `to_ascii_upper`, `to_ascii_lower`, `casefold`, `eq_ignore_case` (`casefold(a) == casefold(b)`), `title_case`, `swap_case`, `to_lower_locale(s, locale)` (`$std::locale`) |
| **Unicode Normalization (UAX #15)** | `nfc` (default interchange), `nfd`, `nfkc`, `nfkd`, `is_nfc`, `NormalizeIter[Form]`, `eq_normalized(a, b)` (`==` never normalizes implicitly) |
| **Segmentation & Width (UAX #29/#14/#11)** | `graphemes`, `grapheme_count`, `words`, `word_indices`, `sentences`, `line_breaks`, `display_width`, `skeleton`, `is_confusable` (UTS #39) |
| **Ordering & Equality** | `compare(a, b) -> Ordering`, `eq`, `a <=> b`, `==`, `===`, `compare_ignore_ascii_case`, `compare_collated(a, b, locale)`, `sort_key` |
| **Security & Hashing** | `ct_eq(a, b) -> bool` (`$const_time`, padded constant-time compare); `hash(s, hasher)`, `hash_ignore_ascii_case` (SipHash-1-3 over bytes, ignoring capacity) |

---

## 8. Escaping, Transcoding, Specialized Literals & FFI

| Category | Features / Methods |
| :--- | :--- |
| **Escaping** | `escape_debug` (`{:?}` debug format), `escape_default`, `escape_unicode` (`\U{h...h}`, 1–6 hex digits `<= 0x10FFFF`, non-surrogate) |
| **Transcoding** | `to_utf16() -> $list[char16]`, `to_utf32() -> $list[char32]`, `encode(charset, errors) -> Result[$list[uint8], EncodeError]`, `decode(bytes, charset, errors)` |
| **C-String FFI (`cstr`)** | `to_cstr() -> Result[$own CString, NulError]`, `CStr::from_ptr(p: *const char8) -> &CStr` (`$unsafe`), `CStr::to_str() -> Result[&str, Utf8Error]`, `c_strlen(p)` |
| **Specialized Literals** | `"..."` (`str`), `r"..."` (raw), `'''...'''` (multiline), `f"..."` (compile-time checked `{expr}` interpolation), `b"..."` / `br"..."` (`bstr`: `&[uint8]` in `$rodata`), `c"..."` / `cr"..."` (`cstr`: `&CStr` in `$rodata`) |
| **9 Typed Format Escapes** | Layout: `\n`, `\S` (explicit space), `\t`; Specifiers: `\d` (int), `\f` (float), `\c` (char), `\s` (str), `\u` (uint), `\j` (complex) |



---

## Compressed `$vmem` Strings (add-only, 2026-11-20)

Storage forms of `str`, `str16`, `str32` in compressed `$vmem`: `rank_pack` (ranked alphabet, tight or aligned, scan capable), `token_rank` (word layer), `repair_grammar` (phrase layer, cold), `wavelet_matrix` and `fm_index` for large read-mostly strings, `vlz` for names and comments, entropy stages on cold levels ([`../platform/vvm/18-compression-stores-and-selection-policy.md`](../platform/vvm/18-compression-stores-and-selection-policy.md) Sections 6 and 8, [`../platform/vvm/20-compression-text-code-vlz-and-sealed-interplay.md`](../platform/vvm/20-compression-text-code-vlz-and-sealed-interplay.md)). The owner rules above (empty never allocates, no small-string optimisation, minimum capacity 16) describe the **owner object**, not the frame; `cstr` and `bstr` are borrowed views and are never selected for compression; pattern translation rejects units absent from the alphabet (a definite no match); window decode is binary safe with an explicit length.
