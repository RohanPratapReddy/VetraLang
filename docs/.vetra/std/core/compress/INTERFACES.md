# Compress module: interfaces and conventions

Facade `../compress.vtra`, parts in this folder. Import `$import: $sc::compress;` (compile with `--root sc=<vetra>/std/core`). Every part also imports on its own, for example `$import: $sc::compress::inflate;`. Part names carry no digits: `lz_four` is LZ4, `bzip_two_*` is bzip2.

## Conventions of the concrete subset (until generics, results, classes and streams exist)

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `&$buf[u8]` input, `&mut $buf[u8]` output | `&[uint8]` slices owned by the caller; a string literal converts to the input | none, same type |
| `Result[u64, CompressError]` | status `int64` (0 success, else the band number 8860..8869) plus an out parameter `&uint64 out_len` | payload enums and generics |
| `CompressError` enum | int64 constants `ERR_COMP_*` and `COMP_OK` (part `errors`), `compress_error_name(code)` | the registered enum |
| `$buf[u8]` results with an internal allocation | not provided: the caller passes `dst` and receives the length; `compress_*_bound(n)` gives the size to reserve | none (the module allocates nothing) |
| `max_output_bytes` | the `max_out` parameter of every decoder (0 = only the destination slice limits) | none |
| classes `Lz4Codec`, `ZstdCodec`, ... with methods | functions named `compress_<format>_<operation>` and a workspace struct per codec | classes |
| `u32`, `u64` results | `uint64` holding the value | narrow types |
| `f64 compression_ratio`, floats | not provided | float rung |
| `$std::io::Reader` / `Writer` sinks, `$handle` | not provided | async and io streams |

## Memory and allocation

No part allocates. Workspaces are structs the caller declares (`$static:` or inside an arena of `mem`): `CompDeflate` (330 KiB), `CompLz4` (320 KiB), `CompSnappy` (64 KiB), `CompLzma` (400 KiB), `CompLzmaEnc` (5 MiB), `CompBz` (3.6 MiB), `CompBzEnc` (20 MiB), `CompZstd` (270 KiB). The LZ window of every decoder is the destination buffer itself. Every read and write is checked before it happens: a decoder reports `ERR_COMP_DST_BUFFER_TOO_SMALL` or `ERR_COMP_DECOMPRESSION_LIMIT_EXCEEDED` and never writes outside the destination slice.

## Names of the exported functions (status first, out parameters last)

`errors`: `COMP_OK`, `ERR_COMP_*`, `compress_error_name`.
`checksum`: `compress_crc32/crc32c/crc64/adler32(prev, data)`, `compress_bzcrc_update(reg, data)`, `compress_xxh32/xxh64(seed, data)`, `compress_crc32_combine`, `compress_adler32_combine`.
`bitio`: `CompBits`, `CompBitOut`, `CompBitsMsb` and their functions. `huffman`: `CompHuff`, `compress_huff_build/decode_lsb/decode_msb/lengths/codes`.
`inflate`: `compress_inflate_raw(src, start, dst, dict, max_out, &in_end, &out_len)`, `compress_inflate`. `deflate`: `CompDeflate`, `compress_deflate_bound`, `compress_deflate_raw(ws, src, dst, level, strategy, &out_len)`, strategy constants `COMP_DEFLATE_*`.
`zlib_gzip`: `compress_zlib_compress/decompress`, `compress_gzip_compress/decompress`, `compress_gzip_member`, `compress_inflate_wbits` (raw -15..-8, zlib 8..15, gzip 24..31, automatic 40..47).
`lz_four`: `CompLz4`, `compress_lz4_compress/compress_hc/decompress/decompress_partial/block_decode`, `compress_lz4_frame_compress/frame_decompress`, `compress_lz4_bound`.
`snappy`: `CompSnappy`, `compress_snappy_compress/uncompress/validate/uncompressed_length/compress_framed/uncompress_framed/bound`.
`range_coder`: `CompRc`, `CompRcEnc`, `compress_rc_*`, `compress_rce_*`. `lzma_decoder`: `CompLzma`, `compress_lzma_run/raw_decode/alone_decode`, `compress_lzma2_decode`. `lzma_encoder`: `CompLzmaEnc`, `compress_lzma_encode`, `compress_lzma_alone_compress`, `compress_lzma2_compress`, `compress_xz_compress`. `xz`: `compress_xz_decompress` (filter chains). `filters`: `compress_xz_filter_apply`, `compress_xz_filter_known`, `compress_xz_filter_align`, `COMP_XZ_FILTER_*`. `chain_writer`: `compress_xz_compress_chain`. `bzip_two/random_table`: `compress_bz_rnums` (randomised block table).
`bzip_two_decoder`: `CompBz`, `compress_bzip_two_decompress`. `bzip_two_encoder`: `CompBzEnc`, `compress_bzip_two_compress`, `compress_bzip_two_bound`.
`vlz_decoder`: `compress_vlz_decode(m, src, work, dict, expect_len, &out_at, &out_len)`, `compress_vlz_header`. `vlz_reference_encoder`: `CompVlzEnc`, `compress_vlz_encode(m, w, raw, dict, dict_id, lc, lp, pb, work, dst, &out_len)`. `vlz_dictionary`: `compress_vlz_dict_one`, `compress_vlz_dict_one_length`.
`zstd_decoder`: `CompZstd`, `compress_zstd_decompress`, `compress_zstd_decompress_dict`, `compress_zstd_frame_content_size`. `zstd_encoder` (with `fse_write`, `huf_write`, `match_find`, `block_write`): `CompZstdEnc`, `compress_zstd_compress_ws` (level, dictionary), `compress_zstd_compress`, `compress_zstd_skippable`, `compress_zstd_bound`.

## Behaviour contracts

Deterministic encoders: output is a pure function of the arguments. Decoders validate: header fields, reserved bits, sizes, checksums (gzip CRC-32 and ISIZE, zlib Adler-32, LZ4 frame xxHash32 header, block and content, Snappy masked CRC-32C, xz CRC-32/CRC-64/SHA-256 and index and footer, bzip2 block and stream CRC, zstd xxHash64), the Huffman code sets (oversubscribed and incomplete), distances, offsets, window size (zstd and xz limits), declared content sizes. Bomb handling: the output is bounded by `dst.len` and `max_out`, a declared size larger than the ratio the format can produce is rejected before any output (`1032:1` DEFLATE, `255:1` LZ4, snappy 22:1 per preamble).

Value container mapping (part `compress_container`; status `int64`, 0 or an ERR_VALUE_CONTAINER_* code; import `$sc::value_container::base` needs `--root cr=<std/crypto>` at build):
* `compress_to_container`, `compress_from_container`: compressed frame image (any format of the module) (image wrap: text schema, uint version, text kind, byte run, SHA-256 address)
