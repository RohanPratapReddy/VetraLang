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
| quant_outlier, quant_codebook, micro_float_pack | built | `weights/` sub-module; oracle frames match; quant_block encoder verifies the symmetric error bound itself (work = 4 bytes per element) |
| neural_ac | built | `neural/` sub-module: integer context mixing model (orders 0 to 3 hashed counters, logistic mixer, squash and stretch tables), integer arithmetic coder, no floats; model_id is the built-in class only, an external transformer predictor is not provided; filters 1 to 3 not built; known answer from an independent python model |
| KV and activation encoders | built | `kvcache/` (layouts over quant_block and quant_outlier) |
| columnar_store | built | `columnar/` sub-module: per chunk codec selection, zone maps, null bitmaps, row group footer, get, count and find with pushdown, hostile rules; scans decode one chunk (no codec specific in place scan) |
| parallel scan | built | `parscan/`: windows, shuffled runs, deterministic merge; rank_pack stores only |
| weight image, store image save/mount, import_legacy | not built | `cmp_weight_image_build` and the hybrid save, mount, import_legacy entry points stay stubs |

| vmem_tiers, async_io, safety, text_code | built | pure data structures and checks; AEAD frames in `platform/vvm/compression_sealed` |
| tenant dictionaries (`cmp_dictionary_register`), vlz dict 2 | not built | `ERR_CMP_DICT_MISMATCH` |
| reentrancy | built | `CmpCtx`; default context behind `cmp_encode` and `cmp_decode` |
| flag bit3 | different | vectors win |

Not built in the round of 2026-11-21 (second): weight image and store image save and mount, import_legacy; a compressing zstd encoder (raw and RLE blocks only); tenant dictionaries and VLZ dictionary 2 (`cmp_dictionary_register`); balanced parentheses forms; the level six float sub-module `compression_float` and its differential tests; zeroization uses a store loop with read back (importing `std/core/memory_ops_casting` pulls in a crypto-free but extra root every importer of the facade lacks, as the `cr` trap before; no optimizer exists in the bootstrap compiler to prove against).
