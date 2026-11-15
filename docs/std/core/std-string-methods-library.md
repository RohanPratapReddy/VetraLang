# STRING-METHODS STANDARD LIBRARY: ALL OF PYTHON `str`/`bytes`/`string`/`textwrap`/`unicodedata` AND ALL OF C STRING LIBRARIES ($std::strmethods)

- **NOTE**: This specification defines the string-methods library (`$std::strmethods`): every method of the Python `str` type, the `bytes` and `bytearray` methods, the operator and built-in behaviour of `str`, the `string`, `textwrap`, `difflib` (string-related part), `unicodedata`, `shlex` and `fnmatch` modules, and every function of the C string libraries (`<string.h>`, the C11 Annex K `_s` family, `<ctype.h>`, `<wchar.h>`, `<wctype.h>`, `<uchar.h>`, the string-number conversions of `<stdlib.h>`, the string functions of `<stdio.h>`, `<locale.h>`, POSIX `<strings.h>`, `<libgen.h>`, `<fnmatch.h>`, `<iconv.h>`, `<regex.h>`) as Vetra APIs with explicit lengths, explicit state and `Result`/`Option` returns. It **extends** [`std-strings-and-format-library.md`](std-strings-and-format-library.md) (`String`, `StringView`, `charconv`, `format`, `StrError`) and [`std-clib-library.md`](std-clib-library.md) (raw `c_*` bindings); neither is redefined: where a function already exists there, this document gives the Python/C spelling, the exact edge-case semantics and a cross-link.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form. Python dunder methods appear only as the *source* column of tables.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct` (Section 20).
- **NOTE (naming)**: identifiers follow [`../../conventions/naming-and-identifiers.md`](../../conventions/naming-and-identifiers.md): strict snake_case for functions, methods, fields, variables, modules, enum variants and **new type names** (`py_bounds`, `split_iter`, `text_wrapper`, `unicode_category`, `str_tok_state`), SCREAMING_SNAKE_CASE for constants (`PY_WHITESPACE`, `ASCII_LETTERS`). The pending decisions `R11-NAME-01` (type names), `R11-NAME-02` (type parameters) and `R11-NAME-03` (enum variants) default to snake_case there; the neighbouring libraries still spell types in PascalCase (`String`, `StringView`, `StrError`, `CodecErrorPolicy`, `Result`, `Option`). This document therefore **writes new types in the default snake_case and cites existing types in their documented spelling**; if `R11-NAME-01` flips to PascalCase only the rows of the type-name register (Section 30, `R12-STR-10`) change. Python and C source spellings (`Template`, `strtok_r`, `wcsrtombs`) appear only in the *source* column. Registry enums (`StrError`, `ERR_STR_*`) are frozen and used verbatim.
- **NOTE (execution model)**: every function here is pure-local `COMPUTE`: no blocking, no `SYNC-GATE`, no suspension. The only `ASYNC` entries are the streaming `transcode_stream_async` bridge (Section 19) and nothing else; formatting to I/O sinks stays in the base library. Allocation, where a row says so, is from `$vmem.$tier2_dram`; failure is `ERR_STR_007` (`try_*` forms) or `$panic` (plain forms). Errors: **no new code**; `StrError` (`E13320..E13349`, base library Section 8.2) is reused and the mapping of Python exceptions and C `errno` values is Section 23.
- **NOTE (verification)**: semantics were checked on the build host with CPython 3.14.4 (Unicode 16.0.0) and gcc 15.2.0 / glibc 2.43 (locales `C`, `C.UTF-8`, `en_US.UTF-8`; `tr_TR` and `de_DE` are not installed). Results are printed inline as *verified*; a claim taken from a standard or a manual and not run says *(doc)* or *not run*. Section 25 lists the host, the corrected common beliefs and every item not run. The verification programs lived outside the repository and are not part of it.
- **NOTE (function examples)**: the signature of every function is declared in its family table; a runnable ```vetra example is given **per family** (not per function) so that each family's characteristic edge case is shown once; examples use only APIs of this document and of the cross-linked libraries.

## Table of Contents

1. Architecture & sub-namespace layout
2. Shared conventions and types (indexing units, bounds, results, deviations)
3. Python `str`: methods (3.1 predicates, 3.2 case, 3.3 search, 3.4 split/join, 3.5 strip/pad/affix, 3.6 replace/translate, 3.7 format, 3.8 encode) and operators/built-ins (3.9)
4. Unicode behaviour: case mapping, casefold, title, whitespace sets, identifiers, numeric classes, graphemes, locale independence
5. Python `bytes` and `bytearray`
6. Python `string` module: constants, `capwords`, `Template`, `Formatter`
7. Python `textwrap`
8. Python `difflib` (string-related part)
9. Python `unicodedata`
10. Python `shlex`, `fnmatch` and re-free text helpers
11. C `<string.h>`
12. C11 Annex K bounds-checked `_s` family and constraint handlers
13. C `<ctype.h>`
14. C `<wchar.h>` and `<wctype.h>`
15. C `<uchar.h>`
16. C `<stdlib.h>` string-number conversions
17. C `<stdio.h>` string functions
18. C `<locale.h>`
19. POSIX `<strings.h>`, `<libgen.h>`, `<fnmatch.h>`, `<iconv.h>`, `<regex.h>`, `<stdbit.h>`
20. Formal state machines ($stmac)
21. Freestanding / bootstrap subset
22. Export declarations ($export)
23. Errors: mapping of Python exceptions and C `errno` to `StrError`
24. Thread-safety, ownership, parity and migration tables
25. Verification record (host, corrected beliefs, not run)
26. Conformance tests plan and golden vectors
27. Benchmarks
28. API index
29. Coverage matrix
30. PENDING register (`R12-STR-nn`)
31. Cross-links

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

| Sub-namespace | Source family | Core constructs | Home of the reused base |
| :--- | :--- | :--- | :--- |
| **`$std::strmethods::pystr`** | Python `str` methods and operators (3, 4) | free functions over `StringView` returning `String`, `StringView`, `Option`, `Result`; `py_bounds`, `partition_result`, `split_iter`, `translator`, `width_unit` | [`std-strings-and-format-library.md`](std-strings-and-format-library.md) 2.2 (`String`, `StringView`, `find`, `split*`, `trim*`, `to_upper`, `casefold`, `zfill`, ...) |
| **`$std::strmethods::pyops`** | `+ * % in [] < hash len iter str repr ascii ord chr` | Python-exact operator semantics (3.9) | conventions [`strings-and-encoding.md`](../../conventions/strings-and-encoding.md) 3, 9 |
| **`$std::strmethods::pybytes`** | `bytes`, `bytearray` (5) | byte-oriented variants over `&[u8]` / `Vec[u8]`; `hex_sep`, `bytes_partition`, `bytes_split_iter` | [`std-memory-ops-and-casting-library.md`](std-memory-ops-and-casting-library.md), [`std-encoding-library.md`](std-encoding-library.md) (`hex`, codecs) |
| **`$std::strmethods::pystring`** | `string` module (6) | `ASCII_LETTERS` .. `PRINTABLE`, `capwords`, `template`, `string_formatter` | base library `format`, regex-free |
| **`$std::strmethods::pytextwrap`** | `textwrap` (7) | `wrap`, `fill`, `shorten`, `dedent`, `indent`, `text_wrapper` | conventions 9.2 (`dedent`, `indent`), base `$std::text` name (R12-STR-14) |
| **`$std::strmethods::pydifflib`** | `difflib` (8) | `sequence_matcher[t]`, `opcode`, `matching_block`, `get_close_matches`, `ndiff`, `unified_diff` | `$std::algo` sequence tools |
| **`$std::strmethods::pyunicodedata`** | `unicodedata` (9) | `normalization_form`, `unicode_category`, `east_asian_width_class`, `bidi_class`, lookups | conventions 10 (`nfc`, `nfd`, `nfkc`, `nfkd`, `general_category`) |
| **`$std::strmethods::pyshlex`**, **`pyfnmatch`** | `shlex`, `fnmatch` (10) | `shell_split`, `shell_quote`, `shell_lexer`, `glob_match*`, `glob_to_regex` | [`std-regex-library.md`](std-regex-library.md) |
| **`$std::strmethods::cstring`** | `<string.h>` + GNU/BSD/POSIX additions (11) | `str_copy_padded`, `str_append_n`, `str_tok_state`, `str_sep_next`, `version_cmp`, ... | [`std-memory-ops-and-casting-library.md`](std-memory-ops-and-casting-library.md) (`mem_*`), [`std-clib-library.md`](std-clib-library.md) 3.3 (`c_*` raw FFI) |
| **`$std::strmethods::cannexk`** | C11 Annex K (12) | mapping table; no new functions | bounded forms of `cstring` |
| **`$std::strmethods::cctype`**, **`cwchar`**, **`cwctype`**, **`cuchar`** | `<ctype.h>`, `<wchar.h>`, `<wctype.h>`, `<uchar.h>` (13 to 15) | `ascii_is_*`, `wcs_*`, `wmem_*`, `wc_is_*`, `mb_state`, `decode_step` | `char32` methods (conventions 2.3), `to_utf16`/`to_utf32` |
| **`$std::strmethods::cstdlib`**, **`cstdio`**, **`clocale`** | `<stdlib.h>`, `<stdio.h>`, `<locale.h>` (16 to 18) | `strto_result[t]`, `strto_status`, `strfromd`, `parse_*_lossy`; pointers | base `from_chars_*`, `stoi` family, `snprintf`, `sscan` |
| **`$std::strmethods::cstrings`**, **`clibgen`**, **`cfnmatch`**, **`ciconv`**, **`cregex`**, **`cstdbit`** | POSIX headers (19) | `find_first_set`, `path_basename`, `glob_match_posix`, `transcoder` | `std-fs-library.md`, `std-encoding-library.md`, `std-regex-library.md` |

Method-call syntax `s.f(args)` and the free-function form `pystr::f(s, args)` are the same function (conventions 9); `$use $std::strmethods::pystr::*` brings the Python spellings into scope. A name that already exists in the base library with a different meaning (`find` returns `npos` in `String`, `Option[u64]` in `pystr`) keeps its base meaning outside the sub-namespace; **inside the sub-namespace the Python meaning wins** and the row says so.

---

# 2. SHARED CONVENTIONS AND TYPES

## 2.1 Indexing units and encoding (explicit, never implicit)

| Quantity | Unit in Vetra | Python / C unit | Rule |
| :--- | :--- | :--- | :--- |
| offsets, lengths, `find` results, slice bounds of `String`/`StringView` | **UTF-8 bytes**, always on a scalar boundary | Python: code points; C: bytes | a bound inside a UTF-8 sequence is `ERR_STR_005` (`$panic` in plain forms); `char_range_to_bytes(s, cp_start, cp_end) -> Option[(u64, u64)]` converts Python code-point indices (`O(n)`, `O(1)` for ASCII strings) |
| `width` of `center/ljust/rjust/zfill`, column of `expandtabs`, `len` | **scalars** (`width_unit::code_points`) in `pystr` for Python parity | Python: code points | the `width_unit` parameter selects `bytes`, `graphemes` or `display_columns` (base library `pad_start` uses display columns) |
| `bytes`/`bytearray`, C `mem*`/`str*` | **bytes** | bytes | no encoding assumption; ASCII semantics for case and class |
| C `wchar_t` APIs | **scalars** (`&[char32]`) | `wchar_t` (32-bit Linux, 16-bit Windows) | Vetra never uses platform `wchar_t` (R12-STR-07) |
| user-perceived characters | **extended grapheme clusters** | n/a | `graphemes`, `grapheme_count` (conventions 10.4); never implied by a method here |

Encoding is **UTF-8 by default and by invariant**: a `String` is always well-formed UTF-8 (lone surrogates and values above `U+10FFFF` cannot occur), `from_utf8` validates, `_lossy` forms substitute `U+FFFD`. Case, class and normalisation data come from the pinned Unicode version of `$std::unicode::VERSION` and never from the process locale (Section 4.8).

## 2.2 Shared types

```vetra
# Python slice-style bounds for start/end arguments of count, find, index, startswith, ...
# Negative values add the length; values are clamped to [0, len]; start > len selects the empty range at len + 1 (count('') = 0).
$struct: py_bounds {
    $field: Option[i64] start;
    $field: Option[i64] end;
    $fn:"all"() -> py_bounds;                                  # both none
    $fn:"normalise"(u64 len) -> Option[(u64, u64)];            # none when start > len (the 'start past the end' case)
}

# Unit for width arguments (3.5).
$enum: width_unit : u8 { code_points = 0, bytes = 1, graphemes = 2, display_columns = 3 }

# partition / rpartition result: three zero-copy views into the source.
$struct: partition_result {
    $field: StringView head;
    $field: StringView sep;
    $field: StringView tail;
    $field: bool found;
}

# Lazy split iterator (split, rsplit, splitlines, split_whitespace flavours). Borrowed from the source under $borrow_checker lifetime 'a.
$struct: split_iter {
    $field: StringView rest;
    $field: split_mode mode;
    $field: i64 remaining;                                     # maxsplit budget (-1 = unlimited)
    $fn:"next"() -> Option[StringView];
    $fn:"next_back"() -> Option[StringView];                   # rsplit order
    $fn:"remainder"() -> StringView;                           # unsplit tail once the budget is exhausted
    $fn:"collect"() -> Vec[StringView];
    $fn:"count"() -> u64;
}
$enum: split_mode : u8 { whitespace = 0, separator = 1, lines = 2, lines_keep_ends = 3 }

# Translation table (str.maketrans / translate): dense for scalars < 256, sorted pairs above.
$enum: translate_to { delete, scalar(char32), text(StringView) }
$struct: translator {
    $field: $arr[translate_to, 256] dense;                     # identity entries are marked 'unset'
    $field: Vec[(char32, translate_to)] sparse;                # sorted by key, binary search
    $fn:"identity"() -> translator;
    $fn:"from_map"(&[(char32, translate_to)] pairs) -> translator;
    $fn:"insert"(&mut translator t, char32 key, translate_to value) -> void;
    $fn:"lookup"(char32 key) -> Option[translate_to];          # none = leave the scalar unchanged
}

# Case mapping request (4.1): one engine behind upper, lower, title, casefold, swapcase.
$enum: case_kind : u8 { lower = 0, upper = 1, title = 2, fold = 3, swap = 4 }
$struct: case_mapping {
    $field: case_kind kind;
    $field: bool final_sigma;                                  # context rule for lower; true by default
    $field: Option[locale_tag] tailoring;                      # none = locale independent (default, core never reads the environment)
    $fn:"apply"(StringView s) -> String;
    $fn:"apply_into"(StringView s, &mut String out) -> void;   # appends, no temporary
}
```

`locale_tag` is the BCP 47 tag type of `$std::locale` (R12-STR-06); the core never creates one implicitly.

### 2.2.1 Remaining declared types

```vetra
# Scalar set used by strip/lstrip/rstrip, translate deletion, strspn/strcspn and glob brackets: 256-bit ASCII bitmap plus sorted inclusive ranges above.
$struct: char_set {
    $field: $arr[u64, 4] ascii_bits;
    $field: Vec[(char32, char32)] ranges;
    $fn:"from_view"(StringView members) -> char_set;
    $fn:"contains"(char32 c) -> bool;                              # O(1) for ASCII, O(log k) above
}

# Python glob dialect and POSIX glob dialect (10, 19).
$enum: glob_case_mode : u8 { platform = 0, sensitive = 1, insensitive = 2 }
$enum: glob_result : u8 { matched = 0, no_match = 1 }
$type: glob_flags <- u32;

# Streaming shell lexer (state machine of 20.2).
$struct: shell_lexer {
    $field: StringView input;
    $field: bool posix;
    $field: bool whitespace_split;
    $field: bool comments;
    $field: Option[char_set] punctuation_chars;
    $fn:"new"(StringView input, bool posix <- true) -> shell_lexer;
    $fn:"next_token"() -> Result[Option[String], StrError];        # none = end of input, Err = unterminated quote/escape
}

# iconv bridge (19): incremental transcoder over the codecs of the encoding library.
$enum: transcode_step : u8 { done = 0, need_more = 1, output_full = 2 }
$struct: transcoder {
    $fn:"open"(StringView from_charset, StringView to_charset) -> Result[transcoder, StrError];     # unknown charset: Err(ERR_STR_004)
    $fn:"reset"(&mut transcoder t) -> void;
}
```

## 2.3 Return-shape rules (how Python and C failures become Vetra values)

| Source behaviour | Vetra form | Rationale |
| :--- | :--- | :--- |
| Python returns `-1` (`find`, `rfind`) | `Option[u64]` (`none`) | no in-band sentinel (the base library keeps `npos` for the C++ `find`) |
| Python raises `ValueError` (`index`, `rindex`, empty separator, bad table) | `Result[T, StrError]` | mapping in Section 23; plain `try_*`-less forms are provided only where Python cannot fail |
| Python raises `TypeError` | compile error | argument types are static |
| Python raises `IndexError` | `Result` (`ERR_STR_001`) | |
| C returns a pointer / `NULL` | `Option[u64]` offset (or `Option[StringView]`) | no pointer arithmetic |
| C returns a negative count / sets `errno` | `Result[T, StrError]` or a status struct (`strto_result`) | no global `errno` |
| C hidden state (`strtok`, `mbrtowc` with `NULL` state, `setlocale`) | explicit state value or explicit argument | thread-safety by construction |
| C undefined behaviour (overlap, unterminated, out-of-range `ctype` argument) | unrepresentable by types or a debug-profile `$panic`; `$release` never reads or writes out of bounds | |

## 2.4 Deliberate deviations from the sources (D1 to D8)

| Id | Deviation | Reason |
| :-: | :--- | :--- |
| D1 | no lone surrogates in `String`: `chr(0xD800)`, `'\ud800'.encode('utf-8', 'surrogatepass')`, `surrogateescape` decoding have no `String` result | `String` is valid UTF-8 (conventions 12.2); the `surrogateescape` need is covered by `bytes` APIs (R12-STR-05) |
| D2 | Python hash values are not reproduced | keyed SipHash-1-3 (3.9) |
| D3 | Python `format` attribute and index traversal beyond registered accessors | conventions 13.4 (R12-STR-08) |
| D4 | glibc accepts UTF-8 sequences above `U+10FFFF`; Vetra decoders reject them | RFC 3629 (verified glibc behaviour, 14) |
| D5 | locale-dependent C behaviour (`strcoll`, `isalpha` above ASCII, `strtod` decimal point, `towupper` tailoring) is never implicit | locale is an argument (18) |
| D6 | `strtoul("-1")` wrap-around is reported (`strto_status::negated`), not silent | verified C behaviour (16) |
| D7 | `strncpy` padding is kept as a named function (`str_copy_padded`) but `strcpy/strcat/sprintf/rawmemchr/strfry/memfrob` do not exist | bounds (11) |
| D8 | Annex K constraint handlers do not exist; violations are values | hidden global state (12) |

---

# 3. PYTHON `str` (`$std::strmethods::pystr`, `$std::strmethods::pyops`)

All functions are `COMPUTE`; ASCII fast paths use the SIMD kernels of the base library. Result strings are fresh `String`s (`O(n)` allocation, one allocation unless noted); `StringView` results are zero-copy and borrow the argument. Complexity is `O(n)` in the input unless a row says otherwise; searches are Two-Way `O(n + m)`.

## 3.1 Predicates

| Source | Vetra declaration | Semantics, edge cases and differences (verified results inline) |
| :--- | :--- | :--- |
| `isalnum` | `isalnum(StringView s) -> bool` | Non-empty and every scalar is `isalpha` or `isdecimal` or `isdigit` or `isnumeric`; `''` is `false`. `'²'`, `'½'`, `'٣'` are `true` |
| `isalpha` | `isalpha(StringView s) -> bool` | Non-empty, every scalar has general category `Lu Ll Lt Lm Lo` (doc; spot-checked below); `'一'` `true`, `'²'` `false`, `''` `false`, `'ⅷ'` `false` (`Nl`), U+0301 `false` (`Mn`), `'٣'` `false`; verified |
| `isascii` | `isascii(StringView s) -> bool` | Every byte `< 0x80`; **`''` is `true`** and `'\x7f'` is `true`; `O(n)` SIMD, `O(1)` metadata hint if the string carries an ASCII flag |
| `isdecimal` | `isdecimal(StringView s) -> bool` | Non-empty, every scalar is `Nd` (`'٣'` `true`; `'²'`, `'½'`, `'①'` `false`) |
| `isdigit` | `isdigit(StringView s) -> bool` | `Numeric_Type` Digit or Decimal: `'²'` `true`, `'①'` `true`, `'⑩'` `false`, `'½'` `false`, `'٣'` `true` |
| `isidentifier` | `isidentifier(StringView s) -> bool` | `XID_Start` or `_` first, then `XID_Continue`; **keywords are accepted** (`'class'` `true`); `''` `false`; `'a·'` `true`, `'·a'` `false`; `'℘'` and `'ⅷ'` `true`; Vetra's own identifier rule is ASCII-only (naming doc Section 2), so this is a *text* predicate, see 4.5 |
| `islower` | `islower(StringView s) -> bool` | At least one cased scalar and no uppercase/titlecase scalar: `'ß'` `true`, `'ª'` `true`, `'ᵃ'` `true`, `'ǅ'` `false`, `'A1'` `false`, `'a1'` `true`, `'1'` `false` |
| `isnumeric` | `isnumeric(StringView s) -> bool` | Non-empty, every scalar has `Numeric_Type` other than None: `'²'`, `'½'`, `'¼'`, `'Ⅷ'`, `'一'`, `'௰'`, `'㊈'` all `true` |
| `isspace` | `isspace(StringView s) -> bool` | Non-empty and every scalar is in `PY_WHITESPACE` (29 scalars, 4.4): includes `U+001C..U+001F`, `U+0085`, `U+00A0`, `U+1680`, `U+2000..U+200A`, `U+2028`, `U+2029`, `U+202F`, `U+205F`, `U+3000`; excludes `U+200B` |
| `istitle` | `istitle(StringView s) -> bool` | At least one cased scalar; every cased scalar after an uncased one is uppercase/titlecase and every cased scalar after a cased one is lowercase: `'Hello World'` `true`, `'Hello world'` `false`, `'A1b'` `false`, `"A'B"` `true`, `'1A'` `true`, `'ǅ'` `true`, `'ǆ'` `false`, `'AB'` `false` |
| `isupper` | `isupper(StringView s) -> bool` | At least one cased scalar and no lowercase/titlecase scalar: `'A1'` `true`, `'Σ'` `true`, `'ǅA'` `false`, `'ǅ'` `false` |
| `isprintable` | `isprintable(StringView s) -> bool` | `true` for `''`; `false` if any scalar is category `Cc Cf Cs Co Cn Zl Zp Zs` except U+0020: `'\t'`, `'\xa0'`, `'\u200b'`, `'\xad'`, `''`, `'͸'`, `'\u2028'` are `false`; `'\U0001F600'` is `true` |

```vetra
$use $std::strmethods::pystr::*;

# Python distinctions: '²' is a digit but not a decimal; '½' is only numeric; 'ǅ' is neither upper nor lower.
$test: "python_numeric_ladder" {
    $assert(isdecimal("\U{0663}") && isdigit("\U{0663}") && isnumeric("\U{0663}"));
    $assert(!isdecimal("\U{00B2}") && isdigit("\U{00B2}") && isnumeric("\U{00B2}"));
    $assert(!isdecimal("\U{00BD}") && !isdigit("\U{00BD}") && isnumeric("\U{00BD}"));
    $assert(!isupper("\U{01C5}") && !islower("\U{01C5}") && istitle("\U{01C5}"));
    $assert(isascii("") && !isalpha("") && isprintable(""));
}
```

## 3.2 Case methods

All case methods call one engine, `case_mapping::apply` (4.1). `lower/upper/capitalize/title/swapcase/casefold` are `case_mapping` instances with fixed `kind`; none reads the locale.

| Source | Vetra declaration | Semantics, edge cases and differences (verified results inline) |
| :--- | :--- | :--- |
| `capitalize` | `capitalize(StringView s) -> String` | First scalar to **titlecase** (not uppercase), the rest `lower` with full mappings: `'ǆ'`->`'ǅ'`, `'ßa'`->`'Ssa'`, `'ﬁsh'`->`'Fish'`, `'hELLO wORLD'`->`'Hello world'`, `''`->`''` |
| `casefold` | `casefold(StringView s) -> String` | Full `CaseFolding.txt` (C+F): `'ß'`->`'ss'`, `'ſ'`->`'s'`, `'ς'`->`'σ'`, `'ﬃ'`->`'ffi'`, `'İ'`->`'i̇'`, `'ǅ'`->`'ǆ'`; **not** locale dependent; result may be longer |
| `lower` | `lower(StringView s) -> String` | Full `SpecialCasing` lower with the Final_Sigma rule: `'ΑΣ'`->`'ας'`, `'ΑΣΑ'`->`'ασα'`, `'Σ'`->`'σ'`, `'Α.Σ'`->`'α.ς'` (case-ignorable `.` skipped), `'İ'`->`'i̇'` (2 scalars), `'ß'` unchanged |
| `swapcase` | `swapcase(StringView s) -> String` | Per scalar: upper->lower (full), lower->upper (full), titlecase and uncased unchanged: `'ß'`->`'SS'`, `'ǅ'`->`'ǅ'`, `'Straße'`->`'sTRASSE'`, `'ﬁ'`->`'FI'`; `swapcase(swapcase(s)) == s` is **not** an identity |
| `title` | `title(StringView s) -> String` | Each maximal run of cased letters starts uppercase-titlecase, rest lower; word boundary = any uncased scalar, **not** whitespace: `"they're bill's 3rd"`->`"They'Re Bill'S 3Rd"`, `'ǆungla'`->`'ǅungla'`, `'ß'`->`'Ss'`, `'ﬁsh'`->`'Fish'`, `'ab1cd'`->`'Ab1Cd'`; use `title_words` (4.3) for UAX 29 behaviour |
| `upper` | `upper(StringView s) -> String` | Full `SpecialCasing` upper: `'ß'`->`'SS'`, `'ﬃ'`->`'FFI'`, `'ŉ'`->`'ʼN'`, `'ǰ'`->`'J̌'`, `'ǆ'`->`'Ǆ'`, `'ı'`->`'I'`, `'ᾈ'`->`'ἈΙ'`; length may grow up to 3x |

```vetra
$use $std::strmethods::pystr::*;

$test: "python_special_casing" {
    $assert(upper("Stra\U{00DF}e") == "STRASSE");
    $assert(lower("\U{0391}\U{03A3}") == "\U{03B1}\U{03C2}");               # final sigma
    $assert(lower("\U{0391}\U{03A3}\U{0391}") == "\U{03B1}\U{03C3}\U{03B1}");   # medial sigma
    $assert(lower("\U{0130}") == "i\U{0307}");                             # dotted capital I: two scalars
    $assert(casefold("\U{00DF}") == "ss" && casefold("\U{03C2}") == "\U{03C3}");
    $assert(capitalize("\U{01C6}") == "\U{01C5}");                         # titlecase, not uppercase
    $assert(title("they're bill's") == "They'Re Bill'S");                  # apostrophe is an uncased boundary
}
```

## 3.3 Search methods

Bounds are `py_bounds` (2.2). All return **byte** offsets (2.1); a Python code-point offset is obtained with `char_range_to_bytes` before the call or `char_offset_of(s, byte_off)` after it.

| Source | Vetra declaration | Semantics, edge cases and differences (verified results inline) |
| :--- | :--- | :--- |
| `count` | `count(StringView s, StringView sub, py_bounds b <- py_bounds::all()) -> u64` | Non-overlapping, left to right: `'aaa'.count('aa')` = 1; empty `sub` counts `len+1` positions in the clamped range: `'abc'.count('')` = 4, `count('', 3)` = 1, `count('', 4)` = 0, `count('', 2, 1)` = 0; negative bounds add `len` |
| `endswith` | `endswith(StringView s, &[StringView] suffixes, py_bounds b <- py_bounds::all()) -> bool` | Any suffix matches inside the clamped range; empty suffix is `true` unless `start > len` (`'abc'.endswith('', 5)` `false`); empty suffix list is `false`; the single-string form is `ends_with` of the base library |
| `find` | `find(StringView s, StringView sub, py_bounds b <- py_bounds::all()) -> Option[u64]` | Python returns `-1`, Vetra returns `None`; empty `sub`: `find('', 3)` = 3, `find('', 4)` = none, `find('c', -1)` = 2; result is a **byte** offset on a scalar boundary |
| `index` | `index(StringView s, StringView sub, py_bounds b <- py_bounds::all()) -> Result[u64, StrError]` | As `find`; absent -> `Err(ERR_STR_012)` (Python `ValueError: substring not found`) |
| `rfind` | `rfind(StringView s, StringView sub, py_bounds b <- py_bounds::all()) -> Option[u64]` | Last match start inside the range: `rfind('')` = `len`, `rfind('', 4)` = none, `rfind('', 0, 0)` = 0, `rfind('', 2, 1)` = none, `rfind('', 1, -1)` = 2 |
| `rindex` | `rindex(StringView s, StringView sub, py_bounds b <- py_bounds::all()) -> Result[u64, StrError]` | As `rfind`; absent -> `Err(ERR_STR_012)` |
| `startswith` | `startswith(StringView s, &[StringView] prefixes, py_bounds b <- py_bounds::all()) -> bool` | `'abc'.startswith('', 3)` `true`, `('', 4)` `false`; `'abc'.startswith('bc', -2, 100)` `true`; `'abc'.startswith('abc', 0, 2)` `false`; empty tuple `false` |

```vetra
$use $std::strmethods::pystr::*;

$test: "python_empty_needle_edges" {
    $assert(count("abc", "", py_bounds::all()) == 4u64);
    $assert(count("abc", "", py_bounds { start: some(4i64), end: none }) == 0u64);
    $assert(find("abc", "", py_bounds { start: some(3i64), end: none }) == some(3u64));
    $assert(find("abc", "", py_bounds { start: some(4i64), end: none }).is_none());
    $assert(rfind("abc", "", py_bounds::all()) == some(3u64));
    $assert(index("abc", "x", py_bounds::all()).is_err());                  # ERR_STR_012
    $assert(startswith("abc", ["", "zz"], py_bounds::all()));
}
```

## 3.4 Split and join

`split_iter` is lazy and zero-copy; `.collect()` materialises a `Vec[StringView]`. Equivalent base names: `split`, `rsplit`, `split_once` (= `partition` returning `Option`), `split_whitespace` (ASCII-only in the base library; the Python whitespace set here is `PY_WHITESPACE`, 4.4).

| Source | Vetra declaration | Semantics, edge cases and differences (verified results inline) |
| :--- | :--- | :--- |
| `join` | `join(StringView sep, I parts) -> String` | `I: Iterator[StringView]`; one allocation (length pre-summed); `''.join([])` = `''`; **a string argument iterates scalars**: `','.join('abc')` = `'a,b,c'`; non-string items cannot occur (type error at compile time; Python `TypeError`) |
| `partition` | `partition(StringView s, StringView sep) -> partition_result` | `(head, sep, tail)` as views, zero copy; absent -> `(s, '', '')`; `''.partition('=')` = `('', '', '')`; `'abc'.partition('abc')` = `('', 'abc', '')`; empty `sep` -> `Err(ERR_STR_004)` via `try_partition` (Python `ValueError: empty separator`) |
| `rpartition` | `rpartition(StringView s, StringView sep) -> partition_result` | Splits at the **last** match; absent -> `('', '', s)` (note the asymmetry with `partition`); `'a=b=c'.rpartition('=')` = `('a=b', '=', 'c')` |
| `rsplit` | `rsplit(StringView s, Option[StringView] sep <- none, i64 maxsplit <- -1) -> split_iter` | Splits from the right; with `maxsplit` the result is in left-to-right order: `'a,b,c'.rsplit(',', 1)` = `['a,b', 'c']`; `'a  b  c '.rsplit(None, 1)` = `['a  b', 'c']`; `'aaa'.rsplit('aa')` = `['a', '']` (differs from `split`: `['', 'a']`) |
| `split` | `split(StringView s, Option[StringView] sep <- none, i64 maxsplit <- -1) -> split_iter` | `sep = none`: split on runs of `PY_WHITESPACE`, drop empty ends: `''.split()` = `[]`, `' a  b '.split()` = `['a','b']`, `' a b '.split(None, 1)` = `['a', 'b ']`; explicit `sep`: **empty fields kept**: `''.split(',')` = `['']`, `'a,b,,'.split(',')` = `['a','b','','']`, `'abc'.split('abc')` = `['','']`, `'aaa'.split('aa')` = `['','a']`; `maxsplit` 0 -> whole string, negative -> unlimited; empty `sep` -> `Err(ERR_STR_004)` (`try_split`) |
| `splitlines` | `splitlines(StringView s, bool keepends <- false) -> split_iter` | Boundaries (10 scalars): `\n \v \f \r \x1c \x1d \x1e \x85 \u2028 \u2029` and `\r\n` as one; **`\x1f` is not a boundary** although it is whitespace; no trailing empty line: `''` -> `[]`, `'\n'` -> `['']`, `'a\n'` -> `['a']`, `'a\n\r'` keepends -> `['a\n','\r']` |

```vetra
$use $std::strmethods::pystr::*;

$test: "python_split_families" {
    $assert(split("a,b,,", some(","), -1i64).collect().len() == 4u64);           # trailing empties kept with a separator
    $assert(split(" a  b ", none, -1i64).collect().len() == 2u64);               # runs collapse without one
    $assert(rsplit("aaa", some("aa"), -1i64).collect()[1] == "");                # 'aaa'.rsplit('aa') = ['a', '']
    $assert(splitlines("a\n\r", true).collect().len() == 2u64);
    $var: partition_result p <- partition("abc", "=");
    $assert(!p.found && p.head == "abc" && p.tail == "");
    $var: partition_result q <- rpartition("abc", "=");
    $assert(!q.found && q.head == "" && q.tail == "abc");                        # the asymmetry is Python's
    $assert(join(",", "abc".chars_as_views()) == "a,b,c");                       # a string iterates its scalars
}
```

## 3.5 Strip, pad and affix methods

The trimming methods return zero-copy views. The `chars` argument of the strip family is a **set of scalars** (a `char_set`, built once per call; ASCII-only sets use a 256-bit bitmap, others a sorted range table), never a prefix string.

