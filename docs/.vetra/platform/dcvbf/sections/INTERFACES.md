# dcvbf_sections: interfaces and conventions

Facade `../sections.vtra`, parts in this folder. Import: `$import: $dcv::sections;` with `--root dcv=<vetra>/platform/dcvbf --root vbf=<vetra>/platform/vbf --root sc=<vetra>/std/core`. Every part also imports on its own. Language level 1.

## Conventions of the concrete subset

| Final spelling | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Tree { nodes: Vec<Node>, ... }` and the string tables | `DcvModel`: one record with fixed capacity arrays (4096 nodes, 1024 name rows, 512 literals, 512 trivia rows, 32 imports, 256 layout ops, 1024 source map rows, 64 KiB string pool) | growable collections |
| sum typed `Node` | preorder arrays `nkind` (the 16 bit construct code), `nch` (child count) and the attributes `nop`, `ntag`, `nuid`, `nlit`, `nimp`, `ninl`; `fc`/`ns` links derived by `dcv_link_tree` | payload enums |
| absent attribute | `DCV_NONE` (0xFFFFFFFF) in the array | `Option` |
| strings | NUL terminated in the pool, referenced by offset | `String` |

## Exports

`model`: `DcvModel`, `dcv_model_clear`, `dcv_pool_put/len/str`, builders `dcv_add_node/name/lit/blank/comment/import`, `dcv_set_file`, `dcv_add_op`, `dcv_add_rmap_fn/row/ent`, `dcv_link_tree`, constants `DCV_C_*` (construct codes), `DCV_ROLE_*`, `DCV_T_*`, `DCV_V_*`, `DCV_NONE`.
`texts`: `dcv_text_one`, `dcv_text_two`, `dcv_vlz_pack`, `dcv_vlz_unpack`, `dcv_pool_append`, `dcv_text_split`.
`encode`: `dcv_enc_rsrc/rmap/rnam/rtrv/rlit/rast/rimp`.
`decode`: `dcv_dec_rsrc/rmap/rnam/rtrv/rlit/rast/rimp`, `dcv_dec_texts`, `dcv_name_ok`.

## Behaviour contracts

The byte layouts are those of contract section 6.2. `RAST` is written with schema 1, one root, nodes in preorder, attributes ordered by tag (operator 0x00, tag byte 0x09, literal 0x0E, uid 0x0F, then the escaped codes 0x8B10 inline block and 0x8B11 import reference). `RNAM` rows are keyed by uid, delta coded; a core uid row has an implied role, a source only row an explicit role; the k-th row owns the k-th string of segment S1. `RTX1` is `S1 S2 S3`, `RTX2` is `S4 S5 S6 S8` (no S7), each string NUL terminated, VLZ with `lc 3 lp 0 pb 0` and the reference encoder, dictionary one for `RTX1` and dictionary one followed by the plaintext of `RTX1` for `RTX2`. The decoders reject non canonical LEB128, trailing bytes, counts larger than the remaining bytes, unknown value types, and text streams whose string counts differ from the table counts.

`alt` (docs/platform/dcvbf/22, kinds 65 RALT and 66 RDER): `DcvAlt`, `dcv_alt_clear/add/encode/decode`, `dcv_der_add/encode/decode`, `dcv_alt_count/find/source/unified`, `dcv_der_find/source`. Capacity 64 rows each, 32 KiB of text. `DcvModel.alt` holds the RALT and RDER rows of a model: `dcv_attach` writes them, `dcv_load` decodes them. `recompile/alt.vtra`: `dcv_alt_hashes`, `dcv_alt_semantic`, `dcv_alt_recompile`, `dcv_alt_recompile_all` (needs `--root fe=`).
`instances` (docs/platform/dcvbf/23, kind 67 RINS): `DcvIns`, `dcv_ins_clear/begin/pack/value/keyword/callable/class/encode/decode`, `dcv_ins_find/shape/name/class_find`. Capacity 64 instance rows, 256 packs, 1024 elements, 16 KiB of text; `DcvModel.ins` is written by `dcv_attach` and read by `dcv_load`.
