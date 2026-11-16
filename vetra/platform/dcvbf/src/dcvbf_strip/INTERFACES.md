# dcvbf_strip: interfaces and conventions

Facade `../dcvbf_strip.vtra`, parts in this folder. Import: `$import: $dcv::dcvbf_strip;` with `--root dcv=<vetra>/platform/dcvbf/src --root vbf=<vetra>/platform/vbf/src --root sc=<vetra>/std/core/src`. Every part also imports on its own. Language level 1.

## Exports

`strip`: `dcv_strip`, `dcv_is_stripped`.

## Behaviour contracts

`dcv_strip(data, out, &n, d)` verifies the module (`dcv_verify`), removes the kinds 48 to 63 with `dcv_rebuild`, and reads the result back as plain VBF; any failure is `ERR_DCV_STRIP_REFUSED`. The output of the strip of a module built by `dcv_attach` equals the original plain module byte for byte (the core sections keep their stored bytes). `dcv_is_stripped` is true for a module without the DCV bit and without recovery kinds. The operation needs no key. Static workspace: not reentrant.
