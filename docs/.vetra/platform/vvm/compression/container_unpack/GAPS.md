# container_unpack: gaps

Built earlier (tests `cmp_zlib_cross.sh`, `cmp_zlib_variants`, `cmp_unpack`, `cmp_unpack_large_zip`): the zlib port (`base/deflate_exact`, moved from this package in the second round so that its state lives in `CmpCtx.zx`: the container search and the re-wrap are reentrant per context; the former module level workspace is gone), ZIP64, encrypted entries stay raw.

NOT built in the second round (everything asked for this package): nested archives (zip in zip, tar in gzip) with depth and bomb limits, PDF predictors (PNG and TIFF), filter chains (ASCII85, ASCIIHex, LZW, RunLength with Flate), object streams, xref reconstruction. Rows cs:200, cs:201 and cs:215 stay `partial`. The segment container (`layout/format.vtra`) has no entry types for them yet; the planned extension is entry types 3 (filter chain with a descriptor in the body), 4 (xref table regenerated from the object offsets) and 5 to 7 (nested container of the raw, inflated or zlib inflated bytes).

* Level 0 (stored blocks) is not zlib exact in general. What is exact: one deflate call with an output buffer that holds the whole stream (stored blocks of 65535 bytes, last block the rest); not exact: callers whose output buffer is smaller (git 4096 bytes, Python 16384 and its growing buffers) because zlib sizes each stored block by the free output space. Such streams stay raw segments (never an error).
* Streams from other encoders (7-Zip, zopfli, libdeflate, brotli's deflate mode, Info-ZIP where it departs from zlib), streams written with flushes (Z_SYNC_FLUSH, Z_FULL_FLUSH), a preset dictionary or a chunked output are not reproduced and stay raw segments.
* Data descriptors and multi disk archives are left raw. Per segment inflated size is bounded by the work slice (half of it minus 2048 bytes) and the 1032 to 1 rule; a larger segment stays raw.
* The container is not a codec catalog frame; the router sees it as an ordinary block and the caller composes the two.
