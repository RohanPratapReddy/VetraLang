# 43. Compression engine: gap closure addendum (add only)

Status: built and tested in `vetra/platform/vvm/compression` (2026-11-21). This addendum records the format decisions of the gap closure round; the documents 16 to 25 and 40 to 42 are unchanged. Per package interfaces and open items are in `docs/.vetra/platform/vvm/compression/<package>/`.

## 1. Open filter table of neural_ac (document 19 section 12 and 13)

The closed ids 0 to 3 (length preserving, one argument byte) are unchanged. Filter ids above 3 select a frame extension that follows the 44 params bytes: `coded_len u32, coef_len u16, zero u16`, then for media filters the 16 byte parameter record of `media_predict` and `coef_len` coefficient bytes. The argument byte (params byte 43) is zero for them.

| id | filter | coded stream |
| :-- | :-- | :-- |
| 4 | plane kind 1: x86-64 instruction layout | container of 20 header bytes plus the original length (not length preserving) |
| 5 | plane kind 2: ARM64 word split (10, 10, 12 bit) | the same |
| 6 | plane kind 3: ARM64 field classes | the same |
| 7 | plane kind 4: RISC-V parcels | the same |
| 8 | plane kind 5: PDF skeleton and stream bodies | the same |
| 9 | plane kind 6: markup text and tags | the same |
| 65..71 | media_predict kinds 1..7 (`64 + kind`) | the input length |

`raw_len` and `elem_count` stay the original length; `coded_len` of the extension is the length of the stream the model sees. The decoder checks the id, the extension lengths, the record and the geometry before any decode, and for planes that the container kind equals the filter id minus 3. Plane filters need a work slice of `raw_len + 20` bytes on both sides (`cmp_work_need` says so), the permutation media kinds a scratch of `raw_len` bytes on decode; the other media kinds restore in place.

## 2. Plane kinds 3 to 6 (document 25 section 5)

Kinds 3 and 4 are bit level splits: one bit string holds plane A (`la` bits), B (`lb`) and C (`lc`), `la + lb + lc = 8 * whole instruction bytes`, so the coded length stays the input length plus the 20 byte header; the header carries the plane sizes in bits. Plane A takes the key bits first (ARM64: bits 31..21, always A; RISC-V 32 bit: bits 1..0 then 6..2, then the rest; RISC-V 16 bit: bits 1, 0, 15, 14, 13 and the bits that name the format), B the register fields and C the immediate fields of the encoding class (tables in `content_classify/planes/bit_masks.vtra`, derived from the architecture manuals and checked by hand on `add x0, x1, #5`, `addi a0, a0, 1` and `c.li a0, 5`). The x86 decoder (kind 1) is a 64 bit mode length decoder (prefixes, REX, VEX, EVEX, the 0F, 0F38 and 0F3A maps, ModRM and SIB, the immediate rules), checked against objdump.

Kind 5 (PDF): plane A is the file without the bodies of its streams, plane C the bodies in file order; a candidate is `stream` plus line end after `>>`, the length is the direct `/Length` of its dictionary (nearest after the last ` obj`, within 1024 bytes of the skeleton), a cut needs `endstream` after that length; header byte 1 is 0 (split) or 1 (plain: whole file as skeleton, written when the encoder's own decode check disagrees). Kind 6 (markup): plane A holds the text runs each followed by the `<` that opens a tag, plane B the tags without their first character up to the closing `>` (quotes may contain `>`). Both are length exact and canonical. Classes: PDF 9, markup 10, EPUB 11 (a zip whose first entry is the stored member `mimetype` with `application/epub+zip`).

## 3. Directory modes (document 25 section 1)

Entry modes: 0 coded, 1 raw, 2 mixed (flags = mixer bits 8..16), 3 adapted (flags = log two of the adaptation interval 0..16), 4 mixed and adapted (flags = mixer bits, filter_param = log two of the interval), 5 continued (flags and filter_param zero). Combined token order of mode 4: predict, mix, adapt apply, code, adapt learn, predictor update, mixer update. Mode 5: the window starts with BOS followed by the last `win - 1` bytes of the previous block (the encoder reads them from the input, the decoder from the restored block); block 0 of a continued directory is mode 0. Blocks of modes 2 to 5 are not scan capable.

## 4. Lockstep lanes and pipeline (document 25 section 1, document 7)

`lockstep/` runs up to 16 blocks one token position at a time with the projection and logit weights read once per step for all lanes; the arithmetic of every lane is that of `cmp_tf_predict` (tested: byte equal to the scalar driver). `pipeline/` is the three stage schedule: tick t prefetches wave t (a job of the async queue), codes wave t - 1 and merges wave t - 2; a ring of three slots; same bytes as the scalar driver; a cancelled run leaves the directory unsealed.

## 5. Seek table version 2 (document 25 section 2)

Header 48 bytes (adds file id, stream id, state length), record 80 bytes plus the state image, with the crc of the interval's tokens and the crc of the state image; a range fetch decodes to the end of the interval holding its last token and compares coder registers, bit position and window with the next checkpoint (exact fit rule at the block end).

## 6. container_unpack entry engine (document 41 section 1)

Entry byte 3 is the engine (0 stock encoder, 1 the zlib port), byte 6 the memLevel and byte 7 the windowBits of the port (zero for engine 0; engine 1 needs memLevel 1..9, windowBits 9..15, and for a zlib stream the windowBits of the header). The port reproduces zlib's deflate bytes (levels 1..9, strategies, memLevel, windowBits); level 0 stored blocks are not reproduced (buffer dependent). ZIP64 central structures are read (one disk, 32 bit values); encrypted entries stay raw.

## 7. Block router BPE route (document 41 section 2)

Route 3 holds a complete rank_pack frame (unit 2 up to 65536 vocabulary ids, else unit 4) of the merge priority BPE ids of the block; entry class_mode bit 4 is 0 (CMP_BR_TOK_BPE) for it and only for it; filter none. Filter ids 6 to 9 of the entry are the plane kinds 3 to 6 (id = kind + 3). Merge priority BPE (`wide_units/bpe`): ids 0..255 the bytes, 256 + k merge k; each round applies the lowest ranked present pair to all its occurrences left to right; the trainer takes the pair with the highest count (overlapping occurrences counted, ties by the smaller (left, right)), bans pairs whose token exceeds 64 bytes or repeats a string, stops below count 2.
