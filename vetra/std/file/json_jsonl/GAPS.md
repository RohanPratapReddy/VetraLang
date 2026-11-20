# json_jsonl: status of the document sections

Rigorous tests still to write: JSONTestSuite y_/n_/i_ corpus, number edge table, depth and size limits, surrogate and BOM cases, duplicate key table, pointer escapes and array index rules, pretty printer against `json.dumps(indent=n)` on generated trees, JSONL torn line recovery.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 7B.1 data model, number rules | subset | int64 exact, other numbers as text (`SER_NUMTEXT`); `jfloat`: text to float64, float64 to text, `JsonResult[T]`, closure visitor; SER_FLOAT bit patterns not produced by the parser |
| 7B.2 conformance | subset | parser of `encoding/json` through `serialization_marshal`; not run against JSONTestSuite |
| 8.2 error enum | subset | codes 8600, 8602, 8603, 8605, 8608, 8609, 8614 produced; 8601 and 8604 are folded into 8600 by the parser below |
| 7B.3 canonicalisation (RFC 8785) | blocked | needs floats |
| pull reader/writer, typed deserialisation | blocked | reflection needed; `json_node_f64` is the typed float read |
| JSON Pointer (RFC 6901) | done | read only |
| JSON Patch, JSONPath, JSON Schema | blocked | not built |
| JSONL | done | CRLF, blank lines, torn last line; writer; no mmap, no parallel split |
| pretty printing | done | indent n spaces, keys in insertion order |
| duplicate keys (policy) | subset | check function, not a parse option |
