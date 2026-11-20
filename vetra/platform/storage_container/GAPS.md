# storage_container: status against the inventory of the unified value container (section 15)

Status words: `done` (built and tested with small tests), `subset` (part built, the rest named), `specified` (in the document, not built), `not built`.

| Artifact (inventory row) | Priority | Status | Notes |
| :--- | :-: | :--- | :--- |
| `.vgr` graph and tree files | P2 | subset | file wrap, open of either form, node value columns as dense runs (int, uint, float, byte dtype tags). Not built: the column codec id inside a `.vgr` section table (it would change the `.vgr` format; the current format stays untouched), SCHM section as a container value, mapped zero copy load |
| compression frames | P2 | done | frame wrap validated by `cmp_frame_read` both ways; frames keep their bytes. The compressed wrapper (4.1.1) is not wired to the codecs in the value container itself |
| `$vmem` `$tier4_zram` pages and `$tier5_storage` streams | P1 | subset | page record (tier 4 and 5, extent, version, bytes) and dense stream runs (uint or int, any `N` up to 64, both layouts). Not built: 64 byte aligned mapped placement (the mapped layout aligns by its own mode), tensor segments with strides, quantizer parameters as a record |
| `$vmem` SoA streams of `$frac` and complex | P1 | specified | needs fraction elements above 64 bits (the codec returns `ERR_VALUE_CONTAINER_UNSUPPORTED_WIDTH`) and complex runs; not stored here yet |
| `.vckpt` checkpoint bundles | P1 | subset | slot bundle (scalar, bytes, text, tensor bytes) and hot slot encryption wrapper with keys by reference. Not built: the checkpoint zone (the CLI is argument tables only), bundle bytes for cold transfer as a wrapped byte slot is available but no cold format reader exists |
| process snapshots | P1 | subset | the same slot bundle with its own artifact id; field names and the memory image layout are the caller's, nothing in `std/systems/process` is bound yet |
| `err.vrg` export wrapper | P3 | done | SHA-256 content check and `vrg_verify` on both sides; `err.vrg` bytes untouched. A content hash address segment (domain 7) instead of an inline hash is not used |
| `std/core/fs` and the custom FS: object, token, value | P1 | subset | one record per entry (kind, name, mode, mtime, payload); value entries embed a canonical container value. Not built: directory tables, extents and chunk chains of large objects, the sfs engine itself (not in this tree), the seal and encryption of entries (use the envelope of the codec on the wrapped bytes) |
| config and state files written by platform tools | P3 | subset | the slot bundle with the state artifact id carries text, scalar and byte entries; no tool writes it yet and the flat `key=value` files stay the reading format of `vre` config |
| `.vbf`, `.dcvbf`, VBF transport | P0 and P1 | not in scope | another owner |
| `std/file`, `std/db`, `std/cache`, `std/net` | | not in scope | another owner |

## Known limits of the strict reading

* The decoder accepts the dimension hint bits (`run_meta` bits 10 to 8, at most 4) of any segment: two byte strings that differ only in a hint decode to the same record. The adapters read the fields only, so the unwrapped content is identical; byte for byte canonicality of the hint is the codec's rule, not enforced here.
* Integer and float columns are limited to elements of at most 64 bits; a value wider than `N` is refused or truncated by the codec according to its scalar rule (the tests only require that it never round trips as the wider value).

## Test coverage (`tests/platform/storage_container`)

Round trip, canonical rewrap (same bytes), artifact separation, every truncation, trailing bytes, destination too small, bit flip walks (no trap), wrong key and tag flip for the hot slot, every file byte flip for the registry wrapper. Rigorous differential and fuzz tests are for the final pass.
