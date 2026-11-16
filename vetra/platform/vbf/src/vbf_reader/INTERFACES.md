# vbf_reader: interfaces and conventions

Facade `../vbf_reader.vtra`, parts in this folder. Import: `$import: $vbf::vbf_<module>;` with `--root vbf=<vetra>/platform/vbf/src --root sc=<vetra>/std/core/src` (add `--root bt=<vetra>/bootstrap/lib` and `--root tk=<vetra>/tests/stdlib/support_text` for the test units). Every part also imports on its own. Language level 1 (the units compile at `$lang: 1`).

## Exports

`load`: `vbf_read(m, c, data, canonical, d) -> int64`.

## Behaviour contracts

`vbf_read` runs the container parser, recomputes and compares the leaf, core and full hashes (V1.11, V1.12), applies the section kind, feature and flag rules (V1.04, V1.08, V2.03, V7.11), decodes META, IMPI, TYPS, ENTY, EXPT, applies the declaration checks, copies FLOW into the module and records the body frames (`fn_uid`, `fn_at`, `fn_len`). The bodies are decoded by `vbf_body_decode` when needed. The `canonical` argument selects the V2-05 check of EXPT.
