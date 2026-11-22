# solid_archive: interfaces

Code `vetra/platform/vvm/compression/solid_archive/` (sub-modules `header`, `tree`, `locality`, `streams`, `lifecycle`); import `$vvm::compression::solid_archive`. Design: `docs/platform/vvm/42`. Tests: `cmp_archive` (155 checks, default gate) and `cmp_archive_cross.sh` (8 checks against system tools, not in the default gate; unit `cmp_archive_dump`). Building blocks: `block_router` (every stream and the tree), `content_classify` (through the router and for the file modality). Layout of every structure: the header comments of the files.

| Function | Purpose |
| :-- | :-- |
| `cmp_sa_create(&CmpTf t, &CmpCtx cx, man, paths, data, count, dst, work, opt, &CmpRes r)` | manifest (40 byte records, see `lifecycle/edit.vtra`) to an archive; r.n = length, r.aux = files |
| `cmp_sa_append(t, cx, old, man, paths, data, count, dst, work, opt, &r)` | new entries in new streams, old streams copied; `ERR_CMP_QUOTA_EXCEEDED` at 16 streams |
| `cmp_sa_delete(t, cx, old, id, dst, work, opt, &r)`, `cmp_sa_update(t, cx, old, id, newdata, dst, work, opt, &r)` | tombstone; replace content under the same path (new id) |
| `cmp_sa_compact(t, cx, f, dst, work, opt, &r)`, `cmp_sa_repair(...)` | rebuild from the live entries; repair salvages (r.aux = files lost) |
| `cmp_sa_verify(t, cx, f, tree, work, &r)` | deep check; r.n intact, r.aux damaged files; first error returned |
| `cmp_sa_open(t, cx, f, tree, work, &CmpSaHead, &CmpSaTree)` | full structural validation, tree decoded into the caller buffer |
| `cmp_sa_find(tree, &v, path, &r)`, `cmp_sa_path_of(tree, &v, kind, id, out, &r)` | path to id (r.aux 0 file, 1 link, 2 directory); id to full path |
| `cmp_sa_extract(t, cx, f, &h, tree, &v, id, out, work, &r)` | one file by id; decodes only its blocks |
| `cmp_sa_scan(...)`, `cmp_sa_scan_need(f)`, `cmp_sa_rebuild_work(f)`, `cmp_sa_edit_work(new_bytes)`, `cmp_sa_dst_need(old_len, data_len, count, bl)` | deep walk (verify, export, salvage export) and buffer sizing |
| `cmp_sa_head_put/open`, `cmp_sa_desc_*`, `cmp_sa_tree_check/seal/pack/unpack`, `cmp_sa_bld_*`, `cmp_sa_assign`, `cmp_sa_pack_stream`, `cmp_sa_fetch`, `cmp_sa_stream_all`, `cmp_sa_order_sort`, `cmp_sa_key_*`, `cmp_sa_ext_hash`, `cmp_sa_simhash` | the layers |
| `cmp_sa_utf_ok`, `cmp_sa_name_ok`, `cmp_sa_path_ok`, `cmp_sa_link_ok(target, depth)` | the name rules (reusable by callers that walk a disk) |

Options `opt`: bits 0..31 stream block length 64..65000, bit 32 neural, bit 33 stock zstd, bits 40..47 delta stride (block_router options), bits 56..60 streams offered to the new files (0 = 4, at most 16 in total). Any other bit: `ERR_CMP_BAD_PARAMS`. Work buffers: create/append/delete/update need `CMP_SA_EDIT_FIXED` (2351616) plus the bytes of the new streams; open `CMP_SA_OPEN_WORK` (327936); extract `CMP_SA_EXTRACT_WORK` (135168); verify `cmp_sa_scan_need(f)`; compact and repair `cmp_sa_rebuild_work(f)`; tree buffer `CMP_SA_TREE_MAX` (491520). Large structs (`CmpTf`, `CmpCtx`) are `$static:`.

Errors: `ERR_CMP_BAD_PARAMS` (hostile manifest or options), `ERR_CMP_BAD_FRAME` (any structural violation), `ERR_CMP_CHECKSUM_MISMATCH` (header crc, descriptor crc, tree crc, stored block crc, file crc), `ERR_CMP_MODEL_MISMATCH`, `ERR_CMP_NOT_FOUND`, `ERR_CMP_OUT_OF_RANGE`, `ERR_CMP_DST_TOO_SMALL`, `ERR_CMP_QUOTA_EXCEEDED` (limits: 4096 files, 4096 directories, 262144 name bytes, 16 streams).

Tests (`cmp_archive`): name, path and link vectors (UTF-8 overlong, surrogate, above range, truncated), extension and similarity hash known answers, key order by hand and over 300 random keys, stream assignment worked by hand and a 60 file property run, the 313 byte one file archive (header, tree, descriptor and stream bytes derived by hand, crc values from an independent crc32c), a nested archive with every content kind and a link, locality through the archive, append, delete, update, compact (clean archive compacts to itself), damage (single extraction spares unharmed blocks, verify counts, repair salvages), stream quota, predictor identity; hostile: every truncation and every bit flip of two archives, 37 resealed header fields, 9 descriptor fields, 29 tree fields, duplicate names forged into a valid tree, regular file forged into a link, swapped positions, 22 hostile paths, 7 duplicate manifests, 8 hostile links, 10 hostile manifest records, option words, buffers too small, 4096 files and 4096 directories at the limits and one above.

## Second round additions

* Options: bit 34 selects the context mixing route (runs of 2^v blocks, v in bits 35..38, 0 means 16); the archive work layout grew by 131072 bytes (`CMP_SA_EDIT_FIXED` 2351616).
* Tool: `tool/main.vtra`, `tool/vsa.sh` (TOOL.md). Size gate: `tests/platform/vvm/compression/cmp_archive_gate.sh`.
