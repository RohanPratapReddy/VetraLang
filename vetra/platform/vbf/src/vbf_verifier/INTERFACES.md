# vbf_verifier: interfaces and conventions

Facade `../vbf_verifier.vtra`, parts in this folder. Import: `$import: $vbf::vbf_<module>;` with `--root vbf=<vetra>/platform/vbf/src --root sc=<vetra>/std/core/src` (add `--root bt=<vetra>/bootstrap/lib` and `--root tk=<vetra>/tests/stdlib/support_text` for the test units). Every part also imports on its own. Language level 1 (the units compile at `$lang: 1`).

## Exports

`checks`: `vbf_verify(m, c, data, canonical, d) -> int64`, `vbf_diag_format(d, out) -> uint64`.

## Behaviour contracts

Order: reader (container, hashes, features, tables, declarations), then for every local function in uid order the body decode with typing, the cfg and dataflow checks and, at the canonical level, the canonical rules; the uid discovery order (V4.07), unreferenced imports (V4.06) and the canonical type table order (V5.09) close the run. The failure line is the one of doc 13 section 6: `vbf.verify: check=<name> rule=<id> fn=<uid|-1> bb=<n|-1> insn=<n|-1> detail="<text>"` (an absent field prints -1).
