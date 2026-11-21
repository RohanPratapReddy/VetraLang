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

## Round of 2026-11-21 (third): nested sub-modules
- `match_encoder/`: `workspace` (`MatchWs` about 1.7 MiB, `MatchFse`, `cmp_match_bound`), `fse_write`, `huffman_write`, `chain_finder`, `sequence_write`, `frame_writer` (`cmp_match_compress(&MatchWs, src, dict, dict_id, level, dst, &CmpRes)`, one frame, levels 1 to 22, deterministic). The codec 17 hook (`cmp_zstd_encode` in `ext_codecs`) uses it with a module level workspace. `tests/.../cmp_match_cross.sh` checks frames with the system zstd tool (SKIP when absent).
- `dictionary/`: `tenant` (`CmpDictTable`, `cmp_dict_table_init/register/lookup/check/evict/evict_tenant/count/off/len/kind`, export and import image), `training` (`CmpDictTrain`, `cmp_dict_train`; secret or foreign samples answer `VMEM_ERR_POLICY_VIOLATION`), `vlz_dict` (`cmp_vlz_dict_two_build`, `cmp_dict_vlz_encode/decode`), `zstd_frame` (`cmp_dict_zstd_encode/decode/end`). The registry is caller owned; no new error codes.
- `store_image/`: `image` (`CmpMount`, `CmpImgSeg`, `CmpImgW`, `cmp_img_begin/add/finish`, `cmp_mount_open/seg/seg_check/verify/verify_ctx/locate`), `tensors` (`CmpTensor`, `CmpWimg`, `cmp_wimg_table_put/ext_seal/begin/open/tensor/find/tensor_seg`); in `hybrid_store`: `cmp_hybrid_save/mount/import_legacy`, `cmp_hybrid_mount_get/decode_slice/find/count`, `cmp_hybrid_save_work`.
- `balanced_parens/`: `parens` (`CmpBp`, `cmp_bp_open/encode/encode_bits/slab_words`, queries `cmp_bp_*`: rank_open, rank_close, select_open, select_close, excess, depth, find_close, find_open, enclose, parent, first_child, last_child, next_sibling, prev_sibling, subtree_size, degree, is_leaf, node_rank, node_select), `convert` (`cmp_bp_from_parents/degrees/louds`, `cmp_bp_work_*`).
- `neural/` additions: `filters` (`cmp_nf_valid/apply/invert`), `transformer` (`CmpTf`, `cmp_tf_register/unregister/digest_equal/reset/predict/update`; weight blob layout in the file header), `token_coder` (`CmpTac`, `cmp_tac_*`). `cmp_neural_encode(&CmpNeural, &CmpTf, src, dst, opt, work, &CmpRes)` and `cmp_neural_decode(&CmpNeural, &CmpTf, f, &fr, out)` (changed signatures); codec 56 opt = block_len | filter_id << 32 | filter_arg << 40 | predictor << 48; `CmpCtx.tf` holds the registered predictor (`cmp_tf_register(&cx.tf, blob)`); with a filter the encoder needs `cmp_work_need(56, raw_len, opt)` = raw_len work bytes. The entropy gate is measured on the filtered stream.
- `kvcache/window.vtra`: `CmpKvPolicy`, `CmpKvw`, `cmp_kvw_policy_default/ok`, `cmp_kvw_groups_ready`, `cmp_kvw_layer_tier`, `cmp_kvw_max_len`, `cmp_kvw_work_need`, `cmp_kvw_build`, `cmp_kvw_append`, `cmp_kvw_open`, `cmp_kvw_get`, `cmp_kvw_is_exact`.
- `$vvm::compression_float` (sibling of `compression`, language level six): `cmpf_from_bits/to_bits/wide/pow_two`, `cmpf_add/sub/mul/div/lt`, `cmpf_rne`, `cmpf_f16_from_f32/to_f32`, `cmpf_f32_from_int/to_int_rne`, `cmpf_sym_scale/code/value`, `cmpf_asym_scale/zero/code/value`, `cmpf_sym_group/asym_group`; the same bit pattern interface as `soft_float`.
- `stubs.vtra` no longer holds `cmp_weight_image_build`, `cmp_ac_encode/decode`, `cmp_dictionary_register`.
