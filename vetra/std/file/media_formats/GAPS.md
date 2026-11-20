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
| models (added) | subset | wav read and write, box walk, id3, ogg page, exif header, resize, luma conversion; fixed capacity tables, status codes; rigorous corpora still to write |

## Value container mapping

The container is the storage value format only (`docs/conventions/unified-value-container-format.md` section 15); external formats keep their bytes and are wrapped. Part `media_formats_container`.

| Value | Container form | Status |
| :--- | :--- | :--- |
| Image bytes (png, jpeg, wav, any container) | byte scalar run (domain 0 subtype 1) plus content hash address | Tier one, `mf_image_*` |
| Decoded pixels (RGB, 8 bit) | tensor of pixel domain 3 packed RGB subtype 2, dims h w 3 | Tier two, `mf_pixels_*`; other pixel subtypes remain |
| PCM samples (16 bit LPCM) | tensor of audio domain 4 subtype 0, dims frames channels | Tier two, `mf_pcm_*`; channel layout flags stay 0 (record helper writes tensor elements with flags 0), float and other widths remain |
