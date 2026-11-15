# Encoding module: status of every section of std-encoding-library.md

Status words as in hash/GAPS.md: done, subset, blocked-by-rung, blocked-by-oracle, informative. Rungs: 2a payload enums and match, 2f floats, 3a generics and traits, 7 state machines, 8 async and pipelines, 4a export lists.

| Section id | Topic | Status | Notes |
| :--- | :--- | :--- | :--- |
| std-encoding-library#table-of-contents, #1, #12 | contents, architecture, parity | informative | |
| std-encoding-library#2 | JSON (heading, SIMD) | subset | strict scanner and validator are scalar; no SIMD (rung 8 hardware) |
| std-encoding-library#2.1 | data model | blocked-by-rung | `JsonValue` tape needs payload enums and heap (2a, mem) |
| std-encoding-library#2.2 | parser, writer, options | subset | validation with RFC 8259 strictness and depth limit, string escape and unescape, integer extraction (`json`); tree building, options, float values (2f) not built |
| std-encoding-library#2.3 | event API | subset | `JsonScanner` events with spans (no NDJSON reader, no resumable chunked feed) |
| std-encoding-library#3, #3.1 | Protocol Buffers | subset | varint, zigzag, fixed, reader, writer, packed u32; strict_minimal; typed messages belong to other docs |
| std-encoding-library#3.2 | MessagePack | subset | all encoders (minimal selection, ext, timestamps), item reader with UTF-8 check; `serialize[T]` generic blocked-by-rung 3a |
| std-encoding-library#3.3 | CBOR | subset | encoders, shortest floats, canonical NaN, item reader incl. indefinite markers; `CborValue` tree and canonical map ordering blocked-by-rung 2a |
| std-encoding-library#3.4 | BSON | blocked-by-oracle | no BSON tool or vector source on this host; framing helpers not built |
| std-encoding-library#4, #4.1 | Base64/32/85/Z85/58 | done | all variants, strict and lenient, constant time decode, Base58Check; oracles coreutils, awk |
| std-encoding-library#4.2 | hex, hexdump, qp, uuencode, percent | subset | all built; hexdump checked against xxd; quoted-printable soft break positions follow RFC 2045 (no oracle for exact Python parity); `form_decode` as an iterator |
| std-encoding-library#4.3 | charsets, policies, incremental | subset | UTF-8/16/32, ASCII, 28 single byte charsets (iconv tables), five policies, `detect_bom`, `lookup`; CJK multi-byte charsets and `transcode_stream_async` not built |
| std-encoding-library#4.4 | UTF-8 validation | done | exhaustive status table checked against the Unicode table (awk) and iconv |
| std-encoding-library#5 | JSON state machine | blocked-by-rung | `$stmac` is rung 7 |
| std-encoding-library#6 | SIMD pipeline | blocked-by-rung | rung 8 |
| std-encoding-library#7 | `$export` | blocked-by-rung | rung 4a |
| std-encoding-library#8, #8.1, #8.2, #8.3 | examples | blocked-by-rung | use `Result`, classes, SIMD (the wire example is covered by `vectors`) |
| std-encoding-library#9 | limits and security | subset | depth limit, length checks before use, constant time Base64 |
| std-encoding-library#10 | platform, numerics | informative | |
| std-encoding-library#11, #11.1 | BOM, incremental | done | BOM write and detect, `IncDec` |
| std-encoding-library#11.2 | edge cases | done | RFC 8259 rules, varint rules, UTF-8 rules covered by tests |
| std-encoding-library#11.3 | error codes | done | 14 kinds, messages, ids |
| std-encoding-library#11.4 | thread safety | informative | |
| std-encoding-library#13 | tests | subset | known answers in `tests/stdlib/core/encoding`; `$test:` items need rung 4 |

Doc example census (doc_examples.sh index): 18 blocks, 15 gated, 1 module, 1 decl-only, 1 test; none runs at this level.
