# media_formats: status of the document sections

Status words: `done`, `subset`, `blocked`. Rigorous tests still to write: every error code, boundary values of each table, doc worked examples, comparison with the reference implementation named in the doc.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 detection, containers | subset | magic detection (twelve kinds), PNG/GIF/BMP dimensions, WAV format chunk; box and chunk walkers blocked |
| 2 image codecs | blocked | needs inflate wiring, DCT, floats; stubs |
| 3 audio codecs | blocked | stubs; PCM arithmetic only |
| 4 video containers | blocked | stubs |
| 5 metadata, tags | blocked | stubs |
| 6 decode limits | subset | bomb check, CRC-32 |
| 7 errors | done | band E8800..E8819 constants |
| WebP (added) | done for still images and animation, see below | `mf_webp_decode` over lossy, lossless, simple and extended files |
| models (added) | subset | wav read and write, box walk, id3, ogg page, exif header, resize, luma conversion; fixed capacity tables, status codes; rigorous corpora still to write |

## Value container mapping

The container is the storage value format only (`docs/conventions/unified-value-container-format.md` section 15); external formats keep their bytes and are wrapped. Part `media_formats_container`.

| Value | Container form | Status |
| :--- | :--- | :--- |
| Image bytes (png, jpeg, wav, any container) | byte scalar run (domain 0 subtype 1) plus content hash address | Tier one, `mf_image_*` |
| Decoded pixels (RGB, 8 bit) | tensor of pixel domain 3 packed RGB subtype 2, dims h w 3 | Tier two, `mf_pixels_*`; other pixel subtypes remain |
| PCM samples (16 bit LPCM) | tensor of audio domain 4 subtype 0, dims frames channels | Tier two, `mf_pcm_*`; channel layout flags stay 0 (record helper writes tensor elements with flags 0), float and other widths remain |

## WebP (image/webp, _base/encoding/image_formats/webp_lossy, webp_lossless, webp_anim)

Built: `mf_webp_decode(src, dst, max_bytes, &w, &h)` writes RGBA and refuses a wrong magic, a size over the limit or the destination, damaged data (ERR_MEDIA_CORRUPT_STREAM) and animated files (ERR_MEDIA_UNSUPPORTED_CODEC; the animation itself is `webp_anim_parse` / `webp_anim_canvas` in `_base`).
The codecs: the whole VP8 key frame decoder of RFC 6386 (header, segments, token partitions, quantizer deltas, coefficient probability updates, the token tree with all extra bit categories, Y2 / Walsh-Hadamard, every intra predictor, inverse DCT, normal and simple loop filters, BT.601 conversion with libwebp's 9-3-3-1 chroma upsampling), ALPH chunks (raw or VP8L compressed, with the three unfilter methods), VP8L lossless, and animated files (ANMF frames with offset, disposal to transparent, overwrite or the integer non-premultiplied blend of libwebp).
Tests: `webp_lossy_test`, `webp_anim_test`, `mf_webp_decode_test`, `webp_lossless_test`.

Not built, stated plainly:
- No encoder for lossy WebP (the VP8L writer exists in `webp_lossless_encode`).
- Inter frames are refused (a WebP still image holds only key frames). The frame header's scaling bits and the color space / clamp bits are not used; the output is always clamped.
- There is no reference decoder on the build machine, so the checksums of the lossy tests are the output of this decoder after the pictures were looked at (a photo and two frames of an animation with alpha), not libwebp's bytes. Differences in the last bit of a pixel against libwebp cannot be ruled out by these tests, although the picture shows no block edge or drift.
- The ANIM background color is a hint and is ignored (the canvas starts transparent, like libwebp's animation decoder); ICC, EXIF and XMP chunks are located by `webp_info` but not interpreted.
- Speed: about 0.1 s for a 480 x 270 frame in the scratch build; there is no threading and no SIMD.
