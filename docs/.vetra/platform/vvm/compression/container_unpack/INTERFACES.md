# container_unpack: interfaces

Code `vetra/platform/vvm/compression/container_unpack/` (sub-modules `layout`, `zip`, `pdf`, `stream`, `driver`); import `$vvm::compression::container_unpack`. Design: `docs/platform/vvm/41` section 1. Test: `cmp_unpack` (52 checks).

| Function | Purpose |
| :-- | :-- |
| `cmp_up_unpack(&CmpCtx, &CmpUpList, &CmpUpSegs, src, dst, work, opt, &CmpRes)` | opt 0 detect (ZIP end record, then `%PDF-`), 1 ZIP only, 2 PDF only. r.n = container bytes, r.aux = inflated segments. Content never causes an error; `ERR_CMP_BAD_PARAMS` (opt, empty src, work under 16384), `ERR_CMP_OUTPUT_LIMIT` (src above 64 MiB), `ERR_CMP_DST_TOO_SMALL` (dst under `cmp_up_dst_floor(n) = n + 60`) |
| `cmp_up_rewrap(&CmpCtx, f, dst, &CmpRes)` | validate, recompress, check the stored crc32c; `ERR_CMP_BAD_FRAME`, `ERR_CMP_CHECKSUM_MISMATCH`, `ERR_CMP_OUTPUT_LIMIT`, `ERR_CMP_DST_TOO_SMALL` |
| `cmp_up_open(f, &CmpUpHead)`, `cmp_up_entry_get/put`, `cmp_up_head_size(count)`, `cmp_up_zhdr_ok` | container layout (see the header comment of `layout/format.vtra`) |
| `cmp_up_zip_scan(s, &CmpUpList)`, `cmp_up_pdf_next(s, from)`, `cmp_up_pdf_end_ok(s, at)` | locators |
| `cmp_up_try(&CmpCtx, s, type, exact_len, work, &CmpUpTry)`, `cmp_up_work_plain(work_len)` | inflate one candidate and search the parameters (default strategy at levels 6, 9, 1, 2, 3, 4, 5, 7, 8, 0, then level 6 with the other four strategies) |

`CmpUpList`, `CmpUpSegs` are large structs (declare `$static:`); the encoder workspace is the `dfl_ws` field of the caller's `CmpCtx`. Guarantees: unpack then re-wrap restores the input byte for byte for every input (tested over own archives at all 14 parameter pairs, host zip archives, host zlib PDF, hostile shapes); every byte flip and truncation of a container is rejected.

Tests: archives written by the case with the stock encoder (segment counts, entry fields and sizes derived by hand), archives from the host zip tool (levels 1, 6, 9) and a PDF from the host zlib (entries located and inflated, encoder differs, stay raw), PDFs written by the case (CR LF, two streams), hostile (no end record, comment mismatch, directory outside the file, entry size off by one both ways, directory crc and size mismatch, overlap, encrypted flag, unknown method, corrupt data, inflation bomb against a small work slice, no destination room, missing endstream, no flate filter, bad first stream then good, Adler mismatch), forged containers (every flip, every truncation, forged length, level, stream length).

## Gap closure round additions

`zlib_exact/`: `CmpZx` (state, about 370 KiB), `cmp_zx_deflate(&CmpZx s, src, level, strategy, mem_level, wbits, dst, &out_len)` (raw deflate stream equal to zlib's), `cmp_zx_zlib_header(level, strategy, wbits)`. Layout: entry byte 3 engine, byte 6 memLevel, byte 7 windowBits, `cmp_up_entry_put_engine`; `CmpUpEntry` has `engine`, `mem`, `wbits`; `CmpUpTry` the same; `cmp_up_try_zx` is the second search stage. ZIP64 in `zip/scan.vtra` (`CmpUpZ64`). Tests: `cmp_zlib_cross.sh` (git as the zlib oracle, 72 cases), `cmp_zlib_variants` (27 checks, digests of Python zlib), `cmp_unpack` (59), `cmp_unpack_large_zip` (13; archives of the host zip tool).

## Second round

The zlib port moved to `base/deflate_exact` (import `$vvm::compression::base::deflate_exact`); its state is `CmpCtx.zx`; `cmp_up_try` and `cmp_up_rewrap` use the context given, so two contexts may run at the same time.
