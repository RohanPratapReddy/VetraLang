# vbf_layout: interfaces and conventions

Facade `../vbf_layout.vtra`, parts in this folder. Import: `$import: $vbf::vbf_<module>;` with `--root vbf=<vetra>/platform/vbf/src --root sc=<vetra>/std/core/src` (add `--root bt=<vetra>/bootstrap/lib` and `--root tk=<vetra>/tests/stdlib/support_text` for the test units). Every part also imports on its own. Language level 1 (the units compile at `$lang: 1`).

## Exports

`resolve`: `vbf_layout_of(m, t, ptrbits, &size, &align) -> int64`, `vbf_layout_offset(m, t, ptrbits, field, &off) -> int64`, `vbf_layout_struct`, `vbf_layout_round`.

## Behaviour contracts

Layout is resolved on demand from the type pool and a pointer width in bits; the module never stores sizes or offsets. Status 0 or 1 (unsized type, a struct of more than 256 fields). Integers: 1, 2, 4, 8 bytes for widths up to 64, 16 bytes aligned 16 for 128, N/8 bytes aligned min(N/8, 64) above; pointers and intptr use the width given; arrays are element size times count; structs sort the fields by descending alignment for kind auto (stable), keep declaration order for the other kinds, cap the alignment at 1 for packed, raise the alignment by the explicit align and round the size up.
