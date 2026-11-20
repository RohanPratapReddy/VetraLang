# Serialization module: status of std-serialization-and-marshal-library.md

Status words: done, subset, blocked-by-rung, not built. Rungs: payload enums and generics (3a), traits and derive (3a), classes (5), floats (2f), async (8).

| Section | Topic | Status | Notes |
| :--- | :--- | :--- | :--- |
| 1, 2.1, 2.3, 2.4 | 64-byte container header, `.vobj`, `.vzbuf`, layout rules | not built | the compact `VMAR` form below is a different, smaller container |
| 2.2, 4 (marshal) | `.vmar` constant stream | subset | tree marshal with magic, version, CRC-32, canonical varints; no bytecode, const pool or ABI fields |
| 3 | traits, derive, field attributes | blocked-by-rung | traits and derive macros (3a) |
| 3.1 | data model and formats | subset | JSON, MessagePack, CBOR, marshal over one value tree; no other formats, no streaming |
| 3.1.4 | limits | subset | depth, node, arena, count against bytes left; no per-field limits, no decompression ratio |
| 4 | type registry, graph identity, arena types | not built | needs classes and traits |
| 5.1 | codecs and framing | subset | the four forms above; ext types and indefinite CBOR lengths are `SER_ERR_UNSUPPORTED`; no canonical key sorting |
| 6, 8.1, 8.2 | FSM usage, schema evolution, threading | blocked-by-rung | state machines (7), traits |
| 7 | error codes | subset | 8 of the `ERR_SER` numbers used (see RENAMES.md) |

Rigorous tests needed later: oracle cross-checks of MessagePack and CBOR against reference encoders on a generated corpus, JSON round trips against a reference parser, depth and size limit boundaries for every form, marshal corruption sweeps (bit flips caught by CRC, truncation at every offset), non-minimal varint rejection, float bit patterns through all three wire forms.

| constant tables (pickle_opcodes:pickle opcodes (prefix PICKLE_, byte values)) | vars | built | data tables added by the constants pass |
