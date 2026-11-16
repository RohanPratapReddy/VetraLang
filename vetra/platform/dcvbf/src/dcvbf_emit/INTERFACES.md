# dcvbf_emit: interfaces and conventions

Facade `../dcvbf_emit.vtra`, parts in this folder. Import: `$import: $dcv::dcvbf_emit;` with `--root dcv=<vetra>/platform/dcvbf/src --root vbf=<vetra>/platform/vbf/src --root sc=<vetra>/std/core/src` (add `--root bt=<vetra>/bootstrap/lib` and `--root tk=<vetra>/tests/stdlib/support_text` for the test units). Every part also imports on its own. Language level 1.

## Conventions of the concrete subset

| Final spelling | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[Vec[u8], DcvError]` | caller slice, length out parameter, `int64` status (`ERR_DCV_*`) | payload enums, generics |
| formatter registry (`fmt_ident`) | one built in formatter, identity `proto-fmt/1` written by the caller of `dcv_set_file` | formatter registry |
| module level buffers | each part owns static workspaces (64 KiB canonical and original text, 128 KiB payloads); not reentrant | a caller supplied workspace |

## Exports

`core`: `dcv_core_count`. `printer`: `DcvOut`, `dcv_print`, `dcv_print_item`, `dcv_find_fn`, `dcv_dtype_name`, `dcv_op_name`. `back`: `dcv_sha`, `dcv_apply_ops`, `dcv_back`. `attach`: `dcv_attach`. `verify`: `dcv_load`, `dcv_verify`, `dcv_convert`.

## Behaviour contracts

`dcv_attach(m, plain, source, out, &n, d)`: reads the plain module with `vbf_read`, sets `core_uid_count` from the decoded core (entities, types, struct fields, values and blocks of every local function), prints the canonical text from the tree, records `canon_sha256`, the source size and `sha256`, refuses (`ERR_DCV_FIDELITY_UNMET`) a layout script that does not turn the canonical text into the source text, encodes the nine sections, and attaches them with `dcv_rebuild`. `dcv_load` reads a DCVBF file back into a model and runs the static checks; `dcv_verify` additionally prints the canonical text (check against `canon_sha256`) and applies the layout script (check against size and `sha256`). The recompile check of contract 6.3 (recovered source recompiled to `plain_core_hash`) is not built: it needs the front end.
