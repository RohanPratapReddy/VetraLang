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

## Value container mapping

Storage format: the unified value container (docs/conventions/unified-value-container-format.md section 15), never used for in-memory values. Tier one `es_to_container` / `es_from_container` wraps the image unchanged and checks its sha256 on decode (ERR_VALUE_CONTAINER_INVALID_VALUE on mismatch).

| Stored | Domain and subtype |
| :--- | :--- |
| Whole image bytes (unchanged) | byte run, domain scalar subtype byte |
| Image content hash | address, content hash (sha256 and length) |
| Schema name "external_store_image", version one, kind "external_model_image" | text, uint |

Remaining: tensor and header adapters (tier two) for pickle, safetensors and similar images.
