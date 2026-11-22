# Compress module: status of every section of std-compress-library.md

Status words: `done`, `subset` (part built, the rest named), `blocked-by-rung` (needs a language feature the bootstrap compiler lacks), `not-built` (writable, left out; the reason is given), `informative`.

| Section id | Topic | Status | Notes |
| :--- | :--- | :--- | :--- |
| std-compress-library#1 | architecture, sub-namespaces | informative | the parts of this folder mirror the sub-namespaces (`lz_four` for lz4, `bzip_two_*` for bzip2) |
| std-compress-library#1.1 | execution classes | blocked-by-rung | COMPUTE one-shot calls are built; the ASYNC file-backed classes, `$yield` intervals and SYNC-GATE need async and io |
| std-compress-library#2 | streaming interfaces | subset | `FlushMode` constants are not built; `CompressionConfig`, `CompressionMetrics`, the interfaces `CompressStream` and `DecompressStream` need classes, results and io: the one-shot buffer-to-buffer calls with `max_out` are the built surface. Decoders cannot resume mid stream: the caller gives the whole input |
| std-compress-library#2.1 | memory model | done | workspace structs, windows in the destination, no allocation (INTERFACES.md) |
| std-compress-library#3 | codec engines (heading) | subset | see 3.1 to 3.7 |
| std-compress-library#3.1 | LZ4 `Lz4Codec`, `Lz4FrameParams` | subset | block compress (acceleration), HC (levels 2..12 as hash chain depth, no optimal parser), decompress, partial decompress, history aware block decode (linked blocks), frame compress and decompress (block ids, linked, block checksum, content checksum, content size), skippable frames, `max_compressed_length`. Not built: `compress_dest_size`, dictionary frames (`dict_id`, `decompress_with_dict` is the `dict` argument of the block decoder only), stream objects |
| std-compress-library#3.2 | Zstandard `ZstdCodec`, `ZstdCDict`, `ZstdDDict`, `ZstdParam`, `ZstdCoverParams` | subset | decoder complete for single and multi frame input: raw, RLE and compressed blocks, Huffman (1 and 4 streams, FSE and direct weights, treeless), FSE tables (predefined, RLE, coded, repeat), repeat offsets, checksum, content size, window limit, skippable frames, raw content dictionaries, `frame_content_size`. Entropy format dictionaries (magic EC30A437) decode. Encoder: compressing blocks (hash chain match finder, greedy and lazy parsing, levels -131072 .. 22 mapped to chain depth, lazy steps and match targets, repeat offsets, Huffman or raw or RLE literals with one or four streams, predefined or described FSE sequence tables, raw or RLE block when smaller), checksum, raw content and entropy dictionaries (offsets limited to 131071 bytes). Host zstd decodes our frames and ours decodes host frames (crosscheck_zstd.sh). Not built: `train_dictionary*`, `set_param`, workers, long distance matching, streams, optimal parsing (ratio about that of the host at level 3 on text, not the host byte output) |
| std-compress-library#3.3 | DEFLATE, zlib, gzip: `DeflateStrategy`, `DeflateCodec`, `ZlibCodec`, `GzipFile`, `gzip_compress`, `gzip_decompress` | subset | encoder levels 0..9 and -1 (stored, greedy 1..3, lazy 4..9), strategies Default, Filtered, HuffmanOnly, Rle, Fixed; decoder with full validation, max_out, preset dictionary (zlib FDICT), multi member gzip, FHCRC, FEXTRA, FNAME, FCOMMENT, trailing zero padding, wbits dispatcher, combine functions in `checksum`. Not built: compress with a preset dictionary, `compressobj` and `decompressobj`, `GzipFile`, `unused_data` (the `in_end` out parameter of the zlib decoder carries it) |
| std-compress-library#3.4 | Snappy `SnappyCodec` | done | compress, uncompress, validate, uncompressed_length, framed compress and uncompress (masked CRC-32C, chunk types), bound. The raw encoder is a single pass hash matcher (output differs from the C library, is a valid stream) |
| std-compress-library#3.5 | Brotli `BrotliMode`, `BrotliCodec` | not-built | a decoder needs the 122784 byte static dictionary and the 121 transforms as `.vtra` data; the host has libbrotli only as a shared object, not as data to embed under the rules of this repository, so no oracle-safe copy was made. Writable without rungs, left for a later round |
| std-compress-library#3.6 | bzip2 `Bz2File` | subset | decoder (concatenated streams, block and combined CRC, lenient code sets like the reference) and encoder (levels 1..9, prefix doubling BWT, six tables with four refinement passes; sizes within 0.1 percent of bzip2). Randomised blocks are decoded (`bzip_two/random_table.vtra`, the 512 reference values generated and verified by `tests/stdlib/core/compress/bz_table.sh`; tests `bz_random.sh` build randomised streams from host bzip2 streams and check both readers, one and several blocks, flag without CRC refused). Not built: parallel decode, streams, files |
| std-compress-library#3.7 | LZMA, LZMA2, XZ: `LzmaFormat`, `LzmaCheck`, `LzmaFilterId`, `LzmaFilter`, `LzmaFile` | subset | LZMA1 raw and `.lzma` decode (end marker, known size), LZMA2 decode, `.xz` decode (checks none, CRC-32, CRC-64, SHA-256; multi block; concatenated streams; stream padding; index and footer verified; memlimit), LZMA1, LZMA2 and `.xz` encode (presets 0..9 by chain depth and nice length, rep matches, stored chunk fallback). Built: Delta (distance 1..256) and the branch converters x86, PowerPC, IA64, ARM, ARM Thumb, SPARC, ARM64, RISC-V (`lzma/filters.vtra`) and filter chains of up to four filters ending in LZMA2 in the `.xz` block header (a chain whose last filter is not LZMA2, LZMA2 not last, bad properties or misaligned start offset are `ERR_COMP_CORRUPT_HEADER_OR_MAGIC`; an unknown filter id is `ERR_COMP_UNSUPPORTED_ARCHIVE_METHOD`); writer `compress_xz_compress_chain` (`lzma/chain_writer.vtra`): one filter (Delta or a branch converter, optional start offset) in front of LZMA2 and several blocks with an index record each (RISC-V is read only: its encoder direction is not written). Tests: `xz_filters.vtra` (host xz fixtures and hostile block headers) and `xz_filters.sh` (our writer read back by the host `xz -t` and `xz -dc`, 448 cases). Not built: writer filter chains of more than one filter, RISC-V encoder direction, `CHECK_*` named constants (`COMP_XZ_CHECK_*` exist), lc/lp/pb other than 3/0/2 in the encoder, lc + lp above 8 |
| std-compress-library#4 | checksums | done | crc32, crc32c, crc64 (xz), adler32, xxh32, xxh64, bzip2 CRC, crc32 and adler32 combine; table implementations, no hardware paths (rung) |
| std-compress-library#5 | archive formats (heading) | not-built | `TarArchive`, `ZipArchive`, `ArchiveEntry`, `TarEntryKind`, `TarFormat`, `ZipMethod`, `ExtractFilter`: archives need paths, files and io; the document assigns the bundle layer to `std-file-archive-bundle-library.md` and the extraction policy needs the file system module |
| std-compress-library#5.1 | tar | not-built | see 5 |
| std-compress-library#5.2 | zip | not-built | see 5 |
| std-compress-library#5.3 | extraction safety policy | not-built | needs the file system; `ERR_COMP_ARCHIVE_PATH_TRAVERSAL` exists as a constant |
| std-compress-library#6 | `compression_stream_fsm` state machine, `$state_comp_*` structs | blocked-by-rung | `$stmac` is gated; the structs `$state_comp_init`, `$state_comp_dict_primed`, `$state_comp_block_compressing`, `$state_comp_entropy_flushing`, `$state_comp_trailer_emitted`, `$state_comp_error` and `compression_stream_fsm` are not declared |
| std-compress-library#7 | `$export` declarations | subset | names built: `CompressError` (as constants), `gzip_compress` and `gzip_decompress` (as `compress_gzip_compress` and `compress_gzip_decompress`); enums `LzmaFormat`, `LzmaCheck`, `LzmaFilterId`, `FlushMode`, `DeflateStrategy`, `BrotliMode`, `ZstdParam`, `TarEntryKind`, `TarFormat`, `ZipMethod`, `ExtractFilter` and objects `Lz4Codec`, `ZstdCodec`, `ZstdCDict`, `ZstdDDict`, `DeflateCodec`, `SnappyCodec`, `BrotliCodec`, `ZlibCodec`, `GzipFile`, `Bz2File`, `LzmaFile`, `TarArchive`, `ZipArchive` and structs `CompressionConfig`, `CompressionMetrics`, `ArchiveEntry`, `Lz4FrameParams`, `ZstdCoverParams`, `LzmaFilter` are classes or enums of the final spelling and wait for the class rung |
| std-compress-library#8.1 | codec bounds | done | `compress_deflate_bound`, `compress_lz4_bound`, `compress_snappy_bound`, `compress_bzip_two_bound`, `compress_zstd_bound` |
| std-compress-library#8.2 | edge cases | subset | empty input for every codec (tests), truncation, concatenated streams, skippable frames, determinism, level validation (not clamped except -1) are built; `wbits == 8` promotion not built; `ignore_trailing_garbage` not built (trailing bytes are an error except zero padding) |
| std-compress-library#8.3 | bomb limits | subset | `max_out` everywhere, ratio bounds (DEFLATE, LZ4, Snappy preamble), zstd and xz window and memory limits (`memlimit`); archive entry count and nested limits belong to the archive layer |
| std-compress-library#8.4 | `CompressError` | done | ten variants with the registered values, `compress_error_name`; `ERR_COMP_STREAM_ALREADY_FINISHED` and `ERR_COMP_ARCHIVE_PATH_TRAVERSAL` are declared and have no producer until streams and archives exist |
| std-compress-library#8.5 | thread safety | informative | workspaces are caller owned and not shared; one-shot functions share nothing except the lazily built read only tables of `checksum` and `inflate` |
| std-compress-library#8.6 | platform notes | informative | integer only, endianness handled by explicit loads |
| std-compress-library#8.7 | parity | informative | |
| std-compress-library#8.8 | migration | informative | |
| std-compress-library#8.9 | tests and benchmarks | subset | round trips, known answers (host tools), bit flip and truncation sweeps, fixed seed fuzzing, bombs, determinism are built (tests/stdlib/compress); `$sanitize` runs, the 42.zip family, slip tests and benchmarks are not (rungs, archives) |
| std-compress-library#9 | usage examples | informative | async and class based; classified by `doc_census` |
| std-compress-library#9.1 | LZ4 payload | informative | |
| std-compress-library#9.2 | streaming gzip | blocked-by-rung | async |
| std-compress-library#9.3 | tar.zst extraction | blocked-by-rung | async, archives |
| std-compress-library#9.4 | zip member | blocked-by-rung | async, archives |

