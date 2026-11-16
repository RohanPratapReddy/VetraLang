# seal_container: interfaces and conventions

Facade `../seal_container.vtra`, parts in this folder. Import `$import: $sl::seal_container;`. Level `$lang: 4;` (see seal_design/INTERFACES.md). The container is a caller buffer; every offset is range checked before it is used.

## Names

`layout`: constants `SEAL_*` (lengths, flags, scopes), `SealHeader`, `seal_crc32c` (CRC-32C of std/core hash), `seal_header_put/get`, `seal_trailer_put/check`, `seal_magic_put/ok`.
`records`: `seal_sig_record_put` (112 bytes), `seal_wrap_record_put` (104 bytes), `seal_sect_entry_put` (32 bytes).
`manifest`: tag constants `SEAL_TAG_*`, `SealSpec` (all inputs of a seal operation, fixed arrays plus lengths), `SealManifest` (locators per tag), `seal_manifest_write` (canonical TLV), `seal_manifest_scan` (canonical check: ascending tags, each once, known critical tags, no overrun).
`parser`: `seal_frame(c, &SealHeader)` is check V1 (magic, header CRC, trailer, bounds, alignment, zero padding).
`builder`: `seal_build(&SealSpec, payload, out, scratch, &out_len)`; `scratch` at least 2048 bytes (signature message and manifest).

## Rules

* The payload is opaque bytes except for the VBF header words the manifest mirrors: major at 8, minor at 10, required features at 16, core hash at 32, full hash at 64. The interface hash, pointer width and endianness of tag 0011 are inputs of the spec (they need the VBF decoder).
* The builder writes the manifest twice (zero hashes to fix the layout, then the real hashes); the length never depends on the hash values.
* Manifest locators are relative to the manifest start; the container offset is `64 + off`.