| Source | Vetra declaration | Semantics, edge cases and differences (verified results inline) |
| :--- | :--- | :--- |
| `center` | `center(StringView s, u64 width, char32 fill <- ' ', width_unit unit <- width_unit::code_points) -> String` | Returns `s` unchanged if `width <= len`; left pad = `pad/2 + (pad & width & 1)`: `'ab'.center(5,'*')` = `'**ab*'`, `'abc'.center(6,'*')` = `'*abc**'`, `'a'.center(4,'*')` = `'*a**'`; fill is one scalar (Python `TypeError` for longer is a type error here) |
| `expandtabs` | `expandtabs(StringView s, i64 tabsize <- 8) -> String` | Column counts **scalars**, reset by `\n` and `\r` only (`\v`, `\f`, U+2028 do not reset); `tabsize <= 0` deletes tabs: `'a\tb'.expandtabs(0)` = `'ab'`; `'a\tb\tc'` -> `'a       b       c'`; wide/combining scalars count 1 (`'😀\tx'.expandtabs(4)` pads 3); display-column variant is `expand_tabs` of the base library |
| `ljust` | `ljust(StringView s, u64 width, char32 fill <- ' ', width_unit unit <- width_unit::code_points) -> String` | `'abc'.ljust(6,'*')` = `'abc***'`; no truncation when `width <= len` |
| `lstrip` | `lstrip(StringView s, Option[StringView] chars <- none) -> StringView` | Zero-copy view; `chars` is a **set** of scalars, not a prefix: `'abc'.lstrip('cba')` = `''`, `'abc'.lstrip('')` = `'abc'`; `none` strips `PY_WHITESPACE` |
| `removeprefix` | `removeprefix(StringView s, StringView prefix) -> StringView` | Zero-copy; only one occurrence: `'aa'.removeprefix('aa')` = `''`; empty prefix or longer prefix returns `s`; alias `strip_prefix` (Option form) of the base library |
| `removesuffix` | `removesuffix(StringView s, StringView suffix) -> StringView` | `'abc'.removesuffix('bc')` = `'a'`; empty suffix returns `s` |
| `rjust` | `rjust(StringView s, u64 width, char32 fill <- ' ', width_unit unit <- width_unit::code_points) -> String` | `'abc'.rjust(6,'*')` = `'***abc'` |
| `rstrip` | `rstrip(StringView s, Option[StringView] chars <- none) -> StringView` | Mirror of `lstrip`: `'xyx'.rstrip('x')` = `'xy'` |
| `strip` | `strip(StringView s, Option[StringView] chars <- none) -> StringView` | `'abcba'.strip('ab')` = `'c'`; `' a '.strip(None)` = `'a'`; strips `\x1f` and `U+0085` too (`PY_WHITESPACE`) but **not** `U+200B`/`NUL` |
| `zfill` | `zfill(StringView s, u64 width) -> String` | Pads with ASCII `'0'` **after one leading sign**: `'-42'.zfill(5)` = `'-0042'`, `'+42'` -> `'+0042'`, `'+'.zfill(3)` = `'+00'`, `''.zfill(3)` = `'000'`, `'--1'.zfill(5)` = `'-00-1'`, `'0x1'.zfill(6)` = `'0000x1'`, `'٣'.zfill(3)` = `'00٣'`, `' -4'.zfill(5)` = `'00 -4'`; width in scalars |

```vetra
$use $std::strmethods::pystr::*;

$test: "python_pad_and_strip" {
    $assert(center("ab", 5u64, '*', width_unit::code_points) == "**ab*");
    $assert(center("abc", 6u64, '*', width_unit::code_points) == "*abc**");
    $assert(zfill("--1", 5u64) == "-00-1" && zfill("+", 3u64) == "+00");
    $assert(expandtabs("a\tb", 4i64) == "a   b" && expandtabs("a\tb", 0i64) == "ab");
    $assert(strip("\x1f a \x1f", none) == "a");                                  # U+001F is Python whitespace
    $assert(lstrip("abc", some("cba")) == "");                                   # a set, not a prefix
    $assert(removeprefix("aa", "aa") == "");
}
```

## 3.6 Replace and translate

| Source | Vetra declaration | Semantics, edge cases and differences (verified results inline) |
| :--- | :--- | :--- |
| `maketrans` | `maketrans(StringView from_chars, StringView to_chars, StringView delete_chars <- "") -> translator` | Builds a `translator` (1:1 map by scalar position, third argument deletes); unequal lengths -> `Err(ERR_STR_004)` (`try_maketrans`); dict form: `translator::from_map(&[(char32, translate_to)])`; multi-scalar keys rejected |
| `replace` | `replace(StringView s, StringView old, StringView new, i64 count <- -1) -> String` | Empty `old` inserts `new` between every scalar and at both ends: `'abc'.replace('', '-')` = `'-a-b-c-'`, `count=2` -> `'-a-bc'`, `''.replace('', 'x')` = `'x'`; `count < 0` all, `0` none; non-overlapping left to right: `'aaa'.replace('aa','b')` = `'ba'`; empty `old` inserts at **scalar** boundaries (never inside a UTF-8 sequence) |
| `translate` | `translate(StringView s, &translator t) -> String` | Per scalar: mapped scalar(s), deletion, or unchanged; mapping may produce 0..n scalars: `'abcd'.translate({97:'AA', 98:None, 99:67})` = `'AACd'`; missing key unchanged; table is O(1) for scalars `< 256` (dense) and hashed above |

The dict forms of `str.maketrans` map onto `translator::from_map`; the three-argument form deletes. `translate` is `O(n)` with an `O(1)` dense lookup for scalars below 256 and `O(log k)` above; a table that maps only ASCII scalars to ASCII scalars takes the SIMD `vpshufb` path.

```vetra
$use $std::strmethods::pystr::*;

$test: "python_translate_and_replace" {
    $var: translator t <- translator::identity();
    t.insert('a', translate_to::text("AA"));
    t.insert('b', translate_to::delete);
    t.insert('c', translate_to::scalar('C'));
    $assert(translate("abcd", &t) == "AACd");
    $assert(replace("abc", "", "-", -1i64) == "-a-b-c-");
    $assert(replace("abc", "", "-", 2i64) == "-a-bc");
    $assert(replace("aaa", "aa", "b", -1i64) == "ba");
}
```

## 3.7 `format` and `format_map`

| Source | Vetra declaration | Semantics, edge cases and differences (verified results inline) |
| :--- | :--- | :--- |
| `format` | `format(StringView fmt, args) -> Result[String, StrError]` | Python mini-language is accepted by `pyformat` (3.7.1): positional/named/attribute/index fields, conversions `!r !s !a`, nested `{:{w}.{p}f}`; errors in the table of 3.7.1 |
| `format_map` | `format_map(StringView fmt, &M mapping) -> Result[String, StrError]` | `M: Mapping[StringView, format_arg]`; a missing key calls `M::missing(key)` when implemented (Python `__missing__`: `'{a} {b}'.format_map(D(a=1))` = `'1 <b>'`), otherwise `Err(ERR_STR_011)` (Python `KeyError`) |

### 3.7.1 Python format mini-language (`pyformat`) and its failures

`pyformat` accepts the Python grammar `{[field][!conv][:spec]}` with `{{`/`}}` escapes and nested replacement fields in the spec. It is a *dynamic-format-string* engine (its errors are runtime `Result`s, like `vformat` of the base library); the compile-time-checked forms are `format` / `f"..."` of the base library. The `spec` grammar `[[fill]align][sign][z][#][0][width][grouping][.precision][type]` is Python's and is implemented in the same code as the base library's brace specification; the table lists the verified outputs.

| Python expression | Result (verified) | Note |
| :--- | :--- | :--- |
| `'{} {}'.format(1,2)`, `'{1}{0}'`, `'{a}{b}'` | `1 2`, `ba`, `12` | automatic, manual and named fields |
| `'{0:>5}\|{0:<5}\|{0:^5}\|{0:*^7}'.format('ab')` | `   ab\|ab   \| ab  \|**ab***` | center puts the extra pad on the **right** here (differs from `str.center`) |
| `'{:08.3f}'`, `'{:,}'`, `'{:_}'` of `3.14159`, `1234567` | `0003.142`, `1,234,567`, `1_234_567` | grouping |
| `'{:#x} {:#o} {:#b}'.format(255,8,5)` | `0xff 0o10 0b101` | alternate form |
| `'{!r} {!s} {!a}'.format('é','é','é')` | `'é' é '\xe9'` | conversions |
| `'{:e}'`, `'{:%}'` of `12345.6789`, `0.25` | `1.234568e+04`, `25.000000%` | |
| `'{:=+6d}'.format(5)` | `+    5` | sign-aware padding |
| `'{:{w}.{p}f}'.format(3.14159, w=8, p=2)` | `    3.14` | nested fields |
| `'{:b}'.format(-5)`, `'{:x}'.format(-255)` | `-101`, `-ff` | no two's complement |
| `'{:.0f}'` of `0.5`, `1.5`, `2.5` | `0`, `2`, `2` | round-half-even on the exact binary value |
| `'{:z}'` | accepted on 3.11+ for floats (normalises `-0.0`) | not run |
| `'{}'.format()` | `IndexError: Replacement index 0 out of range` -> `ERR_STR_010` | argument count |
| `'{a}'.format()` | `KeyError: 'a'` -> `ERR_STR_011` | missing name |
| `'{'`, `'}'` | `ValueError: Single '{' encountered` -> `ERR_STR_006` | unbalanced |
| `'{:d}'.format('a')`, `'{:s}'.format(1)`, `'{:,d}'.format('1')` | `ValueError: Unknown format code` -> `ERR_STR_006` | type/spec mismatch |
| `'{0}{}'`, `'{} {0}'` | `ValueError: cannot switch from manual field specification to automatic field numbering` -> `ERR_STR_006` | numbering modes cannot mix |
| `'{!x}'` | `ValueError: Unknown conversion specifier x` -> `ERR_STR_006` | |
| `'{0.x}'.format(1)`, `'{[5]}'.format([1])`, `'{:{}}'.format(1)` | `AttributeError`, `IndexError`, `IndexError` -> `ERR_STR_011`, `ERR_STR_001`, `ERR_STR_010` | traversal failures |
| `'{a[x]}'.format_map({'a':{'x':5}})`, `'{a.real}'.format_map({'a':3})` | `5`, `3` | traversal works only through registered accessors (R12-STR-08) |

```vetra
$use $std::strmethods::pystr::*;

$test: "python_format_map_missing_hook" {
    $var: Result[String, StrError] ok <- format_map("{a}-{b}", &fill_dict(["a"], ["1"]));
    $assert(ok.is_err());                                                         # ERR_STR_011: no missing hook
    $var: Result[String, StrError] r <- pyformat("{:{w}.{p}f}|{!r}", [fmt_arg::f64(3.14159f64), fmt_arg::text("\U{00E9}")], [("w", fmt_arg::i64(8i64)), ("p", fmt_arg::i64(2i64))]);
    $assert(r == Ok("    3.14|'\U{00E9}'"));
}
```

`fill_dict` and `fmt_arg` are the type-erased argument constructors of the base library (`make_format_args`, `FormatArgs`); their exact spelling is **PENDING R12-STR-08** until the base library freezes its `FormatArgs` constructors.

## 3.8 `encode`

| Source | Vetra declaration | Semantics, edge cases and differences (verified results inline) |
| :--- | :--- | :--- |
| `encode` | `encode(StringView s, StringView charset <- "utf-8", codec_error_policy errors <- codec_error_policy::strict) -> Result[Vec[u8], StrError]` | Delegates to `$std::encoding::codec` (`encode_with_policy`); handlers beyond the five of `CodecErrorPolicy` (`xmlcharrefreplace` -> `&#233;`, `namereplace` -> `\N{...}`, `surrogatepass`) are PENDING R12-STR-05; `'é'.encode('ascii','replace')` = `b'?'`, `'ignore'` = `b''`, `'backslashreplace'` = `b'\xe9'`; strict failure -> `Err(ERR_STR_008)` |

## 3.9 Operators and built-ins (`pyops`)

| Source | Vetra declaration | Semantics, edge cases and differences (verified results inline) |
| :--- | :--- | :--- |
| `str.__add__ (`+`)` | `concat(StringView a, StringView b) -> String` | Existing `+` of the base library (2.2 `Append`); `'a' + 1` is a compile error (Python `TypeError: can only concatenate str`) |
| `str.__mul__ (`*`)` | `repeat(StringView s, i64 n) -> Result[String, StrError]` | `n <= 0` -> `''` (`'ab' * -1` = `''`); size overflow past `2^63 - 1` bytes -> `Err(ERR_STR_007)`; `'a' * 1.5` and `'a' * 'b'` are compile errors |
| `str.__mod__ (`%`)` | `pyformat_percent(StringView fmt, args) -> Result[String, StrError]` | printf-style with Python rules, see 3.9.1; this is **not** the C `printf` engine (`%r`, `%a`, mapping keys, `%s` of any value) |
| `str.__contains__ (`in`)` | `contains(StringView s, StringView sub) -> bool` | Existing `contains`; `'' in s` is `true` for every `s`, `'x' in ''` is `false`; `1 in 'abc'` is a compile error (Python `TypeError`) |
| `str.__getitem__ (index, slice)` | `py_index(StringView s, i64 i) -> Result[char32, StrError] / py_slice(StringView s, py_slice_spec sp) -> String` | Indices count **scalars** (`O(n)` unless the string is ASCII); negative adds `len`; out of range -> `Err(ERR_STR_001)`; slices clamp and never fail: `'abcdef'[-3:]` = `'def'`, `[::-1]` = `'fedcba'`, `[::2]` = `'ace'`, `[1:-1:2]` = `'bd'`, `[4:1:-1]` = `'edc'`, `[::-2]` = `'fdb'`, `[10:]` = `''`, `[-100:2]` = `'ab'`; step 0 -> `Err(ERR_STR_004)` (Python `ValueError: slice step cannot be zero`); the zero-copy byte form is `s[a..b]` (conventions 3.3) |
| `str.__lt__ / `==` / `<=>`` | `compare(StringView a, StringView b) -> Ordering` | Existing bytewise compare = scalar order (`'Z' < 'a'`, `'a' < 'B'` false, `'\U0001F600' < '￿'` false, `'' < '\U00010000'` true: UTF-16 order, as in Java/JavaScript, differs); `'é' == 'é'` is `false` (no normalisation, use `eq_normalized`); ordering a string against a number is a compile error |
| `str.__hash__` | `hash(StringView s, &mut H h) -> void` | Existing keyed SipHash-1-3 hasher of the base library; Python's per-process randomised hash values are **not** reproduced and must not be compared |
| `str.__len__ (`len`)` | `char_count(StringView s) -> u64` | Scalars, not bytes and not graphemes: `len('é')` = 2, `len('😀')` = 1, `len('👨‍👩‍👧')` = 5, flag pair = 2; Vetra `len` is the **byte** count, so the Python spelling is `char_count`; `grapheme_count` for user-perceived characters |
| `str.__iter__` | `chars(StringView s) -> Iterator[char32]` | Existing `chars`; `char_indices` yields byte offsets |
| `str() / `__str__`` | `to_string(&T v) -> String` | Existing `to_string`/`Display`; `str(1e16)` = `'1e+16'`, `str(-0.0)` = `'-0.0'`, `str(1.0)` = `'1.0'`, `str(10**20)` = `'100000000000000000000'`: Python float repr rules (`repr_float`, 3.9.2) differ from `to_chars_float` General (`-0`, no `.0`) |
| `repr() / `__repr__`` | `py_repr(StringView s) -> String` | Quote choice: single quotes unless the text has `'` and no `"`; `"a'b"` -> `"a'b"`, `a'b"c` -> `'a\'b"c'`; escapes `\\ \t \n \r`, other non-printable (`isprintable` false) as `\xNN` (`< 0x100`), `\uNNNN`, `\UNNNNNNNN`: `'\x00\x7f\x80\xa0\xad'` -> `'\x00\x7f\x80\xa0\xad'`, `'\u200b\u2028'` escaped, `'\U0001F600'` and `'\U0010ffff'`: emoji printed, `U+10FFFF` escaped (Cn); equals `escape_debug` of the base library except quote selection |
| `ascii()` | `py_ascii(StringView s) -> String` | `repr` then every non-ASCII scalar escaped: `'é\U0001F600'` -> `'\xe9\U0001f600'` (lower-case hex) |
| `ord()` | `ord(char32 c) -> u32` | A `char32` is already one scalar; the string form `ord_str(StringView s) -> Result[u32, StrError]` fails with `Err(ERR_STR_004)` unless exactly one scalar (Python `TypeError: ord() expected a character`): `ord('€')` = 8364 |
| `chr()` | `chr(u32 cp) -> Result[char32, StrError]` | `cp > 0x10FFFF` -> `Err(ERR_STR_004)` (Python `ValueError: chr() arg not in range(0x110000)`); **surrogates `0xD800..0xDFFF` also fail** (Python returns a lone-surrogate `str`, Vetra strings are always valid UTF-8, deviation D1 in 2.4) |

### 3.9.1 printf-style `%` (`pyformat_percent`)