## VLZ (VBF v2 and DCVBF v2 codec)

Built as parts on the LZMA range coder and model (`range_coder`, `lzma_decoder`, `lzma_encoder`): `vlz_decoder` (header, ULEB checks, canonical end, limits, history of dictionary plus output), `vlz_reference_encoder` (the normative greedy parse and the minimal trailing-zero range coder finish) and `vlz_dictionary` (dictionary 1, 8780 bytes, frozen hash). Tests: the vectors of the format document (reference encoder bytes, decoder, dictionary hash, negative cases), round trips with and without dictionary 1, fuzzing. Byte exactness against the private prototype implementation (outside the repository) was checked on 256 generated inputs (all generator kinds, lengths 0 to 20000, lc 3 and 0, dictionary 0 and 1) with equal bytes and with the prototype decoder reading ours; that check is not part of the repository gate because it needs the prototype.

| Part | Status | Notes |
| :--- | :--- | :--- |
| `vlz_decoder` | done | `ERR_COMP_*` mapping: the registry entry of the format document (`V1.13`) is the caller's mapping of every error of this codec |
| `vlz_reference_encoder` | done | window 65536, text (lc 3) and binary (lc 0) parameters, dictionary ids 1 and 2 supplied by the caller |
| `vlz_dictionary` | done | dictionary 1 only; dictionary 2 is dictionary 1 followed by the caller's plaintext |

