# vbf_writer: interfaces and conventions

Facade `../vbf_writer.vtra`, parts in this folder. Import: `$import: $vbf::vbf_<module>;` with `--root vbf=<vetra>/platform/vbf/src --root sc=<vetra>/std/core/src` (add `--root bt=<vetra>/bootstrap/lib` and `--root tk=<vetra>/tests/stdlib/support_text` for the test units). Every part also imports on its own. Language level 1 (the units compile at `$lang: 1`).

## Exports

`emit`: `vbf_write(m, out, &n, d) -> int64`.

## Behaviour contracts

The writer serialises the tables and the encoded FLOW bytes of a `VbfModule`; it does not canonicalise. Sections written in ascending kind order: META, IMPI (if imports), TYPS, ENTY, EXPT (if exports), FLOW (if local functions). A section with `m.comp[kind] == 2` is stored with VLZ (properties 0, dictionary 0) only when the stream is smaller; the VLZ required feature bit follows the use. The call goes through `compress_vlz_encode` of `std/core/src/compress` and relies on its interface only. Header flags: library bit when META.entry is 0. Workspaces are module level buffers (512 KiB sections, 256 KiB work, destination and store).
