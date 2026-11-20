# external_store_formats: status of the document sections

Status words: `done`, `subset`, `blocked`. Rigorous tests still to write: every error code, boundary values of each table, doc worked examples, comparison with the reference implementation named in the doc.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 architecture, sandbox, detection | subset | magic detection of fourteen kinds, expansion and depth limits |
| 2 ML and tensor stores | subset | pickle opcode screening, GGUF alignment; readers blocked (stubs) |
| 3 schema-driven stores | blocked | needs generics, reflection; stubs |
| 4 scientific and legacy stores | blocked | stubs |
| 5 inspector, converters, FSM | blocked | stubs |
| 6 errors | done | band E8890..E8899 constants (ten variants) |
| models (added) | subset | open, inspect, gguf, netcdf, safetensors, pickle screen with allowlist closure, protobuf walk, avro, msgpack, cbor, bson, flatbuffers, fits; fixed capacity tables, status codes; rigorous corpora still to write |
