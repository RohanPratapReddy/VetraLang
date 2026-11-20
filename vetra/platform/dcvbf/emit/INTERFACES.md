# dcvbf_emit: interfaces and conventions

Facade `../emit.vtra`, parts in this folder. Import: `$import: $dcv::emit;` with `--root dcv=<vetra>/platform/dcvbf --root vbf=<vetra>/platform/vbf --root sc=<vetra>/std/core` (add `--root bt=<vetra>/platform/vdk/lib` and `--root tk=<vetra>/tests/stdlib/support_text` for the test units). Every part also imports on its own. Language level 1.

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

## The inode format (no program wide tree)

The hand-off from the streaming front end is three parts (`syn.vtra`; if `vdk/frontend/INTERFACES.md` defines the same parts, that file wins and `dcv_syn_*` follows it): the inode table (`VbfInodes`, preorder, `cc` column set), the token list with trivia and the source text (`DcvSyn`), and the source map (range start, length and source rank per inode). Tokens are grouped by owner inode ascending and kept in source order inside an owner; each carries element code, interleave count (written after that many child inodes in source rank), byte range and spelling index (alias index of a keyword group, tag byte of a `dtype` token). Literal and name reference inodes carry one spelling token (deviation from the document example, which keeps the spelling in `RLIT` and `RNAM`). Block inodes (kind 12) are refused.

Parts: `syn` (interface, alias table of 34 groups, element classes), `stream_emit` (RLNK, RTOK, RRNG, RSYM, RNAM, RLIT, RIMP, RTRV, RAST rows per streamed unit, a SHA-256 per unit), `inode_print` (printer by inode id, layout script derivation, back conversion), `inode_attach` (writer), `inode_verify` (reader, check 18, level zero hook). Sections added or extended: RLNK extension `cols` two (source range per row, token interleave and spelling per token, token source start, trivia ordinal and source start, token spelling heap) in `inode_links/rows`; RAST is one node per inode (node index = inode id, kind = construct code).

Canonical formatter of the inode printer: a statement kind inode starts a line, `{` ends a line and indents, `}` starts a line and dedents, `;` ends a line, four spaces per level, comments and blank line groups from the trivia rows, alias keywords and `dtype` tags in their canonical spelling, inline braces for import, export, attribute, manifest item, aggregate and type constructor inodes. Entry points: `dcv_attach_inode`, `dcv_ip_verify`, `dcv_ip_convert`, `dcv_ip_print_node`, `dcv_strip_inode` (strip folder).