Verified against CPython: `'%s %d %5.2f %x %o %e %c %r %a %%'` accepts a tuple; `'%(a)s-%(b)d' % {'a':1,'b':2}` accepts a mapping; flags `- + space # 0`, width and precision (`*` allowed), conversions `d i u o x X e E f F g G c r s a %`. Verified outputs: `'%x' % -255` = `-ff` (no two's complement), `'%#X' % 255` = `0XFF`, `'%#o' % 8` = `0o10` (Python prefix, not C `010`), `'%d' % 3.9` = `3`, `'%d' % True` = `1`, `'%s' % None` = `None`, `'%c' % 0x1F600` = the emoji, `'%.3s' % 'abcdef'` = `abc`, `'%5.1s|' % 'abc'` = `    a|`, `'%r' % "a'b"` = `"a'b"`, `'%g %G' % (1e10, 1e-10)` = `1e+10 1E-10`, `'%5s|%-5s|'` widths count scalars. Failures: `'%d' % 'a'` (type), `'%s %s' % (1,)` (`not enough arguments`), `'%s' % (1, 2)` (`not all arguments converted`), `'%z'` (`unsupported format character`), `'%(a)s' % (1,)` (`format requires a mapping`), `'%c' % -1` (`OverflowError`), `'%c' % 'ab'` (`requires an int or a unicode character`). Mapping: argument-count errors -> `ERR_STR_010`, type errors -> `ERR_STR_011`, bad conversion character -> `ERR_STR_006`, `%c` range -> `ERR_STR_004`. This engine is **not** the C `printf` engine of the base library 5.1.1 (`%r`, `%a`-as-ascii, mapping keys, `%s` of any value, `0o` prefix differ).

### 3.9.2 `repr_float` and the other `str()` shapes

`str(1.0)` = `1.0`, `str(1e16)` = `1e+16`, `repr(1e-5)` = `1e-05`, `str(-0.0)` = `-0.0`, `str(float('nan'))` = `nan`, `repr(0.1+0.2)` = `0.30000000000000004` (verified): shortest round-trip digits (the Ryu result of `to_chars_float`), then Python's layout: scientific when the decimal exponent is below `-4` or at least `16`, always a `.0` for integral values, two-digit minimum exponent. `repr_float(f64) -> String` is the Python layout over `to_chars_float` digits; `to_string(f64)` of the base library keeps the General layout (`-0`, `1`).

```vetra
$use $std::strmethods::pyops::*;

$test: "python_repr_and_slice" {
    $assert(py_repr("a'b\"c") == "'a\\'b\"c'");
    $assert(py_repr("\x00\x7f\U{00A0}") == "'\\x00\\x7f\\xa0'");
    $assert(py_ascii("\U{00E9}\U{1F600}") == "'\\xe9\\U0001f600'");
    $assert(py_slice("abcdef", py_slice_spec { start: none, stop: none, step: some(-2i64) }) == Ok("fdb"));
    $assert(py_slice("abcdef", py_slice_spec { start: none, stop: none, step: some(0i64) }).is_err());
    $assert(chr(0xD800u32).is_err() && chr(0x110000u32).is_err());
    $assert(repr_float(1e16f64) == "1e+16" && repr_float(-0.0f64) == "-0.0");
}
```

`py_slice_spec { start, stop, step: Option[i64] }` is the Python `slice` triple (`py_bounds` plus a step); `py_slice` clamps exactly like `slice.indices`.

---

# 4. UNICODE BEHAVIOUR

All Unicode data is the pinned version of `$std::unicode::VERSION`; the CPython host reports 16.0.0 and every result below was run on it. Data tables (`UnicodeData`, `SpecialCasing`, `CaseFolding`, `PropList`, `DerivedCoreProperties`, `GraphemeBreakProperty`) live in `$std::unicode` and are **not** baked into the core strings: `pystr` functions that need them are Stage 2 (Section 21).

## 4.1 Full case mapping (`case_mapping`)

| Rule | Behaviour | Verified examples (CPython 3.14.4) |
| :--- | :--- | :--- |
| full mappings (`SpecialCasing.txt`, unconditional) | a scalar may map to 1 to 3 scalars | `'ß'.upper()` = `SS`, `'ﬃ'.upper()` = `FFI`, `'ŉ'.upper()` = `ʼN`, `'ǰ'.upper()` = `J̌`, `'ᾈ'.upper()` = `ἈΙ`, `'ᾈ'.lower()` = `ᾀ`, `'ᾳ'.upper()` = `ΑΙ`, `'ᾳ'.title()` = `ᾼ` |
| `Final_Sigma` (conditional, context `Cased (Case_Ignorable)* _ not-followed-by (Case_Ignorable)* Cased`) | `Σ` lowers to `ς` at the end of a word, else `σ` | `'ΑΣ'` -> `ας`, `'ΑΣΑ'` -> `ασα`, `'Σ'` -> `σ` (no preceding cased letter), `'Α.Σ'` -> `α.ς` (`.` is case-ignorable), `'ΑΣ '` -> `ας `, `'ΑΣ.'` -> `ας.` |
| dotted capital I | locale independent: `'İ'.lower()` is `i` + `U+0307` (2 scalars) | `len('İ'.lower())` = 2; `'ı'.upper()` = `I`; `'i̇'.upper()` = `İ` is **not** produced: `'i̇'.upper()` = `İ` |
| titlecase scalars | `Lt` (`ǅ`) is titlecase; `lower` -> `ǆ`, `upper` -> `Ǆ`, `swapcase` unchanged | `'ǅ'.lower()` = `ǆ`, `'ǆ'.upper()` = `Ǆ`, `'ǅ'.swapcase()` = `ǅ`, `'ǆ'.title()` = `ǅ` |
| `swapcase` | not an involution | `'ß'.swapcase()` = `SS`, `'Straße'.swapcase()` = `sTRASSE` |
| `casefold` (`CaseFolding.txt` C+F) | more aggressive than `lower`, used for caseless matching | `'ß'` -> `ss`, `'ſ'` -> `s`, `'ς'` -> `σ`, `'ﬃ'` -> `ffi`, `'İ'` -> `i̇`, `'ǅ'` -> `ǆ`; `'ß'.lower()` stays `ß` |
| locale tailoring | Turkic `i`/`İ`/`ı`, Lithuanian dot retention, Azeri | **never implicit**: `case_mapping.tailoring = some(locale_tag)` (`$std::locale`, R12-STR-06); not run (no locale installed) |

`eq_ignore_case(a, b) == (casefold(a) == casefold(b))` (conventions 10.2). For identifiers and keys, `casefold` applied after NFKC (`normalize(nfkc, s)` then `casefold`) is the recommended match key (UAX #31 / UTS #39 `skeleton` goes further).

## 4.2 Classification: Python versus C `<wctype.h>` versus byte `<ctype.h>` (verified differences)

| Property | Python `str` rule | glibc 2.43 `C.UTF-8` `isw*` (verified) | byte `ctype` (C locale) |
| :--- | :--- | :--- | :--- |
| digits | `isdecimal` = `Nd`; `isdigit` = Digit or Decimal; `isnumeric` = any `Numeric_Type` | `iswdigit(U+0663)` = 0 (ISO C: `0-9` only), `iswalnum(U+0663)` = 1, `iswxdigit(U+FF21)` = 0 | `0-9` |
| upper / lower of titlecase `ǅ` | `isupper` and `islower` both `false`; `istitle` `true` | **`iswupper(U+01C5)` = 1 and `iswlower(U+01C5)` = 1** | n/a |
| space | 29 scalars incl. `U+001C..001F`, `U+0085`, `U+00A0` (4.4) | `iswspace(U+00A0)` = 0, `iswspace(U+0085)` = 0, `iswspace(U+2003)` = 1 | 6 bytes (`09..0D`, `20`) |
| printable | `isprintable` false for `Cf`/`Zs` (except space)/`Co`/`Cn`/`Zl`/`Zp` | `iswprint(U+200B)` = 1, `iswgraph(U+00A0)` = 1 | `0x20..0x7E` |
| alphabetic | `isalpha` = `L*` only (`'ⅷ'` `Nl` is not alpha; Python `isidentifier` accepts it) | `iswalpha(U+4E00)` = 1, `iswalpha(U+00E9)` = 1 | 52 ASCII letters |
| bytes `>= 0x80` | n/a | `isalpha(0xE9)` = 0 even in `C.UTF-8` (byte functions never classify UTF-8 bytes) | `false` |

The three families answer different questions and are **not** interchangeable; `pystr::is*` is the Python-exact one, `char32::is_*` (conventions 2.3) is the `Alphabetic`/`White_Space` property one, `cwctype::wc_is_*` reproduces the C one for ported code, `cctype::ascii_is_*` is the byte one.

## 4.3 `title()` versus word boundaries

`str.title` starts a new word at **every uncased scalar** (apostrophes, digits, hyphens): `"they're bill's 3rd"` -> `They'Re Bill'S 3Rd`, `'x-ray O'neil'` -> `X-Ray O'Neil`, `'ab1cd'` -> `Ab1Cd` (all verified). `istitle` uses the same rule (`"A'B"` is title-cased). UAX #29 word segmentation (`words`, conventions 10.4) keeps `they're` as one word; `title_words(s) -> String` (word-boundary titlecasing, `$std::unicode`) is the corrected form and is **not** the default of `pystr::title` (R12-STR-03).

## 4.4 Whitespace sets (verified by enumerating all 0x110000 scalars)

| Name | Members | Used by |
| :--- | :--- | :--- |
| `PY_WHITESPACE` (29) | `U+0009..000D`, `U+001C..001F`, `U+0020`, `U+0085`, `U+00A0`, `U+1680`, `U+2000..200A`, `U+2028`, `U+2029`, `U+202F`, `U+205F`, `U+3000` | `str.isspace`, `strip()`, `split()`, `lstrip/rstrip`; identical set for all three (verified) |
| `PY_LINE_BOUNDARIES` (10) | `U+000A`, `U+000B`, `U+000C`, `U+000D`, `U+001C`, `U+001D`, `U+001E`, `U+0085`, `U+2028`, `U+2029` (+ `\r\n`) | `splitlines` (note: `U+001F` is whitespace but **not** a boundary; `U+00A0`, `U+1680`, `U+2000..` are not boundaries) |
| `PY_BYTES_WHITESPACE` (6) | `20`, `09`, `0A`, `0B`, `0C`, `0D` | `bytes.isspace/strip/split`; bytes do **not** treat `1C..1F`, `85`, `A0` as space (verified) |
| `WHITESPACE` of `string` | `' \t\n\r\x0b\x0c'` | constant only |
| `White_Space` property (base `trim`) | 25 scalars (no `U+001C..001F`) | conventions 9.2 `trim` |
| not whitespace anywhere | `U+200B` zero width space, `U+FEFF`, NUL | `' \u200ba'.strip()` keeps `\u200ba` (verified) |

## 4.5 Identifiers (`XID_Start` / `XID_Continue`)

`str.isidentifier` is the *text* predicate: the string is non-empty, its first scalar is `XID_Start` or `_`, every other is `XID_Continue`, and **keywords are not excluded** (verified: `'class'` `true`, `'a·'` `true` because U+00B7 is `XID_Continue`, `'·a'` `false`, `'ⅷ'`, `'℘'` `true`, `''` `false`). Python additionally NFKC-normalises identifiers when parsing (doc), which `isidentifier` does not (the check runs on the given scalars). **Vetra source identifiers are ASCII only** (`naming-and-identifiers.md` 2.2, `E0816`); `isidentifier` is therefore for *data* (JSON keys, column names, foreign names), and `is_vetra_identifier(s)` (ASCII, `ident_start`/`ident_char` of the naming grammar, length 1..255) is the language rule. `is_xid_start(char32)`, `is_xid_continue(char32)` are exposed by `$std::unicode` (conventions 10.5).

## 4.6 `isdecimal` / `isdigit` / `isnumeric`

`isdecimal` (`Nd`, usable in `int()`), `isdigit` (`Numeric_Type = Digit` or `Decimal`: superscripts and circled digits), `isnumeric` (any `Numeric_Type`: fractions, Roman numerals, CJK numerals). Strict inclusion `isdecimal` < `isdigit` < `isnumeric` (verified: `'٣'` `T T T`, `'²'` `F T T`, `'①'` `F T T`, `'⑩'` `F F T`, `'½'` `F F T`, `'Ⅷ'` `F F T`, `'一'` `F F T` and alpha `T`, `'௰'` `F F T`, `'㊈'` `F F T`). `unicodedata.decimal/digit/numeric` (9) return the values; `parse[i64]` accepts only ASCII digits (the base library `parse` does not accept `'٣'`; `parse_unicode_decimal(StringView) -> Result[i64, StrError]` reproduces Python `int('٣')` = 3 via `decimal`).

## 4.7 Graphemes, width, normalisation

`len('é')` is 2 scalars, 1 grapheme; `len('👨‍👩‍👧')` is 5 scalars, 1 grapheme, width 2; a regional-indicator pair is 2 scalars, 1 grapheme (verified lengths 2, 1, 5, 2). No Python-parity method counts graphemes; use `grapheme_count`/`graphemes` (conventions 10.4). `==` is exact scalar equality: `'é' == 'é'` is `false` (verified); `normalize(nfc, ...)` first. Canonical ordering matters: `'ạ́'` and `'ạ́'` have the same NFC/NFD (`ạ́` / `ạ́`, verified).

## 4.8 Locale independence

Every function of `pystr`, `pybytes`, `pystring`, `pytextwrap`, `pyunicodedata`, `pyshlex`, `pyfnmatch` is locale free and deterministic across targets: `'I'.lower()` is `i` everywhere, `isalpha` never depends on `LC_CTYPE`, `float` text uses `.` always. Locale-sensitive behaviour exists only through an explicit `locale`/`collator` argument (`$std::locale`, R12-STR-06): `collate_cmp`, `sort_key`, tailored `case_mapping`. C functions that read the global locale (`strcoll`, `isalpha`, `strtod`, `printf`) have explicit-locale or locale-free forms only (Sections 11, 13, 16, 18).

---

# 5. PYTHON `bytes` AND `bytearray` (`$std::strmethods::pybytes`)

`bytes` = `&[u8]` (immutable view) / `Vec[u8]` (owned result), `bytearray` = `Vec[u8]`. Every `str` method that exists on `bytes` has ASCII semantics (letters `A-Z a-z`, digits `0-9`, whitespace `PY_BYTES_WHITESPACE`); `casefold`, `encode`, `format`, `format_map`, `isdecimal`, `isidentifier`, `isnumeric`, `isprintable` do not exist on `bytes` (verified by comparing `dir(str)` and `dir(bytes)`); `bytes` adds `decode`, `fromhex`, `hex`; `bytearray` adds `append clear copy extend insert pop remove reverse resize` (verified, 3.14).

## 5.1 `bytes` methods

| Source | Vetra declaration | Semantics, edge cases and differences (verified results inline) |
| :--- | :--- | :--- |
| `bytes.capitalize` | `capitalize(&[u8] b) -> Vec[u8]` | ASCII only: first byte upper, rest lower; bytes `>= 0x80` unchanged |
| `bytes.center` | `center(&[u8] b, u64 width, u8 fill <- 0x20) -> Vec[u8]` | Same padding rule as `str.center` (3.5), width in bytes |
| `bytes.count` | `count(&[u8] b, &[u8] sub, py_bounds r <- py_bounds::all()) -> u64` | As `str.count`; the needle may also be a single `u8` (`count_byte`): `b'abc'.count(b'')` = 4 |
| `bytes.decode` | `decode(&[u8] b, StringView charset <- "utf-8", codec_error_policy errors <- codec_error_policy::strict) -> Result[String, StrError]` | Delegates to `decode_with_policy`; invalid UTF-8 strict -> `Err(ERR_STR_008)` carrying `valid_up_to` (`Utf8Error`); `b'a\xffb'` with `replace` -> `'a�b'`, `ignore` -> `'ab'`, `backslashreplace` -> `'a\\xffb'`, `surrogateescape` maps `0xFF` to `U+DCFF` (lone surrogate, not representable: PENDING R12-STR-05) |
| `bytes.endswith` | `endswith(&[u8] b, &[&[u8]] suffixes, py_bounds r <- py_bounds::all()) -> bool` | As `str.endswith` |
| `bytes.expandtabs` | `expandtabs(&[u8] b, i64 tabsize <- 8) -> Vec[u8]` | Column in bytes, reset by `\n` and `\r` |
| `bytes.find` | `find(&[u8] b, &[u8] sub, py_bounds r <- py_bounds::all()) -> Option[u64]` | `b'abc'.find(98)` = 1 (a `u8` needle is accepted; `find_byte`); a `str` needle is a compile error (Python `TypeError`) |
| `bytes.hex` | `hex(&[u8] b, Option[hex_sep] sep <- none) -> String` | Lower-case; `hex_sep { sep: u8, bytes_per_sep: i32 }`: positive counts groups from the right: `b'\x01\x02\x03'.hex('-', 2)` = `'01-0203'`, negative from the left: `hex('-', -2)` = `'0102-03'`; `b'\x01\xff'.hex(':')` = `'01:ff'`; same engine as `$std::encoding::hex` |
| `bytes.index` | `index(&[u8] b, &[u8] sub, py_bounds r <- py_bounds::all()) -> Result[u64, StrError]` | Absent -> `Err(ERR_STR_012)` |
| `bytes.isalnum` | `isalnum(&[u8] b) -> bool` | ASCII letters and digits only; `b'\xe9'` is `false` |
| `bytes.isalpha` | `isalpha(&[u8] b) -> bool` | ASCII letters; non-empty; `b'\xe9'.isalpha()` `false` |
| `bytes.isascii` | `isascii(&[u8] b) -> bool` | All `< 0x80`; empty is `true` |
| `bytes.isdigit` | `isdigit(&[u8] b) -> bool` | `0-9` only; non-empty |
| `bytes.islower` | `islower(&[u8] b) -> bool` | At least one lower-case ASCII letter and no upper-case ASCII letter |
| `bytes.isspace` | `isspace(&[u8] b) -> bool` | Set `{0x20, 0x09..0x0D}` (`PY_BYTES_WHITESPACE`); **`0x1C..0x1F`, `0x85`, `0xA0` are not whitespace for bytes** (they are for `str`): `b' \t\x0b\x0c\r\n\x1c'.isspace()` is `false` |
| `bytes.istitle` | `istitle(&[u8] b) -> bool` | As `str.istitle` over ASCII letters |
| `bytes.isupper` | `isupper(&[u8] b) -> bool` | As `islower` mirrored |
| `bytes.join` | `join(&[u8] sep, I parts) -> Vec[u8]` | `I: Iterator[&[u8]]`; one allocation |
| `bytes.ljust` | `ljust(&[u8] b, u64 width, u8 fill <- 0x20) -> Vec[u8]` | As `str.ljust` in bytes |
| `bytes.lower` | `lower(&[u8] b) -> Vec[u8]` | ASCII only: `b'\xe9A'.lower()` = `b'\xe9a'` |
| `bytes.lstrip` | `lstrip(&[u8] b, Option[&[u8]] chars <- none) -> &[u8]` | `none` strips `PY_BYTES_WHITESPACE`; `chars` is a byte **set** |
| `bytes.maketrans` | `maketrans(&[u8] from_bytes, &[u8] to_bytes) -> [u8; 256]` | 256-entry table; unequal lengths -> `Err(ERR_STR_004)` (`try_maketrans`); table is `[u8; 256]`, the identity outside the mapping |
| `bytes.partition` | `partition(&[u8] b, &[u8] sep) -> bytes_partition` | `(head, sep, tail)` views; absent -> `(b, [], [])`; `b'a=b'.partition(b'=')` = `(a, =, b)` |
| `bytes.removeprefix` | `removeprefix(&[u8] b, &[u8] prefix) -> &[u8]` | View |
| `bytes.removesuffix` | `removesuffix(&[u8] b, &[u8] suffix) -> &[u8]` | View |
| `bytes.replace` | `replace(&[u8] b, &[u8] old, &[u8] new, i64 count <- -1) -> Vec[u8]` | As `str.replace` (empty `old` inserts between every byte and at both ends) |
| `bytes.rfind` | `rfind(&[u8] b, &[u8] sub, py_bounds r <- py_bounds::all()) -> Option[u64]` | As `str.rfind` |
| `bytes.rindex` | `rindex(&[u8] b, &[u8] sub, py_bounds r <- py_bounds::all()) -> Result[u64, StrError]` | Absent -> `Err(ERR_STR_012)` |
| `bytes.rjust` | `rjust(&[u8] b, u64 width, u8 fill <- 0x20) -> Vec[u8]` | As `str.rjust` |
| `bytes.rpartition` | `rpartition(&[u8] b, &[u8] sep) -> bytes_partition` | Absent -> `([], [], b)` |
| `bytes.rsplit` | `rsplit(&[u8] b, Option[&[u8]] sep <- none, i64 maxsplit <- -1) -> bytes_split_iter` | As `str.rsplit` (ASCII whitespace for `none`) |
| `bytes.rstrip` | `rstrip(&[u8] b, Option[&[u8]] chars <- none) -> &[u8]` | As `lstrip` mirrored |
| `bytes.split` | `split(&[u8] b, Option[&[u8]] sep <- none, i64 maxsplit <- -1) -> bytes_split_iter` | Empty `sep` -> `Err(ERR_STR_004)` (`try_split`); empty fields kept as in `str.split` |
| `bytes.splitlines` | `splitlines(&[u8] b, bool keepends <- false) -> bytes_split_iter` | **Only `\n`, `\r`, `\r\n`**: `b'a\x85b\x0bc\x1cd'.splitlines()` is one element; `str` uses ten boundaries |
| `bytes.startswith` | `startswith(&[u8] b, &[&[u8]] prefixes, py_bounds r <- py_bounds::all()) -> bool` | As `str.startswith` |
| `bytes.strip` | `strip(&[u8] b, Option[&[u8]] chars <- none) -> &[u8]` | View |
| `bytes.swapcase` | `swapcase(&[u8] b) -> Vec[u8]` | ASCII only: `b'Ab1'` -> `b'aB1'` |
| `bytes.title` | `title(&[u8] b) -> Vec[u8]` | ASCII only; boundary is any non-letter byte |
| `bytes.translate` | `translate(&[u8] b, Option[&[u8; 256]] table, &[u8] delete <- []) -> Vec[u8]` | `table = none` only deletes: `b'abc'.translate(None, b'b')` = `b'ac'`; a table of length other than 256 is a type error here (Python `ValueError: translation table must be 256 characters long`) |
| `bytes.upper` | `upper(&[u8] b) -> Vec[u8]` | ASCII only |
| `bytes.zfill` | `zfill(&[u8] b, u64 width) -> Vec[u8]` | `b'-42'.zfill(5)` = `b'-0042'`, sign rule as `str.zfill` |
| `bytes.fromhex` | `from_hex(StringView s) -> Result[Vec[u8], StrError]` | ASCII whitespace allowed **between** byte pairs only: `' 0a\t0b\n'` ok, `'de ad b'` -> odd digit count, `'d e'` -> non-hex at position 1, `'0g'`; errors -> `Err(ERR_STR_004)` with `FormatError`-style offset; case-insensitive |

```vetra
$use $std::strmethods::pybytes::*;

$test: "python_bytes_ascii_semantics" {
    $assert(upper([0xE9u8, 0x61u8]) == [0xE9u8, 0x41u8]);                    # b'\xe9a'.upper(): non-ASCII byte untouched
    $assert(!isspace([0x20u8, 0x1Cu8]));                                      # 0x1C is not bytes whitespace
    $assert(splitlines([0x61u8, 0x85u8, 0x62u8], false).collect().len() == 1u64);
    $assert(hex([1u8, 2u8, 3u8], some(hex_sep { sep: 0x2Du8, bytes_per_sep: 2i32 })) == "01-0203");
    $assert(from_hex("de ad BE ef") == Ok([0xDEu8, 0xADu8, 0xBEu8, 0xEFu8]));
    $assert(from_hex("de ad b").is_err() && from_hex("d e").is_err());
}
```

## 5.2 `bytearray` and byte formatting

| Source | Vetra declaration | Semantics, edge cases and differences (verified results inline) |
| :--- | :--- | :--- |
| `bytearray.append` | `append(&mut Vec[u8] v, u8 x) -> void` | Existing `push`; amortised `O(1)` |
| `bytearray.extend` | `extend(&mut Vec[u8] v, &[u8] more) -> void` | Existing `extend_from_slice` |
| `bytearray.insert` | `insert(&mut Vec[u8] v, i64 i, u8 x) -> void` | Index clamped like `list.insert` (Python semantics: negative adds `len`, clamp to `[0, len]`) |
| `bytearray.pop` | `pop(&mut Vec[u8] v, i64 i <- -1) -> Result[u8, StrError]` | Empty -> `Err(ERR_STR_001)` (Python `IndexError: pop from empty bytearray`) |
| `bytearray.remove` | `remove(&mut Vec[u8] v, u8 x) -> Result[$void, StrError]` | First occurrence; absent -> `Err(ERR_STR_012)` (Python `ValueError: value not found in bytearray`) |
| `bytearray.reverse` | `reverse(&mut Vec[u8] v) -> void` | In place |
| `bytearray.clear` | `clear(&mut Vec[u8] v) -> void` | Keeps capacity |
| `bytearray.copy` | `copy(&Vec[u8] v) -> Vec[u8]` | Existing `clone` |
| `bytearray.resize` | `resize(&mut Vec[u8] v, u64 n) -> void` | New bytes zero (Python 3.14) |
| `bytes % (printf)` | `bytes_percent(&[u8] fmt, args) -> Result[Vec[u8], StrError]` | `%d %s %b %x %c %a %r`: `b'%d %s %b %x' % (1, b'a', b'b', 255)` = `b'1 a b ff'`, `%c` takes an int or one byte, `%a`/`%r` insert the `ascii()` of a value; a `str` argument for `%s` is a compile error (Python `TypeError`) |
| `bytes(n) / bytes(iterable)` | `bytes_zeroed(u64 n) -> Vec[u8] / bytes_from_ints(&[i64] xs) -> Result[Vec[u8], StrError]` | `bytes(3)` = 3 zero bytes; a value outside `0..255` -> `Err(ERR_STR_004)` (Python `ValueError: bytes must be in range(0, 256)`) |

```vetra
$struct: hex_sep { $field: u8 sep; $field: i32 bytes_per_sep; }
$struct: bytes_partition { $field: &[u8] head; $field: &[u8] sep; $field: &[u8] tail; $field: bool found; }
$struct: bytes_split_iter { $field: &[u8] rest; $field: split_mode mode; $field: i64 remaining; $fn:"next"() -> Option[&[u8]]; $fn:"collect"() -> Vec[&[u8]]; }
```

Verified `bytearray` run: `append`, `extend`, `insert(0, 65)`, `pop()`, `remove(99)`, `reverse()`, slice assignment `ba[1:3] = b'XYZ'`, `del ba[0]`, `+=` produced `XYZaA!` from `abc` with the listed operations; `bytearray(b'abc')[0] = 300` and `bytearray().pop()` raise `ValueError` / `IndexError` (`ERR_STR_004`, `ERR_STR_001`).

---

# 6. PYTHON `string` MODULE (`$std::strmethods::pystring`)

| Source | Vetra declaration | Semantics, edge cases and differences (verified results inline) |
| :--- | :--- | :--- |
| `string.ascii_letters` | `ASCII_LETTERS: StringView` | `ASCII_LOWERCASE` + `ASCII_UPPERCASE` (52 bytes); constants are `$rodata` views, locale independent (Python 3 fixed them to ASCII) |
| `string.ascii_lowercase` | `ASCII_LOWERCASE: StringView` | `abcdefghijklmnopqrstuvwxyz` |
| `string.ascii_uppercase` | `ASCII_UPPERCASE: StringView` | `ABCDEFGHIJKLMNOPQRSTUVWXYZ` |
| `string.digits` | `DIGITS: StringView` | `0123456789` |
| `string.hexdigits` | `HEX_DIGITS: StringView` | `0123456789abcdefABCDEF` (22 bytes, digits then lower then upper) |
| `string.octdigits` | `OCT_DIGITS: StringView` | `01234567` |
| `string.punctuation` | `PUNCTUATION: StringView` | The 32 ASCII punctuation bytes `!"#$%&'()*+,-./:;<=>?@[\]^_`{\|}~` (equals C `ispunct` in the C locale: 32) |
| `string.whitespace` | `WHITESPACE: StringView` | `' \t\n\r\x0b\x0c'` (6 bytes, **not** `PY_WHITESPACE`) |
| `string.printable` | `PRINTABLE: StringView` | 100 bytes: `DIGITS + ASCII_LETTERS + PUNCTUATION + WHITESPACE` (C `isprint` in the C locale counts 95 because it excludes `\t\n\r\x0b\x0c`) |
| `string.capwords` | `capwords(StringView s, Option[StringView] sep <- none) -> String` | `split(sep)`, `capitalize` each word, `join(sep or ' ')`: runs of whitespace collapse and ends vanish: `'  hello   wORLD-x  '` -> `'Hello World-x'`, `capwords('a-b c_d', '-')` -> `'A-B c_d'`, `'ǆ ß'` -> `'ǅ Ss'` |
| `string.Template` | `template::new(StringView text) -> template` | `$name`, `${name}`, `$$`; delimiter `$`; identifier `[_a-z][_a-z0-9]*` ASCII, case-insensitive (`'$é'` is **not** a placeholder); `'$a.b'` substitutes `a` and keeps `.b`; compiled once (a segment list), `Send + Sync` |
| `Template.substitute` | `template.substitute(&M map) -> Result[String, StrError]` | Missing key -> `Err(ERR_STR_011)` (`KeyError`); invalid placeholder (`'$'`, `'$ x'`, `'${x'`, `'$1'`) -> `Err(ERR_STR_006)` with line/column in `FormatError`; keyword overrides come from `substitute_with(&M map, &M overrides)` (overrides win: `$a` with map `a=5` and override `a=6` -> `6`) |
| `Template.safe_substitute` | `template.safe_substitute(&M map) -> String` | Never fails: missing keys and invalid placeholders stay verbatim (`'${x'` stays, `'$1'` stays, `'$x $y'` with only `x` -> `'1 $y'`) |
| `Template.get_identifiers` | `template.get_identifiers() -> Vec[StringView]` | First-seen order, duplicates removed: `'$a ${b} $a $$ $c_d'` -> `[a, b, c_d]` |
| `Template.is_valid` | `template.is_valid() -> bool` | `'$ a'` is `false`, `'$$'` `true` |
| `string.Formatter` | `string_formatter` | Trait object with overridable `get_value`, `get_field`, `format_field`, `convert_field`, `check_unused_args`; `parse` yields `(literal, field_name, format_spec, conversion)`: `'a{0!r:>{w}}b{{c}}{}'` -> `('a','0','>{w}','r')`, `('b{',none,none,none)`, `('c}',none,none,none)`, `('', '', '', none)` (the trailing auto-numbered field has `field_name = ''`) |

```vetra
$use $std::strmethods::pystring::*;

$test: "python_string_module" {
    $assert(ASCII_LETTERS.len() == 52u64 && PRINTABLE.len() == 100u64 && PUNCTUATION.len() == 32u64);
    $assert(capwords("  hello   wORLD-x  ", none) == "Hello World-x");
    $var: template t <- template::new("$who says ${what}, costs $$5, $who.");
    $assert(t.get_identifiers() == ["who", "what"]);
    $assert(t.substitute(&fill_dict(["who", "what"], ["Ann", "hi"])) == Ok("Ann says hi, costs $5, Ann."));
    $assert(template::new("$x $y").safe_substitute(&fill_dict(["x"], ["1"])) == "1 $y");
    $assert(template::new("$").substitute(&fill_dict([], [])).is_err());           # ERR_STR_006
}
```

`template` is an immutable compiled segment list (`literal | placeholder(name) | escaped_dollar`); `string_formatter` is a trait object whose default methods give the behaviour of the table; subclass-style overrides are `$impl` of the trait. `template` can change `delimiter` and `idpattern` through `template_dialect { delimiter: char32, id_start: char_set, id_continue: char_set, braced: bool }` (the Python class attributes); the default is the verified `$`, `[_a-z][_a-z0-9]*` ASCII, case-insensitive, and an identifier such as `$é` is **not** a placeholder (verified: it stays verbatim).

---

# 7. PYTHON `textwrap` (`$std::strmethods::pytextwrap`)

| Source | Vetra declaration | Semantics, edge cases and differences (verified results inline) |
| :--- | :--- | :--- |
| `textwrap.wrap` | `wrap(StringView text, u64 width <- 70) -> Result[Vec[String], StrError]` | Options in `text_wrapper`; `width <= 0` -> `Err(ERR_STR_004)`; `''` and whitespace-only -> `[]`; tabs expand to 8 columns first, then each whitespace char becomes one space (`'a\tb'` -> `'a       b'`); a word longer than `width` is hard-broken (`break_long_words`), hyphenated words break after `-` (`break_on_hyphens`) |
| `textwrap.fill` | `fill(StringView text, u64 width <- 70) -> Result[String, StrError]` | `wrap` joined with `\n`: `fill('a b c d', 3)` = `'a b\nc d'` |
| `textwrap.shorten` | `shorten(StringView text, u64 width, StringView placeholder <- " [...]") -> Result[String, StrError]` | Collapses whitespace then keeps whole words that fit with the placeholder: `shorten('Hello  world!', 12)` = `'Hello world!'`, `(…, 11)` = `'Hello [...]'`, `shorten('abcdefghijkl', 8)` = `'[...]'`, `shorten('Hello world', 8, '...')` = `'Hello...'` (11 -> `'Hello world'`); width below the placeholder's trimmed length is an **error even when the text fits** (`shorten('a b', 3)` fails) |
| `textwrap.dedent` | `dedent(StringView text) -> String` | Removes the longest common leading whitespace (byte-exact: a tab and spaces do not match: `'\ta\n  b'` unchanged); whitespace-only lines are normalised to `''`; `'  a\n \tb'` -> `' a\n\tb'`; CRLF preserved |
| `textwrap.indent` | `indent(StringView text, StringView prefix, Option[Fn(StringView) -> bool] pred <- none) -> String` | Prefix added to lines that are not whitespace-only (default) or that satisfy `pred`; line endings kept (`'a\r\nb'` -> `'>a\r\n>b'`); `''` -> `''` |
| `textwrap.TextWrapper` | `text_wrapper` | See 7.1: all options, `wrap`, `fill`, reusable, `Send + Sync` when immutable |

## 7.1 `text_wrapper`

```vetra
$struct: text_wrapper {
    $field: u64 width;                                   # default 70, must be > 0
    $field: StringView initial_indent;                   # default ""
    $field: StringView subsequent_indent;                # default ""
    $field: bool expand_tabs;                            # default true (tab stops of 8)
    $field: bool replace_whitespace;                     # default true (each whitespace scalar becomes one space)
    $field: bool fix_sentence_endings;                   # default false (two spaces after '.', '!' or '?' followed by space)
    $field: bool break_long_words;                       # default true
    $field: bool break_on_hyphens;                       # default true
    $field: bool drop_whitespace;                        # default true
    $field: Option[u64] max_lines;                       # default none
    $field: width_unit unit;                             # default code_points
    $field: StringView placeholder;                      # default " [...]"
    $fn:"new"(u64 width) -> Result[text_wrapper, StrError];          # ERR_STR_004 when width == 0
    $fn:"wrap"(StringView text) -> Result[Vec[String], StrError];    # ERR_STR_004 when the placeholder cannot fit
    $fn:"fill"(StringView text) -> Result[String, StrError];
}
```

Verified behaviours (CPython): `wrap('', 10)` and `wrap('   ', 10)` are `[]`; `wrap('a\tb\nc', 10)` = `['a       b', 'c']` (tab expanded to column 8, newline replaced by a space then wrapped); a word longer than `width` is split when `break_long_words` (`'abcdef'`, 3 -> `['abc', 'def']`), kept whole otherwise; hyphenated words break after `-` (`'Pneumonoultramicroscopicsilicovolcanoconiosis-is-long.'` splits at the hyphens when `break_long_words` is false: `'Pneumonoultramicroscopicsilicovolcanoconiosis-'`, `'is-long.'`); `initial_indent='> '` with `subsequent_indent='  '` counts the indent in the width; `max_lines=2` with text that fits exactly adds no placeholder, with `placeholder='~'` truncates and appends it; a placeholder wider than the width -> `ValueError: placeholder too large for max width` -> `ERR_STR_004`; `width` 0 or -1 -> `ValueError: invalid width` -> `ERR_STR_004`. `fix_sentence_endings` inserts a second space after a sentence end followed by a single space (`'a  b.  c d. e'` -> `'a  b.  c d.  e'`, verified); existing runs of spaces are preserved, not collapsed. Width counts **scalars** (Python), with `width_unit` selectable through the `unit` field (default `code_points`; `display_columns` gives terminal wrapping with East Asian wide characters counted as 2).

```vetra
$use $std::strmethods::pytextwrap::*;

$test: "python_textwrap_core" {
    $var: Result[Vec[String], StrError] w <- wrap("The quick brown fox jumps over the lazy dog.", 20u64);
    $assert(w == Ok(["The quick brown fox", "jumps over the lazy", "dog."]));
    $assert(dedent("  a\n    b\n  c") == "a\n  b\nc");
    $assert(dedent("\ta\n  b") == "\ta\n  b");                                   # tab and spaces never match
    $assert(indent("a\n\nb\n  \nc", "> ", none) == "> a\n\n> b\n  \n> c");
    $assert(shorten("Hello  world!", 11u64, " [...]") == Ok("Hello [...]"));
    $assert(shorten("a b", 3u64, " [...]").is_err());                            # error even though the text fits
}
```

---

# 8. PYTHON `difflib` (STRING-RELATED PART, `$std::strmethods::pydifflib`)

Only the sequence-comparison core that operates on strings and lines is specified; `HtmlDiff`, `context_diff`, `diff_bytes`, `Differ` customisation beyond `compare`/`restore`, and `IS_LINE_JUNK` variants are out of scope and are not provided here. `sequence_matcher[t]` is generic over any `t: Eq + Hash` (characters, bytes, lines).

| Source | Vetra declaration | Semantics, edge cases and differences (verified results inline) |
| :--- | :--- | :--- |
| `difflib.SequenceMatcher` | `sequence_matcher[t]` | Gestalt pattern matching over `&[t]` (chars, bytes or lines); `ratio() = 2*M/T`, `quick_ratio`, `real_quick_ratio` upper bounds; `get_matching_blocks`, `get_opcodes`, `get_grouped_opcodes`; autojunk popularity heuristic for sequences >= 200 |
| `SequenceMatcher.ratio` | `sequence_matcher.ratio() -> f64` | `'abcd'` vs `'bcde'` = 0.75, `''` vs `''` = 1.0, `'a'` vs `''` = 0.0, `'abc'` vs `'abc'` = 1.0, `'private'` vs `'pirate'` = 0.857142857..., `'a b'` vs `'a  b'` = 0.769230769...; deterministic IEEE `f64` |
| `SequenceMatcher.get_opcodes` | `sequence_matcher.get_opcodes() -> Vec[opcode]` | `'abcd'` -> `'bcde'`: `delete[0:1]`, `equal[1:4]->[0:3]`, `insert[3:4]`; matching blocks end with the sentinel `Match(4,4,0)` |
| `difflib.get_close_matches` | `get_close_matches(StringView word, &[StringView] possibilities, u64 n <- 3, f64 cutoff <- 0.6) -> Result[Vec[StringView], StrError]` | Best `n` by ratio descending; `n == 0` -> `Err(ERR_STR_004)`; `cutoff` outside `[0,1]` -> `Err(ERR_STR_004)`; `('appel', [ape, apple, peach, puppy])` -> `[apple, ape]`; cutoff 0.9 -> `[]` |
| `difflib.ndiff` | `ndiff(&[StringView] a, &[StringView] b) -> Iterator[String]` | Lines prefixed `- `, `+ `, `  `, `? ` (intraline hints): `['one','two','three']` vs `['ore','tree','emu']` yields `- one`, `?  ^`, `+ ore`, `?  ^`, ... |
| `difflib.unified_diff` | `unified_diff(&[StringView] a, &[StringView] b, StringView from_file, StringView to_file, u64 context <- 3) -> Iterator[String]` | `--- x`, `+++ y`, `@@ -1,2 +1,2 @@`, ` a`, `-b`, `+c` |
| `difflib.Differ / restore` | `differ::compare / restore(&[String] delta, u8 which) -> Vec[String]` | `restore(ndiff(a,b), 2)` returns `b` |
| `difflib.IS_CHARACTER_JUNK` | `is_character_junk(char32 c) -> bool` | `' '` and `'\t'` |

```vetra
$struct: matching_block { $field: u64 a; $field: u64 b; $field: u64 size; }
$enum: opcode_tag : u8 { equal = 0, replace = 1, delete = 2, insert = 3 }
$struct: opcode { $field: opcode_tag tag; $field: u64 a_start; $field: u64 a_end; $field: u64 b_start; $field: u64 b_end; }
$struct: sequence_matcher[t] {
    $fn:"new"(&[t] a, &[t] b, bool autojunk <- true) -> sequence_matcher[t];
    $fn:"ratio"() -> f64;                      # 2.0 * matches / total; 1.0 for two empty sequences
    $fn:"quick_ratio"() -> f64;                # upper bound by multiset intersection
    $fn:"real_quick_ratio"() -> f64;           # upper bound by lengths
    $fn:"get_matching_blocks"() -> Vec[matching_block];       # ends with the (len_a, len_b, 0) sentinel
    $fn:"get_opcodes"() -> Vec[opcode];
    $fn:"get_grouped_opcodes"(u64 n <- 3) -> Vec[Vec[opcode]];
}
```

Verified: `ratio('abcd','bcde')` = 0.75, `quick_ratio` 0.75, `real_quick_ratio` 1.0; matching blocks `[(1,0,3), (4,4,0)]`; `ratio('','')` = 1.0, `ratio('a','')` = 0.0; `ratio('private','pirate')` = 0.8571428571428571; with an `isjunk` predicate that ignores spaces `ratio('a b','a  b')` is 0.8571428571428571 versus 0.7692307692307693 without it; `get_close_matches('wheel', ['wheeled','whee','wh'], cutoff=0.0)` = `['whee', 'wheeled', 'wh']`; `ndiff` and `unified_diff` outputs as in the table; `restore(ndiff(a, b), 2) == b`. The longest-matching-block search is the Ratcliff/Obershelp variant of CPython (leftmost longest, junk handling and popularity pruning for `len >= 200` (doc)), so ratios are bit-identical (IEEE `f64` division of integers).

```vetra
$use $std::strmethods::pydifflib::*;

$test: "python_difflib_basics" {
    $var: sequence_matcher[char32] sm <- sequence_matcher::new("abcd".chars().collect(), "bcde".chars().collect(), true);
    $assert(sm.ratio() == 0.75f64);
    $assert(get_close_matches("appel", ["ape", "apple", "peach", "puppy"], 3u64, 0.6f64) == Ok(["apple", "ape"]));
    $assert(get_close_matches("appel", ["ape", "apple"], 0u64, 0.6f64).is_err());      # n must be > 0
}
```

---

# 9. PYTHON `unicodedata` (`$std::strmethods::pyunicodedata`)

| Source | Vetra declaration | Semantics, edge cases and differences (verified results inline) |
| :--- | :--- | :--- |
| `unicodedata.normalize` | `normalize(normalization_form f, StringView s) -> String` | Delegates to existing `nfc/nfd/nfkc/nfkd` (conventions 10.1); verified: `'é'` NFC -> `'é'`, `'Å'` NFC -> `'Å'` (U+00C5), `'Ω'` NFC -> `'Ω'` (U+03A9), `'ﬁ'` NFKC -> `'fi'`, `'²'` NFKD -> `'2'`, `'㌀'` NFKC -> `'アパート'`, `'ẛ̣'` NFC `'ẛ̣'` NFD `'ẛ̣'` NFKC `'ṩ'`, Hangul `'한'` NFD -> 3 jamo and back, `'ạ́'` NFC -> `'ạ́'` (reordered by canonical combining class: dot below 220 before acute 230) |
| `unicodedata.is_normalized` | `is_normalized(normalization_form f, StringView s) -> bool` | Quick-check then verify; `'Å'` is not NFC |
| `unicodedata.category` | `category(char32 c) -> unicode_category` | Two-letter general category: `'A'` Lu, `'ǅ'` Lt, `'1'` Nd, `'²'` No, `' '` Zs, `'\n'` Cc, U+0301 Mn, U+200D Cf, `'€'` Sc, U+E000 Co, U+0378 Cn (unassigned), `'😀'` So, `'ⅷ'` Nl, U+2028 Zl, `'-'` Pd, `'_'` Pc, `'('` Ps; **a string of length 2 is a type error** (Python `TypeError`) |
| `unicodedata.name` | `name(char32 c) -> Option[StringView]` | `'A'` -> `LATIN CAPITAL LETTER A`, `'😀'` -> `GRINNING FACE`, `'한'` -> `HANGUL SYLLABLE HAN`; controls and unassigned -> `none` (Python: `ValueError` unless default given); table pooled in `$rodata` |
| `unicodedata.lookup` | `lookup(StringView name) -> Result[char32, StrError]` | Case-insensitive name or alias; unknown -> `Err(ERR_STR_012)` (Python `KeyError: undefined character name`) |
| `unicodedata.east_asian_width` | `east_asian_width(char32 c) -> east_asian_width_class` | `'A'` Na, `'😀'` W, `'€'` A, `'ǅ'` N, `'a'` Na; classes F H W Na A N |
| `unicodedata.combining` | `combining(char32 c) -> u8` | Canonical combining class: U+0301 = 230, ASCII = 0 |
| `unicodedata.bidirectional` | `bidirectional(char32 c) -> bidi_class` | `'A'` L, `'1'` EN, `' '` WS, `'\n'` B, U+0301 NSM, U+200D BN, `'١'` AN, U+202E RLO, `'-'` ES, `'('` ON, `'€'` ET |
| `unicodedata.mirrored` | `mirrored(char32 c) -> bool` | `'('` `true`, `'A'` `false` |
| `unicodedata.decomposition` | `decomposition(char32 c) -> StringView` | Raw `UnicodeData` field: `'ǅ'` -> `<compat> 0044 017E`, `'²'` -> `<super> 0032`, `'½'` -> `<fraction> 0031 2044 0032`, none -> `''` |
| `unicodedata.numeric` | `numeric(char32 c) -> Option[f64]` | `'½'` 0.5, `'Ⅷ'` 8.0, `'²'` 2.0; absent -> `none` (Python `ValueError: not a numeric character` without default) |
| `unicodedata.digit` | `digit(char32 c) -> Option[u8]` | `'²'` 2 (Digit), `'½'` none |
| `unicodedata.decimal` | `decimal(char32 c) -> Option[u8]` | `'٣'` 3, `'²'` none (Digit is not Decimal) |
| `unicodedata.unidata_version` | `UNICODE_VERSION: StringView` | This host's CPython reports `16.0.0`; Vetra reports the pinned `$std::unicode::VERSION`; `ucd_3_2_0` (IDNA) is a separate frozen table: PENDING R12-STR-09 |

```vetra
$enum: normalization_form : u8 { nfc = 0, nfd = 1, nfkc = 2, nfkd = 3 }

# General_Category (30 values). Variant spellings are snake_case by the R11-NAME-03 default; the two-letter Unicode abbreviation is the variant name.
$enum: unicode_category : u8 {
    lu, ll, lt, lm, lo, mn, mc, me, nd, nl, no, pc, pd, ps, pe, pi, pf, po, sm, sc, sk, so, zs, zl, zp, cc, cf, cs, co, cn
}
$enum: east_asian_width_class : u8 { f, h, w, na, a, n }
$enum: bidi_class : u8 { l, r, al, en, es, et, an, cs, nsm, bn, b, s, ws, on, lre, lro, rle, rlo, pdf, lri, rli, fsi, pdi }
```

A few `unicodedata.east_asian_width` classes matter for width: `f` (fullwidth) and `w` (wide) occupy 2 columns, `a` (ambiguous, e.g. `'€'`, U+0301) 1 or 2 by context, the rest 1 (conventions 10.4 `display_width`). `category` of an unassigned scalar is `cn`; `name` of it is `none`. `normalize` and `is_normalized` take a `normalization_form`, not a string: the Python `ValueError: invalid normalization form` is unrepresentable (verified: `normalize('NFX', ...)` raises).

```vetra
$use $std::strmethods::pyunicodedata::*;

$test: "python_unicodedata_core" {
    $assert(normalize(normalization_form::nfc, "e\U{0301}") == "\U{00E9}");
    $assert(normalize(normalization_form::nfc, "\U{212B}") == "\U{00C5}");
    $assert(normalize(normalization_form::nfkd, "\U{00B2}") == "2");
    $assert(normalize(normalization_form::nfc, "a\U{0301}\U{0323}") == normalize(normalization_form::nfc, "a\U{0323}\U{0301}"));
    $assert(category('\U{01C5}') == unicode_category::lt && category('\U{0378}') == unicode_category::cn);
    $assert(name('\U{1F600}') == some("GRINNING FACE") && name('\n').is_none());
    $assert(combining('\U{0301}') == 230u8 && mirrored('('));
    $assert(numeric('\U{00BD}') == some(0.5f64) && decimal('\U{00B2}').is_none() && digit('\U{00B2}') == some(2u8));
}
```

---

# 10. PYTHON `shlex`, `fnmatch` AND RE-FREE TEXT HELPERS

| Source | Vetra declaration | Semantics, edge cases and differences (verified results inline) |
| :--- | :--- | :--- |
| `shlex.split` | `shell_split(StringView s, bool comments <- false, bool posix <- true) -> Result[Vec[String], StrError]` | POSIX mode: whitespace separates words; `'...'` literal (no escapes); `"..."` honours `\"` and `\\` only (`'"a\nb"'` keeps the backslash); outside quotes `\` escapes the next char (`'a\<LF>b'` -> `'a<LF>b'`); adjacent quotes join (`a"b c"d` -> `ab cd`); errors `No closing quotation` and `No escaped character` -> `Err(ERR_STR_004)` with the byte offset; `''` -> `[]`; **`#` starts a comment only with `comments = true`** (`'a#b c # comment'` -> `[a#b, c, #, comment]` by default); non-POSIX mode keeps quotes in tokens |
| `shlex.quote` | `shell_quote(StringView s) -> String` | Unquoted only if non-empty and all bytes match `[A-Za-z0-9_@%+=:,./-]` (ASCII): `'abc'` as is, `''` -> `''`, `'a b'` -> `'a b'` in single quotes, `"it's"` -> `'it'"'"'s'`, `'é'`, `'a~'`, `'a$b'`, `'\n'` all quoted |
| `shlex.join` | `shell_join(&[StringView] words) -> String` | `' '.join(shell_quote(w))`: `['a','b c',"d'e",'']` -> `a 'b c' 'd'"'"'e' ''` |
| `shlex.shlex` | `shell_lexer` | Streaming tokenizer with `whitespace_split`, `punctuation_chars` (`'a=1 b;c'` -> `a=1 b ; c`, `'a\|b>>c'` -> `a \| b >> c`), see 10.1 |
| `fnmatch.fnmatchcase` | `glob_match_case(StringView pat, StringView name) -> bool` | Python dialect: `*` any run **including `/` and a leading `.`**, `?` one scalar, `[seq]`, `[!seq]`; **`[^a]` is not negation** (matches `^` only); `[]]` matches `]`; no POSIX classes (`[[:alpha:]]` does not match `a`), no escape (`\*` is a literal backslash then `*`); unterminated `[` is a literal; `*` and `?` match `\n`; `'*.TXT'` vs `'a.txt'` `false` |
| `fnmatch.fnmatch` | `glob_match(StringView pat, StringView name, glob_case_mode m <- glob_case_mode::platform) -> bool` | POSIX: case-sensitive (`'A.PY'` vs `'*.py'` `false`); Windows folds case and treats `/` as `\` |
| `fnmatch.filter` | `glob_filter(StringView pat, I names) -> Vec[StringView]` | Compile once, test each; `['a.py','b.txt','C.PY']` with `*.py` -> `[a.py]` |
| `fnmatch.translate` | `glob_to_regex(StringView pat) -> String` | Emits a `$std::regex` pattern (Python 3.14 form `(?s:.*\.py)\z`, `[!]]` -> `[^]]`, `[a&&b]` escaped); `'[z-a]'` -> never-match `(?!)`; Vetra spells end-of-text as the regex library's absolute end anchor |

## 10.1 `shell_lexer` (the streaming `shlex.shlex`)

`shell_split` is the POSIX-mode one-shot form of `shell_lexer`; the lexer is the state machine of Section 20 (`shell_lex_fsm`). Verified inputs and results (CPython 3.14.4, POSIX mode, `comments` false): `a b "c d" 'e f' g\ h` -> `a`, `b`, `c d`, `e f`, `g h`; `a"b c"d` -> `ab cd`; `"a\"b" 'a\'b'` -> **error** (`No closing quotation`: inside single quotes `\` is literal, so the second word ends at `\` and the next `'` opens an unclosed quote); `x\` -> `No escaped character`; `"a\nb"` and `'a\nb'` keep the two characters `\n`; `a\<LF>b` -> `a<LF>b` (the backslash-newline is **not** a line continuation outside quotes); `é "ü ü"` -> `é`, `ü ü`; `$x ${y}` are ordinary words (no expansion); `a;b && c|d` -> `a;b`, `&&`, `c|d` (no operator splitting unless `punctuation_chars`); with `punctuation_chars`: `a=1 b;c` -> `a=1`, `b`, `;`, `c` and `a|b>>c` -> `a`, `|`, `b`, `>>`, `c`. Non-POSIX mode keeps the quotes inside tokens (`"c d"` stays quoted) and keeps the backslash.

