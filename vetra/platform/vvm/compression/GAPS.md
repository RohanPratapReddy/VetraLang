# vvm_compression: status

Per-name checklist: built (matches the document, tested), subset (part exists, limit named), stub (registered, answers `ERR_CMP_NOT_IMPLEMENTED` E8399), blocked (needs a language rung).

| Doc 17 name | Status | Notes |
| :-- | :-- | :-- |
| frame, validation order, crc32c, chained flag rule | built | vectors V1 to V3 and V11 cases |
| raw, zero, rle | built | |
| rank_pack | subset | encode unit one byte; units 2 and 4 decode only; the shifted-image scan is not built |
| for_pack | built | units 1, 2, 4, 8, signed; params 12 bytes (vector V6) |
| delta_pack | subset | zigzag, canonical bits; no 256-element sample table |
| codebook | subset | units 1 to 64; encode and decode accept at most 1024 entries |
| bitvector | built | directory strides 0 or multiples of 64, directory verified as a decode rule; rank/select in succinct_store |
| sparse_bitmask | built | params 1 byte (unit) |
| byte_shuffle, xor_stride | built | standalone frames and chain steps |
| chain | subset | encode two steps, decode two or three; allowed shapes only; intermediates at most 65536 bytes |
| rans | built | vector V8; encode needs a ratio of at most 64 (a constant input is a zero or rle segment) |
| lz_four | built | library block codec; level byte must be zero |
| vlz | subset | dictionary 0 and 1; dict 2 and tenant dictionaries: `ERR_CMP_DICT_MISMATCH`; raw_len at most 253364 |
| soa_split, token_rank, repair_grammar | stub | not built |
| zstd, deflate, snappy, lzma, bzip_two | stub | extension codecs need the provider hook |
| wavelet_matrix, fm_index, louds, csr_delta | stub | only the bitvector directory exists |
| quant_block, quant_outlier, quant_codebook, micro_float_pack, neural_ac | stub / blocked | floats for scales (float rung) |
| 18 HybridStore build, get, slice, count, find, translate | built (linear scan) | save, mount, import_legacy stay stubs |
| 18 views (21 Section 5) | built | `views.vtra`; parallel scan not built |
| 18 selection | subset | zero, raw, rle, rank_pack |
| columnar_store, vmem_tiers, safety, text_code, async_io, llm_weights, neural_codec | missing | layout.allow keeps the MISSING rows; entry points in stubs |
| lanes as uint64, generics, floats | blocked | language rungs |
| flag bit3 | different | vectors win: the encoder leaves bit3 clear, the decoder rejects bit3 on a non scan codec |

Helpers built: zigzag, ULEB128 put/get (canonical, 10 byte limit), popcount (pack_more). Huffman, canonical Huffman and range coding exist in `std/core/compress` and are not part of the doc 17 catalog (no codec id), so they are not re-hosted.
