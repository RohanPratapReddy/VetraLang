# vvm_compression: status

| Section | Status | Notes |
| :-- | :-- | :-- |
| 17 frame, validation order, crc32c | built | vectors V1, V2, V3 and V11 cases in tests |
| 17 raw, zero, rle, rank_pack, for_pack | built | rank_pack encode is unit one byte only (units 2 and 4 decode only) |
| 17 delta_pack, codebook, bitvector frame, sparse_bitmask, byte_shuffle, xor_stride, soa_split, token_rank, repair_grammar | stub | `ERR_CMP_NOT_IMPLEMENTED` (E8399) |
| 17 rans, lz_four, zstd, chain, extension codecs | stub | `cmp_codec_provider_register` answers not implemented |
| 17 wavelet_matrix, fm_index, louds, csr_delta | stub | only bit rank and select (no directory, linear) exist |
| 18 HybridStore build, get, slice, count, find, translate | built | linear scan, not the shifted-image scan; save, mount, import_legacy, view are stubs |
| 18 selection policy | subset | zero, raw, rle, rank_pack only |
| 18 columnar, record, tensor, map, graph stores | stub | |
| 19 quant codecs, weight image, KV, activation, neural codec | stub | wait for the float rung |
| 20 VLZ hosting, names column, tenant dictionaries | stub | VLZ stays in std/core/compress |
| 21 tiers, views, write overlay, async, safety | stub | step functions first |
| 22 error band | built | registered in vre/registry; `VmemFailure` umbrella entry still pending owner confirmation |
| lanes as uint64, generics, floats | gap | language rungs |
| 17 flag bit3 | different | text says bit3 equals the catalog scan flag, the conformance vectors V1 to V3 carry flags 01 for scan codecs; vectors win: the encoder leaves bit3 clear, the decoder rejects bit3 set on a codec that is not scan capable |