## Compiler requests

Recorded in `tests/tools/compiler_requests.table` (rows for this module): a `$static` or `$const` array larger than the frame limit as a local, struct values in struct fields (arrays of structs work), `$static` inside function bodies, narrow out parameters, array literals as arguments.

## Rigorous tests still to write (separate pass)

The suite in `tests/stdlib/compress` already holds vectors, round trips, host tool cross checks, corruption sweeps, fuzz and bombs; the remaining needs are: mutation rows that kill the VLZ encoder decisions (rep versus match, length 2 distance limit) with larger VLZ vectors; byte exact comparison of the VLZ encoder with a second implementation inside the repository gate; xz multi-block and BCJ-free filter header negatives; LZ4 and Snappy library-made fixtures for max-window offsets in every frame variant; gzip FEXTRA, FNAME, FCOMMENT and FHCRC members made by the host tool; bit flip sweeps over streams of several blocks; the doc census extended to the examples once classes exist; path B (interpreter) twins.

| constant tables (compression_constants:zlib and lzma) | vars | built | data tables added by the constants pass |

## Value container mapping
The unified value container is the storage format (docs/conventions/unified-value-container-format.md section 15); in memory values and the existing byte formats are unchanged. Part `compress_container`.

| Stored form | Domain and subtype | What remains |
| :--- | :--- | :--- |
| compressed frame image (any format of the module) | image wrap: text schema, uint version, text kind, byte run, SHA-256 address | see note |

The frame is stored opaque and verified by hash only; no per format parsing, no frame metadata fields, no streaming of frames larger than one buffer.
