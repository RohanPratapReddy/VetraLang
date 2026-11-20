# VVM COMPRESSION ENGINE: STORES AND SELECTION POLICY BY DTYPE AND CONTAINER

- **NOTE**: part of the set introduced in [`16-compression-engine-scope-and-layering.md`](16-compression-engine-scope-and-layering.md); frames and codecs: [`17-compression-codec-catalog-and-frame-formats.md`](17-compression-codec-catalog-and-frame-formats.md). Dtypes and containers follow the owner references [`../../conventions/datatypes,buffers,registers-and-containers.md`](../../conventions/datatypes,buffers,registers-and-containers.md) and the layout rules of the memory note ([`../../engines/vmem-compressed-succinct-store-note.md`](../../engines/vmem-compressed-succinct-store-note.md) Sections 5, 6, 8).
- **NOTE (API convention)**: functions are `cmp_<part>_<verb>`; status is an `int64` (`0` success, else a value of the band of [22](22-compression-determinism-errors-performance-and-tests.md) Section 3); results come back through out parameters and caller-owned slabs; nothing allocates unless it takes an allocator argument; nothing calls the operating system (mapping and paging are `$vmem` services).

## Table of Contents

1. [Store Model and Store Image](#1-store-model-and-store-image)
2. [HybridStore](#2-hybridstore)
3. [SuccinctVmemStore](#3-succinctvmemstore)
4. [Columnar, Record, Tensor, Map and Graph Stores](#4-columnar-record-tensor-map-and-graph-stores)
5. [Selection Policy](#5-selection-policy)
6. [Selection by Elementary Dtype](#6-selection-by-elementary-dtype)
7. [Selection by Container](#7-selection-by-container)
8. [Text Hierarchy](#8-text-hierarchy)

---

# 1. Store Model and Store Image

A **store** is an ordered list of **segments** (`segment_bytes` raw bytes each, the last one shorter), each segment one frame, plus a **directory**. Positions are element indices; segment `k` covers elements `[elem_first[k], elem_first[k + 1])`.

**Store image** (the persisted and mountable form; level `cl_swapped`):

| Offset | Size | Field |
| --: | --: | :--- |
| 0 | 4 | `magic` `0x54534356` (bytes `56 43 53 54`) |
| 4 | 1 | `version` (`1`) |
| 5 | 1 | `store_kind` (`1` hybrid, `2` lanes, `3` columnar, `4` tensor, `5` map, `6` graph, `7` weight image) |
| 6 | 2 | reserved, zero |
| 8 | 4 | `segment_bytes` (power of two, `4096 .. 2^21`) |
| 12 | 4 | `segment_count` |
| 16 | 8 | `raw_total` |
| 24 | 8 | `dir_offset` (multiple of `64`) |
| 32 | 4 | `dir_len` |
| 36 | 4 | `dict_id` (`0` none) |
| 40 | 8 | `dict_xxh_sixty_four` (`0` when `dict_id == 0`) |
| 48 | 12 | reserved, zero |
| 60 | 4 | `crc32c` of bytes `0 .. 59` |

The directory is `segment_count` entries of `24` bytes: `frame_offset` (`u64`, multiple of `64`; multiple of `4096` for mountable images), `frame_len` (`u32`), `raw_len` (`u32`), `elem_first` (`u64`); followed by a directory `crc32c`. Frames are laid out after the directory, each padded to a multiple of `64` bytes (to `4096` when the image is mounted from `$tier5_storage`, so a page fault maps exactly one segment). Directory entries are validated on mount: offsets increasing, inside the image, `raw_len` sum equal to `raw_total`, else `ERR_CMP_BAD_FRAME`. The legacy image of the built engine (seven words, magic `0x56534D53`) is read by `cmp_store_import_legacy` and rewritten as a store image; no new legacy images are written.

# 2. HybridStore

The ranked-alphabet text and byte store of the prototype ([23](23-compression-prototype-port-and-module-parts.md)).

| Function | Contract |
| :--- | :--- |
| `cmp_hybrid_build(src, unit_bytes, mode, store, slab)` | counts units, ranks (count descending, unit ascending), chooses `bits` (tight or aligned), writes one `rank_pack` frame per segment; the alphabet is **per store** when `alphabet_len <= 256` and `segment_count <= 16`, otherwise **per segment** (a segment-local alphabet keeps ids narrow; the store-wide alphabet keeps patterns translating once) |
| `cmp_hybrid_translate(store, pattern, out_ids, &n)` | maps a pattern to ids once, `O(|pattern|)`; a unit outside the alphabet gives `n == 0` and a definite "no match" |
| `cmp_hybrid_find(store, ids, n, from, out, cap, &found)` | all match offsets from `from`, ascending, overlapping matches included, at most `cap` written, `found` the total count; matches that straddle a segment boundary are found by scanning each segment with the `n - 1` unit overlap of the next |
| `cmp_hybrid_count(store, ids, n, &count)` | counts without writing offsets |
| `cmp_hybrid_get(store, i, &unit)` | one unit |
| `cmp_hybrid_decode_slice(store, start, len, dst, dst_cap)` | decodes exactly `[start, start + len)`; bounds checked as `start <= total && len <= total - start` (no overflow); `dst_cap < len * unit_bytes` is `ERR_CMP_DST_TOO_SMALL` |
| `cmp_hybrid_view(store, start, len, &view)` | a borrowed `CompressedView` ([21](21-compression-vmem-integration.md) Section 5), no copy |
| `cmp_hybrid_save` / `cmp_hybrid_mount` | store image write and demand-paged mount |

When the alphabet exceeds `256` units the store switches `unit_bytes` ids to aligned `16` bits (still `rank_pack`), and when a text store passes `token_rank` selection ([8](#8-text-hierarchy)) the ids are word tokens. Write behaviour: a segment is immutable; the write path is in [21](21-compression-vmem-integration.md) Section 7.

# 3. SuccinctVmemStore

Lane stores over integer and float-bit lanes (a lane is one integer column of the same width).

| Function | Contract |
| :--- | :--- |
| `cmp_lanes_build(vals, unit_bytes, signed, kind, store, slab)` | `kind` `for_pack`, `delta_pack` (with sample table every `256` elements), `codebook`, `bitvector`, `sparse_bitmask`; `kind` automatic by [5](#5-selection-policy) |
| `cmp_lanes_get(store, i, &v)` | `O(1)` for `for_pack` and `codebook`; `O(256)` additions worst case for `delta_pack` |
| `cmp_lanes_count_eq(store, v, &count)`, `cmp_lanes_count_range(store, lo, hi, &count)` | in place on the compressed lanes; a bound outside the representable offsets answers without scanning |
| `cmp_lanes_sum(store, &sum)`, `cmp_lanes_min`, `cmp_lanes_max` | `for_pack` from the base and the offsets; sums that overflow the unit width are returned in `uint128`-style two-word out parameters (`lo`, `hi`) |
| `cmp_lanes_decode_slice(...)` | only the window |
| `cmp_succinct_rank`, `cmp_succinct_select`, `cmp_wavelet_access`, `cmp_wavelet_rank`, `cmp_wavelet_select`, `cmp_fm_count`, `cmp_fm_locate`, `cmp_fm_extract`, `cmp_louds_*`, `cmp_csr_*` | the operations of [17](17-compression-codec-catalog-and-frame-formats.md) Section 6 |

# 4. Columnar, Record, Tensor, Map and Graph Stores

**Column rule**: a collection of records is stored as one store per field (**SoA**), each field's segment chosen by [6](#6-selection-by-elementary-dtype); a row id is the element index in every column; a **record store** adds a directory of column stores and a validity bitvector per nullable field.

| Store | Layout | Query |
| :--- | :--- | :--- |
| record (`$struct`, `$tuple`, `$state_*` collections) | one column store per field; `$enum` tags in an aligned nibble or byte `rank_pack` (or `codebook` for sparse tag sets); `bool` fields in one `bitvector` each; strings in `HybridStore`; numerics in `for_pack`, `delta_pack` or `codebook` | predicate pushdown: a filter on one field scans only that column; the row ids it returns gather the other columns by `get` |
| `$union`, `$enum` with payload, `any` | tag column plus one column per variant (rows of other variants absent: a `sparse_bitmask`-style presence bitvector per variant) | tag filter first, payload on demand |
| wide integers (`int128` .. `int8k`, `uint128` .. `uint16k`) | **limb planes**: `soa_split` (kind record) with one plane per `8`-byte limb, little endian, high limbs usually `zero` or `for_pack`; as keys (UUIDs, hashes, post-quantum keys) `codebook` with `unit_bytes <= 64` or plane-wise `codebook` | equality on the codebook id of the key, range on the high planes first |
| tensor, matrix, vector, polynomial (`$vec`, `$mat`, `$tensor`, `$poly`, `$diagconv`) | tiles of `tile_elems` (default `4096` elements, row major, tile boundaries on whole rows when a row fits) each a segment; dense numeric by [6](#6-selection-by-elementary-dtype); pruned weights `sparse_bitmask`; the `$param` family and model weights: [19](19-compression-llm-weights-kv-and-neural-codec.md) | `get(row, col)`, `row slice` decode of whole tiles, tile-level dot products on `codebook` and `quant_block` data without widening |
| map, dict, hash table, set | keys column (`codebook` or `HybridStore`), values columns, **index** (open addressing over key ids, `uint16` or `uint32` slots, kept `cl_raw` because it is the hot path); a lookup hashes the key, probes ids, compares in the key store | `get`, `contains`, iteration in column order |
| ordered map (`$btree_map`) | sorted key column: integers `delta_pack`, strings **front coded** per leaf segment (shared-prefix length `ULEB`, suffix bytes, then `vlz` or `rank_pack` of the suffix stream) | `lower_bound` by sample table plus leaf decode |
| tree | `louds` plus payload columns indexed by node rank | `parent`, `first_child`, `degree`, `subtree_size` by `rank` and `select` |
| graph | `csr_delta`, weights in a column | `degree`, `neighbors`, edge scan without pointer chasing |
| stack, list, deque | segments of elements; the **top segment** is pinned `cl_raw`, the header (`32` bytes stack, `24` bytes list) is never compressed; segments below `cold_watermark` may go to `cl_packed` and `cl_swapped` | push and pop touch the top only; deep `pop` promotes a segment (faults it in) |
| queue, ring (`$buf`, `$chan`, `$rob` as live rings) | **not compressed** while live (slab alignment to cache lines and `$vpage`); archived history may be stored as a store | |
| handles, pointers, `$ref`, `$tny-ptr`, `$vpage`, `$reg`, translation tables | **never compressed** (provenance and sealing rules of [`../../engines/memory-safety.md`](../../engines/memory-safety.md)) | |

# 5. Selection Policy

Selection is a **pure function** `cmp_select(segment, dtype_tag, container_kind, policy) -> frame description`; the same inputs give the same answer on every host ([22](22-compression-determinism-errors-performance-and-tests.md) Section 1).

**Policy** (set per allocation or by the tenant default): `goal` (`scan`, `balanced`, `size`; default `balanced`), `level_cap` (the deepest level allowed, [21](21-compression-vmem-integration.md) Section 2), `lossy_ok` (default `false`), `verify` (round-trip check, default `true` below `cl_scan`), `segment_bytes`.

**Algorithm**:

1. A `$secret` allocation: refuse, `ERR_VMEM_POLICY_VIOLATION`.
2. All bytes zero: `zero`.
3. `raw_len < 64`: `raw` (the frame overhead of `28` bytes cannot pay).
4. Gather statistics over the whole segment (a segment is at most `2^26` bytes; above `1 MiB` use the first and last `256 KiB` and every sixteenth `64 KiB` block): distinct units `sigma` (exact up to `65536`), run density, zero fraction, integer `min` and `max` of lanes, order-zero entropy `H0` computed in fixed point (`16.16`, integer logarithm table, no floating point), repeated-word density.
5. Build the **candidate list** for the dtype ([6](#6-selection-by-elementary-dtype), [7](#7-selection-by-container)). Packers have **exact** size formulas (frame overhead plus params plus payload); `rans` uses `ceil(H0 * n / 8) + 4 + table`; block codecs are trial-encoded only when `goal == size` or the level is `cl_packed` or deeper.
6. `goal == scan`: keep only scan-capable candidates. `goal == balanced`: keep scan-capable candidates unless a non-scan candidate is smaller than the best scan-capable one by more than `25 percent`.
7. Choose the smallest candidate; ties by ascending `codec_id`.
8. Accept only if `frame_size <= raw_len - (raw_len >> 4)` (at least `6.25 percent` saved, overhead counted); otherwise `raw`.
9. If `verify`, decode the frame and compare; a mismatch is `ERR_CMP_NONDETERMINISTIC`, the segment stays `raw` and the event is counted (a codec bug is never silent).

Recompression: a frame is never re-encoded in place; demotion to a deeper level chooses a new frame from the **raw** segment or from the shallower frame decoded in a scratch buffer.

# 6. Selection by Elementary Dtype

Candidate lists are in **preference order before the size comparison** (the size comparison decides; the order is the fallback for equal sizes only through `codec_id`).

| Dtype | Representation and candidates | Scan and notes |
| :--- | :--- | :--- |
| `void`, `never` | no storage | not applicable |
| `any` | tag column (`rank_pack` aligned nibble) plus one column per tag (`soa_split` record) | tag filter first |
| `bool` | `bitvector` with directory; `1`-byte ABI form stays the uncompressed fallback (`> 0` is `1`, `<= 0` is `0` on conversion) | popcount, `and`, `or`, `xor`, `rank`, `select` on bits; control-flow predicate words follow the packing rule of the note |
| `int4` .. `int64`, `uint4` .. `uint64` | `for_pack`, `delta_pack` (sorted, timestamps, ids), `codebook` (repeated values), `sparse_bitmask` (mostly zero), `chain(byte_shuffle, rans)` for noise-like wide lanes; `int4`/`uint4` are `rank_pack` aligned nibbles | equality, range, `min`, `max`, `count`, `sum` in place |
| `int128` .. `int8k`, `uint128` .. `uint16k` | limb planes ([4](#4-columnar-record-tensor-map-and-graph-stores)) | per plane |
| `float4-2e1m`, `float8-*` | `codebook` or `micro_float_pack` (all values of the format fit a LUT of at most `256` entries held in `$tier0_cache`) | LUT-assisted dot products ([19](19-compression-llm-weights-kv-and-neural-codec.md)) |
| `float16`, `float32`, `float64`, `float128` .. `float16k` | lossless: `chain(byte_shuffle, rans)` or `chain(byte_shuffle, zstd)`, `chain(xor_stride, byte_shuffle, rans)` for series, `sparse_bitmask` for sparse tensors, `codebook` for few distinct values; lossy only with `lossy_ok` ([19](19-compression-llm-weights-kv-and-neural-codec.md)) | exact and tolerance equality only at `cl_scan` forms (`codebook`, `sparse_bitmask`); entropy forms decode first |
| `char8` | `rank_pack` (aligned `8` or tight), `token_rank`, `vlz` (names, comments), `chain(rank_pack tight, rans)` | pattern scan on `rank_pack` and `token_rank` |
| `char16`, `char32` | `rank_pack` with `unit_bytes` `2` or `4`; ASCII-only data is stored as `char8` tokens until a wider scalar is stored, then the store widens (rewritten segment by segment) | as `char8` |
| `str`, `str16`, `str32` (owned) | as the character dtype; large read-mostly strings add `wavelet_matrix` and `fm_index` over the ranked ids ([8](#8-text-hierarchy)); empty never allocates; minimum capacity `16` bytes is a property of the owner, not of the frame | `find`, `count`, `locate`, `extract` |
| `cstr`, `bstr` | borrowed views: **never selected** (the owning allocation is compressed, the view is a `CompressedView`) | |
| `byte`, `byte16` .. `byte1k` | `byte`: `rank_pack` aligned `8` or `4`, `rle`, `chain(rle, rans)`; wide `byte` blocks as `codebook` units (`unit_bytes <= 64`) or `chain(byte_shuffle, ...)` | `byte4` packs two per byte; SIMD byte-mask match |
| `cmplx-<base>` | `soa_split` kind complex: `re` and `im` each selected by the base dtype row; real-only data collapses `im` to `zero`; sparse imaginary parts to `sparse_bitmask` | per part scans; conjugate is a sign flip applied at decode; magnitude-bound rejection reads `re` and `im` ranges |
| `$frac($_dtype)` | `soa_split` kind frac: `sign` `bitvector`, `num` and `denom` at the narrowest unsigned width (`for_pack` or `codebook`); `denom` all one collapses to `zero`-like `for_pack` with `bits 1` | `sign` test and `denom == 1` test per part; comparison by cross product on decoded parts of the window |
| `$decimal($_esize, $_msize)` | `soa_split` kind decimal: `sign` `bitvector`, `active_nibbles` column (`for_pack`), `exp` and `mantissa` as nibble streams (`rank_pack` aligned `4`), trailing zero nibbles elided, `2` nibbles per byte | nibble-wise sign and exponent compare without widening |
| `$param` family elements (`int`, `uint`, `float`, `bool`, `cmplx-*`) | fixed element width (no elastic stretching); lossless packers by default; quantization tiers only when the allocation declares them (**PENDING**: the spelling of that declaration, see [19](19-compression-llm-weights-kv-and-neural-codec.md) Section 1); `$frac`, `$decimal`, `byte*`, `str*` are not allowed in the family | as numeric rows |
| registers, hardware descriptors (`REG[size]`, `$pu`, `$mem`, `$store`) | never compressed | |

# 7. Selection by Container

| Container (tag family) | Rule |
| :--- | :--- |
| `0x0_` hardware buffers, registers, channels, memory | not compressed live; `$buf` slabs of archived data may be stores |
| `0x1_` ownership, handles, smart pointers | never compressed |
| `0x2_` contiguous, fixed and cache-padded arrays | element rows of [6](#6-selection-by-elementary-dtype); padding bytes are never stored in a frame (the frame records elements, the layout is restored at decode) |
| `0x3_` maps, sets, priority heaps | maps and sets as [4](#4-columnar-record-tensor-map-and-graph-stores); heaps stay `cl_raw` (priority order is the hot path), archived heaps as arrays |
| `0x4_` sequences, queues, node based | `$list`, `$stack`, deque: segments with a pinned top; linked nodes are **repacked** into arrays at demotion (node pointers are not stored) and relinked at promotion by the owner |
| `0x5_` trees, graphs, flowcharts | `louds`, `csr_delta`, flowchart nodes as record stores |
| `0x6_` algebraic, tensor, polynomial | tiles, [4](#4-columnar-record-tensor-map-and-graph-stores) |
| `0x7_` parametric training containers | [19](19-compression-llm-weights-kv-and-neural-codec.md) |

# 8. Text Hierarchy

The owner's concept (characters, then words, then phrases, each layer frequency ranked) maps to layers a segment may use in sequence:

| Layer | Codec | Use |
| :--- | :--- | :--- |
| character | `rank_pack` | always available; scan capable; ids narrower than bytes when `sigma < 256` |
| word | `token_rank` | natural text and code at least `4 KiB`; `id_bytes 2`; typical `2` to `3` bytes per word instead of the word |
| phrase | `repair_grammar` | boilerplate-heavy cold text; decode on demand |
| index | `wavelet_matrix`, `fm_index` over the ranked ids | read-mostly corpora from `1 MiB`: `count`, `locate`, `extract` in microseconds without decoding |
| entropy | `rans` or `vlz` over any layer's bytes | cold levels |

Dictionary and table cost is part of the frame, so a layer is chosen only when the total, tables included, wins by the acceptance rule of [5](#5-selection-policy); short texts therefore stay `raw` or `rank_pack` (the observation of the source that tables dominate small inputs). Targets for each layer: [22](22-compression-determinism-errors-performance-and-tests.md) Section 5.

---

# 9. Cross-Links

[`16-compression-engine-scope-and-layering.md`](16-compression-engine-scope-and-layering.md) · [`17-compression-codec-catalog-and-frame-formats.md`](17-compression-codec-catalog-and-frame-formats.md) · [`21-compression-vmem-integration.md`](21-compression-vmem-integration.md) · [`../../conventions/string-dtype-and-operations.md`](../../conventions/string-dtype-and-operations.md) · [`../../conventions/byte-dtype-and-operations.md`](../../conventions/byte-dtype-and-operations.md) · [`../../conventions/complex-dtype-and-operations.md`](../../conventions/complex-dtype-and-operations.md) · [`../../conventions/fraction-and-decimal-dtypes-and-operations.md`](../../conventions/fraction-and-decimal-dtypes-and-operations.md) · [`../../conventions/stack-container-and-operations.md`](../../conventions/stack-container-and-operations.md) · [`../../conventions/dsa-containers-and-algorithms-conventions.md`](../../conventions/dsa-containers-and-algorithms-conventions.md)

- **Graph and tree files (`.vgr`)**: the stores of this section apply to the `.vgr` format of [`../../std/graphs/std-graphs-vgr-format.md`](../../std/graphs/std-graphs-vgr-format.md): column codecs per struct field (raw, frame of reference, delta, run length, dictionary) chosen by this selection policy, tree aware topology coding (LOUDS, balanced parentheses, delta CSR) decoded on load.