`shell_quote` is the injection-safe quoter: safe set `[A-Za-z0-9_@%+=:,./-]`; everything else, including `~`, `$`, newline, `é`, is single-quoted with `'"'"'` for an embedded quote (verified). Round trip law: `shell_split(shell_join(words)) == Ok(words)` for every word list (tested).

```vetra
$use $std::strmethods::pyshlex::*;
$use $std::strmethods::pyfnmatch::*;

$test: "python_shlex_and_fnmatch" {
    $assert(shell_split("a b \"c d\" 'e f' g\\ h", false, true) == Ok(["a", "b", "c d", "e f", "g h"]));
    $assert(shell_split("\"a\\\"b\" 'a\\'b'", false, true).is_err());                  # No closing quotation
    $assert(shell_quote("it's") == "'it'\"'\"'s'" && shell_quote("") == "''");
    $assert(shell_split(shell_join(["a", "b c", "d'e", ""]), false, true) == Ok(["a", "b c", "d'e", ""]));
    $assert(glob_match_case("[!abc]x", "dx") && !glob_match_case("[^a]", "b") && glob_match_case("[^a]", "^"));
    $assert(glob_match_case("*", "a/b") && glob_match_case("*", ".hidden"));          # no PATHNAME / PERIOD in this dialect
    $assert(!glob_match_case("[[:alpha:]]", "a"));                                     # no POSIX classes
}
```

## 10.2 The two glob dialects (verified side by side)

| Pattern vs name | Python `fnmatch.fnmatchcase` | glibc `fnmatch(..., 0)` | Vetra |
| :--- | :--- | :--- | :--- |
| `*` vs `a/b` | match | match (no `PATHNAME`); no match with `FNM_PATHNAME` | `glob_match_case` matches; `glob_match_posix(.., PATHNAME)` does not |
| `*` vs `.hidden` | match | match; no match with `FNM_PERIOD` | as above |
| `[!abc]x` vs `dx` | match | match | both |
| `[^a]` vs `b` / `^` | **no match / match** (`^` is a literal) | match / no match (`^` negates) | each function keeps its own dialect; `glob_match_case` = Python, `glob_match_posix` = POSIX |
| `[]]` vs `]` | match | match | both |
| `[[:alpha:]]` vs `a` | no match | match | Python dialect: no classes |
| `\*` vs `*` / `\*` | no match / match (backslash literal) | match / no match (escape) | Python: no escape; POSIX: escape unless `NOESCAPE` |
| `?` vs `\n`, `*` vs `x\n` | match | not run | Python dialect `(?s:...)` |
| `[z-a]` vs `m` | no match (never-match) | not run | `(?!)` |
| `**` vs `abc` | match (same as `*`) | match (same as `*`) | no globstar in either |
| `+(a\|b)` | literal | match with `FNM_EXTMATCH` | POSIX dialect with the flag only |

## 10.3 Re-free text helpers

Text utilities that never need the regex engine and are therefore always available in the seed-after-Stage-2 core: `shell_split`/`shell_quote`/`shell_join`, `glob_match*` (a linear-time matcher, no backtracking blow-up: `*` handled by the two-pointer algorithm, `O(n * m)` worst case, `O(1)` space), `capwords`, `Template`, `wrap/fill/shorten/dedent/indent`, `expandtabs`, `zfill`, `partition`, `translate`, `version_cmp`. Patterns that need alternation, repetition counts or lookaround go to [`std-regex-library.md`](std-regex-library.md) (`glob_to_regex` is the bridge, 10).

---

# 11. C `<string.h>` (`$std::strmethods::cstring`)

Every `<string.h>` function, the POSIX 2008/2024 additions (`strnlen`, `strndup`, `stpcpy`, `stpncpy`, `strsep` (BSD/GNU), `strerror_r`, `strtok_r`, `strcasecmp` via `<strings.h>`), the BSD `strlcpy/strlcat` (in glibc since 2.38), the GNU additions (`memmem`, `memrchr`, `rawmemchr`, `strcasestr`, `strverscmp`, `mempcpy`, `strchrnul`, `memfrob`, `strfry`) and C23 `memset_explicit`, `memccpy`, `strdup`, `strndup`. The raw pointer bindings are `c_*` in [`std-clib-library.md`](std-clib-library.md) 3.3 (unchanged); this section gives the **safe, length-carrying** forms. The mem* functions are owned by [`std-memory-ops-and-casting-library.md`](std-memory-ops-and-casting-library.md) and are listed here only for coverage; their signatures there are authoritative.

Bytes, not scalars, are the unit of every function in this section (`str_*` functions take a `StringView` whose bytes are valid UTF-8 but treat it as bytes unless the row says "scalar"). A destination is a `&mut [u8]` slice whose length is the capacity: C's out-of-bounds write is unrepresentable.

| Source | Vetra declaration | Semantics, edge cases and differences (verified results inline) |
| :--- | :--- | :--- |
| `memcpy` | `mem_copy(&mut [u8] dst, &[u8] src) -> Result[u64, StrError]` | Defined in `std-memory-ops-and-casting-library.md` (`mem_copy`, listed for coverage): lengths are slice lengths; `src.len() > dst.len()` -> `Err(ERR_STR_002)`; overlap is a debug panic (C: UB), use `mem_move`; `O(n)`, no allocation |
| `memmove` | `mem_move(&mut [u8] buf, u64 dst_off, u64 src_off, u64 n) -> Result[$void, StrError]` | Overlap-safe (verified: `memmove(o+2, o, 4)` on `abcdef` gives `ababcd`, backward `memmove(q, q+2, 4)` gives `cdef`); out-of-range -> `Err(ERR_STR_001)` |
| `memset` | `mem_set(&mut [u8] dst, u8 v) -> void` | Fill whole slice (count is the slice length); a C `int` value is reduced to `unsigned char`: a `u8` parameter makes the reduction explicit; not guaranteed against dead-store elimination |
| `memcmp` | `mem_cmp(&[u8] a, &[u8] b) -> Ordering` | Unsigned bytewise, then length; C returns any sign (glibc returned `-1` for `a` vs `b`, not the difference: do not rely on magnitude); **not constant time**: `mem_cmp_const_time` |
| `memchr` | `mem_chr(&[u8] hay, u8 needle) -> Option[u64]` | C converts the argument to `unsigned char` (verified: `memchr("abc", 'b' + 256, 3)` finds `b`); a `u8` parameter forbids the silent wrap; searching `0` in `"abc"` with `n = 3` finds nothing (verified) |
| `memccpy` | `mem_copy_until(&mut [u8] dst, &[u8] src, u8 stop) -> copy_until_result` | Copies up to and including `stop`; returns the number copied or `none` when `stop` is absent (C: `NULL`); verified `memccpy(d, "abcdef", 'c', 6)` returns offset 3 |
| `strcpy` | not provided; `str_copy_into(&mut [u8] dst, StringView src) -> Result[u64, StrError]` | **Not provided** (unbounded write). Bounded replacement: `Err(ERR_STR_002)` if `src.len() + 1 > dst.len()` (the NUL slot is optional: `with_nul: bool` field of `copy_policy`) |
| `strncpy` | `str_copy_padded(&mut [u8] dst, StringView src) -> copy_report` | Copies `min(len, dst.len())`, **zero-pads the remainder** and does **not** NUL-terminate on truncation: verified `strncpy(b, "ab", 8)` -> `61 62 00 00 00 00 00 00`, `strncpy(b, "abcdefgh", 4)` -> `61 62 63 64` and no NUL; `copy_report { copied, padded, truncated }`; the padding cost is `O(dst.len())` (a known performance trap) |
| `strcat` | not provided; `str_append_into(&mut [u8] dst, u64 used, StringView src) -> Result[u64, StrError]` | **Not provided** (unbounded, `O(n)` re-scan of `dst`); bounded append that returns the new length so the caller never re-scans |
| `strncat` | `str_append_n(&mut [u8] dst, u64 used, StringView src, u64 n) -> Result[u64, StrError]` | Appends at most `n` bytes **then always a NUL** (so needs `n + 1` free: verified `b = "a"`, `strncat(b, "cdefgh", 3)` -> `61 63 64 65 00`; `strncat(b, "", 5)` leaves `00`); `n` is not the buffer size, the classic misuse; `Err(ERR_STR_002)` when it does not fit |
| `strcmp` | `str_cmp(StringView a, StringView b) -> Ordering` | Existing `compare`; **unsigned byte order** (verified `strcmp("\xff", "a") > 0`); lengths are explicit so embedded NUL compares correctly |
| `strncmp` | `str_cmp_n(StringView a, StringView b, u64 n) -> Ordering` | First `n` bytes; `n = 0` is `Equal` (verified); existing `compare_prefix` |
| `strcoll` | `collate_cmp(StringView a, StringView b, &collator c) -> Ordering` | Locale is an **explicit `collator`** (conventions 10.3), not global state. Verified: in the `C` locale `strcoll` equals `strcmp` (`'a'` vs `'B'` -> positive); in `en_US.UTF-8` `'a'` sorts before `'B'` |
| `strxfrm` | `sort_key(StringView s, &collator c) -> Vec[u8]` | Existing `sort_key`; verified in the `C` locale `strxfrm(NULL, "héllo", 0)` = 6 = byte length (identity transform); truncated destination returns the full required size (6) not the copied size; Vetra returns the exact key, no size/probe protocol |
| `strchr` | `str_find_byte(StringView s, u8 b) -> Option[u64]` | `strchr(s, 0)` returns the terminator (verified) -- Vetra strings have no terminator: searching for `0` finds an embedded NUL only; scalar search is `find(char32)` |
| `strrchr` | `str_rfind_byte(StringView s, u8 b) -> Option[u64]` | Last occurrence; `strrchr(s, 0)` terminator case as above |
| `strspn` | `span(StringView s, StringView accept) -> u64` | Existing `span`; verified `strspn("abc", "")` = 0, `strspn("", "a")` = 0; `accept` is a **scalar** set (C: byte set), so it is UTF-8 correct |
| `strcspn` | `cspan(StringView s, StringView reject) -> u64` | Existing `cspan`; verified `strcspn("abc", "")` = 3 |
| `strpbrk` | `find_any_of_opt(StringView s, StringView set) -> Option[u64]` | Existing `find_any_of`; empty set -> `none` (verified `NULL`) |
| `strstr` | `find(StringView hay, StringView needle) -> Option[u64]` | Two-Way, `O(n + m)`; empty needle -> `Some(0)` (verified: returns `haystack`) |
| `strtok` | `str_tok_next(&mut str_tok_state st, StringView delims) -> Option[StringView]` | **State is explicit**, input is never modified (C overwrites delimiters with NUL). Skips leading delimiter runs, never returns an empty token (verified `"  a,,b;;c  "` with `" ,;"` -> `a b c`); quirks reproduced from glibc: empty delimiter set returns the whole string once, then `none` (verified); all-delimiter input -> `none` (verified); second call continues (verified `"a b"`) |
| `strtok_r` | `str_tok_next(&mut str_tok_state st, StringView delims) -> Option[StringView]` | Same function: `str_tok_state` plays the `saveptr`; reentrant and thread-safe by construction (state is a value); the global-state `strtok` has no Vetra form |
| `strlen` | `byte_len(StringView s) -> u64` | Existing `len` (`O(1)`); the C scan-to-NUL is `str_len_nul(&[u8] buf) -> Option[u64]` (`none` if no NUL inside the slice) |
| `strnlen` | `str_len_nul_n(&[u8] buf, u64 maxlen) -> u64` | `min(index of first NUL, maxlen, buf.len())`; verified `strnlen("abc", 2)` = 2, `strnlen("abc", 10)` = 3 |
| `strerror` | `errno_message(i32 code) -> StringView` | Static message table (`$rodata`), no shared buffer; verified `strerror(2)` = `No such file or directory`, `strerror(0)` = `Success`, `strerror(9999)` = `Unknown error 9999` (Vetra returns `Unknown error` plus the decimal in `errno_message_into`); locale-free English; `describe(code)` of the errors library is the same table |
| `strerror_r` | `errno_message_into(&mut [u8] buf, i32 code) -> Result[u64, StrError]` | POSIX/XSI form returns an int and fails with `ERANGE`; the GNU form returns `char*` and may ignore `buf`: verified GNU `strerror_r(9999, buf[8])` yields `Unknown` (truncated). Vetra truncates on a scalar boundary and returns `Err(ERR_STR_002)` with the written prefix |
| `strdup` | `str_dup(StringView s) -> String` | Existing `to_owned`; allocation failure `Err(ERR_STR_007)` in `try_str_dup` |
| `strndup` | `str_dup_n(StringView s, u64 n) -> String` | At most `n` bytes, **cut on a scalar boundary** (C cuts bytes; Vetra rounds `n` down to a boundary, `ERR_STR_005` in the strict form); verified `strndup("abcdef", 3)` = `abc` |
| `stpcpy` | `str_copy_end(&mut [u8] dst, StringView src) -> Result[u64, StrError]` | Returns the offset of the terminator (verified: end offset 3 for `abc`) so chained appends are `O(total)`; bounded, `Err(ERR_STR_002)` |
| `stpncpy` | `str_copy_padded_end(&mut [u8] dst, StringView src) -> copy_report` | Returns the offset of the first pad byte (verified 2 for `ab` into 5) or `n` on truncation with no NUL (verified 3) |
| `strsep` | `str_sep_next(&mut Option[StringView] rest, StringView delims) -> Option[StringView]` | **Keeps empty tokens**: verified `",a,,b,"` with `,` -> `''`, `a`, `''`, `b`, `''`; `rest = none` ends iteration; the C pointer is `Option[StringView]`; consumes the whole string; `Send`, no hidden state |
| `strlcpy` | `str_copy_trunc(&mut [u8] dst, StringView src) -> u64` | BSD/glibc >= 2.38 (verified present in glibc 2.43): always terminates, returns `src.len()` (source length, so `r >= dst.len()` means truncated; verified `r = 7`, `dst = abc` for size 4); Vetra returns the same count and truncates on a **scalar boundary** |
| `strlcat` | `str_append_trunc(&mut [u8] dst, StringView src) -> u64` | Returns the length it tried to build; verified `"ab" + "cdefg"` into 6 -> `abcde`, `r = 7`; if `dst` has no NUL within its size the result is `dst.len() + src.len()` (verified 4 for size 3), never writes |
| `strcasecmp` | `compare_ignore_ascii_case(StringView a, StringView b) -> Ordering` | Existing; ASCII fold only (`A-Z`), independent of locale (POSIX: locale dependent in single-byte locales); verified `strcasecmp("A", "a")` = 0 and `strcasecmp("a", "B") < 0`; Unicode fold is `eq_ignore_case` |
| `strncasecmp` | `compare_ignore_ascii_case_n(StringView a, StringView b, u64 n) -> Ordering` | `n = 0` -> `Equal` (verified) |
| `strcasestr` | `find_ignore_ascii_case(StringView hay, StringView needle) -> Option[u64]` | GNU; verified `strcasestr("Hello World", "WORLD")` finds `World`; empty needle -> `Some(0)` |
| `memmem` | `mem_search(&[u8] hay, &[u8] needle) -> Option[u64]` | Defined in memops (`mem_search`); empty needle -> `Some(0)` (verified: returns `haystack`), needle longer than haystack -> `none` (verified `NULL`) |
| `memrchr` | `mem_rchr(&[u8] hay, u8 b) -> Option[u64]` | Defined in memops; verified `memrchr("abcabc", 'b', 6)` finds offset 4 |
| `rawmemchr` | not provided; `mem_chr_unbounded` | **Not provided**: UB when the byte is absent (verified exists in glibc: returns on `c`); use `mem_chr(...).unwrap()` which panics instead of reading past the end |
| `explicit_bzero` | `secure_zero(&mut [u8] buf) -> void` | Defined in memops (`secure_zero`): never elided by the optimiser; verified present in glibc 2.43 |
| `memset_explicit` | `mem_set_explicit(&mut [u8] buf, u8 v) -> void` | C23; defined in memops; verified present (compiles and runs, `gnu2x`) |
| `strsignal` | `signal_message(i32 sig) -> StringView` | Static table; verified `strsignal(2)` = `Interrupt`, `strsignal(9)` = `Killed`, `strsignal(999)` = `Unknown signal 999`; abbreviation form `signal_name` (`SEGV`, glibc `sigabbrev_np`); owned by the process library when signals are first-class |
| `strverscmp` | `version_cmp(StringView a, StringView b) -> Ordering` | GNU natural/version order; verified: `a2` < `a10` (while `strcmp` says `a2` > `a10`), `001` < `01`, `1.9` < `1.10`, `000` < `00`, `jan1` > `jan01` (digit runs with leading zeros are fractional and sort lower); equal strings `Equal` |
| `mempcpy` | `mem_copy_end(&mut [u8] dst, &[u8] src) -> Result[u64, StrError]` | GNU extension, returns the end offset (verified present); the `stpcpy` of raw bytes |
| `strchrnul` | `str_find_byte_or_end(StringView s, u8 b) -> u64` | GNU; returns `s.len()` when absent (verified present) |
| `strcoll_l / strxfrm_l` | `collate_cmp / sort_key with a `collator`` | `_l` forms are the only form in Vetra (the locale object is always an argument); verified present in glibc |
| `memfrob / strfry` | -- | **Not provided**: GNU joke functions (XOR with 42, random shuffle) with no use and a non-cryptographic RNG; verified present in glibc |
| `strrev / stricmp / strlwr / strupr / strnstr / itoa / memdup` | -- | **Not provided**, non-standard and not in glibc 2.43 (verified absent: `strrev`, `stricmp`, `strlwr`, `strupr`, `strnstr`, `memdup`, `timingsafe_bcmp`, `strmode`): Vetra spells them `reverse_graphemes`, `compare_ignore_ascii_case`, `to_ascii_lower`, `to_ascii_upper`, bounded `find` over a view, `to_chars_int`, `to_owned` |

```vetra
$struct: copy_report { $field: u64 copied; $field: u64 padded; $field: bool truncated; }
$struct: copy_until_result { $field: Option[u64] copied; }                 # none when the stop byte was not found
$struct: copy_policy { $field: bool with_nul; $field: bool zero_on_error; $field: bool cut_on_boundary; }

# Explicit tokenizer state: replaces the hidden global of strtok and the saveptr of strtok_r.
$struct: str_tok_state {
    $field: StringView rest;
    $field: bool started;
    $fn:"new"(StringView input) -> str_tok_state;
    $fn:"remainder"() -> StringView;
}
$fn:"str_tok_next"(&mut str_tok_state st, StringView delims) -> Option[StringView];
$fn:"str_sep_next"(&mut Option[StringView] rest, StringView delims) -> Option[StringView];
```

```vetra
$use $std::strmethods::cstring::*;

$test: "c_string_h_edge_cases" {
    # strncpy pads with zeros and does not terminate on truncation
    $var: $arr[u8, 8] buf <- [0x58u8; 8];
    $var: copy_report r <- str_copy_padded(&mut buf, "ab");
    $assert(r.copied == 2u64 && r.padded == 6u64 && buf[7] == 0u8);
    $var: $arr[u8, 4] small <- [0x58u8; 4];
    $assert(str_copy_padded(&mut small, "abcdefgh").truncated);
    # strtok: delimiter runs collapse, strsep keeps empty fields
    $var: str_tok_state st <- str_tok_state::new("  a,,b;;c  ");
    $assert(str_tok_next(&mut st, " ,;") == some("a") && str_tok_next(&mut st, " ,;") == some("b") && str_tok_next(&mut st, " ,;") == some("c") && str_tok_next(&mut st, " ,;").is_none());
    $var: Option[StringView] rest <- some(",a,,b,");
    $var: u64 fields <- 0u64;
    for (_ in 0..8u64) { if (str_sep_next(&mut rest, ",").is_some()) { fields <- fields + 1u64; } }
    $assert(fields == 5u64);
    $assert(version_cmp("a2", "a10") == Ordering::Less && version_cmp("jan1", "jan01") == Ordering::Greater);
}
```

---

# 12. C11 ANNEX K BOUNDS-CHECKED `_s` FAMILY (`$std::strmethods::cannexk`)

C11 Annex K is optional and, on the host, **absent**: glibc 2.43 declares none of its functions (verified: no symbol `memcpy_s`, `memset_s`, `strcpy_s`, `strnlen_s`, `strtok_s`, `strerror_s`, `strerrorlen_s`, `wcscpy_s`, `set_constraint_handler_s`; `strlcpy`/`strlcat`/`wcslcpy`/`wcslcat` ARE present since glibc 2.38). The safety property Annex K tried to add is the *default* of this library: every destination is a slice with its own capacity, so `dmax`/`smax` parameters do not exist and the "constraint violation" cases (null pointers, `n > RSIZE_MAX`, overlap, `dmax` too small) become either unrepresentable (null, size) or a `Result` (capacity, overlap). The table keeps the rows for migration and coverage.

| Source | Vetra declaration | Semantics, edge cases and differences (verified results inline) |
| :--- | :--- | :--- |
| `memcpy_s` | not provided; `mem_copy` | Checked form by construction: the destination capacity is `dst.len()`; constraint violation (`n > dsmax`, overlap, null) is `Err`/panic, not a handler call; `RSIZE_MAX` is `i64::MAX` in Vetra (slices cannot exceed it); verified: **glibc 2.43 has none of the Annex K `_s` functions** (symbols absent for `memcpy_s memset_s strcpy_s strnlen_s strtok_s strerror_s strerrorlen_s wcscpy_s set_constraint_handler_s`) |
| `memmove_s` | not provided; `mem_move` | As `memcpy_s`; on violation C zero-fills the destination (`memset_s`-style); Vetra leaves it untouched and returns the error (zeroing is `secure_zero` on request) |
| `memset_s` | `mem_set_explicit(&mut [u8] buf, u8 v) -> void` | Same guarantee as C23 `memset_explicit` (not elided); `n > smax` becomes impossible (one slice) |
| `strcpy_s` | not provided; `str_copy_into` | `str_copy_into` returns `Err(ERR_STR_002)` and leaves `dst` untouched (C: sets `dst[0] = 0`); optional `copy_policy.zero_on_error` |
| `strncpy_s` | not provided; `str_copy_n_into(&mut [u8] dst, StringView src, u64 n) -> Result[u64, StrError]` | Unlike `strncpy`, **always terminates** and does not pad; fails when `n >= dst.len()` and `src.len() > n`... (truncation at `n` with room succeeds, as in C) |
| `strcat_s` | not provided; `str_append_into` | Bounded append, `Err(ERR_STR_002)` |
| `strncat_s` | not provided; `str_append_n` | Bounded append of at most `n`, always terminates |
| `strnlen_s` | `str_len_nul_n(&[u8] buf, u64 maxlen) -> u64` | The null-pointer case (`strnlen_s(NULL, n)` = 0) is a type impossibility; same as `strnlen` |
| `strerror_s` | `errno_message_into` | Bounded copy; `strerrorlen_s(code)` -> `errno_message(code).len()` |
| `strerrorlen_s` | `errno_message_len(i32 code) -> u64` | Message length without the terminator |
| `strtok_s` | `str_tok_next` | The `_s` form (explicit `strmax` and `ptr`) is exactly `str_tok_state`; reentrant |
| `wcscpy_s / wcsncpy_s / wcscat_s / wcsncat_s / wcsnlen_s / wmemcpy_s / wmemmove_s / wcstok_s` | not provided; `wide forms of the above` | Mapped to the same functions over `&[char32]` (14); all unprovided in glibc |
| `set_constraint_handler_s / abort_handler_s / ignore_handler_s / constraint_handler_t` | -- | **Not provided**: a global handler is hidden mutable state; Vetra reports violations by `Result` (`ERR_STR_001/002/003`) or `$panic` in plain forms; `ignore_handler_s` has no equivalent (errors are never ignorable); `errno_t`, `rsize_t`, `RSIZE_MAX` are not defined |
| `gets_s / sprintf_s / snprintf_s / sscanf_s / vsnprintf_s` | `snprintf / sscan` | Forms of `<stdio.h>`; see 17 |

---

# 13. C `<ctype.h>` (`$std::strmethods::cctype`)

The byte classes operate on a `u8` (never `int`, so `EOF` and the out-of-range undefined behaviour cannot occur) in the **C locale**, always: Vetra has no locale-dependent byte classification. Verified C-locale counts over `0..255` (gcc 15.2 / glibc 2.43): `isalnum` 62, `ispunct` 32, `isprint` 95, `iscntrl` 33, `isgraph` 94, `isxdigit` 22, `isspace` = `09 0A 0B 0C 0D 20`, `isblank` = `09 20`. In the `C.UTF-8` locale the same byte functions are unchanged for bytes `>= 0x80` (`isalpha(0xE9)` = 0, `toupper(0xE9)` = `0xE9`) while the wide ones classify `U+00E9` as alphabetic and `towupper(0xE9)` = `0xC9` (Section 14): a UTF-8 locale never makes byte `ctype` Unicode-aware. `isalpha(EOF)` = 0 and `toupper(EOF)` = `EOF` (verified); `isalpha(-5)` and `isalpha(300)` returned 0 on glibc (table lookup, undefined by the standard, **not** portable and unrepresentable here).

| Source | Vetra declaration | Semantics, edge cases and differences (verified results inline) |
| :--- | :--- | :--- |
| `isalnum` | `ascii_is_alnum(u8 b) -> bool` | C locale: `A-Z a-z 0-9` = 62 bytes (verified count 62); bytes `>= 0x80` are `false` in the `C` locale and **also in `C.UTF-8`** (verified `isalpha(0xe9)` = 0 there); the scalar form is `char32::is_alphanumeric` |
| `isalpha` | `ascii_is_alpha(u8 b) -> bool` | 52 bytes; Unicode form `char32::is_alphabetic` (`Alphabetic` property, wider than Python `isalpha`) |
| `isblank` | `ascii_is_blank(u8 b) -> bool` | Space and tab only (verified `09 20`); Unicode form `char32::is_blank` (`Zs` and tab) |
| `iscntrl` | `ascii_is_cntrl(u8 b) -> bool` | `0x00..0x1F` and `0x7F` = 33 bytes (verified) |
| `isdigit` | `ascii_is_digit(u8 b) -> bool` | `0-9`; never other scripts (verified `iswdigit(0x663)` = 0, 4.2) |
| `isgraph` | `ascii_is_graph(u8 b) -> bool` | `0x21..0x7E` = 94 bytes (verified) |
| `islower` | `ascii_is_lower(u8 b) -> bool` | 26 bytes |
| `isprint` | `ascii_is_print(u8 b) -> bool` | `0x20..0x7E` = 95 bytes (verified) |
| `ispunct` | `ascii_is_punct(u8 b) -> bool` | 32 bytes (verified); equals `PUNCTUATION` (6) |
| `isspace` | `ascii_is_space(u8 b) -> bool` | `09 0A 0B 0C 0D 20` (verified), 6 bytes: **not** `0x1C..0x1F` (Python `str.isspace` accepts them) |
| `isupper` | `ascii_is_upper(u8 b) -> bool` | 26 bytes |
| `isxdigit` | `ascii_is_xdigit(u8 b) -> bool` | 22 bytes (verified); `iswxdigit(0xFF21)` (fullwidth `A`) is 0 (verified) |
| `tolower` | `ascii_to_lower(u8 b) -> u8` | Only `A-Z`; verified in `C.UTF-8` `toupper(0xE9)` = `0xE9` (byte functions never map Latin-1) |
| `toupper` | `ascii_to_upper(u8 b) -> u8` | Only `a-z`; `toupper(EOF)` = `EOF` (verified -1): Vetra has no `EOF` in the byte domain, the argument is a `u8`, so the C UB for values outside `-1..255` (glibc table lookup returned 0 for `-5` and `300`, verified, not portable) cannot occur |
| `isascii / toascii / isalnum_l ...` | `ascii_is_ascii(u8) / ascii_to_ascii(u8)` | POSIX; `toascii` masks with `0x7F` (obsolescent, kept as `b & 0x7F`); `_l` locale variants have no Vetra form: byte classification is locale free, Unicode classification is on `char32` (4.2) |

```vetra
$use $std::strmethods::cctype::*;

$test: "c_ctype_counts_and_locale_freedom" {
    $var: u64 spaces <- 0u64; $var: u64 puncts <- 0u64; $var: u64 prints <- 0u64;
    for (b in 0..256u32) {
        if (ascii_is_space(b as u8)) { spaces <- spaces + 1u64; }
        if (ascii_is_punct(b as u8)) { puncts <- puncts + 1u64; }
        if (ascii_is_print(b as u8)) { prints <- prints + 1u64; }
    }
    $assert(spaces == 6u64 && puncts == 32u64 && prints == 95u64);
    $assert(!ascii_is_alpha(0xE9u8) && ascii_to_upper(0xE9u8) == 0xE9u8);
}
```

---

# 14. C `<wchar.h>` AND `<wctype.h>` (`$std::strmethods::cwchar`, `cwctype`)

Wide strings are **`&[char32]` slices of scalars** (Vetra does not use the platform `wchar_t`: it is 32-bit on Linux and macOS, 16-bit on Windows, verified `sizeof(wchar_t)` = 4 on the host; R12-STR-07 records the 16/32 inconsistency between the clib and strings documents). NUL termination does not exist; the `_nul` forms scan for a zero scalar inside the slice. The multibyte conversion functions work on UTF-8 with an explicit `mb_state` (zero value = initial state):

```vetra
$struct: mb_state { $field: u32 pending; $field: u8 needed; $field: u8 have; $fn:"is_initial"() -> bool; $fn:"reset"(&mut mb_state st) -> void; }
$enum: decode_step { scalar(char32, u8), incomplete, invalid(u8) }    # scalar(c, consumed): (size_t)n; incomplete: (size_t)-2; invalid: (size_t)-1 with EILSEQ
$enum: decode_step16 { unit(u16, u8), pending_low(u16), incomplete, invalid(u8) }   # pending_low: (size_t)-3 (second unit of a pair)
$enum: decode_len { len(u8), incomplete, invalid }
$struct: wcs_tok_state { $field: &[char32] rest; $fn:"new"(&[char32] input) -> wcs_tok_state; }
$enum: wc_class : u8 { alnum, alpha, blank, cntrl, digit, graph, lower, print, punct, space, upper, xdigit }
$enum: wc_map : u8 { tolower, toupper, totitle }
```

`decode_utf8_step` is strict RFC 3629 (rejects overlongs, surrogates, `> U+10FFFF`); the verified glibc 2.43 `C.UTF-8` results are in the rows (glibc rejects `C0 80` and `ED A0 80` but **accepts `F4 90 80 80`**, and reports `MB_CUR_MAX` = 6). `MB_CUR_MAX` and `MB_LEN_MAX` are 4 in Vetra.

