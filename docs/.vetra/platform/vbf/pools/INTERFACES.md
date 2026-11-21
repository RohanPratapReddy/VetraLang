# vbf_pools: interfaces and conventions

Facade `../pools.vtra`, parts in this folder. Import: `$import: $vbf::vbf_<module>;` with `--root vbf=<vetra>/platform/vbf --root sc=<vetra>/std/core` (add `--root bt=<vetra>/platform/vdk/lib` and `--root tk=<vetra>/tests/stdlib/support/text` for the test units). Every part also imports on its own. Language level 1 (the units compile at `$lang: 1`).

## Conventions of the concrete subset

| Final spelling | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Module { types: Vec, entities: Vec, ... }` | `VbfModule`, one record with fixed capacity arrays (types 2048 rows, entities 1024, imports 128, used ordinals 2048, type pool 8192, exports 1024, FLOW 256 KiB, local functions 1024) | growable collections |
| sum typed type rows | `ty_tag` plus four fields `ty_a .. ty_d` (see model.vtra) | payload enums |
| CNST, DATA and global rows | `cn_*`, `blob_*`, `ent_align`, `ent_init` of `VbfModule` (model.vtra), decoded and encoded by consts.vtra (capacities 512 constants, 2048 aggregate elements, 256 blobs, 16384 blob bytes) | growable collections |
| derived types (block parameters, results) | interned as extra rows after `ntable` by `vbf_ty_intern_*` | none |

## Exports

`model`: `VbfModule`, `vbf_mod_clear`, `vbf_ty_intern_int/ptr/simple`, `vbf_ty_same`, `vbf_ty_is_*`, `vbf_ty_width`, `VBF_MAX_*`, `VBF_NO_TYPE`, `VBF_TAG_*`.
`sections`: `vbf_pools_decode_meta/impi/typs/enty/expt`, `vbf_pools_check_decl`, `vbf_pools_encode_meta/impi/typs/enty/expt`.

## Behaviour contracts

Decoders validate while decoding (rows V3.04, V4.01 to V4.04, V5.01 to V5.08, V7.01 to V7.08, V7.11, V7.12, V2-05, V16.03 to V16.06) and fill the tables; encoders write exactly what the tables hold. Import identities are kept as the raw bytes of the file (32 bytes for a module, 4 for a native); the textual form prints a native identity byte reversed. The entity count, export list and roots are validated by `vbf_pools_check_decl` (roots are the entry, the exports and the KEEP rows and must be the first local uids).

Vector types: `ty_tag` 4 (a element id, b lane count; `VBF_TAG_VEC`), `vbf_vec_shape_ok(m, elem, lanes)` (i8 to i64, f32, f64; power of two lanes; 8 to 64 bytes; V5.10), `vbf_ty_intern_vec(m, elem, lanes)`; the type needs the feature VECTOR (V2.01).
