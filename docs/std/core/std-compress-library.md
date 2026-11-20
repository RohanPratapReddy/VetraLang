# STANDARD COMPRESSION & STREAMING ARCHIVES LIBRARY ($std::compress)

- **NOTE**: This specification defines the complete Standard Compression & Archives Library (`$std::compress`, aliased as `$std::archive`). It provides ultra-fast streaming codecs (LZ4, Zstandard, DEFLATE/zlib/gzip, Snappy, Brotli, bzip2, LZMA/XZ), integrity checksums and archive formats (Tar, Zip). The multi-format *bundle* layer (`.7z`, `.rar` read, `.vbundle`, directory packing helpers) lives in [`std-file-archive-bundle-library.md`](../file/std-file-archive-bundle-library.md); this document owns the codecs and the two streaming container formats it builds on.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.
- **NOTE (round 2)**: the receiver notation of the `$class` bodies is the dominant implicit-receiver form of this file (owner has not chosen the final notation; gap `R2-A5-02`). Errors are the typed `$enum` [`CompressError`](#84-error-enum-compresserror-e8860e8869) (section 8.4); the legacy ordinals `ERR_COMP_001`..`ERR_COMP_010` and the former struct `CompressError { code, error_id, message }` survive only as the mapping table of that section. File-backed APIs also surface `IoError` of [`std-io-library.md`](std-io-library.md); where both can occur the error type is `AnyError` and the concrete cause is recovered with `downcast_ref[CompressError]()`.

## Table of contents

1. Architecture, sub-namespaces, execution classes
2. Streaming codec interfaces (`CompressStream`, `DecompressStream`, flush modes, limits)
3. Codec engines: 3.1 LZ4, 3.2 Zstandard, 3.3 DEFLATE / zlib / gzip, 3.4 Snappy, 3.5 Brotli, 3.6 bzip2, 3.7 LZMA / XZ
4. Integrity checksums and framing (`crc32`, `crc32c`, `adler32`, `xxh32/64`)
5. Archive formats: 5.1 Tar, 5.2 Zip, 5.3 extraction safety policy
6. Formal state machine: streaming compression pipeline (`$stmac`)
7. Export declarations (`$export`)
8. Extended API reference: codec bounds (8.1), edge cases (8.2), decompression-bomb limits (8.3), errors (8.4), thread-safety & tiers (8.5), platform notes (8.6), parity (8.7), migration (8.8), tests & benchmarks (8.9)
9. Practical ingestion & usage examples

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$std::compress` provides both high-ratio and ultra-low-latency streaming codecs:

| Sub-Namespace | Core Algorithms | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$std::compress::lz4`** | Ultra-fast block and frame compression (multi-GB/s per core), HC mode, dictionary, linked blocks | `$vmem.$tier0_cache` (64 KiB hash table) |
| **`$std::compress::zstd`** | High-ratio compression combining finite state entropy (tANS), Huffman and LZ77; long-distance matching, dictionaries, multithreaded frames | `$vmem.$tier2_dram` |
| **`$std::compress::deflate`**| RFC 1951 DEFLATE, RFC 1950 zlib, RFC 1952 gzip web/archive compatibility | `$vmem.$tier2_dram` (32 KiB window + hash chains) |
| **`$std::compress::snappy`** | Google byte-oriented fast database streaming compression (raw and framed) | `$vmem.$tier0_cache` |
| **`$std::compress::brotli`** | RFC 7932 asymmetric high-density text & web dictionary compression | `$vmem.$tier2_dram` (built-in 122 KiB dictionary in `.rodata`) |
| **`$std::compress::bzip2`** | Burrows-Wheeler + MTF + Huffman block sorter, 100-900 KiB blocks | `$vmem.$tier2_dram` |
| **`$std::compress::lzma`** | LZMA / LZMA2 range coder, `.xz` and legacy `.lzma` containers, BCJ filters | `$vmem.$tier2_dram` (dictionary up to 1.5 GiB) |
| **`$std::compress::checksum`** | `crc32`, `crc32c`, `adler32`, `xxh32`, `xxh64` primitives (thin re-exports of `$std::hash`) | registers / `$tier0_cache` |
| **`$std::compress::archive`**| Tar (POSIX ustar / GNU / PAX) streaming reader/writer and Zip container reader/writer | `$vmem.$tier5_storage` (file) + `$tier2_dram` (directory index) |

## 1.1 Execution classes

| Class | APIs | Rule |
| :-: | :--- | :--- |
| **COMPUTE** (synchronous, never parks) | one-shot buffer-to-buffer codecs (`compress`, `decompress`, `max_compressed_length`, checksums, `CompressStream.write_chunk` on an in-memory sink) | pure CPU on the calling `$routine`; inserts a `$yield` every `2^20` input bytes (`yield_interval` in `CompressionConfig`) so a 1 GiB `compress` never starves peers under `$tc` |
| **ASYNC** | every operation that touches a file, socket, pipe or other `$std::io` `Reader`/`Writer` (`GzipFile.read/write/close`, `TarArchive.extract_all`, `ZipArchive.extract_entry`, `compress_stream` sinks, `*_async` twins of the one-shot codecs for multi-MiB inputs) | return `$handle[T]` (`await`/`?` inside `$async $fn`); completion via `$intr_cycle` of the I/O ring; large one-shot jobs may be split across the `$tc` worker pool (`workers > 1`, section 3.2) |
| **SYNC-GATE** | `ZipArchive.close` / `TarArchive.finish` on a stream opened with `$durable` only: the final `fsync` is the strict durability fence of `std-io-library.md` | every other operation has no gate |

Consequence: the `Result[u64, ...]`-returning one-shot calls below are COMPUTE; the identically named methods on file-backed classes return `$handle[Result[u64, AnyError]]`. Examples always show the awaited form.

---

# 2. STREAMING CODEC INTERFACES ($std::compress::stream)

All compression algorithms implement zero-copy stream interfaces:

```vetra
$struct: CompressionConfig {
    i32 compression_level;          # codec-specific: lz4 1..12, zstd -7..22, deflate 0..9 (-1 = 6), brotli 0..11, bzip2 1..9, lzma 0..9
    u32 window_log_size;            # LZ77 sliding window bit width (e.g., 10 to 31)
    bool use_dictionary;            # Custom pre-trained dictionary enabled
    *const u8 dictionary_ptr;
    u64 dictionary_size;
    u32 workers;                    # 0 = single-threaded; N = number of $tc worker routines for block-parallel codecs (zstd, xz, lz4 frame)
    u64 max_output_bytes;           # decompression-bomb cap (default 1 GiB; 0 = unlimited, must be opted into explicitly)
    bool verify_checksum;           # default true on decode; false only for trusted data (saves ~10 percent)
    u32 yield_interval_log2;        # COMPUTE codecs `$yield` every 2^n input bytes (default 20)
}

$struct: CompressionMetrics {
    u64 uncompressed_bytes;
    u64 compressed_bytes;
    f64 compression_ratio;
    u64 elapsed_nanoseconds;
}

$enum: FlushMode : u8 {
    NoFlush = 0,       # Z_NO_FLUSH: codec decides block boundaries
    Partial = 1,       # Z_PARTIAL_FLUSH (legacy)
    Sync = 2,          # Z_SYNC_FLUSH: byte-align, emit empty stored block (decoder can resume at this point)
    Full = 3,          # Z_FULL_FLUSH: Sync + reset history (random-access restart point)
    Finish = 4,        # end of stream: emit trailer / checksum
    Block = 5          # Z_BLOCK: stop at next block boundary
}

$interface: CompressStream {
    $fn:"write_chunk"(&$buf[u8] uncompressed_chunk) -> Result[u64, AnyError];
    $fn:"flush"(FlushMode mode <- FlushMode::Sync) -> Result[void, AnyError];
    $fn:"finish"() -> Result[CompressionMetrics, AnyError];
    $fn:"reset"() -> Result[void, CompressError];           # reuse state for a new frame without reallocating windows
    $fn:"pledged_size"(u64 size) -> Result[void, CompressError];   # tell the codec the total input size up front (zstd frame header content size)
}

$interface: DecompressStream {
    $fn:"read_chunk"(&mut $buf[u8] output_buffer) -> Result[u64, AnyError];
    $fn:"unused_data"() -> &$buf[u8];                       # bytes after the end of the frame (concatenated-stream handling)
    $fn:"eof"() -> bool;                                    # frame end reached and trailer verified
    $fn:"needs_input"() -> bool;
    $fn:"bytes_consumed"() -> u64;
}
```

`write_chunk` returns the number of input bytes consumed (always all of them for the buffering codecs; it may be less than `len` for `Brotli` with a bounded output ring when `flush` pressure is applied). `finish()` is idempotent only until it first succeeds; calling `write_chunk`/`flush` afterwards returns `ERR_COMP_STREAM_ALREADY_FINISHED`. A stream object is bound to its sink: dropping it without `finish()` runs `$drop`, which makes a best-effort `Finish` flush and discards any error (callers who need the error call `finish()` explicitly, mirroring `BufWriter`).

## 2.1 One-shot vs streaming memory model

| Mode | Memory | Typical use |
| :--- | :--- | :--- |
| One-shot (`compress`/`decompress` into caller `$buf[u8]`) | window + tables from the codec's internal `$tier0_cache`/`$tier2_dram` arena, freed before return; output is the caller's buffer | request/response payloads <= 64 MiB |
| Streaming (`CompressStream` / `DecompressStream`) | one codec context per stream (zstd level 3: ~1.3 MiB compress, ~128 KiB + window decompress; lz4: 16 KiB..256 KiB; xz preset 6: 94 MiB compress, 8 MiB decompress), reused by `reset()` | files, sockets, unbounded streams |
| Dictionary (`ZstdCDict`/`ZstdDDict`, `Lz4Dict`, `DeflateDict`) | immutable, `Send + Sync`, shared by many streams; digested once (zstd: entropy tables + `hashLog` seeds) | many small similar messages |

---

# 3. HIGH-SPEED ALGORITHM ENGINES ($std::compress::*)

## 3.1 LZ4 Real-Time Codec (`Lz4Codec`)
Optimized for real-time memory buses and network packet streams. Two wire formats: the *block* format (no header, caller stores the original length) and the *frame* format (magic `0x184D2204`, optional content size, block independence flag, xxHash32 header/content checksum):
```vetra
$class: "Lz4Codec" {
    # block API (COMPUTE)
    $fn:"compress"(mut $buf[u8] src, mut $buf[u8] dst) -> Result[u64, CompressError];
    $fn:"compress_fast"(&$buf[u8] src, &mut $buf[u8] dst, i32 acceleration <- 1) -> Result[u64, CompressError];     # acceleration >= 1; larger = faster, lower ratio
    $fn:"compress_hc"(&$buf[u8] src, &mut $buf[u8] dst, i32 level <- 9) -> Result[u64, CompressError];             # levels 2..12 (optimal parser at 10+)
    $fn:"compress_dest_size"(&$buf[u8] src, &mut $buf[u8] dst) -> Result[Tuple[u64, u64], CompressError];          # (consumed, produced): fit as much input as possible into a fixed dst
    $fn:"decompress"(mut $buf[u8] src, mut $buf[u8] dst) -> Result[u64, CompressError];
    $fn:"decompress_safe_partial"(&$buf[u8] src, &mut $buf[u8] dst, u64 target_output_size) -> Result[u64, CompressError];
    $fn:"decompress_with_dict"(&$buf[u8] src, &mut $buf[u8] dst, &$buf[u8] dict) -> Result[u64, CompressError];
    $fn:"max_compressed_length"(u64 source_bytes) -> u64;            # n + n/255 + 16
    # frame / stream API
    $fn:"compress_frame"(&$buf[u8] src, &mut $buf[u8] dst, Lz4FrameParams params) -> Result[u64, CompressError];
    $fn:"decompress_frame"(&$buf[u8] src, &mut $buf[u8] dst) -> Result[u64, CompressError];
    $fn:"compress_stream"($std::io::Writer sink) -> CompressStream;
    $fn:"decompress_stream"($std::io::Reader source) -> DecompressStream;
}

$struct: Lz4FrameParams {
    u32 block_size_id;               # 4 = 64 KiB, 5 = 256 KiB, 6 = 1 MiB, 7 = 4 MiB (default 4)
    bool block_linked;               # true = later blocks may reference earlier ones (better ratio, no random access)
    bool content_checksum;           # xxHash32 over all content (default true)
    bool block_checksum;
    Option[u64] content_size;
    Option[u32] dict_id;
}
```
Decompression never reads or writes outside `src`/`dst`: all `decompress*` entry points are the *safe* variants (the unchecked `LZ4_decompress_fast` of the C library is **not provided**). `decompress_safe_partial` stops after `target_output_size` bytes, which makes prefix extraction O(prefix).

## 3.2 Zstandard Adaptive Entropy Codec (`ZstdCodec`)
Combines LZ77 sliding matches with asymmetric numeral systems (tANS) and Huffman literal coding. Frame magic `0xFD2FB528`; skippable frames `0x184D2A5?`:
```vetra
$class: "ZstdCodec" {
    $fn:"new"(CompressionConfig config) -> ZstdCodec;
    $fn:"compress"(&$buf[u8] src, &mut $buf[u8] dst) -> Result[u64, CompressError];
    $fn:"decompress"(&$buf[u8] src, &mut $buf[u8] dst) -> Result[u64, CompressError];
    $fn:"train_dictionary"($list[&$buf[u8]] samples, u64 dict_size) -> Result[$buf[u8], CompressError];
    $fn:"train_dictionary_cover"($list[&$buf[u8]] samples, u64 dict_size, ZstdCoverParams params) -> Result[$buf[u8], CompressError];   # COVER / fastCover algorithm
    $fn:"set_param"(ZstdParam p, i32 value) -> Result[void, CompressError];
    $fn:"frame_content_size"(&$buf[u8] frame) -> Result[Option[u64], CompressError];        # reads the frame header only
    $fn:"frame_dict_id"(&$buf[u8] frame) -> Option[u32];
    $fn:"find_frame_compressed_size"(&$buf[u8] src) -> Result[u64, CompressError];          # walk one frame without decoding (concatenated frames)
    $fn:"compress_stream"($std::io::Writer sink) -> CompressStream;
    $fn:"decompress_stream"($std::io::Reader source) -> DecompressStream;
    $fn:"compress_async"(&$buf[u8] src, &mut $buf[u8] dst) -> $handle[Result[u64, CompressError]];
    $fn:"max_compressed_length"(u64 source_bytes) -> u64;                                   # n + (n >> 8) + 128 (+ margin below 128 KiB)
}

$enum: ZstdParam : u8 {
    CompressionLevel = 0, WindowLog = 1, HashLog = 2, ChainLog = 3, SearchLog = 4, MinMatch = 5,
    TargetLength = 6, Strategy = 7, LongDistanceMatching = 8, EnableLdmWindowLog = 9,
    ContentSizeFlag = 10, ChecksumFlag = 11, DictIdFlag = 12, Workers = 13, JobSize = 14, Overlap = 15,
    Rsyncable = 16, Format = 17, BlockSize = 18
}

$struct: ZstdCoverParams { u32 k; u32 d; u32 steps; u32 split_point_pct; u32 workers; }

$class: "ZstdCDict" { $fn:"new"(&$buf[u8] dict, i32 level) -> Result[ZstdCDict, CompressError]; $fn:"id"() -> u32; }     # Send + Sync, shareable
$class: "ZstdDDict" { $fn:"new"(&$buf[u8] dict) -> Result[ZstdDDict, CompressError]; $fn:"id"() -> u32; }
```
Level map (default 3): `-7..-1` ultra-fast (negative levels = acceleration), `1..3` fast, `4..9` balanced (lazy), `10..19` btlazy2/btopt, `20..22` btultra2 (needs `window_log >= 27` for the best ratio; decoder memory limit check applies, see 8.3). `workers > 0` splits input into `job_size` chunks (default `4 * window`) compressed in parallel on the `$tc` pool with overlap sharing; output is *bit-identical* regardless of `workers` only when `rsyncable == false` and `job_size` is fixed; the default is the deterministic mode (identical bytes for equal `(level, window_log, workers_ignored)` inputs, section 8.6).

## 3.3 RFC 1951 DEFLATE / zlib / gzip, plus the Python zlib / gzip surface
```vetra
$enum: DeflateStrategy : u8 { Default = 0, Filtered = 1, HuffmanOnly = 2, Rle = 3, Fixed = 4 }

$class: "DeflateCodec" {
    $fn:"compress_gzip"(&$buf[u8] src, u8 level) -> Result[$buf[u8], CompressError];
    $fn:"decompress_gzip"(&$buf[u8] src) -> Result[$buf[u8], CompressError];
    $fn:"compress_raw"(&$buf[u8] src, u8 level <- 6, DeflateStrategy strategy <- DeflateStrategy::Default) -> Result[$buf[u8], CompressError];
    $fn:"decompress_raw"(&$buf[u8] src, Option[u64] max_output <- $none) -> Result[$buf[u8], CompressError];
    $fn:"max_compressed_length"(u64 source_bytes) -> u64;            # n + (n>>12) + (n>>14) + (n>>25) + 13 (zlib deflateBound)
}

$class: "ZlibCodec" {                          # Python zlib parity
    $fn:"compress"(&$buf[u8] data, i32 level <- -1, i32 wbits <- 15) -> Result[$buf[u8], CompressError];
    $fn:"decompress"(&$buf[u8] data, i32 wbits <- 15, u64 bufsize <- 16384) -> Result[$buf[u8], CompressError];
    $fn:"compressobj"(i32 level <- -1, i32 method <- 8, i32 wbits <- 15, i32 mem_level <- 8, DeflateStrategy strategy <- DeflateStrategy::Default, Option[&$buf[u8]] zdict <- $none) -> CompressStream;
    $fn:"decompressobj"(i32 wbits <- 15, Option[&$buf[u8]] zdict <- $none) -> DecompressStream;
    $fn:"adler32"(&$buf[u8] data, u32 value <- 1) -> u32;
    $fn:"crc32"(&$buf[u8] data, u32 value <- 0) -> u32;
    $fn:"crc32_combine"(u32 crc_a, u32 crc_b, u64 len_b) -> u32;
    $fn:"adler32_combine"(u32 a, u32 b, u64 len_b) -> u32;
}

$class: "GzipFile" {                           # Python gzip.GzipFile / gzip.open parity (ASYNC on files)
    $fn:"open"(string filename, string mode <- "rb", u8 compresslevel <- 9) -> $handle[Result[GzipFile, AnyError]];
    $fn:"read"(i64 size <- -1) -> $handle[Result[$buf[u8], AnyError]];
    $fn:"read1"(i64 size <- -1) -> $handle[Result[$buf[u8], AnyError]];
    $fn:"readline"() -> $handle[Result[$buf[u8], AnyError]];
    $fn:"write"(&$buf[u8] data) -> $handle[Result[u64, AnyError]];
    $fn:"flush"(FlushMode mode <- FlushMode::Sync) -> $handle[Result[void, AnyError]];
    $fn:"peek"(u64 n) -> $handle[Result[$buf[u8], AnyError]];
    $fn:"seek"(i64 offset, SeekWhence whence <- SeekWhence::SEEK_SET) -> $handle[Result[u64, AnyError]];   # forward seeks decode and discard; backward seeks rewind and re-decode
    $fn:"header_mtime"() -> Option[u32];   $fn:"header_name"() -> Option[string];   $fn:"set_header"(Option[string] name, u32 mtime) -> void;
    $fn:"close"() -> $handle[Result[void, AnyError]];
}
$fn:"gzip_compress"(&$buf[u8] data, u8 compresslevel <- 9, Option[u32] mtime <- $none) -> Result[$buf[u8], CompressError];     # mtime $none = 0 (reproducible output)
$fn:"gzip_decompress"(&$buf[u8] data) -> Result[$buf[u8], CompressError];
```
`wbits`: `8..15` = zlib wrapper with that window log, `-8..-15` = raw DEFLATE, `24..31` = gzip, `40..47` = auto-detect on decompress (section 8.2). A preset dictionary (`zdict`, RFC 1950 `FDICT` flag with Adler-32 of the dictionary) mismatching the stream's `dict_id` is `ERR_COMP_DICTIONARY_MISMATCH`. The zlib trailer is verified before the final byte of output is returned from `eof()`. `GzipFile` reads concatenated members (RFC 1952 section 2.2) transparently; header `FEXTRA`, `FNAME`, `FCOMMENT`, `FHCRC` are parsed and skipped; `mtime` defaults to `0` on write so identical input gives identical bytes (reproducible builds). zlib-ng style acceleration (SIMD `crc32` via `PCLMULQDQ`/`PMULL`, chunked `memcpy` match copy) is an implementation detail; the format and the `max_compressed_length` bound are the zlib ones.

## 3.4 Snappy (raw and framed)
```vetra
$class: "SnappyCodec" {
    $fn:"compress"(&$buf[u8] src, &mut $buf[u8] dst) -> Result[u64, CompressError];                   # raw format: varint(length) + elements
    $fn:"uncompress"(&$buf[u8] src, &mut $buf[u8] dst) -> Result[u64, CompressError];
    $fn:"uncompressed_length"(&$buf[u8] src) -> Result[u64, CompressError];                           # reads the varint prefix only
    $fn:"validate"(&$buf[u8] src) -> bool;                                                            # IsValidCompressed without producing output
    $fn:"compress_framed"(&$buf[u8] src) -> Result[$buf[u8], CompressError];                          # "sNaPpY" stream identifier, 64 KiB chunks, masked CRC-32C
    $fn:"uncompress_framed"(&$buf[u8] src) -> Result[$buf[u8], CompressError];
    $fn:"max_compressed_length"(u64 source_bytes) -> u64;                                             # 32 + n + n/6
}
```
The CRC-32C of each framed chunk is *masked*: `((crc >> 15) | (crc << 17)) + 0xA282EAD8`. Chunk types `0x00` compressed, `0x01` uncompressed, `0xFF` stream identifier, `0x80..0xFD` skippable, `0x02..0x7F` reserved (unskippable: `ERR_COMP_CORRUPT_HEADER_OR_MAGIC`).

## 3.5 Brotli
```vetra
$enum: BrotliMode : u8 { Generic = 0, Text = 1, Font = 2 }

$class: "BrotliCodec" {
    $fn:"compress_web"(&$buf[u8] src, u32 quality, u32 lgwin) -> Result[$buf[u8], CompressError];       # quality 0..11, lgwin 10..24 (30 with large-window)
    $fn:"decompress_web"(&$buf[u8] src) -> Result[$buf[u8], CompressError];
    $fn:"compress_ex"(&$buf[u8] src, u32 quality, u32 lgwin, BrotliMode mode, Option[&$buf[u8]] custom_dictionary <- $none) -> Result[$buf[u8], CompressError];
    $fn:"compress_stream"($std::io::Writer sink, u32 quality <- 5, u32 lgwin <- 22) -> CompressStream;
    $fn:"decompress_stream"($std::io::Reader source) -> DecompressStream;
    $fn:"max_compressed_length"(u64 source_bytes) -> u64;                                                # n + (n>>14) + 64 (BrotliEncoderMaxCompressedSize)
}
```
`quality 0..9` are single-pass fast modes, `10..11` use zopfli-style optimal parsing and need `~4x` the memory and 40x the time of quality 5; `BrotliMode::Text/Font` bias the context modeling. The static RFC 7932 dictionary (122 784 bytes, 13 504 words in 121 transforms) lives in `.rodata` (shared by all streams). Content-encoding negotiation (`br`, `gzip`, `zstd`, `deflate`) for HTTP is in the net libraries; this document supplies only the codecs.

## 3.6 bzip2
```vetra
$class: "Bz2File" {                            # Python bz2.BZ2File / BZ2Compressor / BZ2Decompressor parity
    $fn:"open"(string filename, string mode <- "rb", u8 compresslevel <- 9) -> $handle[Result[Bz2File, AnyError]];
    $fn:"compress"(&$buf[u8] data, u8 compresslevel <- 9) -> Result[$buf[u8], CompressError];         # level = block size in 100 KiB units
    $fn:"decompress"(&$buf[u8] data) -> Result[$buf[u8], CompressError];
    $fn:"compressobj"(u8 compresslevel <- 9) -> CompressStream;
    $fn:"decompressobj"() -> DecompressStream;
    $fn:"read"(i64 size <- -1) -> $handle[Result[$buf[u8], AnyError]];
    $fn:"write"(&$buf[u8] data) -> $handle[Result[u64, AnyError]];
    $fn:"close"() -> $handle[Result[void, AnyError]];
}
```
Frame: `BZh` + level digit `1..9`, 48-bit block magic `0x314159265359`, per-block CRC-32 (the bzip2 MSB-first CRC, **not** the zlib CRC), 48-bit end-of-stream magic `0x177245385090` + combined CRC. Blocks are independent; the codec decodes blocks in parallel on `workers` routines (block boundaries are bit-, not byte-aligned, found by a magic-pattern scan, so parallel decode needs `decompress_parallel(src, workers)`). Memory: compress `7600 + 4 * block_size_bytes + 1 * ...` (level 9: ~7.6 MiB), decompress `4 * block_size_bytes` (level 9: 3.6 MiB).

## 3.7 LZMA / LZMA2 / XZ

```vetra
$enum: LzmaFormat : u8 { FORMAT_AUTO = 0, FORMAT_XZ = 1, FORMAT_ALONE = 2, FORMAT_RAW = 3 }
$enum: LzmaCheck  : u8 { CHECK_NONE = 0, CHECK_CRC32 = 1, CHECK_CRC64 = 4, CHECK_SHA256 = 10 }
$enum: LzmaFilterId : u64 { Lzma1 = 0x4000000000000001, Lzma2 = 0x21, Delta = 0x03, X86 = 0x04, PowerPc = 0x05, Ia64 = 0x06, Arm = 0x07, ArmThumb = 0x08, Sparc = 0x09, Arm64 = 0x0A, RiscV = 0x0B }
$struct: LzmaFilter { LzmaFilterId id; i32 preset; u32 dict_size; u32 lc; u32 lp; u32 pb; u32 mode; u32 nice_len; u32 mf; u32 depth; u32 delta_dist; }

$class: "LzmaFile" {                           # Python lzma.LZMAFile / LZMACompressor / LZMADecompressor parity
    $fn:"open"(string filename, string mode <- "rb", LzmaFormat format <- LzmaFormat::FORMAT_AUTO, LzmaCheck check <- LzmaCheck::CHECK_CRC64, Option[$list[LzmaFilter]] filters <- $none) -> $handle[Result[LzmaFile, AnyError]];
    $fn:"compress"(&$buf[u8] data, LzmaFormat format <- LzmaFormat::FORMAT_XZ, i32 preset <- 6, LzmaCheck check <- LzmaCheck::CHECK_CRC64, Option[$list[LzmaFilter]] filters <- $none) -> Result[$buf[u8], CompressError];
    $fn:"decompress"(&$buf[u8] data, LzmaFormat format <- LzmaFormat::FORMAT_AUTO, Option[u64] memlimit <- $none) -> Result[$buf[u8], CompressError];
    $fn:"compressobj"(LzmaFormat format <- LzmaFormat::FORMAT_XZ, i32 preset <- 6, LzmaCheck check <- LzmaCheck::CHECK_CRC64) -> CompressStream;
    $fn:"decompressobj"(LzmaFormat format <- LzmaFormat::FORMAT_AUTO, Option[u64] memlimit <- $none) -> DecompressStream;
    $fn:"is_check_supported"(LzmaCheck check) -> bool;
    $fn:"close"() -> $handle[Result[void, AnyError]];
}
```
Presets `0..9` (optionally `| 0x80000000` "extreme"): dictionary sizes 256 KiB, 1, 2, 4, 4, 8, 8, 16, 32, 64 MiB; preset 6 is the default (compress ~94 MiB, decompress ~9 MiB). XZ container: magic `FD 37 7A 58 5A 00`, stream flags (check type), blocks (filter chain: optional BCJ + `Delta` + final `Lzma2`), index with block sizes (enables multi-block parallel *and* random-access decode), footer `YZ`. BCJ filters (`X86`, `Arm64`, `RiscV`, ...) convert relative branch targets to absolute before compression; use them for machine code only. A decoder `memlimit` is enforced against the dictionary size declared in the header **before** allocating (`ERR_COMP_DECOMPRESSION_LIMIT_EXCEEDED`).

---

# 4. INTEGRITY CHECKSUMS AND FRAMING

All checksums are COMPUTE and implemented once in [`std-hash-library.md`](std-hash-library.md) (`Crc32`, `Crc32c`, `Xxh32`, `Xxh64`); the compress namespace re-exports thin aliases so codecs stay self-contained.

| Checksum | Polynomial / algorithm | Used by | Hardware path |
| :--- | :--- | :--- | :--- |
| `crc32` | IEEE 802.3, reflected `0xEDB88320`, init/xorout `0xFFFFFFFF` | gzip, zip, png, zlib API | `PCLMULQDQ` folding (x86-64), `PMULL` + `crc32b` (AArch64) |
| `crc32c` | Castagnoli `0x82F63B78` | Snappy framed (masked), ext4/iSCSI | `crc32q` SSE4.2, `crc32cx` ARMv8 CRC |
| `adler32` | Fletcher variant mod 65521 | zlib trailer | SIMD (AVX2 `vpsadbw` / NEON `uabal`) |
| `xxh32` | xxHash32 | LZ4 frame header/content/block | scalar / SSE2 / NEON |
| `xxh64` | xxHash64 | Zstd frame content checksum (lower 32 bits stored) | scalar / AVX2 / NEON |
| `crc64` | ECMA-182 reflected `0xC96C5795D7870F42` | XZ `CHECK_CRC64` | `PCLMULQDQ` / `PMULL` |
| `sha256` | FIPS 180-4 | XZ `CHECK_SHA256` | SHA-NI / ARMv8 SHA2 |
| `bzip2 crc` | MSB-first CRC-32 `0x04C11DB7` | bzip2 blocks | table (slicing-by-8) |

`combine` forms (`crc32_combine`, `adler32_combine`) compute `CRC(A||B)` from `CRC(A)`, `CRC(B)` and `len(B)` in `O(log len(B))`, which allows block-parallel checksumming of multi-threaded frames. Verification failure is `ERR_COMP_CHECKSUM_MISMATCH` and never leaves partially verified bytes visible *as verified*: decoders deliver output incrementally but `eof()` is `true` only after the trailer matched; callers that must not consume unverified data use `decompress` (one-shot, all-or-nothing) or buffer until `eof()`.

---

# 5. ARCHIVE FORMATS ($std::compress::archive)

## 5.1 Tar Archive Streamer (`TarArchive`)
Supported dialects: **ustar** (POSIX.1-1988, 100-byte names + 155-byte prefix), **GNU** (`L`/`K` long name/link records, sparse `S`), **PAX** (POSIX.1-2001 extended headers `x`/`g`: `path`, `linkpath`, `size`, `mtime` with fractional seconds, `uid`/`gid`, `uname`/`gname`, `SCHILY.xattr.*`). Write default is **PAX**; read auto-detects. A `.tar.gz`/`.tar.zst`/`.tar.xz` is `TarArchive` over a `DecompressStream`.
```vetra
$enum: TarEntryKind : u8 { File = 0, HardLink = 1, SymLink = 2, CharDevice = 3, BlockDevice = 4, Directory = 5, Fifo = 6, Sparse = 7 }

$struct: ArchiveEntry {
    string path;
    u64 file_size;
    u32 file_mode;
    u64 modified_timestamp;
    bool is_directory;
    TarEntryKind kind;             # tar only; Zip entries are File or Directory
    Option[string] link_target;
    u32 uid;  u32 gid;
    Option[string] uname;  Option[string] gname;
    $list[Tuple[string, $buf[u8]]] xattrs;
    u32 crc32;                     # zip only (0 for tar)
    u64 compressed_size;           # zip only
}

$enum: ExtractFilter : u8 {
    FullyTrusted = 0,   # no checks: absolute paths, `..`, setuid, devices all honoured (explicit opt-in)
    Tar = 1,            # reject absolute / escaping paths, strip setuid/setgid/sticky, drop group/other write bits
    Data = 2            # Tar + reject device nodes, fifos and links that point outside the destination; normalise modes (files 0644/0755)
}

$class: "TarArchive" {
    $fn:"create"($std::io::Writer output_stream, TarFormat format <- TarFormat::Pax) -> TarArchive;
    $fn:"open"($std::io::Reader input_stream) -> TarArchive;
    $fn:"append_file"(string archive_path, &$buf[u8] content) -> $handle[Result[void, AnyError]];
    $fn:"append_path"(string fs_path, Option[string] archive_path <- $none, bool recursive <- true) -> $handle[Result[u64, AnyError]];
    $fn:"append_entry"(ArchiveEntry meta, $std::io::Reader content) -> $handle[Result[void, AnyError]];       # streaming write: size must be known (PAX can defer via `size` record)
    $fn:"next_entry"() -> $handle[Result[Option[ArchiveEntry], AnyError]];                                    # streaming read, constant memory
    $fn:"read_entry_data"(&mut $buf[u8] dst) -> $handle[Result[u64, AnyError]];
    $fn:"extract_all"(string destination_directory, ExtractFilter filter <- ExtractFilter::Data) -> $handle[Result[u64, AnyError]];
    $fn:"extract_entry"(&ArchiveEntry meta, string destination_directory, ExtractFilter filter <- ExtractFilter::Data) -> $handle[Result[void, AnyError]];
    $fn:"list_entries"() -> $handle[Result[$list[ArchiveEntry], AnyError]];                                   # reads headers, skips data (seekable source) or streams through it
    $fn:"finish"() -> $handle[Result[void, AnyError]];                                                        # two 512-byte zero blocks + pad to record size 10240
}
$enum: TarFormat : u8 { Ustar = 0, Gnu = 1, Pax = 2 }
```
Header layout (ustar, 512 bytes): name(100) mode(8) uid(8) gid(8) size(12 octal) mtime(12) chksum(8) typeflag(1) linkname(100) magic `ustar\0`(6) version `00`(2) uname(32) gname(32) devmajor(8) devminor(8) prefix(155) pad(12); checksum = sum of header bytes with the checksum field as eight spaces. Entry data is padded to 512 bytes. Base-256 numeric encoding (high bit set) is accepted/emitted for `size > 8 GiB` and negative or out-of-range `mtime` in GNU/PAX.

## 5.2 Zip Archive (`ZipArchive`)
Zip64 is automatic (entry > 4 GiB, > 65 535 entries, central directory offset > 4 GiB). Methods: `Stored (0)`, `Deflate (8)`, `Deflate64 (9, read only)`, `Bzip2 (12)`, `Lzma (14)`, `Zstd (93)`, `Xz (95)`. Encryption: WinZip AES-256 (`AE-2`, method 99; PBKDF2-HMAC-SHA1 1000 rounds, 2-byte password verifier, HMAC-SHA1-80 authentication) is supported; legacy ZipCrypto is **read-only** and emits a `W_ZIP_WEAK_CRYPTO` lint.
```vetra
$enum: ZipMethod : u16 { Stored = 0, Deflate = 8, Deflate64 = 9, Bzip2 = 12, Lzma = 14, Zstd = 93, Xz = 95, Aes = 99 }

$class: "ZipArchive" {
    $fn:"open_central_directory"(&$buf[u8] zip_bytes) -> Result[ZipArchive, CompressError];            # in-memory; locates EOCD by scanning back <= 65 557 bytes
    $fn:"open_file"(string path) -> $handle[Result[ZipArchive, AnyError]];                              # reads EOCD + central directory only (O(entries))
    $fn:"create"($std::io::Writer output, ZipMethod default_method <- ZipMethod::Deflate, i32 level <- 6) -> ZipArchive;
    $fn:"list_entries"() -> $list[ArchiveEntry];                                                        # central directory: no data read, COMPUTE
    $fn:"entry_by_name"(string name) -> Option[ArchiveEntry];                                           # O(1) via name -> index map
    $fn:"extract_entry"(string name) -> Result[$buf[u8], CompressError];                                # in-memory source
    $fn:"extract_entry_to"(string name, $std::io::Writer sink, Option[string] password <- $none) -> $handle[Result[u64, AnyError]];
    $fn:"extract_all"(string destination_directory, ExtractFilter filter <- ExtractFilter::Data, Option[string] password <- $none) -> $handle[Result[u64, AnyError]];
    $fn:"add_file"(string name, &$buf[u8] content, Option[ZipMethod] method <- $none, Option[string] password <- $none) -> $handle[Result[void, AnyError]];
    $fn:"add_path"(string fs_path, Option[string] name <- $none, bool recursive <- true) -> $handle[Result[u64, AnyError]];
    $fn:"set_comment"(string comment) -> void;                                                          # <= 65 535 bytes
    $fn:"test"() -> $handle[Result[$list[string], AnyError]];                                           # CRC-verify every entry, return names of bad entries
    $fn:"close"() -> $handle[Result[void, AnyError]];                                                   # writes central directory + EOCD (+ Zip64 records)
}
```
Entry names are UTF-8 when general-purpose bit 11 is set (always set on write); legacy CP437 names are transcoded. Timestamps are DOS date/time (2-second resolution, local time) unless the *Extended Timestamp* extra field `0x5455` (UNIX seconds, UTC) or NTFS field `0x000A` is present; the writer emits `0x5455`. Duplicate names in one archive are rejected on write (as `AnyError` carrying `IoError(EEXIST)`; no `CompressError` variant is used) and on read the *last* central-directory occurrence wins (as in Info-ZIP) with the others reachable by index.

## 5.3 Extraction safety policy

`extract_all` / `extract_entry` apply the following before touching the file system (`filter` selects how strictly; `Data` is the default and the only recommended one for untrusted input):

1. **Normalise** the entry path: convert `\` to `/` (Zip), remove `.` components, reject empty names, NUL bytes, drive letters (`C:`) and UNC prefixes.
2. **Reject traversal**: any `..` component, a leading `/`, or a resolved path whose canonical form is not inside `destination_directory` raises `ERR_COMP_ARCHIVE_PATH_TRAVERSAL` (the "ZipSlip" family) *before* any directory is created.
3. **Links**: a symlink/hardlink entry whose target resolves outside the destination (checked with the final resolved path, not the textual target, and re-checked after each earlier extracted symlink) raises `ERR_COMP_ARCHIVE_PATH_TRAVERSAL`; extraction of a file *through* a previously extracted symlink is refused (prevents the two-step symlink + file attack).
4. **Special files**: device nodes, fifos and sockets are skipped under `Data` (they require `FullyTrusted`).
5. **Modes**: `Tar`/`Data` clear `setuid`, `setgid`, sticky and `o+w`; ownership is never applied unless running as root with `FullyTrusted`.
6. **Resource limits**: total extracted bytes <= `max_output_bytes` (default 1 GiB), entry count <= 1 000 000, per-entry expansion ratio <= 1000:1 for entries >= 1 MiB (see 8.3); violations raise `ERR_COMP_DECOMPRESSION_LIMIT_EXCEEDED` after cleaning up the partially written entry (`O_TMPFILE`/atomic rename into place on success).
7. **Overwrite**: existing files are not overwritten unless `overwrite <- true` is passed through the options of the bundle layer; the default raises `AnyError(IoError(EEXIST))`.

---

# 6. FORMAL STATE MACHINE: STREAMING COMPRESSION PIPELINE ($stmac)

The progressive block compression lifecycle is modeled by **`compression_stream_fsm`**.
- **Strict Invariant**: In all state machine models, **every individual state MUST strictly be defined as an individual `$struct`**.

```vetra
# Definition of individual state structs
$struct: $state_comp_init {
    $id: 0;
    $name: "COMPRESSION_INITIALIZED";
    $desc: "Codec instantiated, sliding window and level parameters set";
}

$struct: $state_comp_dict_primed {
    $id: 1;
    $name: "DICTIONARY_PRIMED";
    $desc: "Pre-trained entropy dictionary loaded into fast L1 cache";
}

$struct: $state_comp_block_compressing {
    $id: 2;
    $name: "BLOCK_COMPRESSING";
    $desc: "Active LZ77 match finder and Huffman/tANS entropy encoding";
}

$struct: $state_comp_entropy_flushing {
    $id: 3;
    $name: "ENTROPY_FLUSHING";
    $desc: "Flushing remaining bitstream buffer to underlying I/O writer";
}

$struct: $state_comp_trailer_emitted {
    $id: 4;
    $name: "TRAILER_EMITTED";
    $desc: "Frame end-mark and checksum written; metrics finalized";
}

$struct: $state_comp_error {
    $id: 5;
    $name: "COMPRESSION_ERROR";
    $desc: "Corrupted input stream, checksum mismatch, or buffer overrun";
}

# State machine declaration
$stmac: ($name <- "compression_stream_fsm"; $model <- "compression-codec") {
    $current_state: &$state_comp_init;

    $transition: ($from <- &$state_comp_init, $to <- &$state_comp_dict_primed, $guard <- (has_dictionary == true)) {
        $current_state <- &$state_comp_dict_primed;
    }

    $transition: ($from <- &$state_comp_init, $to <- &$state_comp_block_compressing, $guard <- (has_dictionary == false)) {
        $current_state <- &$state_comp_block_compressing;
    }

    $transition: ($from <- &$state_comp_dict_primed, $to <- &$state_comp_block_compressing, $guard <- (data_arrived == true)) {
        $current_state <- &$state_comp_block_compressing;
    }

    $transition: ($from <- &$state_comp_block_compressing, $to <- &$state_comp_entropy_flushing, $guard <- (stream_finished == true)) {
        $current_state <- &$state_comp_entropy_flushing;
    }

    $transition: ($from <- &$state_comp_entropy_flushing, $to <- &$state_comp_trailer_emitted, $guard <- (checksum_written == true)) {
        $current_state <- &$state_comp_trailer_emitted;
    }

    $transition: ($from <- &$state_comp_block_compressing, $to <- &$state_comp_error, $guard <- (corrupted_data == true)) {
        $current_state <- &$state_comp_error;
    }
}
```

State -> API legality: `write_chunk`/`flush(!Finish)` legal in `$state_comp_init`, `$state_comp_dict_primed`, `$state_comp_block_compressing`; `finish()` moves to `$state_comp_entropy_flushing` then `$state_comp_trailer_emitted`; any call in `$state_comp_trailer_emitted` other than `reset()` returns `ERR_COMP_STREAM_ALREADY_FINISHED`; `reset()` returns to `$state_comp_init`. `$state_comp_error` is absorbing for decoders (every later `read_chunk` repeats the first error) so a caller cannot accidentally consume data past a corruption.

---

# 7. EXPORT DECLARATIONS ($export)

Public APIs conforming to the 22-category taxonomy:

```vetra
$export: {
    $enum: {
        LzmaFormat,
        LzmaCheck,
        LzmaFilterId,
        FlushMode,
        DeflateStrategy,
        BrotliMode,
        ZstdParam,
        TarEntryKind,
        TarFormat,
        ZipMethod,
        ExtractFilter,
        CompressError
    };
    $obj: {
        Lz4Codec,
        ZstdCodec,
        ZstdCDict,
        ZstdDDict,
        DeflateCodec,
        SnappyCodec,
        BrotliCodec,
        ZlibCodec,
        GzipFile,
        Bz2File,
        LzmaFile,
        TarArchive,
        ZipArchive
    };
    $fn: {
        gzip_compress,
        gzip_decompress
    };
    $struct: {
        CompressionConfig,
        CompressionMetrics,
        ArchiveEntry,
        Lz4FrameParams,
        ZstdCoverParams,
        LzmaFilter,
        $state_comp_init,
        $state_comp_dict_primed,
        $state_comp_block_compressing,
        $state_comp_entropy_flushing,
        $state_comp_trailer_emitted,
        $state_comp_error
    };
    $stmac: {
        compression_stream_fsm
    }
}
```

---

# 8. EXTENDED API REFERENCE: CODEC BOUNDS, ERRORS, SAFETY & PARITY (`$std::compress`)

## 8.1 Codec Bounds, Checksums & Throughput Matrix

| Codec | Level Range | Window Log | Bound Formula (`max_compressed_length(n)`) | Built-in Checksum | Typical Speed (1 core) |
| :--- | :---: | :---: | :--- | :--- | :--- |
| `Lz4Codec` | 1..12 (HC) | 64 KiB (`16`) | `n + (n / 255) + 16` | xxHash32 (frame) | ~4.5 GB/s dec, ~800 MB/s enc |
| `ZstdCodec` | -7..22 | 10..31 | `n + (n >> 8) + 128` | xxHash64 | ~1.8 GB/s dec, ~500 MB/s enc (L3) |
| `DeflateCodec` / `ZlibCodec` | 0..9 (-1=6) | 8..15 (`wbits`) | `n + (n >> 12) + (n >> 14) + 11` | Adler-32 / CRC-32 | ~350 MB/s dec, ~120 MB/s enc |
| `SnappyCodec` | fixed | 64 KiB | `32 + n + n / 6` | Masked CRC-32C | ~2.5 GB/s dec, ~1.2 GB/s enc |
| `BrotliCodec` | 0..11 | 10..24 | `n + (n >> 14) + 64` | – (stream framing) | ~450 MB/s dec, ~80 MB/s enc (Q5) |
| `Bz2File` | 1..9 | 100–900 KiB | `n + (n / 100) + 600` | CRC-32 | ~40 MB/s dec, ~15 MB/s enc |
| `LzmaFile` | 0..9 | 4 KiB..1.5 GiB | `n + (n >> 10) + 128` | CRC-32 / CRC-64 / SHA-256 | ~80 MB/s dec, ~8 MB/s enc |

Reference ratios on the Silesia corpus (211 MB, indicative, same-machine): lz4 -1: 2.10, lz4hc -9: 2.72; zstd -1: 2.88, zstd -3: 3.10, zstd -19: 3.93; zlib -6: 3.10; brotli -5: 3.40, brotli -11: 4.10; bzip2 -9: 3.90; xz -6: 3.95, xz -9e: 4.10. Numbers are *test oracles with +-3 percent tolerance*, not guarantees.

## 8.2 Edge Cases & Archive Security Contracts

- **Empty input (`n == 0`)**: every codec produces a valid minimal frame header + trailer (e.g., Zstd 9 B, Gzip 20 B) and decompresses cleanly back to 0 bytes.
- **`ZlibCodec` `wbits` modes**: `+8..+15` = zlib wrapper; `-8..-15` = raw DEFLATE (no header/Adler-32); `+24..+31` = gzip wrapper; `+40..+47` = auto-detect zlib or gzip on decompress. `wbits == 8` is promoted to 9 (zlib quirk) and documented.
- **Zip-bomb & decompression-ratio protection**: `DecompressStream` and `ZipArchive.extract_entry` enforce an optional `max_output_bytes` cap (default 1 GiB) and raise `ERR_COMP_DECOMPRESSION_LIMIT_EXCEEDED` before allocating unbounded `$vmem` buffers (section 8.3).
- **Path-traversal (`ZipSlip`) prevention**: `TarArchive.extract_all` and `ZipArchive.extract_entry` reject entries containing `..`, leading `/`, or symlink escapes outside `destination_directory` with `ERR_COMP_ARCHIVE_PATH_TRAVERSAL` (section 5.3).
- **Concatenated streams**: `GzipFile`, `Bz2File`, `LzmaFile`, and `ZstdFile`-style readers transparently decode multi-member concatenated streams until EOF; `unused_data()` exposes trailing garbage for one-shot decoders (gzip allows trailing zero padding; other trailing bytes are `ERR_COMP_CORRUPT_HEADER_OR_MAGIC` unless `ignore_trailing_garbage` is set).
- **Truncation**: input ending inside a frame returns `ERR_COMP_TRUNCATED_STREAM`; zstd frames with a declared content size that decode to fewer bytes are `ERR_COMP_TRUNCATED_STREAM`, to more bytes `ERR_COMP_CORRUPT_HEADER_OR_MAGIC`.
- **Level out of range**: levels are validated, not clamped, except `-1` (default) and zstd levels above 22 / below -131072, which are `ERR_COMP_INVALID_LEVEL_OR_WBITS`.
- **Determinism**: single-thread output is a pure function of `(codec version, level, window, strategy, dictionary, input)`; the codec version is part of the contract (compressed bytes may change between library major versions, decompression compatibility never does).
- **Skippable data**: zstd skippable frames (`0x184D2A50..5F`) are skipped on decode and writable via `write_skippable_frame(nibble, data)`.

## 8.3 Decompression-bomb limits

| Limit | Default | Where enforced | Error |
| :--- | :--- | :--- | :--- |
| total output bytes of one stream / archive | 1 GiB (`max_output_bytes`) | every decoder before each output grow | `ERR_COMP_DECOMPRESSION_LIMIT_EXCEEDED` |
| per-entry ratio (`uncompressed / compressed`) for entries >= 1 MiB | 1000 | `ZipArchive`, `TarArchive` over a decoder | `ERR_COMP_DECOMPRESSION_LIMIT_EXCEEDED` |
| zstd / xz declared window | 128 MiB (`1 << 27`) for decode unless raised via `set_param(WindowLog)` / `memlimit` | before dictionary/window allocation | `ERR_COMP_DECOMPRESSION_LIMIT_EXCEEDED` |
| archive entry count | 1 000 000 | `ZipArchive.open_*`, `TarArchive.list_entries` | `ERR_COMP_DECOMPRESSION_LIMIT_EXCEEDED` |
| nested archives (archive within archive) | not expanded automatically | n/a | caller policy |

The library never sizes an allocation from an untrusted length field without first comparing it with `max_output_bytes` and the remaining input (`ratio` bound: no format expands by more than 1 032 : 1 (DEFLATE), 255 : 1 (LZ4), so a declared size larger than `ratio * input` is rejected immediately).

## 8.4 Error enum `CompressError` (`E8860..E8869`)

> **Registry note (was R2-C5-01)**: band `E8860..E8869` (`CompressError`) is registered in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) Section 8.12.

```vetra
@error_band("E8860..E8869")
$enum: CompressError : u16 {
    ERR_COMP_INVALID_LEVEL_OR_WBITS      = 8860,
    ERR_COMP_DST_BUFFER_TOO_SMALL        = 8861,
    ERR_COMP_CORRUPT_HEADER_OR_MAGIC     = 8862,
    ERR_COMP_CHECKSUM_MISMATCH           = 8863,
    ERR_COMP_TRUNCATED_STREAM            = 8864,
    ERR_COMP_DICTIONARY_MISMATCH         = 8865,
    ERR_COMP_STREAM_ALREADY_FINISHED     = 8866,
    ERR_COMP_DECOMPRESSION_LIMIT_EXCEEDED = 8867,
    ERR_COMP_ARCHIVE_PATH_TRAVERSAL      = 8868,
    ERR_COMP_UNSUPPORTED_ARCHIVE_METHOD  = 8869
}
```

| Legacy ordinal | Variant | Trigger |
| :--- | :--- | :--- |
| `ERR_COMP_001` | `ERR_COMP_INVALID_LEVEL_OR_WBITS` | Compression level or `window_log_size` / `wbits` outside codec range; duplicate-name or malformed options |
| `ERR_COMP_002` | `ERR_COMP_DST_BUFFER_TOO_SMALL` | Destination `$buf[u8]` smaller than required output / bound |
| `ERR_COMP_003` | `ERR_COMP_CORRUPT_HEADER_OR_MAGIC` | Unrecognized frame magic bytes, reserved chunk type, unsupported format version, impossible declared size |
| `ERR_COMP_004` | `ERR_COMP_CHECKSUM_MISMATCH` | Adler-32, CRC-32, CRC-64, xxHash, or SHA-256 verification failed (also AES-authentication failure of an encrypted zip entry: wrong password is indistinguishable from tampering) |
| `ERR_COMP_005` | `ERR_COMP_TRUNCATED_STREAM` | Unexpected EOF before frame end-mark / trailer |
| `ERR_COMP_006` | `ERR_COMP_DICTIONARY_MISMATCH` | Frame `dict_id` does not match the supplied Zstd/Zlib dictionary |
| `ERR_COMP_007` | `ERR_COMP_STREAM_ALREADY_FINISHED` | `write_chunk` / `flush` called after `finish()` or `close()` |
| `ERR_COMP_008` | `ERR_COMP_DECOMPRESSION_LIMIT_EXCEEDED` | Output exceeded configured `max_output_bytes`, ratio, window/memory limit (zip-bomb guard) |
| `ERR_COMP_009` | `ERR_COMP_ARCHIVE_PATH_TRAVERSAL` | `TarArchive` / `ZipArchive` entry escapes destination root |
| `ERR_COMP_010` | `ERR_COMP_UNSUPPORTED_ARCHIVE_METHOD` | Unsupported Zip compression method, encrypted entry without key, unknown tar typeflag, unsupported XZ filter |

The ordinals are names only (error document section 8.9): they never appear as numeric codes. I/O failures are `IoError` (`std-io-library.md`) carried in `AnyError`; compression-engine out-of-memory is the allocator's `BadAlloc` (see `std-memory-resources-library.md`), not a `CompressError` variant.

## 8.5 Thread-Safety & Memory Ownership

- **Immutable dictionaries**: a pre-trained Zstd dictionary (`$buf[u8]`) or compiled `ZstdCDict`/`ZstdDDict` is `Send + Sync` and can be shared read-only across worker threads without copying.
- **Stateful streams**: `CompressStream`, `DecompressStream`, `GzipFile`, `Bz2File`, `LzmaFile`, and archive handles are `Send` (movable between threads) but NOT `Sync`; concurrent writes require external synchronization (`$std::sync::Mutex`). One-shot functions are reentrant and share nothing.
- **`$vmem` scratch buffers**: block codecs (`Lz4Codec`, `SnappyCodec`) allocate hash tables in `$vmem.$tier0_cache` (64 KiB) to stay L1/L2 resident; Zstd/LZMA large windows use `$vmem.$tier2_dram`; archive directory indexes live in `$tier2_dram`, file data is streamed (never mapped fully) so a 100 GiB zip needs `O(entries)` memory. Output to a `$buf[u8]` placed in a slower tier is staged through a `$tier2_dram` bounce buffer of 256 KiB.
- **Allocation contracts**: no codec allocates from the general heap on the per-block hot path; contexts are allocated once per stream and recycled by `reset()`.

## 8.6 Platform & Numerics Notes

- **ISA acceleration**: CRC32/CRC32C use `PCLMULQDQ`/`PMULL`, `crc32q`/`crc32cx`; zstd Huffman uses BMI2 `bzhi`/`shlx` on x86-64 and equivalent `ubfx` on ARM64; LZ4/Snappy match copy uses 16-byte `movdqu`/`ldr q` overlapping copies; SVE2/AVX-512 paths are optional and selected at load time (`$cpu_features`), always producing the same bytes as the scalar path.
- **Endianness**: all formats are fixed-endian (little-endian for lz4, zstd, zip, xz, snappy and the gzip CRC/ISIZE fields; big-endian for the zlib header and Adler-32; MSB-first bit order for bzip2); the library converts, so results are identical on big-endian targets.
- **Reproducibility**: gzip/zip writers default to `mtime = 0`, sorted entry order is the caller's order, no host name/uid leak; `tar` writer defaults `uid = gid = 0`, empty `uname/gname`, `mtime` from the entry (caller sets `SOURCE_DATE_EPOCH` explicitly).
- **GPU/TPU**: nvCOMP-class device codecs (LZ4, snappy, deflate, zstd batch) are exposed by `$std::gpu` and not here; this library is CPU-only (device batch APIs call into the same format code).
- **No floating point**: all compressors are integer-only, so results are bit-identical across x86-64 and ARM64; `compression_ratio` in `CompressionMetrics` is the only `f64` (reporting).

## 8.7 Parity with Other Standard Libraries

| Feature | C | C++ | Python | Rust | Java | Vetra (`$std::compress`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Zlib / Gzip / DEFLATE | `zlib` | `boost::iostreams` | `zlib`, `gzip` | `flate2` | `java.util.zip` | `ZlibCodec`, `GzipFile`, `DeflateCodec` |
| Zstandard | `libzstd` | `libzstd` | `compression.zstd` (3.14) | `zstd` | `zstd-jni` | `ZstdCodec`, `ZstdCDict/DDict` |
| LZ4 / Snappy / Brotli | `liblz4`, `libbrotli` | `snappy` | `lz4`, `brotli` | `lz4_flex`, `snap` | – | `Lz4Codec`, `SnappyCodec`, `BrotliCodec` |
| Bzip2 / LZMA (XZ) | `libbz2`, `liblzma` | – | `bz2`, `lzma` | `bzip2`, `xz2` | Apache Commons | `Bz2File`, `LzmaFile` |
| Tar / Zip archives | `libarchive` | – | `tarfile`, `zipfile` | `tar`, `zip` | `ZipFile` | `TarArchive`, `ZipArchive` |
| Extraction filters | `libarchive` `ARCHIVE_EXTRACT_SECURE_*` | – | `tarfile` `filter='data'` (3.12+) | `tar::Archive::set_*` | – | `ExtractFilter` |
| Checksums | `crc32()` in zlib | `boost::crc` | `zlib.crc32`, `binascii` | `crc32fast` | `CRC32`, `Adler32` | section 4 |
| Not provided | `LZ4_decompress_fast` (unchecked) | – | `zipfile` ZipCrypto *write*, `tarfile` `fully_trusted` default | – | `GZIPInputStream` silent truncation | – |

## 8.8 Migration table (C / C++ / Java / Python / Rust -> Vetra)

| Source | Idiom | Vetra |
| :--- | :--- | :--- |
| C | `compress2(dst, &dlen, src, n, 6)` / `uncompress` | `ZlibCodec.compress(src, 6, 15)` / `.decompress(src)` |
| C | `ZSTD_compress(dst, cap, src, n, 3)` | `ZstdCodec.new(cfg).compress(src, dst)` |
| C | `LZ4_compress_default` / `LZ4_decompress_safe` | `Lz4Codec.compress` / `.decompress` |
| C | `BZ2_bzBuffToBuffCompress` | `Bz2File.compress(data, 9)` |
| C++ | `boost::iostreams::gzip_compressor` | `Lz4Codec`/`DeflateCodec.compress_stream(sink)` (`CompressStream`) |
| Java | `GZIPOutputStream`, `Deflater`/`Inflater`, `ZipOutputStream` | `GzipFile`, `ZlibCodec.compressobj`, `ZipArchive.create` |
| Python | `gzip.compress(data, mtime=0)` | `gzip_compress(data, 9, Some(0))` |
| Python | `tarfile.open(p).extractall(d, filter="data")` | `TarArchive.open(r).extract_all(d, ExtractFilter::Data)` |
| Python | `zipfile.ZipFile(p).extractall(d)` | `ZipArchive.open_file(p).await?.extract_all(d, ExtractFilter::Data)` |
| Rust | `flate2::write::GzEncoder` | `GzipFile.open(path, "wb")` / `DeflateCodec.compress_stream` |
| Rust | `zstd::stream::encode_all(src, 3)` | `ZstdCodec.new(cfg).compress(...)` |

## 8.9 Test & Benchmark Guidance

- **Round-trip invariant**: `decompress(compress(payload)) == payload` across sizes `0, 1, 63, 64, 65, 65536, 1048576` for all codecs and levels.
- **Bit-flip fuzzing**: flip single bits in compressed frames and assert deterministic `Err(ERR_COMP_CORRUPT_HEADER_OR_MAGIC | ERR_COMP_CHECKSUM_MISMATCH | ERR_COMP_TRUNCATED_STREAM)` with zero panics or out-of-bounds reads (run under `$sanitize(address, undefined)`).
- **Known-answer tests**: RFC 1950/1951/1952 sample streams, the zstd `tests/golden-decompression` corpus, LZ4 frame test vectors, snappy framing-format examples, tar/zip files produced by GNU tar, Info-ZIP and Python for cross-reading.
- **Bomb tests**: a 42 kB nested zip (the `42.zip` family) and a 10 GiB-of-zeros gzip must fail with `ERR_COMP_DECOMPRESSION_LIMIT_EXCEEDED` within `max_output_bytes + 64 KiB` of output and < 1 MiB RSS growth.
- **Slip tests**: 30 hostile path forms (`../x`, `a/../../x`, `/etc/x`, `C:\x`, `a\..\..\x`, symlink-then-file) each raising `ERR_COMP_ARCHIVE_PATH_TRAVERSAL` with the destination tree unchanged.
- **Benchmarking**: measure Silesia-corpus throughput in MB/s and compression ratio (`uncompressed / compressed`) pinned to a single core; also report `workers = 1, 2, 4, 8` scaling for zstd/xz.

```vetra
at $env:$path::$default <- "std.compress" get { "ZstdCodec", "CompressionConfig", "CompressError" }

$fn:"zstd_roundtrip_check"(&$buf[u8] payload) -> Result[bool, CompressError] {
    $var: CompressionConfig cfg <- CompressionConfig {
        compression_level: 3, window_log_size: 20u, use_dictionary: false,
        dictionary_ptr: $null, dictionary_size: 0u, workers: 0u,
        max_output_bytes: 1u64 << 30u, verify_checksum: true, yield_interval_log2: 20u
    };
    $var: ZstdCodec codec <- ZstdCodec.new(cfg);
    $var: $buf[u8] compressed <- $buf[u8].new(codec.max_compressed_length(payload.len()));
    $var: u64 c_len <- codec.compress(payload, &mut compressed)?;
    $var: $buf[u8] restored <- $buf[u8].new(payload.len());
    $var: u64 d_len <- codec.decompress(compressed.slice(0u, c_len), &mut restored)?;
    $ret Ok(d_len == payload.len() && restored == payload);
}

$test: "gzip_is_reproducible" {
    $var: $buf[u8] a <- gzip_compress(b"hello hello hello", 9, $none).unwrap();
    $var: $buf[u8] b <- gzip_compress(b"hello hello hello", 9, $none).unwrap();
    assert_eq(a, b);                                       # mtime = 0: identical bytes
    assert_eq(gzip_decompress(a).unwrap(), b"hello hello hello");
}

$test: "corrupt_trailer_is_detected" {
    $var: $buf[u8] z <- ZlibCodec.compress(b"abcdefgh", -1, 15).unwrap();
    z[z.len() - 1] = z[z.len() - 1] ^ 0x01;                 # flip a bit of the Adler-32
    assert_eq(ZlibCodec.decompress(z, 15, 64).unwrap_err(), CompressError::ERR_COMP_CHECKSUM_MISMATCH);
}

$bench: "zstd3_compress_silesia_dickens"(iterations: 5, warmup: 1) {
    $var: $buf[u8] text <- load_corpus("dickens");
    $var: ZstdCodec c <- ZstdCodec.new(default_cfg(3));
    $var: $buf[u8] out <- $buf[u8].new(c.max_compressed_length(text.len()));
    black_box(c.compress(text, &mut out));
}
```

---

# 9. PRACTICAL INGESTION & USAGE EXAMPLES

## 9.1 Real-Time LZ4 Payload Compression
```vetra
at $env:$path::$default <- "std.compress" get { "Lz4Codec" }

$fn:"compress_network_packet"(mut $buf[u8] packet_data) -> $buf[u8] {
    $var: $buf[u8] out_buf <- $buf[u8].new(Lz4Codec.max_compressed_length(packet_data.len()));
    $var: Result[u64, CompressError] res <- Lz4Codec.compress(packet_data, out_buf);

    $match (res) {
        Ok(compressed_len) => {
            $std::io::println("Compressed from {packet_data.len()} to {compressed_len} bytes");
            $ret out_buf.slice(0, compressed_len);
        },
        Err(err) => {
            $std::io::println("LZ4 compression failed: {err}");
            $ret packet_data;
        }
    }
}
```

## 9.2 Streaming gzip of a log file (ASYNC, constant memory)
```vetra
at $env:$path::$default <- "std.compress" get { "GzipFile" }
at $env:$path::$default <- "std.fs" get { "File" }

$async $fn:"gzip_file"(string src_path, string dst_path) -> Result[u64, AnyError] {
    $var: File src <- File.open(src_path, "rb").await?;
    $var: GzipFile dst <- GzipFile.open(dst_path, "wb", 6u8).await?;
    $var: $buf[u8] chunk <- $buf[u8].new(262144u);              # 256 KiB bounce buffer in $tier2_dram
    $var: u64 total <- 0u64;
    while (true) {
        $var: u64 n <- src.read(&mut chunk).await?;
        if (n == 0u64) { break; }
        dst.write(chunk.slice(0u, n)).await?;
        total += n;
    }
    dst.close().await?;                                         # writes trailer (CRC-32 + ISIZE)
    $ret Ok(total);
}
```

## 9.3 Safe extraction of an untrusted `.tar.zst`
```vetra
at $env:$path::$default <- "std.compress" get { "TarArchive", "ZstdCodec", "ExtractFilter", "CompressError" }
at $env:$path::$default <- "std.fs" get { "File" }

$async $fn:"unpack_upload"(string upload_path, string dest) -> Result[u64, AnyError] {
    $var: File f <- File.open(upload_path, "rb").await?;
    $var: DecompressStream zs <- ZstdCodec.new(untrusted_cfg()).decompress_stream(f);   # untrusted_cfg(): max_output_bytes = 256 MiB
    $var: TarArchive tar <- TarArchive.open(zs);
    $match (tar.extract_all(dest, ExtractFilter::Data).await) {
        Ok(n) => { $ret Ok(n); },
        Err(e) => {
            $match (e.downcast_ref[CompressError]()) {
                Some(CompressError::ERR_COMP_ARCHIVE_PATH_TRAVERSAL) => { audit_log("hostile archive rejected"); },
                _ => {}
            }
            $ret Err(e);
        }
    }
}
```

## 9.4 Zip with random access to one member
```vetra
$async $fn:"read_member"(string zip_path, string member) -> Result[$buf[u8], AnyError] {
    $var: ZipArchive z <- ZipArchive.open_file(zip_path).await?;        # reads EOCD + central directory only
    $var: Option[ArchiveEntry] e <- z.entry_by_name(member);
    if (e.is_none()) { $ret Err(AnyError.from(IoError { error_code: 2, message: "no such member" })); }
    $var: BytesIO sink <- BytesIO.new($none);
    z.extract_entry_to(member, sink, $none).await?;                      # seeks to the local header, inflates exactly this entry
    $ret Ok(sink.getvalue().clone());
}
```


---

# 10. Layering Above the VVM Compression Engine (add-only, 2026-11-20)

`std/core/compress` is the **user-level library** on top of the VVM compression engine (`platform/vvm/compression`, [`../../platform/vvm/16-compression-engine-scope-and-layering.md`](../../platform/vvm/16-compression-engine-scope-and-layering.md)). Rules:

1. **One implementation per core codec**: the frame, `crc32c` and `xxh` checksums, bit io, the range coder, canonical Huffman, `lz_four`, the `zstd` decoder and fast encoder, `rans` and the VLZ codec live in the engine (a lower layer cannot import `std`); this library re-exports them with its existing names and keeps `deflate`, `zlib`, `gzip`, `snappy`, `lzma`, `xz`, `bzip_two`, archives and stream objects, reachable from the engine as extension codecs through a provider hook.
2. **The surface stays buffer to buffer** (Section 2): `max_output_bytes`, bomb limits (Section 8.3) and `CompressError` (`E8860..E8869`, Section 8.4) are unchanged. Engine statuses (`E8380..E8399`, **PENDING owner confirmation**) map to `CompressError` as follows: bad frame to `ERR_COMP_CORRUPT_HEADER_OR_MAGIC`, checksum to `ERR_COMP_CHECKSUM_MISMATCH`, output limit to `ERR_COMP_DECOMPRESSION_LIMIT_EXCEEDED`, destination too small to `ERR_COMP_DST_BUFFER_TOO_SMALL`, dictionary to `ERR_COMP_DICTIONARY_MISMATCH` ([`../../platform/vvm/22-compression-determinism-errors-performance-and-tests.md`](../../platform/vvm/22-compression-determinism-errors-performance-and-tests.md) Section 3).
3. **New user-visible operations** (the library spelling of engine features, added when the engine part exists): `frame_compress` and `frame_decompress` (the self-describing checksummed frame of [`../../platform/vvm/17-compression-codec-catalog-and-frame-formats.md`](../../platform/vvm/17-compression-codec-catalog-and-frame-formats.md)), `rans`, store building and queries for text and lanes (`HybridStore`, lane stores: [`../../platform/vvm/18-compression-stores-and-selection-policy.md`](../../platform/vvm/18-compression-stores-and-selection-policy.md)).
4. **Users do not drive levels**: `$vmem` placement, `cl_scan`, `cl_packed` and `cl_swapped` are controlled by the allocator policy; user code calling a codec on a buffer it owns is the supported use.
5. **Determinism** (Section 8.2) extends to frames: the same input and policy give the same bytes within one `encoder_rule_version`.
6. **Model data** (quantization, KV, weight images, the neural codec) is in the engine; the user library for it stays `std/ml_dl/deep_learning` and shares the engine's formulas ([`../../platform/vvm/19-compression-llm-weights-kv-and-neural-codec.md`](../../platform/vvm/19-compression-llm-weights-kv-and-neural-codec.md)).


## Additional source libraries: archive compression (add-only mapping rows)

Libraries of the same function that were not yet named in this document. Each maps to the existing public names of this module family; no new module is created.

| Source library | What it does | Vetra equivalent |
| :--- | :--- | :--- |
| `rarfile` | reads RAR archives (read only, proprietary format) | archive reader of the bundle module; extraction through the same entry iteration; writing is not offered |
| `patool` | front end that picks an archiver by extension | format detection by magic bytes in the archive bundle module, then the format reader |
| `archivebox` | self hosted web page archiver (application) | out of scope (application); its snapshot formats are html and warc files |
| `libarchive-c` | binding to a multi format archive reader and writer | archive bundle reader and writer entry points (tar, zip, 7z, cpio families) |


## Added constant tables (add-only)

Integer constants that were listed as missing names, added as data tables in the module (`$pub $module`, Linux values taken from a CPython 3.14 run on Linux, names as in the source module; names already defined elsewhere in the library tree were skipped).

| Table file | Source module | Constants added |
| :--- | :--- | :--- |
| `core/compress/compression_constants.vtra` | zlib and lzma | 48 |

## Value container mapping
The module's storage values map onto the unified value container (part `compress_container` of the library):

* compressed frame image (any format of the module): image wrap: text schema, uint version, text kind, byte run, SHA-256 address; functions `compress_to_container`, `compress_from_container`.

The frame is stored opaque and verified by hash only; no per format parsing, no frame metadata fields, no streaming of frames larger than one buffer. Float data is passed as bit patterns; the container refuses non canonical NaN.