| Source | Vetra declaration | Semantics, edge cases and differences (verified results inline) |
| :--- | :--- | :--- |
| `wcslen` | `wcs_len(&[char32] s) -> u64` | Scalars; the NUL-scan form `wcs_len_nul(&[char32]) -> Option[u64]`; `wchar_t` is 32-bit on Linux (`sizeof` = 4 verified) and 16-bit on Windows, Vetra scalar text is `char32` (PENDING R12-STR-07) |
| `wcsnlen` | `wcs_len_nul_n(&[char32] s, u64 maxlen) -> u64` | verified `wcsnlen(L"abc", 2)` = 2 |
| `wcscpy` | not provided; `wcs_copy_into(&mut [char32] dst, &[char32] src) -> Result[u64, StrError]` | **Not provided** (unbounded); bounded, `Err(ERR_STR_002)` |
| `wcsncpy` | `wcs_copy_padded(&mut [char32] dst, &[char32] src) -> copy_report` | Pads with zero scalars like `strncpy` (verified `120 0 0 0` for `L"x"` into 4) |
| `wcscat` | not provided; `wcs_append_into` | **Not provided**; bounded append |
| `wcsncat` | `wcs_append_n(&mut [char32] dst, u64 used, &[char32] src, u64 n) -> Result[u64, StrError]` | Appends at most `n` then a zero scalar |
| `wcscmp` | `wcs_cmp(&[char32] a, &[char32] b) -> Ordering` | Scalar order; verified `wcscmp(L"a", L"b") < 0` |
| `wcsncmp` | `wcs_cmp_n(&[char32] a, &[char32] b, u64 n) -> Ordering` | First `n` scalars |
| `wcscoll` | `collate_cmp_wide(&[char32] a, &[char32] b, &collator c) -> Ordering` | Explicit collator (no global locale); the host `wcscoll` result was taken in a changing locale state and is **not** claimed (not run reliably) |
| `wcsxfrm` | `sort_key_wide(&[char32] s, &collator c) -> Vec[u8]` | Byte key; verified `wcsxfrm(NULL, L"abc", 0)` = 3 |
| `wcschr` | `wcs_find(&[char32] s, char32 c) -> Option[u64]` | verified offset 2 for `c` in `abc` |
| `wcsrchr` | `wcs_rfind(&[char32] s, char32 c) -> Option[u64]` | verified offset 4 for last `b` in `abcabc` |
| `wcsspn` | `wcs_span(&[char32] s, &[char32] accept) -> u64` | verified 2 for `abc` / `ba` |
| `wcscspn` | `wcs_cspan(&[char32] s, &[char32] reject) -> u64` | verified 2 for `abc` / `c` |
| `wcspbrk` | `wcs_find_any_of(&[char32] s, &[char32] set) -> Option[u64]` | verified finds `bc` for `abc` / `cb` |
| `wcsstr` | `wcs_find_str(&[char32] hay, &[char32] needle) -> Option[u64]` | verified `llo` found in `hello` |
| `wcstok` | `wcs_tok_next(&mut wcs_tok_state st, &[char32] delims) -> Option[&[char32]]` | Always the reentrant three-argument form (ISO C `wcstok` takes `ptr`); verified tokens `a b c` from `a,b;;c` |
| `wmemcpy` | `wmem_copy(&mut [char32] dst, &[char32] src) -> Result[u64, StrError]` | As `mem_copy` over scalars |
| `wmemmove` | `wmem_move(&mut [char32] buf, u64 dst_off, u64 src_off, u64 n) -> Result[$void, StrError]` | Overlap-safe |
| `wmemset` | `wmem_set(&mut [char32] dst, char32 c) -> void` | Fill |
| `wmemcmp` | `wmem_cmp(&[char32] a, &[char32] b) -> Ordering` | verified `wmemcmp(L"ab", L"ac", 2) < 0` |
| `wmemchr` | `wmem_chr(&[char32] s, char32 c) -> Option[u64]` | verified found |
| `wcsdup / wcpcpy / wcpncpy` | `wcs_dup / wcs_copy_end / wcs_copy_padded_end` | POSIX 2008 forms (verified present): same as `strdup`, `stpcpy`, `stpncpy` over scalars |
| `wcscasecmp / wcsncasecmp` | `wcs_cmp_ignore_case(&[char32] a, &[char32] b) -> Ordering` | POSIX; verified `wcscasecmp(L"A", L"a")` = 0 and `wcsncasecmp(L"a", L"b", 0)` = 0; Vetra folds with **simple** Unicode case folding (C `towlower` per scalar); full folding is `casefold` |
| `wcslcpy / wcslcat` | `wcs_copy_trunc / wcs_append_trunc` | glibc >= 2.38 (verified present); as the narrow forms |
| `mbrtowc` | `decode_utf8_step(&mut mb_state st, &[u8] chunk) -> decode_step` | Incremental; `decode_step { Scalar(char32, used) / Incomplete / Invalid }` maps `(size_t)-2` / `-1`; verified in `C.UTF-8`: `E2 82` -> `-2` and state non-initial, third byte completes with `U+20AC` and `mbsinit` true, `FF` -> `-1` `EILSEQ`, NUL -> 0, `C0 80` overlong -> `-1`, `ED A0 80` surrogate -> `-1`, **`F4 90 80 80` (above `U+10FFFF`) -> 4: glibc accepts it, Vetra rejects (RFC 3629)**, `F0 9F 98 80` -> 4 = `U+1F600` |
| `wcrtomb` | `encode_utf8_step(&mut mb_state st, char32 c, &mut [u8; 4] out) -> u8` | Always 1..4 bytes; verified `U+20AC` -> 3, `U+D800` -> `-1` `EILSEQ`, **`U+110000` -> 4 in glibc (Vetra: unrepresentable in `char32`, so not callable)**; `wcrtomb(NULL, c)` = 1 for a non-NUL is the 'reset' call: Vetra has `mb_state::reset` |
| `mbstowcs` | `utf8_to_scalars(StringView s, &mut [char32] dst) -> Result[u64, StrError]` | Existing `to_utf32` for the allocating form; the bounded form returns the count; verified count-only (`dst = NULL`) = 5 for `héllo`, invalid byte -> `-1` (here `Err(ERR_STR_008)`), a too-small destination returns `n` **without a terminator** (verified `n = 2` -> 2); Vetra returns `Err(ERR_STR_002)` with the converted prefix length |
| `wcstombs` | `scalars_to_utf8(&[char32] src, &mut [u8] dst) -> Result[u64, StrError]` | Never splits an encoded scalar when the buffer is short: verified `L"héllo"` into 2 bytes -> 1; size-only call (`dst = NULL`) = 6; Vetra returns `Err(ERR_STR_002)` plus the prefix length |
| `mbsrtowcs / wcsrtombs / mbsnrtowcs / wcsnrtombs` | `utf8_to_scalars_state / scalars_to_utf8_state (with `mb_state`)` | Restartable forms: the `mb_state` is explicit; the `n` variants bound the **source** length (verified present: `wcsnrtombs`, `mbsnrtowcs`) |
| `btowc` | `byte_to_scalar(u8 b) -> Option[char32]` | `< 0x80` -> `Some`; `>= 0x80` -> `none` (verified `btowc(0xE9)` = `WEOF` in UTF-8, `btowc(0x41)` = `0x41`) |
| `wctob` | `scalar_to_byte(char32 c) -> Option[u8]` | `< 0x80` -> `Some`; verified `wctob(0xE9)` = -1, `wctob(0x20AC)` = -1, `wctob(0x41)` = 65 |
| `mbsinit` | `mb_state.is_initial() -> bool` | verified: false after `E2 82`, true after completion |
| `mbrlen` | `utf8_seq_len(&mut mb_state st, &[u8] chunk) -> decode_len` | `-2` incomplete / `-1` invalid as `decode_len` variants; verified `mbrlen("é", 2)` = 2, `mbrlen("", 1)` = 0 |
| `mblen / mbtowc / wctomb` | `utf8_seq_len / decode_utf8_step / encode_utf8_step` | `<stdlib.h>` forms with hidden state: only the stateful-explicit forms exist; verified `mblen(E2 82 AC, 3)` = 3, `mblen("", 1)` = 0, `mblen(NULL, 0)` = 0 (UTF-8 is stateless); `MB_CUR_MAX` is 6 in glibc `C.UTF-8` (verified) but 4 in Vetra, `MB_LEN_MAX` is 16 in glibc (verified), 4 in Vetra |
| `wcwidth` | `wc_width(char32 c) -> Option[u8]` | POSIX: `none` (C `-1`) for controls; verified glibc 2.43 `C.UTF-8`: `a` 1, `U+4E00` 2, `U+1F600` 2, `U+0301` 0, `U+200B` 0, TAB -1, NUL 0, `0x1F` -1, `0x7F` -1, `0x80` -1, `U+00AD` 1, `U+00E9` 1, `U+FF21` 2, `U+AC00` 2, `U+1100` 2, `U+1160` 0, `U+3000` 2, `U+2764` 1, `U+E000` 1, `U+10FFFF` -1, `U+110000` -1; Vetra `display_width` (UAX 11, conventions 10.4) returns 0 for controls instead of failing |
| `wcswidth` | `wcs_width(&[char32] s) -> Option[u64]` | Sum, `none` if any scalar has no width: verified `a` + CJK + emoji = 5, a TAB inside -> -1; no grapheme-cluster awareness (a ZWJ emoji family sums to its parts) |
| `wcstod / wcstof / wcstold / wcstol / wcstoll / wcstoul / wcstoull` | `wcs_to_f64 / wcs_to_f32 / wcs_to_f128 / wcs_to_i64 / ... (`wcs_parse_*`)` | Same rules and results as `strto*` (16) over `&[char32]`; verified `wcstod(L"1.5e2x")` = 150, `wcstol(L"-42")` = -42 |
| `wcsftime` | `format_time_wide` | Maps to `$std::time` formatting (`strftime` pointer in `std-clib-library.md` 3.4); not string-method logic |
| `swprintf / vswprintf / swscanf / vswscanf` | `format_wide / sscan_wide` | Pointers to 17; verified: `swprintf` returns **-1 on truncation** (not the would-be length like `snprintf`): verified `swprintf(buf, 4, L"%d", 12345)` = -1; Vetra returns `Err(ERR_STR_002)` with the would-be length in the payload |
| `fgetwc / fputwc / fgetws / fputws / ungetwc / fwide` | -- | **Not provided** here: wide stream I/O is `$std::io` text streams over `char32`/UTF-8 (the byte-oriented/wide-oriented stream mode of `fwide` does not exist) |
| `iswalnum` | `wc_is_alnum(char32 c) -> bool` | Verified in `C.UTF-8`: `iswalnum(U+0663)` = 1 (Arabic-Indic digit) while `iswdigit` is 0; Vetra `is_alphanumeric` |
| `iswalpha` | `wc_is_alpha(char32 c) -> bool` | verified `U+4E00` 1, `U+00E9` 1 |
| `iswblank` | `wc_is_blank(char32 c) -> bool` | verified `U+3000` 1 |
| `iswcntrl` | `wc_is_cntrl(char32 c) -> bool` | verified `U+0085` 1 |
| `iswdigit` | `wc_is_digit(char32 c) -> bool` | ISO C: **only `0-9`** (verified `U+0663` -> 0); Python `isdecimal` is the Unicode form |
| `iswgraph` | `wc_is_graph(char32 c) -> bool` | verified `U+00A0` -> 1 (glibc counts NBSP as graphic) |
| `iswlower` | `wc_is_lower(char32 c) -> bool` | **Titlecase counts as both**: verified `iswupper(U+01C5)` = 1 and `iswlower(U+01C5)` = 1 (Python: both `false`) |
| `iswprint` | `wc_is_print(char32 c) -> bool` | verified `U+200B` -> 1 (Python `isprintable`: false) |
| `iswpunct` | `wc_is_punct(char32 c) -> bool` | verified `U+2014` -> 1 |
| `iswspace` | `wc_is_space(char32 c) -> bool` | verified: `U+00A0` 0, `U+0085` 0, `U+2003` 1: **differs from Python** (`str.isspace` accepts `U+00A0`, `U+0085`) |
| `iswupper` | `wc_is_upper(char32 c) -> bool` | see `iswlower` |
| `iswxdigit` | `wc_is_xdigit(char32 c) -> bool` | ASCII only (verified `U+FF21` -> 0) |
| `towlower` | `wc_to_lower(char32 c) -> char32` | **Simple (1:1) mapping only**: verified `U+03A3` -> `U+03C3` (no final-sigma context), `U+0130` -> `i` (Python: `i` + `U+0307`); `ß`, `ﬃ` unchanged on upper |
| `towupper` | `wc_to_upper(char32 c) -> char32` | verified `ß` (`U+00DF`) -> `U+00DF` (Python: `SS`), `U+01C6` -> `U+01C4`, `U+03C2` -> `U+03A3`, `U+0131` -> `I`, `U+FB03` -> `U+FB03` (Python: `FFI`) |
| `wctype` | `wc_class_by_name(StringView name) -> Option[wc_class]` | Names `alnum alpha blank cntrl digit graph lower print punct space upper xdigit` (all 12 verified valid); unknown (`bogus`) -> `none` (C returns 0, verified) |
| `iswctype` | `wc_is_class(char32 c, wc_class k) -> bool` | verified `iswctype(0x41, wctype("upper"))` = 1 |
| `wctrans` | `wc_map_by_name(StringView name) -> Option[wc_map]` | `tolower`, `toupper`, plus glibc `totitle`; unknown -> `none` (verified 0) |
| `towctrans` | `wc_apply_map(char32 c, wc_map m) -> char32` | verified `towctrans(U+01C6, "totitle")` = `U+01C5` |

```vetra
$use $std::strmethods::cwchar::*;
$use $std::strmethods::cwctype::*;

$test: "c_wide_functions_and_multibyte_state" {
    $var: mb_state st <- mb_state::default();
    $assert(decode_utf8_step(&mut st, [0xE2u8, 0x82u8]) == decode_step::incomplete && !st.is_initial());
    $assert(decode_utf8_step(&mut st, [0xACu8]) == decode_step::scalar('\U{20AC}', 1u8) && st.is_initial());
    $assert(decode_utf8_step(&mut st, [0xF4u8, 0x90u8, 0x80u8, 0x80u8]) == decode_step::invalid(1u8));   # glibc accepts this
    $assert(btowc_like(0xE9u8).is_none() && scalar_to_byte('\U{20AC}').is_none());
    $assert(wc_to_upper('\U{00DF}') == '\U{00DF}');                       # simple mapping: sharp s unchanged (Python upper gives SS)
    $assert(wc_is_upper('\U{01C5}') && wc_is_lower('\U{01C5}'));          # C wide classes count titlecase as both
    $assert(wcs_width("a\U{4E00}\U{1F600}") == some(5u64) && wcs_width("a\t").is_none());
}
```

`btowc_like` is `byte_to_scalar` (the `btowc` row); both names resolve to the same function.

---

# 15. C `<uchar.h>` (`$std::strmethods::cuchar`)

The C11/C23 restartable converters between the **narrow multibyte encoding (UTF-8)** and `char8_t`/`char16_t`/`char32_t`. In Vetra the narrow encoding is always UTF-8, so these functions are the UTF-8 <-> UTF-8/16/32 incremental codecs with the standard return protocol mapped to `decode_step` / `decode_step16`; whole-string conversions are `to_utf16`, `to_utf32`, `from_utf16`, `from_utf32` of the base library and need no state.

| Source | Vetra declaration | Semantics, edge cases and differences (verified results inline) |
| :--- | :--- | :--- |
| `mbrtoc8` | `utf8_decode_unit(&mut mb_state st, &[u8] chunk) -> decode_step` | C23: yields one `char8_t` unit per call (a 2-byte scalar needs two calls); in a UTF-8 locale it copies; verified present in glibc 2.43; **in the `C` locale `E9`-bytes of `é` returned -1** (the host `C` locale is not UTF-8; UTF-8-locale behaviour not run) |
| `c8rtomb` | `utf8_encode_unit(&mut mb_state st, u8 unit, &mut [u8; 4] out) -> u8` | C23: returns 0 for a lead unit stored in the state (verified `0` for `0xC3`) and writes on completion; in the `C` locale the continuation `0xA9` failed -1 (verified), consistent with the above |
| `mbrtoc16` | `utf16_decode_unit(&mut mb_state st, &[u8] chunk) -> decode_step16` | Verified `U+1F600`: first call 4 bytes, unit `0xD83D`; second call `(size_t)-3` (no input consumed), unit `0xDE00`; Vetra: `decode_step16 { Unit(u16, used), PendingLow(u16), Incomplete, Invalid }` |
| `c16rtomb` | `utf16_encode_unit(&mut mb_state st, u16 unit, &mut [u8; 4] out) -> u8` | Verified: high surrogate alone returns 0 (stored), then the low surrogate returns 4; a lone low surrogate is `Err(ERR_STR_008)` |
| `mbrtoc32` | `utf32_decode_unit(&mut mb_state st, &[u8] chunk) -> decode_step` | Verified `E2 82 AC` -> 3, `U+20AC`; see `mbrtowc` for error cases |
| `c32rtomb` | `utf32_encode_unit(&mut mb_state st, char32 c, &mut [u8; 4] out) -> u8` | Verified `U+D800` -> `-1`, `U+10FFFF` -> 4; `char32` cannot hold a surrogate so the `-1` case is unrepresentable in the typed API; `__STDC_UTF_16__` / `__STDC_UTF_32__` are defined on glibc (verified) and always true in Vetra |

```vetra
$use $std::strmethods::cuchar::*;

$test: "c_uchar_surrogate_protocol" {
    $var: mb_state st <- mb_state::default();
    $var: decode_step16 hi <- utf16_decode_unit(&mut st, [0xF0u8, 0x9Fu8, 0x98u8, 0x80u8]);
    $assert(hi == decode_step16::unit(0xD83Du16, 4u8));
    $var: decode_step16 lo <- utf16_decode_unit(&mut st, []);                 # (size_t)-3: no input consumed
    $assert(lo == decode_step16::pending_low(0xDE00u16));
}
```

---

# 16. C `<stdlib.h>` STRING-NUMBER CONVERSIONS (`$std::strmethods::cstdlib`)

The checked, locale-free parse family of the base library (`stoi`, `from_chars_*`, `parse[T]`: strings 4.1) is the recommended API. The C functions are provided for **bit-exact porting**: they return a `strto_result` instead of writing `endptr` and `errno`, and they reproduce the verified glibc behaviour including its quirks. The decimal point is always `.`, the conversion never depends on the locale (a `de_DE` locale was not installed on the host: not run).

```vetra
$struct: strto_result[t] { $field: t value; $field: u64 consumed; $field: strto_status status; }
$enum: strto_status : u8 {
    ok = 0,             # a complete conversion
    no_digits = 1,      # nothing parsed: consumed == 0, value == 0 (C: endptr == nptr)
    out_of_range = 2,   # value saturated (integers) or inf/0 (floats); C: ERANGE
    bad_base = 3,       # base 1 or above 36 (C: EINVAL)
    negated = 4,        # unsigned conversion of a leading '-' (value kept, wrapped modulo 2^N)
    subnormal_inexact = 5   # floats: subnormal result that lost bits (glibc also sets ERANGE)
}
```

| Source | Vetra declaration | Semantics, edge cases and differences (verified results inline) |
| :--- | :--- | :--- |
| `atoi` | not provided; `parse_i32_lossy(StringView s) -> i32` | **Not provided** under that name (no error report, UB on overflow); verified glibc `atoi("99999999999")` = 1215752191 (low 32 bits of the `long` result), `atoi("12abc")` = 12, `atoi("abc")` = 0, `atoi("")` = 0, `atoi("-0")` = 0. `parse_i32_lossy` reproduces these values for ported code; checked form `stoi` |
| `atol` | not provided; `parse_i64_lossy(StringView s) -> i64` | As `atoi` for `long` (verified `atol("99999999999")` = 99999999999) |
| `atoll` | not provided; `parse_i64_lossy(StringView s) -> i64` | Same as `atol` on LP64 (verified) |
| `atof` | not provided; `parse_f64_lossy(StringView s) -> f64` | `strtod` without end pointer or errors; verified `atof("1e3x")` = 1000 |
| `strtol` | `strtol(StringView s, u32 base <- 10) -> strto_result[i64]` | `strto_result[T] { value: T, consumed: u64, status: strto_status }`; **base 0**: `0x` hex, leading `0` octal, `0b` binary **only in C23** builds: verified `0b101` -> 5 with `-std=c2x` or `_GNU_SOURCE`, but 0 with end after `0` under `-std=c17` (the glibc 2.38+ `__isoc23_*` redirection); Vetra always follows C23; no digits -> `consumed = 0`, `value = 0`, `status = no_digits` (verified `end == start`, `errno` unchanged); `"0x"` base 16/0 -> value 0, consumed 1 (verified); overflow -> `LONG_MAX`/`LONG_MIN`, **consumed past all digits**, `status = out_of_range` (verified `ERANGE` = 34); base 1 or 37 -> `status = bad_base` (verified `EINVAL`); leading whitespace and one sign accepted, `"- 5"` has no conversion (verified), `"+5"` = 5; `Result` form `try_strtol -> Result[strto_result[i64], StrError]` maps `bad_base` -> `ERR_STR_003`, `out_of_range`/`no_digits` -> `ERR_STR_004`; thread-safe (no `errno`) |
| `strtoll` | `strtoll(StringView s, u32 base <- 10) -> strto_result[i64]` | As `strtol`; verified `LLONG_MIN` parses with no error |
| `strtoul` | `strtoul(StringView s, u32 base <- 10) -> strto_result[u64]` | **A leading `-` is accepted and negates modulo 2^64**: verified `strtoul("-1")` = `ULONG_MAX` with no error; `"-18446744073709551616"` and `"18446744073709551616"` -> `ULONG_MAX` + `ERANGE` (verified); Vetra reports `status = negated` (value kept) so callers can reject; `from_chars_int` rejects `-` for unsigned |
| `strtoull` | `strtoull(StringView s, u32 base <- 10) -> strto_result[u64]` | As `strtoul` |
| `strtod` | `strtod(StringView s) -> strto_result[f64]` | Decimal and **hex** floats, `inf`, `infinity`, `nan`, `nan(n-char-seq)`, case-insensitive. Verified: `0x1.8p1` = 3, `0x.8` = 0.5, `"0x"` -> 0 consumed 1, `"0x1p"` -> 1 consumed 3 (stops at `p`), `inf` ok, `-INFINITY!` consumed up to `!`, `infin` -> `inf` consumed 3, `nan(0x1f)x` consumed up to `x`, `"nan("` -> consumed 3, `-nan` has the sign bit set, `1e999` -> `inf` + `ERANGE`, `1e-999` -> 0 + `ERANGE`, **`4.9e-324` (smallest subnormal) also sets `ERANGE` on glibc** (Vetra: `status = subnormal_inexact` informational), `1e` -> consumed 1, `1e+` -> consumed 1, `"."` no conversion, `1_0` -> 1, `1,5` -> 1 in the `C` locale; `9007199254740993` -> 9007199254740992 (round-half-even), `0.1` -> `0.10000000000000001`; locale decimal point is **ignored** in Vetra (a `de_DE` locale was not installed on the host: not run); correctly rounded (Eisel-Lemire + big-integer fallback, same engine as `from_chars_float`) |
| `strtof` | `strtof(StringView s) -> strto_result[f32]` | Correct rounding to `f32` directly (no double rounding); verified `1e39` -> `inf` + `ERANGE` |
| `strtold` | `strtold(StringView s) -> strto_result[f80]` | x87 80-bit on x86-64 Linux, `f128` elsewhere (type `long_double` of clib); verified `1e4932` ok, `0x1p-16445` = `3.6452e-4951` (smallest x87 subnormal) |
| `strfromd` | `strfromd(&mut [u8] buf, StringView fmt, f64 v) -> Result[u64, StrError]` | C23 `strfromd/strfromf/strfroml`: format is restricted to `%[.precision]` plus one of `a A e E f F g G` **with no length modifier**; verified `strfromd(b, 32, "%.3f", 3.14159)` = `3.142` returns 5; truncation returns the would-be length (verified 6 with `[123]` kept for size 4); `strfromf` `%a` of 1.0f = `0x1p+0`; verified **`strfroml` with `%.2Lf` aborts in glibc** (undefined by the standard): Vetra rejects a length modifier with `Err(ERR_STR_006)` |
| `strfromf` | `strfromf(&mut [u8] buf, StringView fmt, f32 v) -> Result[u64, StrError]` | As `strfromd` |
| `strfroml` | `strfroml(&mut [u8] buf, StringView fmt, f80 v) -> Result[u64, StrError]` | As `strfromd`; preferred modern form is `to_chars_float` (shortest round trip) |
| `strtoimax / strtoumax` | `strtoimax / strtoumax (`strto_result[i64]` / `[u64]`)` | `<inttypes.h>`; same rules as `strtoll` / `strtoull` |

```vetra
$use $std::strmethods::cstdlib::*;

$test: "c_strto_family_quirks" {
    $var: strto_result[i64] a <- strtol("  -0x1fz", 0u32);
    $assert(a.value == -31i64 && a.consumed == 7u64 && a.status == strto_status::ok);
    $assert(strtol("99999999999999999999", 10u32).status == strto_status::out_of_range);
    $assert(strtol("1", 37u32).status == strto_status::bad_base);
    $assert(strtol("0b101", 0u32).value == 5i64);                              # C23 binary prefix, always on in Vetra
    $assert(strtoul("-1", 10u32).value == 18446744073709551615u64 && strtoul("-1", 10u32).status == strto_status::negated);
    $assert(strtod("0x1.8p1").value == 3.0f64 && strtod("0x1p").consumed == 3u64);
    $assert(strtod("nan(0x1f)x").consumed == 9u64 && strtod("1e+").consumed == 1u64);
    $assert(strtod("9007199254740993").value == 9007199254740992.0f64);        # round half to even
    $assert(parse_i32_lossy("99999999999") == 1215752191i32);                  # atoi wraps to the low 32 bits
}
```

---

# 17. C `<stdio.h>` STRING FUNCTIONS (`$std::strmethods::cstdio`)

Pointers to the formatting engines of the base library (strings 5.1.1, `printf`/`scanf` family, `snprintf`, `sscan`); no engine is duplicated here.

| Source | Vetra declaration | Semantics, edge cases and differences (verified results inline) |
| :--- | :--- | :--- |
| `sprintf / vsprintf` | -- | **Not provided** (no bound): `snprintf` |
| `snprintf / vsnprintf` | `snprintf(&mut [u8] buf, StringView fmt, args) -> Result[u64, StrError]` | Existing (strings 5.1.1); verified `snprintf(NULL, 0, "%d", 12345)` = 5 (size query = `buf` empty slice), `snprintf(b, 4, "abcdef")` = 6 with `abc` stored and a terminator (Vetra: truncates on a scalar boundary, returns would-be length) |
| `asprintf / vasprintf` | `format(StringView fmt, args) -> String` | `format` allocates exactly once after a size pass; no `char**` out-parameter |
| `sscanf / vsscanf` | `sscan(StringView input, StringView fmt, &mut args) -> Result[u64, StrError]` | Existing (strings 5.1.1); verified: `"12 abc"` with `%d %7s%n` -> 2 conversions, `%n` = 6; empty input before the first conversion -> `EOF` = -1 (Vetra `Err(ERR_STR_012)`), a mismatch -> 0 (Vetra `Ok(0)`), `%4s` stops at 4 (`abcd`), scan set `%[^,]` works; unbounded `%s` is rejected at compile time (needs a width) |
| `snprintf_s / sprintf_s / sscanf_s / vsnprintf_s` | `snprintf / sscan` | Annex K; bounded by construction (12) |

---

# 18. C `<locale.h>` (STRING-RELEVANT PART, `$std::strmethods::clocale`)

| Source | Vetra declaration | Semantics, edge cases and differences (verified results inline) |
| :--- | :--- | :--- |
| `setlocale` | -- | **Not provided**: process-global mutable state that changes `isalpha`, `strcoll`, `strtod`, `printf` decimal point behind the caller's back; Vetra core is locale free and every locale-sensitive function takes a `locale` argument (`$std::locale`, PENDING R12-STR-06) |
| `localeconv` | not provided; `locale.numeric_format() -> numeric_format` | Returned through a `locale` object (`decimal_point`, `thousands_sep`, `grouping`); verified `C` values `.` and empty |
| `newlocale / uselocale / freelocale / duplocale` | -- | `locale` is a value type; `uselocale` (per-thread current locale) has no Vetra form |
| `nl_langinfo` | not provided; `locale.langinfo(langinfo_item) -> StringView` | `CODESET` is always `UTF-8` in Vetra; verified glibc reports `C.UTF-8` for the active locale |
| `LC_ALL / LC_CTYPE / LC_COLLATE / LC_NUMERIC / LC_MONETARY / LC_TIME / LC_MESSAGES` | `locale_category` | Enumerates which facet a `locale` call refers to; no global selection |

Verified host facts that motivate the explicit-locale rule: in the `C` locale `strcoll("a", "B")` equals `strcmp` (positive); in `en_US.UTF-8` the same call is negative (`a` before `B`); `toupper(0xE9)` is unchanged in `C.UTF-8` but `towupper(0xE9)` = `0xC9`; `setlocale(LC_ALL, "C.UTF-8")` changed `MB_CUR_MAX` to 6; `tr_TR.UTF-8` was not installed (the Turkish `i` mapping was not run).

---

# 19. POSIX `<strings.h>`, `<libgen.h>`, `<fnmatch.h>`, `<iconv.h>`, `<regex.h>`, `<stdbit.h>`

| Source | Vetra declaration | Semantics, edge cases and differences (verified results inline) |
| :--- | :--- | :--- |
| `bcmp` | `mem_eq(&[u8] a, &[u8] b) -> bool` | Obsolete POSIX; defined in memops (`mem_eq`) |
| `bcopy` | not provided; `mem_move` | Argument order reversed vs `memmove`; obsolete, not provided |
| `bzero` | `mem_zero(&mut [u8] buf) -> void` | Obsolete; memops `mem_zero` (not elision-proof; `secure_zero` is) |
| `index / rindex` | `str_find_byte / str_rfind_byte` | Obsolete aliases of `strchr` / `strrchr` |
| `ffs / ffsl / ffsll` | `find_first_set(u64 x) -> u32` | 1-based index of the least significant set bit, 0 for 0: `trailing_zeros + 1`; `<stdbit.h>` C23 `stdc_first_trailing_one` is the same (clib 8, verified `stdc_count_ones(0xF0)` = 4 compiles and runs) |
| `strcasecmp / strncasecmp (+ `_l`)` | `compare_ignore_ascii_case / compare_ignore_ascii_case_n` | see 11 |
| `basename` | `path_basename(StringView p) -> StringView` | POSIX semantics, **no mutation of the argument** (the C function may modify or use a static buffer) and zero copy: verified table (path -> dirname, basename): `/usr/lib` -> `/usr`, `lib`; `/usr/` -> `/`, `usr`; `usr` -> `.`, `usr`; `/` -> `/`, `/`; `` -> `.`, `.`; `a/b/` -> `a`, `b`; `//` -> `//`, `/`; `a//b` -> `a`, `b`; `.` -> `.`, `.`; the GNU `basename` of `<string.h>` returns `` for a trailing slash (documented, **not run**); full path library is `std-fs-library.md` |
| `dirname` | `path_dirname(StringView p) -> StringView` | As above; `//` stays `//` (implementation-defined by POSIX, kept) |
| `fnmatch` | `glob_match_posix(StringView pat, StringView name, glob_flags f <- 0) -> glob_result` | Flags `PATHNAME`=1 `NOESCAPE`=2 `PERIOD`=4 `LEADING_DIR`=8 `CASEFOLD`=16 `EXTMATCH`=32 (verified values); `NOMATCH` = 1. Verified on glibc: `*` vs `a/b` matches without `PATHNAME`, not with it; `*` vs `.h` fails with `PERIOD`; `[[:alpha:]]` works; `CASEFOLD` makes `A*` match `abc`; `a\*` matches `a*`, and with `NOESCAPE` matches the literal `a\*`; `[!a]` **and `[^a]`** negate (Python: only `!`); `[]]` matches `]`; `+(a\\|b)` works with `EXTMATCH`; `?` matched `é` in a UTF-8 locale; `LEADING_DIR`: `d` matches `d/x`; `PATHNAME\\|PERIOD` rejects `a/.x` and `.a/b` against `*/b`. Differences from the Python dialect (10) are the table in 10.2 |
| `iconv_open / iconv / iconv_close` | `transcode(&mut transcoder t, &[u8] input, &mut [u8] out) -> Result[transcode_step, StrError]` | Delegates to `$std::encoding::codec` incremental codecs (`transcode_stream_async`); verified: `UTF-8` -> `UTF-16LE` of `a€` = 4 bytes; invalid byte -> `-1` `EILSEQ` with `*inbuf` left at the bad byte (consumed 1) -> `Err(ERR_STR_008)`; truncated input -> `EINVAL` -> `transcode_step::NeedMore`; `//TRANSLIT` turns `café €` into `cafe EUR` (2 irreversible conversions, locale dependent: **not provided**, transliteration is an explicit `transliterate_ascii` table); unknown charset: `iconv_open` fails; `E2BIG` maps to `transcode_step::OutputFull` (the E2BIG case itself was not isolated by the harness) |
| `regcomp / regexec / regerror / regfree` | `regex::compile / find / error_message` | Pointer to `std-regex-library.md` (`Dialect::PosixBre`, `PosixEre`); not duplicated here |
| `stdc_leading_zeros ... stdc_bit_ceil` | `see `std-clib-library.md` 8` | `<stdbit.h>` is bit manipulation, not text; listed for completeness (verified `stdc_count_ones(0xF0u)` = 4, `stdc_leading_zeros(1u)` = 31) |

```vetra
$use $std::strmethods::clibgen::*;
$use $std::strmethods::cfnmatch::*;

$test: "posix_basename_dirname_and_fnmatch" {
    $assert(path_basename("/usr/lib/") == "lib" && path_dirname("/usr/lib/") == "/usr");
    $assert(path_basename("/") == "/" && path_dirname("/") == "/" && path_dirname("") == "." && path_basename("") == ".");
    $assert(path_dirname("//") == "//" && path_basename("//") == "/");
    $assert(glob_match_posix("*", "a/b", 0u32) == glob_result::matched);
    $assert(glob_match_posix("*", "a/b", FNM_PATHNAME) == glob_result::no_match);
    $assert(glob_match_posix("[^a]", "b", 0u32) == glob_result::matched);       # POSIX negation with ^ (glibc), unlike the Python dialect
}
```

`glob_flags` constants have the verified glibc values `FNM_PATHNAME` = 1, `FNM_NOESCAPE` = 2, `FNM_PERIOD` = 4, `FNM_LEADING_DIR` = 8, `FNM_CASEFOLD` = 16, `FNM_EXTMATCH` = 32 (the last three are GNU extensions); `FNM_NOMATCH` = 1 maps to `glob_result::no_match`.


---

# 20. FORMAL STATE MACHINES ($stmac)

- **Strict Invariant**: Every individual state is defined as an individual `$struct`.

## 20.1 `str_tok_fsm`: explicit-state tokenizer (`strtok` / `strtok_r` / `strtok_s` / `wcstok`)

```vetra
$struct: $state_tok_start         { $id: 0; $name: "TOK_START_NOT_STARTED"; }
$struct: $state_tok_skip_delims   { $id: 1; $name: "TOK_SKIPPING_DELIMITERS"; }
$struct: $state_tok_in_token      { $id: 2; $name: "TOK_IN_TOKEN"; $begin: u64; }
$struct: $state_tok_yielded       { $id: 3; $name: "TOK_TOKEN_YIELDED_RESUMABLE"; }
$struct: $state_tok_exhausted     { $id: 4; $name: "TOK_EXHAUSTED_NONE_FOREVER"; }

$stmac: ($name <- "str_tok_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_tok_start;

    $transition: ($from <- &$state_tok_start, $to <- &$state_tok_skip_delims, $guard <- (next_called == true)) {
        $current_state <- &$state_tok_skip_delims;
    }
    $transition: ($from <- &$state_tok_skip_delims, $to <- &$state_tok_in_token, $guard <- (cursor_on_non_delimiter == true)) {
        $current_state <- &$state_tok_in_token;
    }
    $transition: ($from <- &$state_tok_skip_delims, $to <- &$state_tok_exhausted, $guard <- (input_ended == true)) {
        $current_state <- &$state_tok_exhausted;
    }
    $transition: ($from <- &$state_tok_in_token, $to <- &$state_tok_yielded, $guard <- (delimiter_or_end_reached == true)) {
        $current_state <- &$state_tok_yielded;
    }
    $transition: ($from <- &$state_tok_yielded, $to <- &$state_tok_skip_delims, $guard <- (next_called == true && input_ended == false)) {
        $current_state <- &$state_tok_skip_delims;
    }
    $transition: ($from <- &$state_tok_yielded, $to <- &$state_tok_exhausted, $guard <- (next_called == true && input_ended == true)) {
        $current_state <- &$state_tok_exhausted;
    }
}
```

Invariants: the delimiter set may change between calls (as in C: verified `"a b"` with `" "` then continue); an empty delimiter set yields the whole remaining string once; an input of only delimiters goes `start -> skip -> exhausted` with no token (both verified); `exhausted` is absorbing (further calls return `none`). `str_sep_next` has no `skip` state: each call yields exactly one field (possibly empty) until `rest` is `none`.

## 20.2 `shell_lex_fsm`: POSIX `shlex` tokenizer

