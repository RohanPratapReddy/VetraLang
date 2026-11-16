# dcvbf_manifest: interfaces and conventions

Facade `../dcvbf_manifest.vtra`, parts in this folder. Import: `$import: $dcv::dcvbf_manifest;` with `--root dcv=<vetra>/platform/dcvbf/src --root vbf=<vetra>/platform/vbf/src --root sc=<vetra>/std/core/src`. Every part also imports on its own. Language level 1.

## Conventions of the concrete subset

| Final spelling | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[Vec[u8], DcvError]` output | caller slice plus a length out parameter, `int64` status | payload enums, growable collections |
| list of sections to add | `DcvExtra`: at most 16 (kind, offset, length) triples into a caller payload buffer | growable collections |

## Exports

`kinds`: `DCV_KIND_*` (48 to 59; `DCV_KIND_RTX_ONE` and `DCV_KIND_RTX_TWO` are the text streams), `DCV_FEATURE_BIT`, `DCV_MAJOR`, `DCV_MINOR`, `DCV_DICT_ONE`, `DCV_DICT_TWO`, `dcv_kind_is_recovery`, `dcv_kind_name`, `dcv_extra_hash`.
`rebuild`: `DcvExtra`, `dcv_rebuild`.

## Behaviour contracts

`dcv_rebuild` attaches (strip 0) or removes (strip 1) the recovery sections of a VBF module. Existing sections keep their stored bytes, flags and compression; added sections are stored (flags: optional), their leaf hash covers the payload bytes; the table is rewritten in ascending kind order; attach sets required feature bit 12 and header flag bit 0; strip clears bit 12 and clears flag bit 0 when no section of kind 32 or more remains; `core_hash` and `full_hash` are recomputed with `vbf_hash_header`. `dcv_extra_hash` is SHA-256 over `"DCVxtra" 00`, the leaf of `DCVM` (when present) and the leaves of kinds 50 to 63 in table order.
