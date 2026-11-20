# csv_tsv: status of the document sections

`done`, `subset`, `blocked` (needs a language feature or another module). Rigorous tests still to write: RFC 4180 corpus, ragged and limit edges, every error code, TSV escape round trip, sniffer corpus, writer/reader round trip properties, comparison with Python `csv` over generated rows.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2, 3 dialects, presets | subset | delimiter, quote, escape, strict, skip_blank, terminator, quote_all, TSV escapes; no encoding option, no comment lines, no `trim` |
| 4 record reading (RFC 4180) | done | quotes, doubled quotes, embedded newlines, LF/CRLF/CR, BOM, limits (max_field, max_fields, expect_cols) |
| 4.1 typed columns, 4.2 formula neutralization | subset | `typed`: `CsvResult[T]`, int64, float64, bool parsers, `CsvCell` trait (int and float cells), `csv_neutralize`, `csv_column_fold` closure fold; enums blocked |
| 5 writing | done | minimal quoting or quote_all, CRLF or LF |
| 6.1 grammar | done | strict mode rejects stray quotes |
| 6.2 SIMD indexing, 6.3 parallel splitting, 6.4 random access | blocked | needs SIMD intrinsics, threads, seek |
| sniffer (6) | subset | delimiter among `, ; tab |` only; quote char is not sniffed |
| 7 streaming, serde | blocked | needs streams, async, structs by reflection |
| fixed width, encodings (8631, 8632), index (8637) | blocked | not built |
