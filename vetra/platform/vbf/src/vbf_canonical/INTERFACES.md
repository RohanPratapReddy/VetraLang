# vbf_canonical: interfaces and conventions

Facade `../vbf_canonical.vtra`, parts in this folder. Import: `$import: $vbf::vbf_<module>;` with `--root vbf=<vetra>/platform/vbf/src --root sc=<vetra>/std/core/src` (add `--root bt=<vetra>/bootstrap/lib` and `--root tk=<vetra>/tests/stdlib/support_text` for the test units). Every part also imports on its own. Language level 1 (the units compile at `$lang: 1`).

## Exports

`rules`: `vbf_canon_check_body(m, b, d) -> int64`.

## Behaviour contracts

Canonical form is enforced as checks, not as a transformation: the canonical level of the verifier runs this module over every decoded body (V9.06 alloca placement, V2-01 dead pure instruction, V2-03 immediate forms, V2-04 fusable compare and branch). The rows that need the decode step are reported by the typing code (V2-02 compact forms), the EXPT decoder (V2-05), the container parser (V2-07), the cfg checks (block parameters and layout) and the verifier (uid order V4.07, type table order V5.09). The checks are the ones the prototype decoder performs, in the same conditions.