```vetra
$struct: $state_lex_between_words { $id: 0; $name: "LEX_BETWEEN_WORDS"; }
$struct: $state_lex_in_word       { $id: 1; $name: "LEX_IN_WORD"; }
$struct: $state_lex_escape        { $id: 2; $name: "LEX_ESCAPE_NEXT_CHAR"; $return_to: u8; }
$struct: $state_lex_single_quote  { $id: 3; $name: "LEX_SINGLE_QUOTE_LITERAL"; }
$struct: $state_lex_double_quote  { $id: 4; $name: "LEX_DOUBLE_QUOTE"; }
$struct: $state_lex_double_escape { $id: 5; $name: "LEX_DOUBLE_QUOTE_BACKSLASH"; }
$struct: $state_lex_comment       { $id: 6; $name: "LEX_COMMENT_TO_NEWLINE"; }
$struct: $state_lex_done          { $id: 7; $name: "LEX_DONE"; }
$struct: $state_lex_error         { $id: 8; $name: "LEX_ERROR_UNTERMINATED"; $code: u16; }

$stmac: ($name <- "shell_lex_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_lex_between_words;

    $transition: ($from <- &$state_lex_between_words, $to <- &$state_lex_in_word, $guard <- (ch_is_plain == true)) {
        $current_state <- &$state_lex_in_word;
    }
    $transition: ($from <- &$state_lex_between_words, $to <- &$state_lex_comment, $guard <- (ch_is_hash == true && comments_enabled == true)) {
        $current_state <- &$state_lex_comment;
    }
    $transition: ($from <- &$state_lex_in_word, $to <- &$state_lex_single_quote, $guard <- (ch_is_single_quote == true)) {
        $current_state <- &$state_lex_single_quote;
    }
    $transition: ($from <- &$state_lex_in_word, $to <- &$state_lex_double_quote, $guard <- (ch_is_double_quote == true)) {
        $current_state <- &$state_lex_double_quote;
    }
    $transition: ($from <- &$state_lex_in_word, $to <- &$state_lex_escape, $guard <- (ch_is_backslash == true)) {
        $current_state <- &$state_lex_escape;
    }
    $transition: ($from <- &$state_lex_single_quote, $to <- &$state_lex_in_word, $guard <- (ch_is_single_quote == true)) {
        $current_state <- &$state_lex_in_word;
    }
    $transition: ($from <- &$state_lex_double_quote, $to <- &$state_lex_double_escape, $guard <- (ch_is_backslash == true)) {
        $current_state <- &$state_lex_double_escape;
    }
    $transition: ($from <- &$state_lex_double_quote, $to <- &$state_lex_in_word, $guard <- (ch_is_double_quote == true)) {
        $current_state <- &$state_lex_in_word;
    }
    $transition: ($from <- &$state_lex_single_quote, $to <- &$state_lex_error, $guard <- (input_ended == true)) {
        $current_state <- &$state_lex_error;
    }
    $transition: ($from <- &$state_lex_double_quote, $to <- &$state_lex_error, $guard <- (input_ended == true)) {
        $current_state <- &$state_lex_error;
    }
    $transition: ($from <- &$state_lex_escape, $to <- &$state_lex_error, $guard <- (input_ended == true)) {
        $current_state <- &$state_lex_error;
    }
    $transition: ($from <- &$state_lex_in_word, $to <- &$state_lex_between_words, $guard <- (ch_is_whitespace == true)) {
        $current_state <- &$state_lex_between_words;
    }
    $transition: ($from <- &$state_lex_in_word, $to <- &$state_lex_done, $guard <- (input_ended == true)) {
        $current_state <- &$state_lex_done;
    }
}
```

In `$state_lex_double_escape` a backslash escapes only `"` and `\` (anything else keeps the backslash: verified `"a\nb"` -> `a\nb`); in `$state_lex_single_quote` there is no escape at all (verified: `'a\'b'` ends at the backslash). `LEX_ERROR_UNTERMINATED` maps to `ERR_STR_004` with the two messages `No closing quotation` / `No escaped character` as the payload text.

---

# 21. FREESTANDING / BOOTSTRAP SUBSET

This library is **not** part of the seed. The x86-64 seed (assembly Stage 0 and `Vetra-0` Stage 1) carries only the byte-slice primitives named in [`../../vetra/x86_64/4-std-core-file-others.md`](../../vetra/x86_64/4-std-core-file-others.md) (row 30, `std-strings-and-format-library.md`: `vt_strlen`, `vt_slice_eq`, `vt_slice_find_byte`, `vt_mem_copy`, `vt_mem_move`, `vt_mem_set`, `vt_utoa`, `vt_parse_u64`, the `vt_dprintf` engine) and the C-library bindings of [`std-clib-library.md`](std-clib-library.md) (Sections 3.3 and 13). The table says which functions of this document are expressible with those seed routines alone (**seed-reachable**, pure byte loops, no Unicode table, no allocation beyond a caller buffer), which need only the Stage 2 compiler (**Stage 2**, generics/`Result`/`Vec`), and which need the `$std::unicode` data tables or `$std::locale` (**tables**). Mapping to the x86-64 conversion documents is by link only; this document adds no assembly and no seed routine.

| Group | Functions | Level | Reason |
| :--- | :--- | :--- | :--- |
| byte compare/search/copy | `str_cmp`, `str_cmp_n`, `str_find_byte`, `str_rfind_byte`, `byte_len`, `str_len_nul`, `mem_*` (memops), `str_copy_into`, `str_copy_padded`, `str_append_n`, `str_copy_trunc`, `str_append_trunc`, `str_copy_end` | seed-reachable | `vt_slice_eq`, `vt_slice_find_byte`, `vt_mem_copy`; no allocation |
| ASCII classes and case | `ascii_is_*`, `ascii_to_lower`, `ascii_to_upper`, `compare_ignore_ascii_case*`, `pybytes::upper/lower/isalpha/...` | seed-reachable | range compares, no table |
| integer parse/format | `strtol`, `strtoll`, `strtoul`, `strtoull`, `strtoimax`, `parse_i32_lossy`, `parse_i64_lossy`, `hex`, `from_hex` | seed-reachable (decimal/hex) | `vt_parse_u64`, `vt_utoa` extended with sign, base and `strto_status` (the seed returns `-22`/`-75` for syntax/overflow, both `ERR_STR_004`) |
| tokenizers over bytes | `str_tok_next`, `str_sep_next`, `shell_split`, `glob_match_case`, `glob_match_posix` | Stage 2 | `Option[StringView]`, `Vec`; algorithms are byte loops |
| `Result`/`Vec`/generic APIs | `pybytes::*` returning `Vec[u8]`, `partition`, `split_iter`, `join`, `replace`, `translate`, `expandtabs`, `zfill`, `center` | Stage 2 | allocation from `$vmem` arenas |
| floats | `strtod`, `strtof`, `strtold`, `strfromd`, `repr_float` | Stage 2 | big-integer fallback (Eisel-Lemire); the seed has no float formatting |
| Unicode data | `lower/upper/title/casefold/swapcase/capitalize`, `normalize`, `category`, `name`, `isalpha/isidentifier/...`, `wc_*`, `wcs_width`, `east_asian_width` | tables | `$std::unicode` read-only data in `$rodata` |
| locale | `collate_cmp`, `sort_key`, tailored `case_mapping`, `locale` | tables | `$std::locale` |
| iconv, difflib, textwrap, string.Template | `transcode`, `sequence_matcher`, `wrap`, `template` | Stage 2 | allocation and generics |

The `$bootstrap` profile never links `pyunicodedata`: a program compiled for it that references a **tables** row is rejected with the profile diagnostic of the bootstrap documents (no new code). All seed-reachable functions are deterministic and identical on every architecture; the AArch64/RISC-V seeds are tables in [`../../vetra/vetra-bootstrap-arch-aarch64.md`](../../vetra/vetra-bootstrap-arch-aarch64.md) and were not assembled on the host.

---

# 22. EXPORT DECLARATIONS ($export)

```vetra
$export: {
    $const: { ASCII_LETTERS, ASCII_LOWERCASE, ASCII_UPPERCASE, DIGITS, HEX_DIGITS, OCT_DIGITS, PUNCTUATION, WHITESPACE, PRINTABLE, PY_WHITESPACE, PY_LINE_BOUNDARIES, PY_BYTES_WHITESPACE, UNICODE_VERSION, FNM_PATHNAME, FNM_NOESCAPE, FNM_PERIOD, FNM_LEADING_DIR, FNM_CASEFOLD, FNM_EXTMATCH, FNM_NOMATCH },
    $enum:  { width_unit, split_mode, translate_to, case_kind, strto_status, decode_step, decode_step16, decode_len, wc_class, wc_map, normalization_form, unicode_category, east_asian_width_class, bidi_class, opcode_tag, glob_result, glob_case_mode, transcode_step },
    $struct: { py_bounds, py_slice_spec, partition_result, split_iter, translator, case_mapping, hex_sep, bytes_partition, bytes_split_iter, template, template_dialect, text_wrapper, matching_block, opcode, sequence_matcher, shell_lexer, copy_report, copy_until_result, copy_policy, str_tok_state, wcs_tok_state, mb_state, strto_result, locale_tag_ref, transcoder, char_set, $state_tok_start, $state_tok_skip_delims, $state_tok_in_token, $state_tok_yielded, $state_tok_exhausted, $state_lex_between_words, $state_lex_in_word, $state_lex_escape, $state_lex_single_quote, $state_lex_double_quote, $state_lex_double_escape, $state_lex_comment, $state_lex_done, $state_lex_error },
    $obj:   { string_formatter },
    $fn:    {
        ascii_is_alnum, ascii_is_alpha, ascii_is_blank, ascii_is_cntrl, ascii_is_digit, ascii_is_graph, ascii_is_lower, ascii_is_print, ascii_is_punct, ascii_is_space, ascii_is_upper, ascii_is_xdigit, ascii_to_lower, ascii_to_upper, ascii_is_ascii,   # cctype
        wcs_len, wcs_len_nul_n, wcs_copy_padded, wcs_append_n, wcs_cmp, wcs_cmp_n, collate_cmp_wide, sort_key_wide, wcs_find, wcs_rfind, wcs_span, wcs_cspan, wcs_find_any_of, wcs_find_str, wcs_tok_next, wmem_copy, wmem_move, wmem_set, wmem_cmp, wmem_chr, wcs_cmp_ignore_case, decode_utf8_step, encode_utf8_step, utf8_to_scalars, scalars_to_utf8, utf8_to_scalars_state, byte_to_scalar, scalar_to_byte, utf8_seq_len, wc_width, wcs_width, wcs_to_f64,   # cwchar
        wc_is_alnum, wc_is_alpha, wc_is_blank, wc_is_cntrl, wc_is_digit, wc_is_graph, wc_is_lower, wc_is_print, wc_is_punct, wc_is_space, wc_is_upper, wc_is_xdigit, wc_to_lower, wc_to_upper, wc_class_by_name, wc_is_class, wc_map_by_name, wc_apply_map,   # cwctype
        utf8_decode_unit, utf8_encode_unit, utf16_decode_unit, utf16_encode_unit, utf32_decode_unit, utf32_encode_unit,   # cuchar
        strtol, strtoll, strtoul, strtoull, strtod, strtof, strtold, strfromd, strfromf, strfroml, strtoimax,   # cstdlib
        snprintf, format, sscan,   # cstdio
        mem_eq, mem_zero, find_first_set,   # cstrings
        path_basename, path_dirname,   # clibgen
        glob_match_posix,   # cfnmatch
        transcode,   # ciconv
        mem_copy, mem_move, mem_set, mem_cmp, mem_chr, mem_copy_until, str_copy_padded, str_append_n, str_cmp, str_cmp_n, collate_cmp, sort_key, str_find_byte, str_rfind_byte, span, cspan, find_any_of_opt, find, str_tok_next, byte_len, str_len_nul_n, errno_message, errno_message_into, str_dup, str_dup_n, str_copy_end, str_copy_padded_end, str_sep_next, str_copy_trunc, str_append_trunc, compare_ignore_ascii_case, compare_ignore_ascii_case_n, find_ignore_ascii_case, mem_search, mem_rchr, secure_zero, mem_set_explicit, signal_message, version_cmp, mem_copy_end, str_find_byte_or_end,   # cstring
        errno_message_len,   # cannexk
        capwords,   # pystring
        wrap, fill, shorten, dedent, indent,   # pytextwrap
        get_close_matches, ndiff, unified_diff, is_character_junk,   # pydifflib
        normalize, is_normalized, category, name, lookup, east_asian_width, combining, bidirectional, mirrored, decomposition, numeric, digit, decimal,   # pyunicodedata
        shell_split, shell_quote, shell_join,   # pyshlex
        glob_match_case, glob_match, glob_filter, glob_to_regex,   # pyfnmatch
        capitalize, center, count, decode, endswith, expandtabs, hex, index, isalnum, isalpha, isascii, isdigit, islower, isspace, istitle, isupper, join, ljust, lower, lstrip, maketrans, partition, removeprefix, removesuffix, replace, rfind, rindex, rjust, rpartition, rsplit, rstrip, split, splitlines, startswith, strip, swapcase, title, translate, upper, zfill, from_hex, append, extend, insert, pop, remove, reverse, clear, copy, resize, bytes_percent, bytes_zeroed,   # pybytes
        concat, repeat, pyformat_percent, contains, py_index, compare, hash, char_count, chars, to_string, py_repr, py_ascii, ord, chr,   # pyops
        isdecimal, isidentifier, isnumeric, casefold, format_map, encode, isprintable, char_range_to_bytes, char_offset_of, title_words, is_vetra_identifier, parse_unicode_decimal, py_slice, pyformat,   # pystr
    },
    $stmac: { str_tok_fsm, shell_lex_fsm }
}
```

---

# 23. ERRORS: MAPPING OF PYTHON EXCEPTIONS AND C `errno` TO `StrError`

**No new error code is introduced.** `StrError` (band `E13320..E13349`, base library 8.2, twelve members `ERR_STR_001..ERR_STR_012`, ids `E13321..E13332`) is reused unchanged; `ERR_STR_013..` (`E13333..E13349`) remain free in the registry. `check_codes.py` therefore has nothing new to verify beyond the unchanged use of existing ids. The two classes of failure that Python and C distinguish and `StrError` merges (`not found`, `invalid argument value`) are tracked as `R12-STR-01`.

| Source failure | Vetra | Id |
| :--- | :--- | :--- |
| `IndexError` (`'abc'[3]`, `pop from empty bytearray`, `'{[5]}'`), `INDEX_OUT_OF_BOUNDS` | `Err` | `ERR_STR_001` |
| destination too small (`strcpy_s`, `strlcpy` flagged, `snprintf` truncation, `strerror_r` `ERANGE`, `iconv` `E2BIG`) | `Err` / `copy_report.truncated` | `ERR_STR_002` |
| invalid base (`strtol` base 1 or 37, `EINVAL`) | `strto_status::bad_base` / `Err` | `ERR_STR_003` |
| `ValueError` for bad argument value (empty separator, unequal `maketrans`, `slice step cannot be zero`, `chr()` out of range, `bytes must be in range(0, 256)`, `invalid width`, `n must be > 0`, unbalanced shlex quote), `strtol` syntax/overflow | `Err` | `ERR_STR_004` |
| index inside a UTF-8 sequence | `Err` / `$panic` | `ERR_STR_005` |
| format/`Template`/`strfromd` spec errors (`Single '{'`, unknown format code, invalid placeholder, length modifier in `strfromd`, `%n`) | `Err` | `ERR_STR_006` |
| `MemoryError` / `ENOMEM` | `try_*` `Err`, plain `$panic` | `ERR_STR_007` |
| `UnicodeDecodeError` / `UnicodeEncodeError` / `EILSEQ` / `iconv` invalid | `Err` (`Utf8Error` payload with `valid_up_to`) | `ERR_STR_008` |
| NUL inside a C string (`to_cstr`) | `Err` | `ERR_STR_009` |
| format argument count (`IndexError: Replacement index out of range`, `not enough arguments`, `not all arguments converted`) | `Err` | `ERR_STR_010` |
| format argument type / missing key (`KeyError`, `%d` of a string, attribute traversal) | `Err` | `ERR_STR_011` |
| `ValueError: substring not found`, `KeyError: undefined character name`, `value not found in bytearray`, `sscanf` `EOF` before the first conversion | `Err` | `ERR_STR_012` |
| `TypeError` | compile error | none |
| `EINVAL` for incomplete multibyte input (`mbrtowc` `-2`, `iconv` `EINVAL`) | `decode_step::incomplete` / `transcode_step::need_more` (not an error) | none |

`errno` is never read or written: every status that C encodes in `errno` is a field (`strto_status`) or a `Result`.

---

# 24. THREAD-SAFETY, OWNERSHIP, PARITY AND MIGRATION TABLES

## 24.1 Thread-safety and allocation

| Group | Thread-safety | State | Allocation |
| :--- | :--- | :--- | :--- |
| all `pystr`/`pybytes` functions, `cctype`, `cwctype`, `cstdlib`, `cstring` (except tokenizers) | `Send + Sync`; pure functions of their arguments | none | `String`/`Vec` results only where the signature returns one |
| `str_tok_state`, `wcs_tok_state`, `mb_state`, `split_iter`, `shell_lexer`, `transcoder` | `Send`, not `Sync`: exclusive `&mut` per iteration; a borrowed `StringView` keeps the source alive under `$borrow_checker` | explicit value | none (views) |
| `template`, `translator`, `text_wrapper` (immutable after build), `char_set` | `Send + Sync` | immutable | built once |
| `case_mapping`, `normalize`, `category`, `name` | `Send + Sync` | read-only `$std::unicode` tables | result allocation only |
| C hidden-state functions (`strtok`, `strerror`, `setlocale`, `localeconv`, `mbrtowc(NULL)`) | not provided | n/a | n/a |
| zeroisation (`secure_zero`, `mem_set_explicit`) | the `SYNC-GATE` of the memory-ops library only | n/a | none |

## 24.2 Parity matrix

| Feature | C | Python | Vetra (this library) |
| :--- | :--- | :--- | :--- |
| unit of index | byte | scalar | byte (scalar via `char_range_to_bytes`) |
| case mapping | per byte / simple per `wchar_t` | full | full (`case_mapping`), simple via `wc_to_*` |
| failures | `errno`, `NULL`, UB | exceptions | `Result`, `Option`, compile errors |
| tokenizer state | hidden / `saveptr` | none (`split`) | explicit `str_tok_state` |
| locale | global | none (except `locale` module) | explicit argument |
| NUL termination | required | not used | not used |
| overlap, overflow | UB | impossible | impossible (types) or debug panic |
| whitespace | 6 bytes (`C`) | 29 scalars | both, named sets |

## 24.3 Migration table

| Upstream | Symbols | Vetra | Status |
| :--- | :--- | :--- | :--- |
| Python `str` | all 47 methods | 3.1 to 3.8 | covered (Section 29) |
| Python `str` operators, built-ins | `+ * % in [] < hash len iter str repr ascii ord chr` | 3.9 | covered |
| Python `bytes`, `bytearray` | all methods | 5 | covered |
| Python `string` | constants, `capwords`, `Template`, `Formatter` | 6 | covered |
| Python `textwrap` | `wrap fill shorten dedent indent TextWrapper` | 7 | covered |
| Python `difflib` | `SequenceMatcher ratio get_close_matches ndiff` + `unified_diff restore` | 8 | covered; `HtmlDiff`, `context_diff`, `diff_bytes` not provided |
| Python `unicodedata` | all 13 functions + `unidata_version` | 9 | covered; `ucd_3_2_0` PENDING `R12-STR-09` |
| Python `shlex`, `fnmatch` | `split quote join shlex`, `fnmatch fnmatchcase filter translate` | 10 | covered |
| C `<string.h>` | all | 11 | mapped; unbounded forms not provided |
| C11 Annex K | all `_s` | 12 | mapped (absent on host) |
| C `<ctype.h>` | 14 functions | 13 | covered |
| C `<wchar.h>`, `<wctype.h>` | all string/conversion functions | 14 | covered; wide stream I/O not provided |
| C `<uchar.h>` | 6 functions | 15 | covered |
| C `<stdlib.h>` | `ato*`, `strto*`, `strfrom*` | 16 | covered |
| C `<stdio.h>` | `sprintf` family, `sscanf` family | 17 | pointers |
| C `<locale.h>` | `setlocale localeconv` | 18 | mapped to explicit `locale` |
| POSIX | `<strings.h>`, `<libgen.h>`, `<fnmatch.h>`, `<iconv.h>`, `<regex.h>` | 19 | covered / pointer |
| C++ `<string>` / Java / Rust equivalents | | base library 8.4 | unchanged |

---

# 25. VERIFICATION RECORD

## 25.1 Host

| Item | Value |
| :--- | :--- |
| Python | CPython 3.14.4, `unicodedata.unidata_version` 16.0.0, `sys.maxunicode` 1114111 |
| C | gcc 15.2.0 (`-std=gnu2x`, also `-std=c17` and `-std=c2x` for the `strtol` prefix check), glibc 2.43 (Ubuntu 2.43-2ubuntu2.7), `__STDC_VERSION__` 202311 |
| Locales run | `C`, `C.UTF-8`, `en_US.UTF-8`; **`tr_TR.UTF-8` and `de_DE.UTF-8` not installed** |
| Method | scripts and a C harness outside the repository; stdout unbuffered; argument-evaluation-order artefacts in the C harness (a `printf` argument list reading `errno` or a pointer after the call) were discarded and are **not** cited |

## 25.2 Corrected common beliefs (each verified)

| # | Belief | Reality on the host |
| :-: | :--- | :--- |
| 1 | `str.isspace` / `strip()` use `" \t\n\r\x0b\x0c"` | 29 scalars: also `U+001C..001F`, `U+0085`, `U+00A0`, `U+1680`, `U+2000..200A`, `U+2028/2029`, `U+202F`, `U+205F`, `U+3000`; `bytes` use 6 |
| 2 | `splitlines` splits on `\n`, `\r`, `\r\n` | 10 scalar boundaries (incl. `\x1c \x1d \x1e \x85 \u2028 \u2029 \v \f`); `\x1f` is whitespace but not a boundary; `bytes.splitlines` uses only `\n \r \r\n` |
| 3 | `str.title` capitalises words | boundary is any uncased scalar: `"they're"` -> `They'Re` |
| 4 | `ǅ` is upper or lower | `isupper` and `islower` are both `false`, `istitle` `true`; glibc `iswupper` and `iswlower` are both **true** |
| 5 | `swapcase` twice is the identity | `'ß'.swapcase()` = `SS`; `'ǅ'` unchanged |
| 6 | `'İ'.lower()` is one character | 2 scalars (`i` + `U+0307`) |
| 7 | final sigma only at end of string | `Α.Σ` -> `α.ς` (case-ignorable skipped) |
| 8 | `zfill` pads zeros after any sign | exactly one leading `+`/`-`: `'--1'.zfill(5)` = `-00-1` |
| 9 | `center` splits padding evenly, extra to the right | extra goes left when `pad & width & 1` (`'ab'.center(5, '*')` = `**ab*`, `'abc'.center(6, '*')` = `*abc**`) |
| 10 | `rpartition` mirrors `partition` | on absent separator `partition` -> `(s,'','')`, `rpartition` -> `('','',s)`; `'aaa'.rsplit('aa')` = `['a','']` vs `split` `['','a']` |
| 11 | `isdigit`/`isdecimal`/`isnumeric` are the same | `'²'` digit not decimal; `'½'` numeric only; `'⑩'` numeric only |
| 12 | `isidentifier` rejects keywords | `'class'` is `true`; `'a·'` `true`; `'·a'` `false` |
| 13 | `strncpy` terminates and `strncat`'s `n` is the buffer size | `strncpy` pads zeros and does not terminate on truncation; `strncat` appends at most `n` **and always a NUL** |
| 14 | `strtoul("-1")` fails | returns `ULONG_MAX`, no error |
| 15 | `strtol` base 0 never reads `0b` | accepted (C23) with `-std=c2x` or `_GNU_SOURCE`; `-std=c17` gives 0, consumed 1 |
| 16 | `atoi` saturates | `atoi("99999999999")` = 1215752191 (low 32 bits) |
| 17 | `ERANGE` only for overflow and underflow to zero | glibc also sets it for the smallest subnormal `4.9e-324` |
| 18 | glibc UTF-8 rejects all invalid sequences | accepts `F4 90 80 80` (above `U+10FFFF`) in `mbrtowc` and `wcrtomb(0x110000)`; `MB_CUR_MAX` 6 |
| 19 | `iswdigit` is Unicode-aware, `iswspace` includes NBSP | `iswdigit(U+0663)` = 0, `iswalnum` 1; `iswspace(U+00A0)` and `U+0085` 0 |
| 20 | `towupper('ß')` gives `S` | unchanged (simple mapping only) |
| 21 | `strfroml` accepts `%Lf` | aborts on glibc: no length modifier is allowed |
| 22 | `[^x]` negates in all globs | not in Python `fnmatch`; it does in POSIX `fnmatch` |
| 23 | `swprintf` truncation returns the would-be length | returns -1 |
| 24 | `shlex.split` strips `#` comments | not by default |
| 25 | `textwrap.shorten` fails only when text is too long | raises when the width is below the placeholder, even if the text fits |
| 26 | C `strcasecmp` is Unicode aware in a UTF-8 locale | ASCII `A-Z` only in the cases run (byte-wise); non-ASCII equivalence: not run |
| 27 | `strlcpy` is absent from glibc | present since 2.38; Annex K `_s` functions absent |
| 28 | `wcwidth` is 0 for controls | `-1` for TAB, `0x1F`, `0x7F`, `0x80`; 0 for NUL, combining marks and `U+200B` |

## 25.3 Not run

`tr_TR` and `de_DE` locale behaviour; `mbrtoc8`/`c8rtomb` in a UTF-8 locale; GNU `basename` trailing-slash behaviour; `strsep` end-of-string pointer on an empty input; `strtof` rounding at `FLT_MAX`; `'{:z}'` behaviour; `E2BIG` of `iconv` in isolation; `strcasecmp` of non-ASCII bytes; Windows/macOS `wchar_t` widths; AArch64/RISC-V seed behaviour. Each is a claim only where marked *(doc)* or *not run*; the golden vectors of Section 26 contain **only** verified results.

---

# 26. CONFORMANCE TESTS PLAN AND GOLDEN VECTORS

Golden vectors are generated by re-running the verification procedure (CPython for `pystr`, `pybytes`, `pystring`, `pytextwrap`, `pydifflib`, `pyunicodedata`, `pyshlex`, `pyfnmatch`; a C harness on glibc for `cstring`..`ciconv`) and are the byte-exact expected outputs of the vectors below. A change of CPython or glibc major version re-generates them and any diff is reviewed against Section 25.2.

| Suite | Vectors | Source of truth | Gate |
| :--- | :-: | :--- | :--- |
| `pystr_methods` | all 47 methods x edge sets (empty string, negative/clamped bounds, empty needle, `maxsplit` 0/-1/n, tuple affixes, astral scalars, combining marks) | CPython 3.14 | exact equality |
| `pystr_unicode_special` | `ß ﬃ ŉ ǰ ǅ ǆ Ǆ İ ı Σ` (final/medial/isolated), 29 whitespace scalars, 10 line boundaries, 30 isnumeric/isdigit/isdecimal probes, `isidentifier` set | CPython 3.14 | exact |
| `pystr_exhaustive_sets` | all `0x110000` scalars through `isspace`, `splitlines`, `isprintable`, `isalpha`, `isdecimal/digit/numeric`, `lower/upper/title/casefold` (length and bytes) | CPython 3.14 | exact (generated, not stored) |
| `pyops_semantics` | `%` (60 vectors incl. 7 failures), slices (all of 3.9), `repr/ascii` of every escape class, `ord/chr` edges | CPython 3.14 | exact |
| `pyformat` | 45 format strings (27 successes, 15 failures with mapped `ERR_STR_*`) | CPython 3.14 | exact output, exact mapped code |
| `pybytes_methods` | every `bytes`/`bytearray` method, ASCII-only boundary (`0x80..0xFF`), `hex(sep, n)` +/-, `fromhex` whitespace | CPython 3.14 | exact |
| `pystring_module` | constants, `capwords` (5), `Template` (14 incl. errors), `Formatter.parse` | CPython 3.14 | exact |
| `pytextwrap` | `wrap`/`fill`/`shorten`/`dedent`/`indent` 36 vectors | CPython 3.14 | exact |
| `pydifflib` | `ratio` vectors (8), `get_matching_blocks`, `get_opcodes`, `get_close_matches` (4), `ndiff`, `unified_diff`, `restore` | CPython 3.14 | exact (`f64` bit-equal) |
| `pyunicodedata` | normalisation vectors (17 strings x 4 forms), 24 character probes x 9 properties, error cases | CPython 3.14 (Unicode 16.0) | exact |
| `pyshlex_fnmatch` | 15 shlex inputs x 3 modes, `quote`/`join`, 36 fnmatch pairs, 13 `translate` strings, round-trip law | CPython 3.14 | exact |
| `c_string_h` | every function of Section 11 incl. pad/terminate rules, tokenizers, `strverscmp`, `strlcpy/strlcat` | glibc 2.43 | exact bytes/returns (no UB cases) |
| `c_ctype_wctype` | 256-entry class tables (C), wide classes for 25 scalars (`C.UTF-8`), `to*` maps | glibc 2.43 | exact |
| `c_multibyte` | `mbrtowc/wcrtomb/mbrlen/btowc/wctob/mbstowcs/wcstombs`, `uchar` surrogate protocol; **deviation vectors** (above `U+10FFFF`) expect Vetra `invalid` | glibc 2.43 | exact except listed deviations |
| `c_strto` | 60 `strto*`/`ato*`/`strfrom*` vectors incl. hex floats, `inf/nan`, overflow, base 0/1/37 | glibc 2.43, `-std=c2x` | exact value, `consumed`, mapped status |
| `c_posix` | `basename/dirname` 9, `fnmatch` 21, `iconv` 4 | glibc 2.43 | exact |
| fuzz | arbitrary bytes into every `StringView`-taking function: no panic, no out-of-bounds, UTF-8 validity of every `String` result; arbitrary `u32` into `char32` constructors | none | no crash, `Err` or valid result |
| differential | `pystr` vs the base library where both exist (`find`/`Option`, `split` families, `trim` vs `strip` over `White_Space`), `strto*` vs `from_chars_*` on the shared subset | self | agree on the overlapping domain |

```vetra
$test: "golden_python_whitespace_and_boundaries" {
    # PY_WHITESPACE enumeration against the verified 29-member set
    $var: u64 n <- 0u64;
    for (cp in 0..0x110000u32) {
        $var: Option[char32] c <- char32::from_u32(cp);
        if (c.is_some() && isspace(c.unwrap().to_string().as_view())) { n <- n + 1u64; }
    }
    $assert(n == 29u64);
    $assert(splitlines("a\x1cb\x85c\U{2028}d", true).collect().len() == 4u64);
    $assert(splitlines("a\x1fb", false).collect().len() == 1u64);                    # U+001F is not a boundary
    $assert(strip("\x1f\U{00A0} x \U{3000}", none) == "x");
}

$test: "golden_c_conversion_vectors" {
    $assert(strtol("  -0x1fz", 0u32).value == -31i64);
    $assert(strtol("0x", 16u32).consumed == 1u64 && strtol("0x", 16u32).value == 0i64);
    $assert(strtol("abc", 10u32).status == strto_status::no_digits);
    $assert(strtol("- 5", 10u32).status == strto_status::no_digits);
    $assert(strtod("-INFINITY!").consumed == 9u64 && strtod("infin").consumed == 3u64);
    $assert(strtod("1e999").status == strto_status::out_of_range);
    $assert(strtod("4.9e-324").status == strto_status::subnormal_inexact);
    $assert(strtod("0x.8").value == 0.5f64 && strtod("0x").consumed == 1u64);
    $var: $arr[u8, 32] b <- [0u8; 32];
    $assert(strfromd(&mut b, "%.3f", 3.14159f64) == Ok(5u64));
    $assert(strfromd(&mut b, "%.2Lf", 2.5f64).is_err());                              # length modifier: ERR_STR_006
}
```

---

# 27. BENCHMARKS

```vetra
$bench: "pystr_upper_ascii_1mib"(iterations: 100, warmup: 5) {
    $var: String s <- String::repeat("hello world, ", 80660u64);
    black_box(upper(s.as_view()));
}

$bench: "pystr_lower_unicode_final_sigma_1mib"(iterations: 50, warmup: 5) {
    $var: String s <- String::repeat("\U{0391}\U{03A3}\U{0391} \U{03A3} ", 100000u64);
    black_box(lower(s.as_view()));
}

$bench: "pystr_split_whitespace_1mib"(iterations: 100, warmup: 5) {
    $var: String s <- String::repeat("alpha  beta\tgamma\n", 58254u64);
    black_box(split(s.as_view(), none, -1i64).count());
}

$bench: "pystr_find_two_way_worst_1mib"(iterations: 100, warmup: 5) {
    $var: String h <- String::repeat("a", 1048576u64);
    black_box(find(h.as_view(), "aaaaaaaaab", py_bounds::all()));
}

$bench: "cstring_strtok_vs_split_1mib"(iterations: 100, warmup: 5) {
    $var: String s <- String::repeat("a,b;;c ", 149796u64);
    $var: str_tok_state st <- str_tok_state::new(s.as_view());
    $var: u64 k <- 0u64;
    while (str_tok_next(&mut st, " ,;").is_some()) { k <- k + 1u64; }
    black_box(k);
}

$bench: "cstdlib_strtod_vs_from_chars_1m"(iterations: 20, warmup: 3) {
    $var: u64 acc <- 0u64;
    for (i in 0..1000000u64) {
        acc <- acc + strtod("3.141592653589793").consumed;
    }
    black_box(acc);
}

$bench: "pyunicodedata_nfc_1mib"(iterations: 50, warmup: 5) {
    $var: String s <- String::repeat("e\U{0301}a\U{0323}\U{0301} ", 100000u64);
    black_box(normalize(normalization_form::nfc, s.as_view()));
}
```

Targets (informative, `$release`, x86-64 AVX2): ASCII `upper/lower` at memory bandwidth (`>= 8` GB/s per core), `split` and `find` `O(n)` without a quadratic case (the Two-Way worst-case bench must stay within 2x of the random-text bench), `lower` with Unicode and final sigma `>= 400` MB/s, `strtod` within 1.2x of `from_chars_float`, `normalize(nfc)` of already-NFC text `>= 1` GB/s via quick check. Verify with the fuzz and differential suites of Section 26.

---

# 28. API INDEX

Every function, constant and type-bearing entry of the family tables, in section order. *Status*: `declared` (new in this document), `reused` (defined in the cross-linked base library, listed for coverage), `not provided` (with the replacement in the family table).

