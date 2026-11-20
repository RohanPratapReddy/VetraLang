# parquet_arrow: status of the document sections

Status words: `done`, `subset`, `blocked`. Rigorous tests still to write: every error code, boundary values of each table, doc worked examples, comparison with the reference implementation named in the doc.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 Parquet container | subset | magic check, footer length, physical type sizes; Thrift struct decode, pages, encodings blocked |
| 3 encodings, compression | subset | bit width, varint, zigzag; RLE/bit-pack hybrid, dictionary, codecs blocked |
| 4 Arrow IPC | subset | stream message framing and file magic; flatbuffer metadata blocked |
| 5 datasets, pushdown | blocked | needs filesystem, generics; stubs |
| 6 errors | done | band E8700..E8719 constants |
| models (added) | subset | rle hybrid, dictionary, plain pages, statistics, generic pushdown, bloom probe, schema merge, batch slice, buffer view, partitions, snappy; fixed capacity tables, status codes; rigorous corpora still to write |
