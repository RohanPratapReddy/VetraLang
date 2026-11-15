# Strings and format module: status of every section of std-strings-and-format-library.md

Status words as in hash/GAPS.md.

| Section id | Topic | Status | Notes |
| :--- | :--- | :--- | :--- |
| std-strings-and-format-library#table-of-contents, #1, #8.4 | contents, architecture, migration | informative | |
| std-strings-and-format-library#2 | owned strings | subset | `Sbuf` over caller storage with the whole edit and search surface |
| std-strings-and-format-library#2.1 | SSO representation | blocked-by-rung | the 24 byte record with heap spill needs `mem` and classes; `sbuf_is_sso_inline` states the len <= 23 condition |
| std-strings-and-format-library#2.2 | String method surface | subset | search (naive scan, not Two-Way), substr, trim, split, lines, replace, repeat, join, pad, center, zfill, ASCII case and predicates, escape_debug, UTF-8 boundaries; Unicode case mapping and `is*` classes beyond ASCII, `title_case` full Unicode, `from_utf16/32`, `CowStr` (2a), iterator forms (3a), `intern` not built |
| std-strings-and-format-library#2.2.1 | StringView surface | done | |
| std-strings-and-format-library#2.2.2 | wide strings | subset | conversions live in `encoding/unicode` (`enc_utf8_to_utf16`, `enc_utf16_to_utf8`, UTF-32) |
| std-strings-and-format-library#3 | views | done | |
| std-strings-and-format-library#4 | charconv | done | integer and float to_chars and from_chars; binary32 and binary64 (f16, bf16, f128 blocked-by-rung 2f/11) |
| std-strings-and-format-library#4.1 | charconv specification | done | exact rounding; General layout as C++ to_chars; shortest is the closest shortest candidate (equal to Ryu except where the closest candidate of the minimal length does not round trip, then the next length is used) |
| std-strings-and-format-library#4.1.1 | stoi family | subset | `stoi stoll stoul stoull` and prefix forms; `stof stod stold` available through `fc_from_chars_float` |
| std-strings-and-format-library#5 | format engine | subset | the `{}` mini-language; compile time checking, `Formatter[T]`, named arguments, `{:n}` ranges, `{:L}` locale blocked-by-rung; zero padding together with grouping not combined |
| std-strings-and-format-library#5.1 | API reference | subset | `format`, `formatted_size`, `format_to_n` (via the truncated flag); `print` family needs `io` (async); `vformat` is the same function (dynamic format strings are the only kind) |
| std-strings-and-format-library#5.1.1 | printf and scanf | subset | printf family done with typed pack; `sscan` not built |
| std-strings-and-format-library#6 | SSO state machine | blocked-by-rung | `$stmac` rung 7 |
| std-strings-and-format-library#7 | `$export` | blocked-by-rung | rung 4a |
| std-strings-and-format-library#8, #8.1 | edge cases | done | boundaries, charconv rules |
| std-strings-and-format-library#8.2 | StrError | done | 12 codes with names and triggers |
| std-strings-and-format-library#8.3 | thread safety, ownership | informative | |
| std-strings-and-format-library#8.5 | tests | subset | float round trip, from_chars rules, truncation at a scalar covered; `$test:` items need rung 4 |
| std-strings-and-format-library#9, #9.1 to #9.4 | freestanding printf | done | including the full engine parts of the seed subset table; typed pack replaces the register pack |

Doc example census: 14 blocks, 8 gated, 3 module, 3 decl-only.
