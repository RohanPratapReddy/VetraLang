# vvm_compression: interfaces and conventions

Facade `vpi.vtra`, parts in this folder. Library documents: `docs/platform/vvm/16` to `24`. Import a part: `$import: $vvm::compression::codecs;` (roots `vvm`, `sc`, `bt`); parts are `$lang: 1;`.

Conventions: every call returns `int64` (zero ok, else `ERR_CMP_*` of `E8380..E8399`); results go to `CmpRes { n, aux }`; callers own all buffers (the engine allocates nothing). `cmp_cnt`, `cmp_rank`, `cmp_sym` are module scratch, so encoding is not reentrant.

Parts and names:
- `errors`: `ERR_CMP_*`, `cmp_error_name`, `cmp_error_to_library`.
- `registry`: `cmp_codec_known/name/scan/lossy/ratio/built`, `CMP_C_*`, `CMP_MAX_RAW`, `cmp_codec_provider_register` (stub).
- `frame`: `CmpRes`, `CmpFrame`, `cmp_frame_read` (validation order of 17 section 2), `cmp_frame_seal`, `cmp_crc`, little endian `cmp_put*`/`cmp_get*`.
- `codecs`: `cmp_encode(codec, dtype, opt, src, dst, &r)`, `cmp_decode(frame, out, &r)`, `cmp_rle_size`, `cmp_rank_pack_size`, `cmp_bits_get/put`. Built: raw, zero, rle, rank_pack (encode unit one byte; decode units 1, 2, 4), for_pack (units 1, 2, 4, 8, signed; params 12 bytes as vector V6, `base` zero extended to the unit width).
- `select`: `cmp_select` (zero, raw, rle, rank_pack).
- `hybrid_store`: `CmpStore`, `cmp_hybrid_build/open/get/decode_slice/translate/count/find`.
- `succinct_store`: `cmp_succinct_rank/select` (no directory).
- `stubs`: `cmp_*` entry points answering `ERR_CMP_NOT_IMPLEMENTED`.

Added parts: `bit_util` (bit and unit helpers), `pack_more` (delta_pack, codebook, bitvector, sparse_bitmask, byte_shuffle, xor_stride; opt layouts in its header), `entropy` (rans, lz_four, vlz), `views` (CmpView, cmp_view_*). `codecs` also holds the chain. `succinct_store` adds `CmpBv`, `cmp_bv_open/rank1/rank0/select1/select0`. `cmp_encode` refuses a frame the decoder would refuse (`ERR_CMP_OUTPUT_LIMIT`). Scratch is module level, so encode and decode are not reentrant. Cases: `tests/platform/vvm/compression/{cmp_vectors,cmp_pack_more,cmp_entropy,cmp_views_succinct}`.

## Round of 2026-11-21 (per part names)

- `ctx`: `CmpCtx` (about 33 MiB, `cmp_ctx_bytes`), `cmp_default_ctx`, `cmp_encode_ctx/_work`, `cmp_decode_ctx/_work`, `cmp_work_need`, `cmp_decode_work_need`; scratch is no longer module level.
- `ext_codecs`: `cmp_provider_register/unregister/active/register_all`, `cmp_codec_provider_register`.
- `text_codecs`: token_rank, repair_grammar (`cmp_*_work_need`). `codecs`: soa_split, csr_delta, chain with work slices.
- `wavelet` (`cmp_wm_*`), `fm_index` (`cmp_fm_*`), `louds` (`cmp_louds_*`), `graph_store` (`cmp_csr_*`), `delta_index` (`cmp_delta_*`), `hybrid_store` (`cmp_hybrid_scan`, `_ctx` variants).
- `vmem_tiers` (`cmp_dir_*`, `cmp_tier_decide`, `cmp_seg_*`, `cmp_quota_*`, `cmp_overlay_*`, `cmp_page_*`), `async_io` (`cmp_aq_*`), `safety` (`cmp_cap_*`, `cmp_z_*`, `cmp_msx_*`), `text_code`, `soft_float`, `llm_weights` (`cmp_quant_block_*`).
- Sealing: `$vvm::compression_sealed` (`cmp_auth_seal/open`), needs roots sc and cr.

## Nested sub-modules (later round, 2026-11-21)
- `neural/`: `model` (`CmpNeural`, `cmp_nn_*`), `coder` (`CmpAc`, `cmp_ac_*`), `neural_ac` (`cmp_neural_encode/decode/gate`); codec 56 in the dispatcher.
- `columnar/`: `chunk` (`cmp_col_chunk_select`, `cmp_col_minmax`), `table` (`cmp_col_build/open/entry/decode_chunk/get/count/find`).
- `weights/`: `outlier` (codec 49), `codebook` (50, `cmp_quant_codebook_encode`), `micro` (51). `kvcache/`: `cmp_kv_encode`, `cmp_kv_keys_decode`, `cmp_activation_encode`. `parscan/`: `cmp_ps_split/run/reduce_count/merge_offsets`.
- `cmp_quant_block_encode` now takes a work slice and verifies the error bound. `cmp_codec_built` is true for every cataloged id (test: catalog iteration in cmp_services).
