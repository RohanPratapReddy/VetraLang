# Renames in std/core/src/compress and tests/stdlib/compress

File and folder names may not contain digits (layout rule). Names that the document spells with digits use words in file names; the function and constant names inside the code keep the digits of the format (`compress_lz4_*`, `compress_xxh32`).

| Document spelling | Name used in file names |
| :--- | :--- |
| LZ4 (`Lz4Codec`, `lz4`) | `lz_four` |
| bzip2 (`Bz2File`, `bzip2`) | `bzip_two_decoder`, `bzip_two_encoder` |
| zstd, xz, lzma, snappy, brotli | unchanged (no digits) |
| `crc32`, `crc32c`, `adler32`, `xxh32`, `xxh64` | all in `checksum` |
| test cases for the formats above | `vectors_lz`, `vectors_bzip`, `roundtrip_lz`, `roundtrip_bzip`, ... |
| test case ids (`z0`, `t1000`, `lz4f_15`) | live inside the generated output only, never in file names |