| Vetra name | Namespace | Source symbol | Section | Status |
| :--- | :--- | :--- | :-: | :--- |
| `ascii_is_alnum` | `cctype` | `isalnum` | 13 | declared |
| `ascii_is_alpha` | `cctype` | `isalpha` | 13 | declared |
| `ascii_is_blank` | `cctype` | `isblank` | 13 | declared |
| `ascii_is_cntrl` | `cctype` | `iscntrl` | 13 | declared |
| `ascii_is_digit` | `cctype` | `isdigit` | 13 | declared |
| `ascii_is_graph` | `cctype` | `isgraph` | 13 | declared |
| `ascii_is_lower` | `cctype` | `islower` | 13 | declared |
| `ascii_is_print` | `cctype` | `isprint` | 13 | declared |
| `ascii_is_punct` | `cctype` | `ispunct` | 13 | declared |
| `ascii_is_space` | `cctype` | `isspace` | 13 | declared |
| `ascii_is_upper` | `cctype` | `isupper` | 13 | declared |
| `ascii_is_xdigit` | `cctype` | `isxdigit` | 13 | declared |
| `ascii_to_lower` | `cctype` | `tolower` | 13 | declared |
| `ascii_to_upper` | `cctype` | `toupper` | 13 | declared |
| `ascii_is_ascii` | `cctype` | `isascii / toascii / isalnum_l ...` | 13 | declared |
| `wcs_len` | `cwchar` | `wcslen` | 14 | declared |
| `wcs_len_nul_n` | `cwchar` | `wcsnlen` | 14 | declared |
| `wcs_copy_into` | `cwchar` | `wcscpy` | 14 | not provided |
| `wcs_copy_padded` | `cwchar` | `wcsncpy` | 14 | declared |
| `wcs_append_into` | `cwchar` | `wcscat` | 14 | not provided |
| `wcs_append_n` | `cwchar` | `wcsncat` | 14 | declared |
| `wcs_cmp` | `cwchar` | `wcscmp` | 14 | declared |
| `wcs_cmp_n` | `cwchar` | `wcsncmp` | 14 | declared |
| `collate_cmp_wide` | `cwchar` | `wcscoll` | 14 | declared |
| `sort_key_wide` | `cwchar` | `wcsxfrm` | 14 | declared |
| `wcs_find` | `cwchar` | `wcschr` | 14 | declared |
| `wcs_rfind` | `cwchar` | `wcsrchr` | 14 | declared |
| `wcs_span` | `cwchar` | `wcsspn` | 14 | declared |
| `wcs_cspan` | `cwchar` | `wcscspn` | 14 | declared |
| `wcs_find_any_of` | `cwchar` | `wcspbrk` | 14 | declared |
| `wcs_find_str` | `cwchar` | `wcsstr` | 14 | declared |
| `wcs_tok_next` | `cwchar` | `wcstok` | 14 | declared |
| `wmem_copy` | `cwchar` | `wmemcpy` | 14 | declared |
| `wmem_move` | `cwchar` | `wmemmove` | 14 | declared |
| `wmem_set` | `cwchar` | `wmemset` | 14 | declared |
| `wmem_cmp` | `cwchar` | `wmemcmp` | 14 | declared |
| `wmem_chr` | `cwchar` | `wmemchr` | 14 | declared |
| `wcs_dup` | `cwchar` | `wcsdup / wcpcpy / wcpncpy` | 14 | declared |
| `wcs_cmp_ignore_case` | `cwchar` | `wcscasecmp / wcsncasecmp` | 14 | declared |
| `wcs_copy_trunc` | `cwchar` | `wcslcpy / wcslcat` | 14 | declared |
| `decode_utf8_step` | `cwchar` | `mbrtowc` | 14 | declared |
| `encode_utf8_step` | `cwchar` | `wcrtomb` | 14 | declared |
| `utf8_to_scalars` | `cwchar` | `mbstowcs` | 14 | declared |
| `scalars_to_utf8` | `cwchar` | `wcstombs` | 14 | declared |
| `utf8_to_scalars_state` | `cwchar` | `mbsrtowcs / wcsrtombs / mbsnrtowcs / wcsnrtombs` | 14 | declared |
| `byte_to_scalar` | `cwchar` | `btowc` | 14 | declared |
| `scalar_to_byte` | `cwchar` | `wctob` | 14 | declared |
| `mb_state.is_initial` | `cwchar` | `mbsinit` | 14 | declared |
| `utf8_seq_len` | `cwchar` | `mbrlen` | 14 | declared |
| `utf8_seq_len` | `cwchar` | `mblen / mbtowc / wctomb` | 14 | declared |
| `wc_width` | `cwchar` | `wcwidth` | 14 | declared |
| `wcs_width` | `cwchar` | `wcswidth` | 14 | declared |
| `wcs_to_f64` | `cwchar` | `wcstod / wcstof / wcstold / wcstol / wcstoll / wcstoul / wcstoull` | 14 | declared |
| `format_time_wide` | `cwchar` | `wcsftime` | 14 | declared |
| `format_wide` | `cwchar` | `swprintf / vswprintf / swscanf / vswscanf` | 14 | declared |
| `--` | `cwchar` | `fgetwc / fputwc / fgetws / fputws / ungetwc / fwide` | 14 | not provided |
| `wc_is_alnum` | `cwctype` | `iswalnum` | 14 | declared |
| `wc_is_alpha` | `cwctype` | `iswalpha` | 14 | declared |
| `wc_is_blank` | `cwctype` | `iswblank` | 14 | declared |
| `wc_is_cntrl` | `cwctype` | `iswcntrl` | 14 | declared |
| `wc_is_digit` | `cwctype` | `iswdigit` | 14 | declared |
| `wc_is_graph` | `cwctype` | `iswgraph` | 14 | declared |
| `wc_is_lower` | `cwctype` | `iswlower` | 14 | declared |
| `wc_is_print` | `cwctype` | `iswprint` | 14 | declared |
| `wc_is_punct` | `cwctype` | `iswpunct` | 14 | declared |
| `wc_is_space` | `cwctype` | `iswspace` | 14 | declared |
| `wc_is_upper` | `cwctype` | `iswupper` | 14 | declared |
| `wc_is_xdigit` | `cwctype` | `iswxdigit` | 14 | declared |
| `wc_to_lower` | `cwctype` | `towlower` | 14 | declared |
| `wc_to_upper` | `cwctype` | `towupper` | 14 | declared |
| `wc_class_by_name` | `cwctype` | `wctype` | 14 | declared |
| `wc_is_class` | `cwctype` | `iswctype` | 14 | declared |
| `wc_map_by_name` | `cwctype` | `wctrans` | 14 | declared |
| `wc_apply_map` | `cwctype` | `towctrans` | 14 | declared |
| `utf8_decode_unit` | `cuchar` | `mbrtoc8` | 15 | declared |
| `utf8_encode_unit` | `cuchar` | `c8rtomb` | 15 | declared |
| `utf16_decode_unit` | `cuchar` | `mbrtoc16` | 15 | declared |
| `utf16_encode_unit` | `cuchar` | `c16rtomb` | 15 | declared |
| `utf32_decode_unit` | `cuchar` | `mbrtoc32` | 15 | declared |
| `utf32_encode_unit` | `cuchar` | `c32rtomb` | 15 | declared |
| `parse_i32_lossy` | `cstdlib` | `atoi` | 16 | not provided |
| `parse_i64_lossy` | `cstdlib` | `atol` | 16 | not provided |
| `parse_i64_lossy` | `cstdlib` | `atoll` | 16 | not provided |
| `parse_f64_lossy` | `cstdlib` | `atof` | 16 | not provided |
| `strtol` | `cstdlib` | `strtol` | 16 | declared |
| `strtoll` | `cstdlib` | `strtoll` | 16 | declared |
| `strtoul` | `cstdlib` | `strtoul` | 16 | declared |
| `strtoull` | `cstdlib` | `strtoull` | 16 | declared |
| `strtod` | `cstdlib` | `strtod` | 16 | declared |
| `strtof` | `cstdlib` | `strtof` | 16 | declared |
| `strtold` | `cstdlib` | `strtold` | 16 | declared |
| `strfromd` | `cstdlib` | `strfromd` | 16 | declared |
| `strfromf` | `cstdlib` | `strfromf` | 16 | declared |
| `strfroml` | `cstdlib` | `strfroml` | 16 | declared |
| `strtoimax` | `cstdlib` | `strtoimax / strtoumax` | 16 | declared |
| `--` | `cstdio` | `sprintf / vsprintf` | 17 | not provided |
| `snprintf` | `cstdio` | `snprintf / vsnprintf` | 17 | declared |
| `format` | `cstdio` | `asprintf / vasprintf` | 17 | declared |
| `sscan` | `cstdio` | `sscanf / vsscanf` | 17 | declared |
| `snprintf` | `cstdio` | `snprintf_s / sprintf_s / sscanf_s / vsnprintf_s` | 17 | declared |
| `--` | `clocale` | `setlocale` | 18 | not provided |
| `locale.numeric_format` | `clocale` | `localeconv` | 18 | not provided |
| `--` | `clocale` | `newlocale / uselocale / freelocale / duplocale` | 18 | not provided |
| `locale.langinfo` | `clocale` | `nl_langinfo` | 18 | not provided |
| `locale_category` | `clocale` | `LC_ALL / LC_CTYPE / LC_COLLATE / LC_NUMERIC / LC_MONETARY / LC_TIME / LC_MESSAGES` | 18 | declared |
| `mem_eq` | `cstrings` | `bcmp` | 19 | reused |
| `mem_move` | `cstrings` | `bcopy` | 19 | not provided |
| `mem_zero` | `cstrings` | `bzero` | 19 | reused |
| `str_find_byte` | `cstrings` | `index / rindex` | 19 | declared |
| `find_first_set` | `cstrings` | `ffs / ffsl / ffsll` | 19 | declared |
| `compare_ignore_ascii_case` | `cstrings` | `strcasecmp / strncasecmp (+ `_l`)` | 19 | declared |
| `path_basename` | `clibgen` | `basename` | 19 | declared |
| `path_dirname` | `clibgen` | `dirname` | 19 | declared |
| `glob_match_posix` | `cfnmatch` | `fnmatch` | 19 | declared |
| `transcode` | `ciconv` | `iconv_open / iconv / iconv_close` | 19 | declared |
| `regex::compile` | `cregex` | `regcomp / regexec / regerror / regfree` | 19 | declared |
| `see` | `cstdbit` | `stdc_leading_zeros ... stdc_bit_ceil` | 19 | declared |
| `mem_copy` | `cstring` | `memcpy` | 11 | reused |
| `mem_move` | `cstring` | `memmove` | 11 | reused |
| `mem_set` | `cstring` | `memset` | 11 | reused |
| `mem_cmp` | `cstring` | `memcmp` | 11 | reused |
| `mem_chr` | `cstring` | `memchr` | 11 | reused |
| `mem_copy_until` | `cstring` | `memccpy` | 11 | reused |
| `str_copy_into` | `cstring` | `strcpy` | 11 | not provided |
| `str_copy_padded` | `cstring` | `strncpy` | 11 | declared |
| `str_append_into` | `cstring` | `strcat` | 11 | not provided |
| `str_append_n` | `cstring` | `strncat` | 11 | declared |
| `str_cmp` | `cstring` | `strcmp` | 11 | declared |
| `str_cmp_n` | `cstring` | `strncmp` | 11 | declared |
| `collate_cmp` | `cstring` | `strcoll` | 11 | declared |
| `sort_key` | `cstring` | `strxfrm` | 11 | declared |
| `str_find_byte` | `cstring` | `strchr` | 11 | declared |
| `str_rfind_byte` | `cstring` | `strrchr` | 11 | declared |
| `span` | `cstring` | `strspn` | 11 | declared |
| `cspan` | `cstring` | `strcspn` | 11 | declared |
| `find_any_of_opt` | `cstring` | `strpbrk` | 11 | declared |
| `find` | `cstring` | `strstr` | 11 | declared |
| `str_tok_next` | `cstring` | `strtok` | 11 | declared |
| `str_tok_next` | `cstring` | `strtok_r` | 11 | declared |
| `byte_len` | `cstring` | `strlen` | 11 | declared |
| `str_len_nul_n` | `cstring` | `strnlen` | 11 | declared |
| `errno_message` | `cstring` | `strerror` | 11 | declared |
| `errno_message_into` | `cstring` | `strerror_r` | 11 | declared |
| `str_dup` | `cstring` | `strdup` | 11 | declared |
| `str_dup_n` | `cstring` | `strndup` | 11 | declared |
| `str_copy_end` | `cstring` | `stpcpy` | 11 | declared |
| `str_copy_padded_end` | `cstring` | `stpncpy` | 11 | declared |
| `str_sep_next` | `cstring` | `strsep` | 11 | declared |
| `str_copy_trunc` | `cstring` | `strlcpy` | 11 | declared |
| `str_append_trunc` | `cstring` | `strlcat` | 11 | declared |
| `compare_ignore_ascii_case` | `cstring` | `strcasecmp` | 11 | declared |
| `compare_ignore_ascii_case_n` | `cstring` | `strncasecmp` | 11 | declared |
| `find_ignore_ascii_case` | `cstring` | `strcasestr` | 11 | declared |
| `mem_search` | `cstring` | `memmem` | 11 | reused |
| `mem_rchr` | `cstring` | `memrchr` | 11 | reused |
| `mem_chr_unbounded` | `cstring` | `rawmemchr` | 11 | not provided |
| `secure_zero` | `cstring` | `explicit_bzero` | 11 | reused |
| `mem_set_explicit` | `cstring` | `memset_explicit` | 11 | reused |
| `signal_message` | `cstring` | `strsignal` | 11 | declared |
| `version_cmp` | `cstring` | `strverscmp` | 11 | declared |
| `mem_copy_end` | `cstring` | `mempcpy` | 11 | declared |
| `str_find_byte_or_end` | `cstring` | `strchrnul` | 11 | declared |
| `collate_cmp` | `cstring` | `strcoll_l / strxfrm_l` | 11 | declared |
| `--` | `cstring` | `memfrob / strfry` | 11 | not provided |
| `--` | `cstring` | `strrev / stricmp / strlwr / strupr / strnstr / itoa / memdup` | 11 | not provided |
| `mem_copy` | `cannexk` | `memcpy_s` | 12 | not provided |
| `mem_move` | `cannexk` | `memmove_s` | 12 | not provided |
| `mem_set_explicit` | `cannexk` | `memset_s` | 12 | reused |
| `str_copy_into` | `cannexk` | `strcpy_s` | 12 | not provided |
| `str_copy_n_into` | `cannexk` | `strncpy_s` | 12 | not provided |
| `str_append_into` | `cannexk` | `strcat_s` | 12 | not provided |
| `str_append_n` | `cannexk` | `strncat_s` | 12 | not provided |
| `str_len_nul_n` | `cannexk` | `strnlen_s` | 12 | declared |
| `errno_message_into` | `cannexk` | `strerror_s` | 12 | declared |
| `errno_message_len` | `cannexk` | `strerrorlen_s` | 12 | declared |
| `str_tok_next` | `cannexk` | `strtok_s` | 12 | declared |
| `wide` | `cannexk` | `wcscpy_s / wcsncpy_s / wcscat_s / wcsncat_s / wcsnlen_s / wmemcpy_s / wmemmove_s / wcstok_s` | 12 | not provided |
| `--` | `cannexk` | `set_constraint_handler_s / abort_handler_s / ignore_handler_s / constraint_handler_t` | 12 | not provided |
| `snprintf` | `cannexk` | `gets_s / sprintf_s / snprintf_s / sscanf_s / vsnprintf_s` | 12 | declared |
| `ASCII_LETTERS:` | `pystring` | `string.ascii_letters` | 6 | declared |
| `ASCII_LOWERCASE:` | `pystring` | `string.ascii_lowercase` | 6 | declared |
| `ASCII_UPPERCASE:` | `pystring` | `string.ascii_uppercase` | 6 | declared |
| `DIGITS:` | `pystring` | `string.digits` | 6 | declared |
| `HEX_DIGITS:` | `pystring` | `string.hexdigits` | 6 | declared |
| `OCT_DIGITS:` | `pystring` | `string.octdigits` | 6 | declared |
| `PUNCTUATION:` | `pystring` | `string.punctuation` | 6 | declared |
| `WHITESPACE:` | `pystring` | `string.whitespace` | 6 | declared |
| `PRINTABLE:` | `pystring` | `string.printable` | 6 | declared |
| `capwords` | `pystring` | `string.capwords` | 6 | declared |
| `template::new` | `pystring` | `string.Template` | 6 | declared |
| `template.substitute` | `pystring` | `Template.substitute` | 6 | declared |
| `template.safe_substitute` | `pystring` | `Template.safe_substitute` | 6 | declared |
| `template.get_identifiers` | `pystring` | `Template.get_identifiers` | 6 | declared |
| `template.is_valid` | `pystring` | `Template.is_valid` | 6 | declared |
| `string_formatter` | `pystring` | `string.Formatter` | 6 | declared |
| `wrap` | `pytextwrap` | `textwrap.wrap` | 7 | declared |
| `fill` | `pytextwrap` | `textwrap.fill` | 7 | declared |
| `shorten` | `pytextwrap` | `textwrap.shorten` | 7 | declared |
| `dedent` | `pytextwrap` | `textwrap.dedent` | 7 | declared |
| `indent` | `pytextwrap` | `textwrap.indent` | 7 | declared |
| `text_wrapper` | `pytextwrap` | `textwrap.TextWrapper` | 7 | declared |
| `sequence_matcher` | `pydifflib` | `difflib.SequenceMatcher` | 8 | declared |
| `sequence_matcher.ratio` | `pydifflib` | `SequenceMatcher.ratio` | 8 | declared |
| `sequence_matcher.get_opcodes` | `pydifflib` | `SequenceMatcher.get_opcodes` | 8 | declared |
| `get_close_matches` | `pydifflib` | `difflib.get_close_matches` | 8 | declared |
| `ndiff` | `pydifflib` | `difflib.ndiff` | 8 | declared |
| `unified_diff` | `pydifflib` | `difflib.unified_diff` | 8 | declared |
| `differ::compare` | `pydifflib` | `difflib.Differ / restore` | 8 | declared |
| `is_character_junk` | `pydifflib` | `difflib.IS_CHARACTER_JUNK` | 8 | declared |
| `normalize` | `pyunicodedata` | `unicodedata.normalize` | 9 | declared |
| `is_normalized` | `pyunicodedata` | `unicodedata.is_normalized` | 9 | declared |
| `category` | `pyunicodedata` | `unicodedata.category` | 9 | declared |
| `name` | `pyunicodedata` | `unicodedata.name` | 9 | declared |
| `lookup` | `pyunicodedata` | `unicodedata.lookup` | 9 | declared |
| `east_asian_width` | `pyunicodedata` | `unicodedata.east_asian_width` | 9 | declared |
| `combining` | `pyunicodedata` | `unicodedata.combining` | 9 | declared |
| `bidirectional` | `pyunicodedata` | `unicodedata.bidirectional` | 9 | declared |
| `mirrored` | `pyunicodedata` | `unicodedata.mirrored` | 9 | declared |
| `decomposition` | `pyunicodedata` | `unicodedata.decomposition` | 9 | declared |
| `numeric` | `pyunicodedata` | `unicodedata.numeric` | 9 | declared |
| `digit` | `pyunicodedata` | `unicodedata.digit` | 9 | declared |
| `decimal` | `pyunicodedata` | `unicodedata.decimal` | 9 | declared |
| `UNICODE_VERSION:` | `pyunicodedata` | `unicodedata.unidata_version` | 9 | declared |
| `shell_split` | `pyshlex` | `shlex.split` | 10 | declared |
| `shell_quote` | `pyshlex` | `shlex.quote` | 10 | declared |
| `shell_join` | `pyshlex` | `shlex.join` | 10 | declared |
| `shell_lexer` | `pyshlex` | `shlex.shlex` | 10 | declared |
| `glob_match_case` | `pyfnmatch` | `fnmatch.fnmatchcase` | 10 | declared |
| `glob_match` | `pyfnmatch` | `fnmatch.fnmatch` | 10 | declared |
| `glob_filter` | `pyfnmatch` | `fnmatch.filter` | 10 | declared |
| `glob_to_regex` | `pyfnmatch` | `fnmatch.translate` | 10 | declared |
| `capitalize` | `pybytes` | `bytes.capitalize` | 5.1 | declared |
| `center` | `pybytes` | `bytes.center` | 5.1 | declared |
| `count` | `pybytes` | `bytes.count` | 5.1 | declared |
| `decode` | `pybytes` | `bytes.decode` | 5.1 | declared |
| `endswith` | `pybytes` | `bytes.endswith` | 5.1 | declared |
| `expandtabs` | `pybytes` | `bytes.expandtabs` | 5.1 | declared |
| `find` | `pybytes` | `bytes.find` | 5.1 | declared |
| `hex` | `pybytes` | `bytes.hex` | 5.1 | declared |
| `index` | `pybytes` | `bytes.index` | 5.1 | declared |
| `isalnum` | `pybytes` | `bytes.isalnum` | 5.1 | declared |
| `isalpha` | `pybytes` | `bytes.isalpha` | 5.1 | declared |
| `isascii` | `pybytes` | `bytes.isascii` | 5.1 | declared |
| `isdigit` | `pybytes` | `bytes.isdigit` | 5.1 | declared |
| `islower` | `pybytes` | `bytes.islower` | 5.1 | declared |
| `isspace` | `pybytes` | `bytes.isspace` | 5.1 | declared |
| `istitle` | `pybytes` | `bytes.istitle` | 5.1 | declared |
| `isupper` | `pybytes` | `bytes.isupper` | 5.1 | declared |
| `join` | `pybytes` | `bytes.join` | 5.1 | declared |
| `ljust` | `pybytes` | `bytes.ljust` | 5.1 | declared |
| `lower` | `pybytes` | `bytes.lower` | 5.1 | declared |
| `lstrip` | `pybytes` | `bytes.lstrip` | 5.1 | declared |
| `maketrans` | `pybytes` | `bytes.maketrans` | 5.1 | declared |
| `partition` | `pybytes` | `bytes.partition` | 5.1 | declared |
| `removeprefix` | `pybytes` | `bytes.removeprefix` | 5.1 | declared |
| `removesuffix` | `pybytes` | `bytes.removesuffix` | 5.1 | declared |
| `replace` | `pybytes` | `bytes.replace` | 5.1 | declared |
| `rfind` | `pybytes` | `bytes.rfind` | 5.1 | declared |
| `rindex` | `pybytes` | `bytes.rindex` | 5.1 | declared |
| `rjust` | `pybytes` | `bytes.rjust` | 5.1 | declared |
| `rpartition` | `pybytes` | `bytes.rpartition` | 5.1 | declared |
| `rsplit` | `pybytes` | `bytes.rsplit` | 5.1 | declared |
| `rstrip` | `pybytes` | `bytes.rstrip` | 5.1 | declared |
| `split` | `pybytes` | `bytes.split` | 5.1 | declared |
| `splitlines` | `pybytes` | `bytes.splitlines` | 5.1 | declared |
| `startswith` | `pybytes` | `bytes.startswith` | 5.1 | declared |
| `strip` | `pybytes` | `bytes.strip` | 5.1 | declared |
| `swapcase` | `pybytes` | `bytes.swapcase` | 5.1 | declared |
| `title` | `pybytes` | `bytes.title` | 5.1 | declared |
| `translate` | `pybytes` | `bytes.translate` | 5.1 | declared |
| `upper` | `pybytes` | `bytes.upper` | 5.1 | declared |
| `zfill` | `pybytes` | `bytes.zfill` | 5.1 | declared |
| `from_hex` | `pybytes` | `bytes.fromhex` | 5.1 | declared |
| `append` | `pybytes` | `bytearray.append` | 5.2 | declared |
| `extend` | `pybytes` | `bytearray.extend` | 5.2 | declared |
| `insert` | `pybytes` | `bytearray.insert` | 5.2 | declared |
| `pop` | `pybytes` | `bytearray.pop` | 5.2 | declared |
| `remove` | `pybytes` | `bytearray.remove` | 5.2 | declared |
| `reverse` | `pybytes` | `bytearray.reverse` | 5.2 | declared |
| `clear` | `pybytes` | `bytearray.clear` | 5.2 | declared |
| `copy` | `pybytes` | `bytearray.copy` | 5.2 | declared |
| `resize` | `pybytes` | `bytearray.resize` | 5.2 | declared |
| `bytes_percent` | `pybytes` | `bytes % (printf)` | 5.2 | declared |
| `bytes_zeroed` | `pybytes` | `bytes(n) / bytes(iterable)` | 5.2 | declared |
| `concat` | `pyops` | `str.__add__ (`+`)` | 3.9 | reused |
| `repeat` | `pyops` | `str.__mul__ (`*`)` | 3.9 | reused |
| `pyformat_percent` | `pyops` | `str.__mod__ (`%`)` | 3.9 | declared |
| `contains` | `pyops` | `str.__contains__ (`in`)` | 3.9 | reused |
| `py_index` | `pyops` | `str.__getitem__ (index, slice)` | 3.9 | declared |
| `compare` | `pyops` | `str.__lt__ / `==` / `<=>`` | 3.9 | reused |
| `hash` | `pyops` | `str.__hash__` | 3.9 | reused |
| `char_count` | `pyops` | `str.__len__ (`len`)` | 3.9 | reused |
| `chars` | `pyops` | `str.__iter__` | 3.9 | reused |
| `to_string` | `pyops` | `str() / `__str__`` | 3.9 | reused |
| `py_repr` | `pyops` | `repr() / `__repr__`` | 3.9 | declared |
| `py_ascii` | `pyops` | `ascii()` | 3.9 | declared |
| `ord` | `pyops` | `ord()` | 3.9 | declared |
| `chr` | `pyops` | `chr()` | 3.9 | declared |
| `isalnum` | `pystr` | `isalnum` | 3.1 | declared |
| `isalpha` | `pystr` | `isalpha` | 3.1 | declared |
| `isascii` | `pystr` | `isascii` | 3.1 | declared |
| `isdecimal` | `pystr` | `isdecimal` | 3.1 | declared |
| `isdigit` | `pystr` | `isdigit` | 3.1 | declared |
| `isidentifier` | `pystr` | `isidentifier` | 3.1 | declared |
| `islower` | `pystr` | `islower` | 3.1 | declared |
| `isnumeric` | `pystr` | `isnumeric` | 3.1 | declared |
| `isspace` | `pystr` | `isspace` | 3.1 | declared |
| `istitle` | `pystr` | `istitle` | 3.1 | declared |
| `isupper` | `pystr` | `isupper` | 3.1 | declared |
| `capitalize` | `pystr` | `capitalize` | 3.2 | declared |
| `casefold` | `pystr` | `casefold` | 3.2 | reused |
| `lower` | `pystr` | `lower` | 3.2 | declared |
| `swapcase` | `pystr` | `swapcase` | 3.2 | declared |
| `title` | `pystr` | `title` | 3.2 | declared |
| `upper` | `pystr` | `upper` | 3.2 | declared |
| `count` | `pystr` | `count` | 3.3 | declared |
| `endswith` | `pystr` | `endswith` | 3.3 | declared |
| `find` | `pystr` | `find` | 3.3 | declared |
| `index` | `pystr` | `index` | 3.3 | declared |
| `rfind` | `pystr` | `rfind` | 3.3 | declared |
| `rindex` | `pystr` | `rindex` | 3.3 | declared |
| `startswith` | `pystr` | `startswith` | 3.3 | declared |
| `join` | `pystr` | `join` | 3.4 | declared |
| `partition` | `pystr` | `partition` | 3.4 | declared |
| `rpartition` | `pystr` | `rpartition` | 3.4 | declared |
| `rsplit` | `pystr` | `rsplit` | 3.4 | declared |
| `split` | `pystr` | `split` | 3.4 | declared |
| `center` | `pystr` | `center` | 3.5 | declared |
| `expandtabs` | `pystr` | `expandtabs` | 3.5 | declared |
| `ljust` | `pystr` | `ljust` | 3.5 | declared |
| `lstrip` | `pystr` | `lstrip` | 3.5 | declared |
| `removeprefix` | `pystr` | `removeprefix` | 3.5 | declared |
| `removesuffix` | `pystr` | `removesuffix` | 3.5 | declared |
| `rjust` | `pystr` | `rjust` | 3.5 | declared |
| `rstrip` | `pystr` | `rstrip` | 3.5 | declared |
| `strip` | `pystr` | `strip` | 3.5 | declared |
| `zfill` | `pystr` | `zfill` | 3.5 | declared |
| `maketrans` | `pystr` | `maketrans` | 3.6 | declared |
| `replace` | `pystr` | `replace` | 3.6 | declared |
| `translate` | `pystr` | `translate` | 3.6 | declared |
| `format` | `pystr` | `format` | 3.7 | declared |
| `format_map` | `pystr` | `format_map` | 3.7 | declared |
| `encode` | `pystr` | `encode` | 3.8 | declared |
| `isprintable` | `pystr` | `isprintable` | 3.1 | declared |
| `splitlines` | `pystr` | `splitlines` | 3.4 | declared |

Total: 345 entries (several entries cover a group of source symbols joined by ` / `; the coverage matrix expands them).

---
# 29. COVERAGE MATRIX

One row per source symbol (a group joined by `/` in the family tables is expanded). *Status*: `covered` (Vetra function of the same behaviour), `mapped` (existing base-library function, same behaviour), `not provided` (reason in the family table).

