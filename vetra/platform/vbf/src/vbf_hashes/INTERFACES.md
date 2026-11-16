# vbf_hashes: interfaces and conventions

Facade `../vbf_hashes.vtra`, parts in this folder. Import: `$import: $vbf::vbf_<module>;` with `--root vbf=<vetra>/platform/vbf/src --root sc=<vetra>/std/core/src` (add `--root bt=<vetra>/bootstrap/lib` and `--root tk=<vetra>/tests/stdlib/support_text` for the test units). Every part also imports on its own. Language level 1 (the units compile at `$lang: 1`).

## Exports

`digests`: `vbf_hash_leaf`, `vbf_hash_header`, `vbf_hash_type`, `vbf_hash_interface`.

## Behaviour contracts

SHA-256 is `hash_sha256_*` of `std/core/src/hash`. leaf = SHA-256(00, kind u16 LE, flags u16 LE, raw_size u32 LE, payload) over the raw (decompressed) payload; core = SHA-256("VBFcore" 00, major u16, required u32, flags and 2 as u32, leaves of the kinds below 32); full = SHA-256("VBFfull" 00, major u16, minor u16, flags u32, required u32, optional u32, core, leaves from kind 32). Typehash bytes: tag, then width, tier (one byte) and pointee, element and count, layout byte, align and fields, parameters and result, as in the prototype; the interface hash covers the entity kind byte and the typehash digest of each exported entity.
