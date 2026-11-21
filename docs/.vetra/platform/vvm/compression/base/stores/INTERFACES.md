# vvm_compression stores: lane, record, tensor tile, map and graph store images, and mount paging

Code: `vetra/platform/vvm/compression/base/stores/` (import `$vvm::compression::base::stores`) and `store_image/paging.vtra`. Design source: `docs/platform/vvm/18` sections 3 and 4, `docs/platform/vvm/21`. The stores are store images (header and directory of `store_image/image.vtra`, store_kind 2 to 6); every segment is a sealed frame; the mount borrows the image. These replace the former `cmp_lanes_build`, `cmp_record_build`, `cmp_tensor_tile_build`, `cmp_map_build` stubs (the stub file is gone; the signatures changed to the caller-owned form below, as in every other part).

## Conventions
- Caller owned buffers only. Builders take a work slice: `cmp_store_need(seg_bytes)` (lanes) or `cmp_store_need_ext(seg_bytes)` (record, tensor tile, map) bytes; queries take a work slice of `seg_bytes` (record: `cmp_record_work(seg_bytes)`).
- `seg_bytes` is a power of two 4096 .. 2^21; `align` 64, or 4096 for an image mounted from the storage tier.
- Segment codec: `cmp_store_best` tries raw, zero, rle, for_pack, delta_pack and codebook and keeps the smallest frame (ties: lower codec id); the lanes builder can force one codec.
- `*_build` writes the image and validates it through `cmp_mount_open`. `*_save` = build, then the image is mounted again and every segment frame is decoded (`cmp_store_verify`; lanes also compares with the source). Opening a kind other than the store's own is `ERR_CMP_BAD_FRAME`.

## Kinds
| Kind | Store | Layout | Notes |
| :-: | :-- | :-- | :-- |
| 2 | lanes | segments of `seg_bytes` of little endian lanes (unit 1, 2, 4, 8) | total bytes a multiple of 8; unit and signedness are passed to `cmp_lanes_open` (not in the image); `get`, `count_eq`, `count_range`, `sum` (two word 128 bit), `min`, `max`, `decode_slice`; queries decode each touched segment (no codec specific in place scan) |
| 3 | record | segment 0 meta (raw: magic 0x52435354, version 1, ncols u16, rows u32, per column unit and flags), then per column a value frame and, when nullable, a validity frame | 1 to 64 columns, `rows * unit <= seg_bytes`; `get`, `count_eq`, `find_eq` (nulls never match), gather by `get`; validity pad bits must be zero |
| 4 | tensor tile | segment 0 meta (raw: magic 0x54534E52, unit, rows, cols, tile_rows), tile t has elem_first `1 + t * tile_rows` | tiles of whole rows, `tile_rows * cols * unit <= seg_bytes`; `get(row, col)`, `rows(row0, nrows)` |
| 5 | map | meta, keys, values, index (raw, slots u32 = key id + 1, linear probing, multiplicative hash) | 64 bit keys and values; `cmp_map_load` decodes into a caller slab and verifies the whole index (rejects duplicates, foreign ids, unreachable keys); `get`, `entry` |
| 6 | graph | one segment holding one csr_delta frame | `cmp_graph_mount` gives a `CmpCsr` over the mounted frame; `degree` and `neighbors` of `graph_store` |

## Paging of a mount (`store_image/paging.vtra`)
`CmpPager` over a caller directory slab (`cmp_pager_dir_bytes`), a slot map slab (`cmp_pager_map_bytes`) and a pool of `slots * seg_bytes`. Entries are the 32 byte directory entries of `vmem_tiers` (cl_swapped = image only, cl_raw = decoded in a slot, cl_bad = failed). `cmp_pager_touch` faults a segment in (frame checksum and decode at promotion), evicts with `cmp_dir_pick_victim` (lowest heat, then longest idle, pinned never), `cmp_pager_read` reads bytes of kind 1 and 2 images across segments, `pin` promotes then pins, `release` evicts, `check` verifies directory, map and counters.
Real: the directory format and victim policy of doc 21, checksum at promotion, tamper marking. Not real: no `$vmem` map service exists in the toolchain, so the pool is a caller slab and no tier placement, mapped page, write back, async job or AEAD sealing happens; images are read only (no dirty or overlay use).

## Limits and not built
Lane queries and the record or tensor ops decode whole segments (no zone map or codec level skipping in these stores; the columnar sub-module has zone maps); the map holds 64 bit keys and values only (no string keys, no ordered map); tensor tile dot products on quantized tiles are not built; graph has one csr segment per image.
