# vvm_compression: status

Statuses: built (matches the document, tested), subset (limit named), not built (entry point in `stubs.vtra` answers `ERR_CMP_NOT_IMPLEMENTED` E8399), blocked.

| Doc name | Status | Notes |
| :-- | :-- | :-- |
| frame, crc32c, raw, zero, rle, rank_pack, for_pack, delta_pack, codebook, bitvector, sparse_bitmask, byte_shuffle, xor_stride, rans, lz_four, vlz | built | params 12 bytes for for_pack and delta_pack (erratum in doc 17); rank_pack encode unit one byte; codebook up to 32768 entries; VLZ dictionary 0 and 1 only |
| delta_pack sample table | built | `delta_index.vtra` |
| chain | built | work slice `cmp_work_need`; two step encode, up to three step decode |
| soa_split, token_rank, repair_grammar | built | oracle frames match |
| zstd | subset | decoder strict; encoder writes raw and RLE blocks (valid, no match search, no entropy coding), raw_len at most 8 MiB; no dictionaries |
| deflate, snappy, lzma, bzip_two | built | provider hook (closed table ids 17..21, `cmp_provider_register`), strict decoders, verified against python zlib, lzma, bz2 and an independent snappy encoder |
| wavelet_matrix, fm_index, louds, csr_delta | built | directories checked as decode rules; ops: access rank select count_range, count locate extract, navigation, degree neighbors |
| balanced parentheses form | not built | LOUDS only |
| quant_block | built | symmetric, asymmetric, planar, six tiers; exact soft float (`soft_float.vtra`), oracle frames match |
| quant_outlier, quant_codebook, micro_float_pack, neural_ac | not built | `cmp_quant_outlier_encode` etc. stay stubs; micro float codes exist in `soft_float` |
| weight image, store image save/mount, import_legacy, KV and activation encoders | not built | stubs |
| columnar_store, neural_codec | not built | MISSING rows of layout.allow remain |
| vmem_tiers, async_io, safety, text_code | built | pure data structures and checks; AEAD frames in `platform/vvm/compression_sealed` |
| tenant dictionaries (`cmp_dictionary_register`), vlz dict 2 | not built | `ERR_CMP_DICT_MISMATCH` |
| reentrancy | built | `CmpCtx`; default context behind `cmp_encode` and `cmp_decode` |
| flag bit3 | different | vectors win |