| Source symbol | Family | Vetra | Section | Status |
| :--- | :--- | :--- | :-: | :--- |
| `isalnum` | C <ctype.h> | `ascii_is_alnum` | 13 | covered |
| `isalpha` | C <ctype.h> | `ascii_is_alpha` | 13 | covered |
| `isblank` | C <ctype.h> | `ascii_is_blank` | 13 | covered |
| `iscntrl` | C <ctype.h> | `ascii_is_cntrl` | 13 | covered |
| `isdigit` | C <ctype.h> | `ascii_is_digit` | 13 | covered |
| `isgraph` | C <ctype.h> | `ascii_is_graph` | 13 | covered |
| `islower` | C <ctype.h> | `ascii_is_lower` | 13 | covered |
| `isprint` | C <ctype.h> | `ascii_is_print` | 13 | covered |
| `ispunct` | C <ctype.h> | `ascii_is_punct` | 13 | covered |
| `isspace` | C <ctype.h> | `ascii_is_space` | 13 | covered |
| `isupper` | C <ctype.h> | `ascii_is_upper` | 13 | covered |
| `isxdigit` | C <ctype.h> | `ascii_is_xdigit` | 13 | covered |
| `tolower` | C <ctype.h> | `ascii_to_lower` | 13 | covered |
| `toupper` | C <ctype.h> | `ascii_to_upper` | 13 | covered |
| `isascii` | C <ctype.h> | `ascii_is_ascii` | 13 | covered |
| `toascii` | C <ctype.h> | `ascii_is_ascii` | 13 | covered |
| `isalnum_l` | C <ctype.h> | `ascii_is_ascii` | 13 | covered |
| `wcslen` | C <wchar.h> | `wcs_len` | 14 | covered |
| `wcsnlen` | C <wchar.h> | `wcs_len_nul_n` | 14 | covered |
| `wcscpy` | C <wchar.h> | `wcs_copy_into` | 14 | not provided |
| `wcsncpy` | C <wchar.h> | `wcs_copy_padded` | 14 | covered |
| `wcscat` | C <wchar.h> | `wcs_append_into` | 14 | not provided |
| `wcsncat` | C <wchar.h> | `wcs_append_n` | 14 | covered |
| `wcscmp` | C <wchar.h> | `wcs_cmp` | 14 | covered |
| `wcsncmp` | C <wchar.h> | `wcs_cmp_n` | 14 | covered |
| `wcscoll` | C <wchar.h> | `collate_cmp_wide` | 14 | covered |
| `wcsxfrm` | C <wchar.h> | `sort_key_wide` | 14 | covered |
| `wcschr` | C <wchar.h> | `wcs_find` | 14 | covered |
| `wcsrchr` | C <wchar.h> | `wcs_rfind` | 14 | covered |
| `wcsspn` | C <wchar.h> | `wcs_span` | 14 | covered |
| `wcscspn` | C <wchar.h> | `wcs_cspan` | 14 | covered |
| `wcspbrk` | C <wchar.h> | `wcs_find_any_of` | 14 | covered |
| `wcsstr` | C <wchar.h> | `wcs_find_str` | 14 | covered |
| `wcstok` | C <wchar.h> | `wcs_tok_next` | 14 | covered |
| `wmemcpy` | C <wchar.h> | `wmem_copy` | 14 | covered |
| `wmemmove` | C <wchar.h> | `wmem_move` | 14 | covered |
| `wmemset` | C <wchar.h> | `wmem_set` | 14 | covered |
| `wmemcmp` | C <wchar.h> | `wmem_cmp` | 14 | covered |
| `wmemchr` | C <wchar.h> | `wmem_chr` | 14 | covered |
| `wcsdup` | C <wchar.h> | `wcs_dup` | 14 | covered |
| `wcpcpy` | C <wchar.h> | `wcs_dup` | 14 | covered |
| `wcpncpy` | C <wchar.h> | `wcs_dup` | 14 | covered |
| `wcscasecmp` | C <wchar.h> | `wcs_cmp_ignore_case` | 14 | covered |
| `wcsncasecmp` | C <wchar.h> | `wcs_cmp_ignore_case` | 14 | covered |
| `wcslcpy` | C <wchar.h> | `wcs_copy_trunc` | 14 | covered |
| `wcslcat` | C <wchar.h> | `wcs_copy_trunc` | 14 | covered |
| `mbrtowc` | C <wchar.h> | `decode_utf8_step` | 14 | covered |
| `wcrtomb` | C <wchar.h> | `encode_utf8_step` | 14 | covered |
| `mbstowcs` | C <wchar.h> | `utf8_to_scalars` | 14 | covered |
| `wcstombs` | C <wchar.h> | `scalars_to_utf8` | 14 | covered |
| `mbsrtowcs` | C <wchar.h> | `utf8_to_scalars_state` | 14 | covered |
| `wcsrtombs` | C <wchar.h> | `utf8_to_scalars_state` | 14 | covered |
| `mbsnrtowcs` | C <wchar.h> | `utf8_to_scalars_state` | 14 | covered |
| `wcsnrtombs` | C <wchar.h> | `utf8_to_scalars_state` | 14 | covered |
| `btowc` | C <wchar.h> | `byte_to_scalar` | 14 | covered |
| `wctob` | C <wchar.h> | `scalar_to_byte` | 14 | covered |
| `mbsinit` | C <wchar.h> | `mb_state.is_initial` | 14 | covered |
| `mbrlen` | C <wchar.h> | `utf8_seq_len` | 14 | covered |
| `mblen` | C <wchar.h> | `utf8_seq_len` | 14 | covered |
| `mbtowc` | C <wchar.h> | `utf8_seq_len` | 14 | covered |
| `wctomb` | C <wchar.h> | `utf8_seq_len` | 14 | covered |
| `wcwidth` | C <wchar.h> | `wc_width` | 14 | covered |
| `wcswidth` | C <wchar.h> | `wcs_width` | 14 | covered |
| `wcstod` | C <wchar.h> | `wcs_to_f64` | 14 | covered |
| `wcstof` | C <wchar.h> | `wcs_to_f64` | 14 | covered |
| `wcstold` | C <wchar.h> | `wcs_to_f64` | 14 | covered |
| `wcstol` | C <wchar.h> | `wcs_to_f64` | 14 | covered |
| `wcstoll` | C <wchar.h> | `wcs_to_f64` | 14 | covered |
| `wcstoul` | C <wchar.h> | `wcs_to_f64` | 14 | covered |
| `wcstoull` | C <wchar.h> | `wcs_to_f64` | 14 | covered |
| `wcsftime` | C <wchar.h> | `format_time_wide` | 14 | covered |
| `swprintf` | C <wchar.h> | `format_wide` | 14 | covered |
| `vswprintf` | C <wchar.h> | `format_wide` | 14 | covered |
| `swscanf` | C <wchar.h> | `format_wide` | 14 | covered |
| `vswscanf` | C <wchar.h> | `format_wide` | 14 | covered |
| `fgetwc` | C <wchar.h> | `--` | 14 | not provided |
| `fputwc` | C <wchar.h> | `--` | 14 | not provided |
| `fgetws` | C <wchar.h> | `--` | 14 | not provided |
| `fputws` | C <wchar.h> | `--` | 14 | not provided |
| `ungetwc` | C <wchar.h> | `--` | 14 | not provided |
| `fwide` | C <wchar.h> | `--` | 14 | not provided |
| `iswalnum` | C <wctype.h> | `wc_is_alnum` | 14 | covered |
| `iswalpha` | C <wctype.h> | `wc_is_alpha` | 14 | covered |
| `iswblank` | C <wctype.h> | `wc_is_blank` | 14 | covered |
| `iswcntrl` | C <wctype.h> | `wc_is_cntrl` | 14 | covered |
| `iswdigit` | C <wctype.h> | `wc_is_digit` | 14 | covered |
| `iswgraph` | C <wctype.h> | `wc_is_graph` | 14 | covered |
| `iswlower` | C <wctype.h> | `wc_is_lower` | 14 | covered |
| `iswprint` | C <wctype.h> | `wc_is_print` | 14 | covered |
| `iswpunct` | C <wctype.h> | `wc_is_punct` | 14 | covered |
| `iswspace` | C <wctype.h> | `wc_is_space` | 14 | covered |
| `iswupper` | C <wctype.h> | `wc_is_upper` | 14 | covered |
| `iswxdigit` | C <wctype.h> | `wc_is_xdigit` | 14 | covered |
| `towlower` | C <wctype.h> | `wc_to_lower` | 14 | covered |
| `towupper` | C <wctype.h> | `wc_to_upper` | 14 | covered |
| `wctype` | C <wctype.h> | `wc_class_by_name` | 14 | covered |
| `iswctype` | C <wctype.h> | `wc_is_class` | 14 | covered |
| `wctrans` | C <wctype.h> | `wc_map_by_name` | 14 | covered |
| `towctrans` | C <wctype.h> | `wc_apply_map` | 14 | covered |
| `mbrtoc8` | C <uchar.h> | `utf8_decode_unit` | 15 | covered |
| `c8rtomb` | C <uchar.h> | `utf8_encode_unit` | 15 | covered |
| `mbrtoc16` | C <uchar.h> | `utf16_decode_unit` | 15 | covered |
| `c16rtomb` | C <uchar.h> | `utf16_encode_unit` | 15 | covered |
| `mbrtoc32` | C <uchar.h> | `utf32_decode_unit` | 15 | covered |
| `c32rtomb` | C <uchar.h> | `utf32_encode_unit` | 15 | covered |
| `atoi` | C <stdlib.h> | `parse_i32_lossy` | 16 | not provided |
| `atol` | C <stdlib.h> | `parse_i64_lossy` | 16 | not provided |
| `atoll` | C <stdlib.h> | `parse_i64_lossy` | 16 | not provided |
| `atof` | C <stdlib.h> | `parse_f64_lossy` | 16 | not provided |
| `strtol` | C <stdlib.h> | `strtol` | 16 | covered |
| `strtoll` | C <stdlib.h> | `strtoll` | 16 | covered |
| `strtoul` | C <stdlib.h> | `strtoul` | 16 | covered |
| `strtoull` | C <stdlib.h> | `strtoull` | 16 | covered |
| `strtod` | C <stdlib.h> | `strtod` | 16 | covered |
| `strtof` | C <stdlib.h> | `strtof` | 16 | covered |
| `strtold` | C <stdlib.h> | `strtold` | 16 | covered |
| `strfromd` | C <stdlib.h> | `strfromd` | 16 | covered |
| `strfromf` | C <stdlib.h> | `strfromf` | 16 | covered |
| `strfroml` | C <stdlib.h> | `strfroml` | 16 | covered |
| `strtoimax` | C <stdlib.h> | `strtoimax` | 16 | covered |
| `strtoumax` | C <stdlib.h> | `strtoimax` | 16 | covered |
| `sprintf` | C <stdio.h> | `--` | 17 | not provided |
| `vsprintf` | C <stdio.h> | `--` | 17 | not provided |
| `snprintf` | C <stdio.h> | `snprintf` | 17 | covered |
| `vsnprintf` | C <stdio.h> | `snprintf` | 17 | covered |
| `asprintf` | C <stdio.h> | `format` | 17 | covered |
| `vasprintf` | C <stdio.h> | `format` | 17 | covered |
| `sscanf` | C <stdio.h> | `sscan` | 17 | covered |
| `vsscanf` | C <stdio.h> | `sscan` | 17 | covered |
| `snprintf_s` | C <stdio.h> | `snprintf` | 17 | covered |
| `sprintf_s` | C <stdio.h> | `snprintf` | 17 | covered |
| `sscanf_s` | C <stdio.h> | `snprintf` | 17 | covered |
| `vsnprintf_s` | C <stdio.h> | `snprintf` | 17 | covered |
| `setlocale` | C <locale.h> | `--` | 18 | not provided |
| `localeconv` | C <locale.h> | `locale.numeric_format` | 18 | not provided |
| `newlocale` | C <locale.h> | `--` | 18 | not provided |
| `uselocale` | C <locale.h> | `--` | 18 | not provided |
| `freelocale` | C <locale.h> | `--` | 18 | not provided |
| `duplocale` | C <locale.h> | `--` | 18 | not provided |
| `nl_langinfo` | C <locale.h> | `locale.langinfo` | 18 | not provided |
| `LC_ALL` | C <locale.h> | `locale_category` | 18 | covered |
| `LC_CTYPE` | C <locale.h> | `locale_category` | 18 | covered |
| `LC_COLLATE` | C <locale.h> | `locale_category` | 18 | covered |
| `LC_NUMERIC` | C <locale.h> | `locale_category` | 18 | covered |
| `LC_MONETARY` | C <locale.h> | `locale_category` | 18 | covered |
| `LC_TIME` | C <locale.h> | `locale_category` | 18 | covered |
| `LC_MESSAGES` | C <locale.h> | `locale_category` | 18 | covered |
| `bcmp` | POSIX <strings.h> | `mem_eq` | 19 | mapped |
| `bcopy` | POSIX <strings.h> | `mem_move` | 19 | not provided |
| `bzero` | POSIX <strings.h> | `mem_zero` | 19 | mapped |
| `index` | POSIX <strings.h> | `str_find_byte` | 19 | covered |
| `rindex` | POSIX <strings.h> | `str_find_byte` | 19 | covered |
| `ffs` | POSIX <strings.h> | `find_first_set` | 19 | covered |
| `ffsl` | POSIX <strings.h> | `find_first_set` | 19 | covered |
| `ffsll` | POSIX <strings.h> | `find_first_set` | 19 | covered |
| `strcasecmp` | POSIX <strings.h> | `compare_ignore_ascii_case` | 19 | covered |
| `strncasecmp` | POSIX <strings.h> | `compare_ignore_ascii_case` | 19 | covered |
| `basename` | POSIX <libgen.h> | `path_basename` | 19 | covered |
| `dirname` | POSIX <libgen.h> | `path_dirname` | 19 | covered |
| `fnmatch` | POSIX <fnmatch.h> | `glob_match_posix` | 19 | covered |
| `iconv_open` | POSIX <iconv.h> | `transcode` | 19 | covered |
| `iconv` | POSIX <iconv.h> | `transcode` | 19 | covered |
| `iconv_close` | POSIX <iconv.h> | `transcode` | 19 | covered |
| `regcomp` | POSIX <regex.h> | `regex::compile` | 19 | covered |
| `regexec` | POSIX <regex.h> | `regex::compile` | 19 | covered |
| `regerror` | POSIX <regex.h> | `regex::compile` | 19 | covered |
| `regfree` | POSIX <regex.h> | `regex::compile` | 19 | covered |
| `stdc_leading_zeros stdc_bit_ceil` | C23 <stdbit.h> | `see` | 19 | covered |
| `memcpy` | C <string.h> | `mem_copy` | 11 | mapped |
| `memmove` | C <string.h> | `mem_move` | 11 | mapped |
| `memset` | C <string.h> | `mem_set` | 11 | mapped |
| `memcmp` | C <string.h> | `mem_cmp` | 11 | mapped |
| `memchr` | C <string.h> | `mem_chr` | 11 | mapped |
| `memccpy` | C <string.h> | `mem_copy_until` | 11 | mapped |
| `strcpy` | C <string.h> | `str_copy_into` | 11 | not provided |
| `strncpy` | C <string.h> | `str_copy_padded` | 11 | covered |
| `strcat` | C <string.h> | `str_append_into` | 11 | not provided |
| `strncat` | C <string.h> | `str_append_n` | 11 | covered |
| `strcmp` | C <string.h> | `str_cmp` | 11 | covered |
| `strncmp` | C <string.h> | `str_cmp_n` | 11 | covered |
| `strcoll` | C <string.h> | `collate_cmp` | 11 | covered |
| `strxfrm` | C <string.h> | `sort_key` | 11 | covered |
| `strchr` | C <string.h> | `str_find_byte` | 11 | covered |
| `strrchr` | C <string.h> | `str_rfind_byte` | 11 | covered |
| `strspn` | C <string.h> | `span` | 11 | covered |
| `strcspn` | C <string.h> | `cspan` | 11 | covered |
| `strpbrk` | C <string.h> | `find_any_of_opt` | 11 | covered |
| `strstr` | C <string.h> | `find` | 11 | covered |
| `strtok` | C <string.h> | `str_tok_next` | 11 | covered |
| `strtok_r` | C <string.h> | `str_tok_next` | 11 | covered |
| `strlen` | C <string.h> | `byte_len` | 11 | covered |
| `strnlen` | C <string.h> | `str_len_nul_n` | 11 | covered |
| `strerror` | C <string.h> | `errno_message` | 11 | covered |
| `strerror_r` | C <string.h> | `errno_message_into` | 11 | covered |
| `strdup` | C <string.h> | `str_dup` | 11 | covered |
| `strndup` | C <string.h> | `str_dup_n` | 11 | covered |
| `stpcpy` | C <string.h> | `str_copy_end` | 11 | covered |
| `stpncpy` | C <string.h> | `str_copy_padded_end` | 11 | covered |
| `strsep` | C <string.h> | `str_sep_next` | 11 | covered |
| `strlcpy` | C <string.h> | `str_copy_trunc` | 11 | covered |
| `strlcat` | C <string.h> | `str_append_trunc` | 11 | covered |
| `strcasecmp` | C <string.h> | `compare_ignore_ascii_case` | 11 | covered |
| `strncasecmp` | C <string.h> | `compare_ignore_ascii_case_n` | 11 | covered |
| `strcasestr` | C <string.h> | `find_ignore_ascii_case` | 11 | covered |
| `memmem` | C <string.h> | `mem_search` | 11 | mapped |
| `memrchr` | C <string.h> | `mem_rchr` | 11 | mapped |
| `rawmemchr` | C <string.h> | `mem_chr_unbounded` | 11 | not provided |
| `explicit_bzero` | C <string.h> | `secure_zero` | 11 | mapped |
| `memset_explicit` | C <string.h> | `mem_set_explicit` | 11 | mapped |
| `strsignal` | C <string.h> | `signal_message` | 11 | covered |
| `strverscmp` | C <string.h> | `version_cmp` | 11 | covered |
| `mempcpy` | C <string.h> | `mem_copy_end` | 11 | covered |
| `strchrnul` | C <string.h> | `str_find_byte_or_end` | 11 | covered |
| `strcoll_l` | C <string.h> | `collate_cmp` | 11 | covered |
| `strxfrm_l` | C <string.h> | `collate_cmp` | 11 | covered |
| `memfrob` | C <string.h> | `--` | 11 | not provided |
| `strfry` | C <string.h> | `--` | 11 | not provided |
| `strrev` | C <string.h> | `--` | 11 | not provided |
| `stricmp` | C <string.h> | `--` | 11 | not provided |
| `strlwr` | C <string.h> | `--` | 11 | not provided |
| `strupr` | C <string.h> | `--` | 11 | not provided |
| `strnstr` | C <string.h> | `--` | 11 | not provided |
| `itoa` | C <string.h> | `--` | 11 | not provided |
| `memdup` | C <string.h> | `--` | 11 | not provided |
| `memcpy_s` | C11 Annex K | `mem_copy` | 12 | not provided |
| `memmove_s` | C11 Annex K | `mem_move` | 12 | not provided |
| `memset_s` | C11 Annex K | `mem_set_explicit` | 12 | mapped |
| `strcpy_s` | C11 Annex K | `str_copy_into` | 12 | not provided |
| `strncpy_s` | C11 Annex K | `str_copy_n_into` | 12 | not provided |
| `strcat_s` | C11 Annex K | `str_append_into` | 12 | not provided |
| `strncat_s` | C11 Annex K | `str_append_n` | 12 | not provided |
| `strnlen_s` | C11 Annex K | `str_len_nul_n` | 12 | covered |
| `strerror_s` | C11 Annex K | `errno_message_into` | 12 | covered |
| `strerrorlen_s` | C11 Annex K | `errno_message_len` | 12 | covered |
| `strtok_s` | C11 Annex K | `str_tok_next` | 12 | covered |
| `wcscpy_s` | C11 Annex K | `wide` | 12 | not provided |
| `wcsncpy_s` | C11 Annex K | `wide` | 12 | not provided |
| `wcscat_s` | C11 Annex K | `wide` | 12 | not provided |
| `wcsncat_s` | C11 Annex K | `wide` | 12 | not provided |
| `wcsnlen_s` | C11 Annex K | `wide` | 12 | not provided |
| `wmemcpy_s` | C11 Annex K | `wide` | 12 | not provided |
| `wmemmove_s` | C11 Annex K | `wide` | 12 | not provided |
| `wcstok_s` | C11 Annex K | `wide` | 12 | not provided |
| `set_constraint_handler_s` | C11 Annex K | `--` | 12 | not provided |
| `abort_handler_s` | C11 Annex K | `--` | 12 | not provided |
| `ignore_handler_s` | C11 Annex K | `--` | 12 | not provided |
| `constraint_handler_t` | C11 Annex K | `--` | 12 | not provided |
| `gets_s` | C11 Annex K | `snprintf` | 12 | covered |
| `sprintf_s` | C11 Annex K | `snprintf` | 12 | covered |
| `snprintf_s` | C11 Annex K | `snprintf` | 12 | covered |
| `sscanf_s` | C11 Annex K | `snprintf` | 12 | covered |
| `vsnprintf_s` | C11 Annex K | `snprintf` | 12 | covered |
| `string.ascii_letters` | Python string module | `ASCII_LETTERS:` | 6 | covered |
| `string.ascii_lowercase` | Python string module | `ASCII_LOWERCASE:` | 6 | covered |
| `string.ascii_uppercase` | Python string module | `ASCII_UPPERCASE:` | 6 | covered |
| `string.digits` | Python string module | `DIGITS:` | 6 | covered |
| `string.hexdigits` | Python string module | `HEX_DIGITS:` | 6 | covered |
| `string.octdigits` | Python string module | `OCT_DIGITS:` | 6 | covered |
| `string.punctuation` | Python string module | `PUNCTUATION:` | 6 | covered |
| `string.whitespace` | Python string module | `WHITESPACE:` | 6 | covered |
| `string.printable` | Python string module | `PRINTABLE:` | 6 | covered |
| `string.capwords` | Python string module | `capwords` | 6 | covered |
| `string.Template` | Python string module | `template::new` | 6 | covered |
| `Template.substitute` | Python string module | `template.substitute` | 6 | covered |
| `Template.safe_substitute` | Python string module | `template.safe_substitute` | 6 | covered |
| `Template.get_identifiers` | Python string module | `template.get_identifiers` | 6 | covered |
| `Template.is_valid` | Python string module | `template.is_valid` | 6 | covered |
| `string.Formatter` | Python string module | `string_formatter` | 6 | covered |
| `textwrap.wrap` | Python textwrap | `wrap` | 7 | covered |
| `textwrap.fill` | Python textwrap | `fill` | 7 | covered |
| `textwrap.shorten` | Python textwrap | `shorten` | 7 | covered |
| `textwrap.dedent` | Python textwrap | `dedent` | 7 | covered |
| `textwrap.indent` | Python textwrap | `indent` | 7 | covered |
| `textwrap.TextWrapper` | Python textwrap | `text_wrapper` | 7 | covered |
| `difflib.SequenceMatcher` | Python difflib | `sequence_matcher` | 8 | covered |
| `SequenceMatcher.ratio` | Python difflib | `sequence_matcher.ratio` | 8 | covered |
| `SequenceMatcher.get_opcodes` | Python difflib | `sequence_matcher.get_opcodes` | 8 | covered |
| `difflib.get_close_matches` | Python difflib | `get_close_matches` | 8 | covered |
| `difflib.ndiff` | Python difflib | `ndiff` | 8 | covered |
| `difflib.unified_diff` | Python difflib | `unified_diff` | 8 | covered |
| `difflib.Differ` | Python difflib | `differ::compare` | 8 | covered |
| `restore` | Python difflib | `differ::compare` | 8 | covered |
| `difflib.IS_CHARACTER_JUNK` | Python difflib | `is_character_junk` | 8 | covered |
| `unicodedata.normalize` | Python unicodedata | `normalize` | 9 | covered |
| `unicodedata.is_normalized` | Python unicodedata | `is_normalized` | 9 | covered |
| `unicodedata.category` | Python unicodedata | `category` | 9 | covered |
| `unicodedata.name` | Python unicodedata | `name` | 9 | covered |
| `unicodedata.lookup` | Python unicodedata | `lookup` | 9 | covered |
| `unicodedata.east_asian_width` | Python unicodedata | `east_asian_width` | 9 | covered |
| `unicodedata.combining` | Python unicodedata | `combining` | 9 | covered |
| `unicodedata.bidirectional` | Python unicodedata | `bidirectional` | 9 | covered |
| `unicodedata.mirrored` | Python unicodedata | `mirrored` | 9 | covered |
| `unicodedata.decomposition` | Python unicodedata | `decomposition` | 9 | covered |
| `unicodedata.numeric` | Python unicodedata | `numeric` | 9 | covered |
| `unicodedata.digit` | Python unicodedata | `digit` | 9 | covered |
| `unicodedata.decimal` | Python unicodedata | `decimal` | 9 | covered |
| `unicodedata.unidata_version` | Python unicodedata | `UNICODE_VERSION:` | 9 | covered |
| `shlex.split` | Python shlex | `shell_split` | 10 | covered |
| `shlex.quote` | Python shlex | `shell_quote` | 10 | covered |
| `shlex.join` | Python shlex | `shell_join` | 10 | covered |
| `shlex.shlex` | Python shlex | `shell_lexer` | 10 | covered |
| `fnmatch.fnmatchcase` | Python fnmatch | `glob_match_case` | 10 | covered |
| `fnmatch.fnmatch` | Python fnmatch | `glob_match` | 10 | covered |
| `fnmatch.filter` | Python fnmatch | `glob_filter` | 10 | covered |
| `fnmatch.translate` | Python fnmatch | `glob_to_regex` | 10 | covered |
| `bytes.capitalize` | Python bytes/bytearray | `capitalize` | 5.1 | covered |
| `bytes.center` | Python bytes/bytearray | `center` | 5.1 | covered |
| `bytes.count` | Python bytes/bytearray | `count` | 5.1 | covered |
| `bytes.decode` | Python bytes/bytearray | `decode` | 5.1 | covered |
| `bytes.endswith` | Python bytes/bytearray | `endswith` | 5.1 | covered |
| `bytes.expandtabs` | Python bytes/bytearray | `expandtabs` | 5.1 | covered |
| `bytes.find` | Python bytes/bytearray | `find` | 5.1 | covered |
| `bytes.hex` | Python bytes/bytearray | `hex` | 5.1 | covered |
| `bytes.index` | Python bytes/bytearray | `index` | 5.1 | covered |
| `bytes.isalnum` | Python bytes/bytearray | `isalnum` | 5.1 | covered |
| `bytes.isalpha` | Python bytes/bytearray | `isalpha` | 5.1 | covered |
| `bytes.isascii` | Python bytes/bytearray | `isascii` | 5.1 | covered |
| `bytes.isdigit` | Python bytes/bytearray | `isdigit` | 5.1 | covered |
| `bytes.islower` | Python bytes/bytearray | `islower` | 5.1 | covered |
| `bytes.isspace` | Python bytes/bytearray | `isspace` | 5.1 | covered |
| `bytes.istitle` | Python bytes/bytearray | `istitle` | 5.1 | covered |
| `bytes.isupper` | Python bytes/bytearray | `isupper` | 5.1 | covered |
| `bytes.join` | Python bytes/bytearray | `join` | 5.1 | covered |
| `bytes.ljust` | Python bytes/bytearray | `ljust` | 5.1 | covered |
| `bytes.lower` | Python bytes/bytearray | `lower` | 5.1 | covered |
| `bytes.lstrip` | Python bytes/bytearray | `lstrip` | 5.1 | covered |
| `bytes.maketrans` | Python bytes/bytearray | `maketrans` | 5.1 | covered |
| `bytes.partition` | Python bytes/bytearray | `partition` | 5.1 | covered |
| `bytes.removeprefix` | Python bytes/bytearray | `removeprefix` | 5.1 | covered |
| `bytes.removesuffix` | Python bytes/bytearray | `removesuffix` | 5.1 | covered |
| `bytes.replace` | Python bytes/bytearray | `replace` | 5.1 | covered |
| `bytes.rfind` | Python bytes/bytearray | `rfind` | 5.1 | covered |
| `bytes.rindex` | Python bytes/bytearray | `rindex` | 5.1 | covered |
| `bytes.rjust` | Python bytes/bytearray | `rjust` | 5.1 | covered |
| `bytes.rpartition` | Python bytes/bytearray | `rpartition` | 5.1 | covered |
| `bytes.rsplit` | Python bytes/bytearray | `rsplit` | 5.1 | covered |
| `bytes.rstrip` | Python bytes/bytearray | `rstrip` | 5.1 | covered |
| `bytes.split` | Python bytes/bytearray | `split` | 5.1 | covered |
| `bytes.splitlines` | Python bytes/bytearray | `splitlines` | 5.1 | covered |
| `bytes.startswith` | Python bytes/bytearray | `startswith` | 5.1 | covered |
| `bytes.strip` | Python bytes/bytearray | `strip` | 5.1 | covered |
| `bytes.swapcase` | Python bytes/bytearray | `swapcase` | 5.1 | covered |
| `bytes.title` | Python bytes/bytearray | `title` | 5.1 | covered |
| `bytes.translate` | Python bytes/bytearray | `translate` | 5.1 | covered |
| `bytes.upper` | Python bytes/bytearray | `upper` | 5.1 | covered |
| `bytes.zfill` | Python bytes/bytearray | `zfill` | 5.1 | covered |
| `bytes.fromhex` | Python bytes/bytearray | `from_hex` | 5.1 | covered |
| `bytearray.append` | Python bytes/bytearray | `append` | 5.2 | covered |
| `bytearray.extend` | Python bytes/bytearray | `extend` | 5.2 | covered |
| `bytearray.insert` | Python bytes/bytearray | `insert` | 5.2 | covered |
| `bytearray.pop` | Python bytes/bytearray | `pop` | 5.2 | covered |
| `bytearray.remove` | Python bytes/bytearray | `remove` | 5.2 | covered |
| `bytearray.reverse` | Python bytes/bytearray | `reverse` | 5.2 | covered |
| `bytearray.clear` | Python bytes/bytearray | `clear` | 5.2 | covered |
| `bytearray.copy` | Python bytes/bytearray | `copy` | 5.2 | covered |
| `bytearray.resize` | Python bytes/bytearray | `resize` | 5.2 | covered |
| `bytes % (printf)` | Python bytes/bytearray | `bytes_percent` | 5.2 | covered |
| `bytes(n)` | Python bytes/bytearray | `bytes_zeroed` | 5.2 | covered |
| `bytes(iterable)` | Python bytes/bytearray | `bytes_zeroed` | 5.2 | covered |
| `str.__add__ (`+`)` | Python str operator/built-in | `concat` | 3.9 | mapped |
| `str.__mul__ (`*`)` | Python str operator/built-in | `repeat` | 3.9 | mapped |
| `str.__mod__ (`%`)` | Python str operator/built-in | `pyformat_percent` | 3.9 | covered |
| `str.__contains__ (`in`)` | Python str operator/built-in | `contains` | 3.9 | mapped |
| `str.__getitem__ (index, slice)` | Python str operator/built-in | `py_index` | 3.9 | covered |
| `str.__lt__` | Python str operator/built-in | `compare` | 3.9 | mapped |
| ``==`` | Python str operator/built-in | `compare` | 3.9 | mapped |
| ``<=>`` | Python str operator/built-in | `compare` | 3.9 | mapped |
| `str.__hash__` | Python str operator/built-in | `hash` | 3.9 | mapped |
| `str.__len__ (`len`)` | Python str operator/built-in | `char_count` | 3.9 | mapped |
| `str.__iter__` | Python str operator/built-in | `chars` | 3.9 | mapped |
| `str()` | Python str operator/built-in | `to_string` | 3.9 | mapped |
| ``__str__`` | Python str operator/built-in | `to_string` | 3.9 | mapped |
| `repr()` | Python str operator/built-in | `py_repr` | 3.9 | covered |
| ``__repr__`` | Python str operator/built-in | `py_repr` | 3.9 | covered |
| `ascii()` | Python str operator/built-in | `py_ascii` | 3.9 | covered |
| `ord()` | Python str operator/built-in | `ord` | 3.9 | covered |
| `chr()` | Python str operator/built-in | `chr` | 3.9 | covered |
| `isalnum` | Python str method | `isalnum` | 3.1 | covered |
| `isalpha` | Python str method | `isalpha` | 3.1 | covered |
| `isascii` | Python str method | `isascii` | 3.1 | covered |
| `isdecimal` | Python str method | `isdecimal` | 3.1 | covered |
| `isdigit` | Python str method | `isdigit` | 3.1 | covered |
| `isidentifier` | Python str method | `isidentifier` | 3.1 | covered |
| `islower` | Python str method | `islower` | 3.1 | covered |
| `isnumeric` | Python str method | `isnumeric` | 3.1 | covered |
| `isspace` | Python str method | `isspace` | 3.1 | covered |
| `istitle` | Python str method | `istitle` | 3.1 | covered |
| `isupper` | Python str method | `isupper` | 3.1 | covered |
| `capitalize` | Python str method | `capitalize` | 3.2 | covered |
| `casefold` | Python str method | `casefold` | 3.2 | mapped |
| `lower` | Python str method | `lower` | 3.2 | covered |
| `swapcase` | Python str method | `swapcase` | 3.2 | covered |
| `title` | Python str method | `title` | 3.2 | covered |
| `upper` | Python str method | `upper` | 3.2 | covered |
| `count` | Python str method | `count` | 3.3 | covered |
| `endswith` | Python str method | `endswith` | 3.3 | covered |
| `find` | Python str method | `find` | 3.3 | covered |
| `index` | Python str method | `index` | 3.3 | covered |
| `rfind` | Python str method | `rfind` | 3.3 | covered |
| `rindex` | Python str method | `rindex` | 3.3 | covered |
| `startswith` | Python str method | `startswith` | 3.3 | covered |
| `join` | Python str method | `join` | 3.4 | covered |
| `partition` | Python str method | `partition` | 3.4 | covered |
| `rpartition` | Python str method | `rpartition` | 3.4 | covered |
| `rsplit` | Python str method | `rsplit` | 3.4 | covered |
| `split` | Python str method | `split` | 3.4 | covered |
| `center` | Python str method | `center` | 3.5 | covered |
| `expandtabs` | Python str method | `expandtabs` | 3.5 | covered |
| `ljust` | Python str method | `ljust` | 3.5 | covered |
| `lstrip` | Python str method | `lstrip` | 3.5 | covered |
| `removeprefix` | Python str method | `removeprefix` | 3.5 | covered |
| `removesuffix` | Python str method | `removesuffix` | 3.5 | covered |
| `rjust` | Python str method | `rjust` | 3.5 | covered |
| `rstrip` | Python str method | `rstrip` | 3.5 | covered |
| `strip` | Python str method | `strip` | 3.5 | covered |
| `zfill` | Python str method | `zfill` | 3.5 | covered |
| `maketrans` | Python str method | `maketrans` | 3.6 | covered |
| `replace` | Python str method | `replace` | 3.6 | covered |
| `translate` | Python str method | `translate` | 3.6 | covered |
| `format` | Python str method | `format` | 3.7 | covered |
| `format_map` | Python str method | `format_map` | 3.7 | covered |
| `encode` | Python str method | `encode` | 3.8 | covered |
| `isprintable` | Python str method | `isprintable` | 3.1 | covered |
| `splitlines` | Python str method | `splitlines` | 3.4 | covered |

Total: 424 source-symbol rows.

---

# 30. PENDING REGISTER (`R12-STR-nn`)

Each row is a **PENDING CONVENTION (R12-STR-nn)** in the sense of the neighbouring libraries (`R2-C3-03` of the strings library, `R5-LIBC-nn` of the clib library): a decision the owner has not confirmed, with the proposed default that this document already follows.

| Id | Question | Proposed default |
| :--- | :--- | :--- |
| `R12-STR-01` | `StrError` merges two failure classes Python and C distinguish: *not found* (`ValueError: substring not found`, `KeyError` names) and *invalid argument value*; this document maps them to `ERR_STR_012` and `ERR_STR_004`. The registry owner (conventions) may add `ERR_STR_013 NOT_FOUND` and `ERR_STR_014 INVALID_ARGUMENT` from the free slots `E13333..E13349` | keep the mapping of Section 23; no registry change was made here (conventions are outside this task's remit) |
| `R12-STR-02` | Python code-point indexing versus Vetra byte offsets for `find/count/[]` | byte offsets by default (2.1); `char_range_to_bytes` / `char_offset_of` for Python-style indices |
| `R12-STR-03` | `str.title` Python rule (every uncased scalar starts a word) versus UAX #29 words | Python rule in `pystr::title`; `title_words` for UAX #29 (4.3) |
| `R12-STR-04` | default `width_unit` of `center/ljust/rjust/zfill/expandtabs/wrap`: code points (Python) versus display columns (base library `pad_start`) | `code_points` inside `pystr`/`pytextwrap`, `display_columns` in the base library |
| `R12-STR-05` | codec handlers beyond `CodecErrorPolicy` (`xmlcharrefreplace`, `namereplace`, `surrogatepass`) and `surrogateescape`'s lone surrogates (D1) | add the three handlers to the encoding library; implement `surrogateescape` over `bytes` only |
| `R12-STR-06` | `$std::locale` (`locale`, `locale_tag`, `collator`, `numeric_format`, Turkic/Lithuanian casing tailoring) is referenced but not specified by an existing std document; the Turkic and Lithuanian mappings were not run (no locale installed) | an owner document `std-locale-library.md`; until then these types are opaque |
| `R12-STR-07` | `wchar_t` width: the clib document says 32-bit except Windows, the strings document says `WString` is 16-bit everywhere, the conventions say `wchar_t` is not provided | `&[char32]` for every C wide API (14); platform `wchar_t` only at FFI in `std-clib-library.md` |
| `R12-STR-08` | Python `format` attribute/index traversal (`{a.b[0]}`) contradicts conventions 13.4 ("not provided"); exact spelling of `FormatArgs`/`fmt_arg`/`fill_dict` constructors used by the examples is not frozen in the base library | accessors registered through a trait (`format_field_access`); examples are marked in 3.7.1 |
| `R12-STR-09` | `unicodedata.ucd_3_2_0` (IDNA 2003 frozen table) and the pinned `UNICODE_VERSION` policy | provide `ucd_3_2_0` as a separate read-only table only if IDNA 2003 is required |
| `R12-STR-10` | type-name casing `R11-NAME-01`: new types here are snake_case (`py_bounds`, `split_iter`, `text_wrapper`, `unicode_category`, `str_tok_state`, ...) while the base libraries still spell `String`, `StringView`, `StrError`, `CodecErrorPolicy`, `Result`, `Option`, `Ordering` | follow the default snake_case; if the owner picks PascalCase only the type spellings and enum variants of Sections 2, 6, 7, 8, 9, 14, 16, 20 change (enum variants follow `R11-NAME-03`) |
| `R12-STR-11` | Unicode data tables are not part of the core (`$std::unicode`); the footprint of `UnicodeData` + case + `PropList` + grapheme tables in `$rodata` and the two-stage-table layout | two-stage tables, about 100 KiB per property family, loaded lazily by page (`$vmem` cold tier) |
| `R12-STR-12` | host verification limits: one glibc (2.43), one CPython (3.14.4); musl, BSD, macOS, Windows UCRT behaviours (`strtod` ERANGE on subnormals, `iswspace`, `wcwidth`, `mbrtowc` strictness) were not run | each divergence becomes a platform note when a host is available; Vetra semantics do not follow libc quirks except where a `strto_status` flags them |
| `R12-STR-13` | `strtod("4.9e-324")` sets `ERANGE` on glibc: report as `strto_status::subnormal_inexact` (informational) or `out_of_range` | `subnormal_inexact`; `from_chars_float` keeps its range-only semantics |
| `R12-STR-14` | module name: existing documents refer to `$std::text` for `wrap/dedent/diff` and `$std::unicode` for tables; this document places the Python-parity functions under `$std::strmethods::pytextwrap`/`pydifflib` | `$std::text` becomes an alias namespace re-exporting them |
| `R12-STR-15` | `difflib` parity beyond the verified 9 ratio vectors (`autojunk` threshold, junk heuristics on long inputs, `get_grouped_opcodes`) | generate a 1000-pair differential vector set under CPython before freezing; `HtmlDiff`, `context_diff`, `diff_bytes` stay not provided |

---

# 31. CROSS-LINKS

[`std-strings-and-format-library.md`](std-strings-and-format-library.md) (base types, `StrError`, `charconv`, `format`), [`std-clib-library.md`](std-clib-library.md) (raw `c_*` bindings, libc inventory, glibc facts), [`std-encoding-library.md`](std-encoding-library.md) (codecs, `CodecErrorPolicy`, `hex`), [`std-regex-library.md`](std-regex-library.md) (regular expressions, `PosixBre`/`PosixEre`, glob bridge), [`std-utilities-library.md`](std-utilities-library.md) (`Option`/`Expected` vocabulary types), [`std-memory-ops-and-casting-library.md`](std-memory-ops-and-casting-library.md) (`mem_*`, `secure_zero`), [`../../conventions/strings-and-encoding.md`](../../conventions/strings-and-encoding.md), [`../../conventions/naming-and-identifiers.md`](../../conventions/naming-and-identifiers.md), [`../../conventions/error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md), [`../../vetra/x86_64/4-std-core-file-others.md`](../../vetra/x86_64/4-std-core-file-others.md).
