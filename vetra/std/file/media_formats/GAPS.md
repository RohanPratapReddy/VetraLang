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
