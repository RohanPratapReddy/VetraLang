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
