# 44. Compression engine: context mixing route, tier hooks, archive tool and incremental trainer (add only)

Status: built and tested in `vetra/platform/vvm/compression` (2026-11-22). Documents 16 to 43 are unchanged. Per package interfaces and open items: `docs/.vetra/platform/vvm/compression/<package>/`. This addendum records the format decisions of the second gap closure round and the measured numbers.

## 1. Context mixing model (`base/context_mixing`)

A byte oriented model with integer arithmetic only: six counter tables (order 1 direct, orders 2, 3, 4, 6 and a word context hashed into 2^21 entries of 32 bits: 22 bit probability and a 10 bit count with an adaptive rate 2/(2n+3), limit 127), a match model (hash of the last four bytes, longest match checked backwards up to 32, a learned confidence per match length), a logistic mixer with 8 inputs and 256 weight sets chosen by the partial byte, and an adaptive probability map over (previous byte, partial byte) averaged 1:3 with the mixer output. The coder is a carry-less 32 bit binary arithmetic coder with 12 bit probabilities; one block ends with one flush byte and the decoder pads with 0xFF. The state is `CmpCm` (about 62 MiB, inside `CmpCtx`); a run history of at most 2 MiB bounds the match buffer.

API: `cmp_cm_reset`, `cmp_cm_encode(m, src, dst)` (1 .. 65536 bytes per block, state continues; when the coded bytes do not fit `dst` the call returns `ERR_CMP_DST_TOO_SMALL` after advancing the model over the whole block, exactly as `cmp_cm_learn` would), `cmp_cm_decode(m, stored, out)`, `cmp_cm_learn(m, bytes)`.

## 2. Route 4 of the block router

Block option bit 34 enables the route; bits 35..38 give log2 of the run length (0 means 16, at most 16). The set header flags get bit 1 (model flag). Blocks of a set form runs: an entry with `class_mode` bit 5 (cont) continues the model state of the previous block; a run holds at most 16 blocks (validated: no cont on block 0, no run beyond 16). The model sees the original bytes of every block in order, whatever route the block gets: a block stored raw, by zstd or neural is learned by the decoder from its restored bytes, so encoder and decoder stay in step; the filter of a route 4 block is none. Route 4 competes with the other routes by strictly smaller stored length. `cmp_br_decode_block` of a model set decodes the run of the block from its start, except that the context remembers the set (directory crc and data length) and the next block of its last decode, plus a copy of the last block, so sequential reads decode every block once (`out` must then hold a block length). `cmp_br_scratch_need_cm(bl)` = `cmp_br_scratch_need(bl) + bl + 16`; the solid archive work layout grew by 131072 bytes for it (`CMP_SA_EDIT_FIXED` 2351616).

## 3. Block router streams with a vocabulary

`cmp_br_encode_bpe` / `cmp_br_decode_bpe` / `cmp_br_decode_block_bpe` (driver/bpe_stream) carry the pair table and the vocabulary image, so option bit 48 works over a stream. Without bit 48 the bytes equal `cmp_br_encode`.

## 4. Tier hooks (`tier_binding/hooks`)

`tiers`: one put/get/probe API over host RAM (caller slice), a file by descriptor (pread and pwrite) and a device tier that exists only when a backend registered itself (`CmpTbReg`): the capability probe answers `ERR_CMP_NOT_FOUND` on a host without one; tests register a fake backend that counts calls and injects faults. `blocks`: the block table over three tiers (hot raw, warm stock zstd frame, cold neural when a predictor is registered else zstd), store, load, apply of a `cmp_tb_decide` result; a failed move keeps the old placement; tier space is a bump log (no compaction). `driver`: the async_io queue driver (PROMOTE = decompress into hot, TRANSITION = recode into the target class; failed jobs complete with their status; a job whose cancel was requested while it ran is not committed). `archive`: `cmp_tbh_extract_file` extracts one archive file through the hot arena (one arena per stream, emptied when the stream changes); a repeated read decodes nothing.

## 5. Solid archive tool

`solid_archive/tool/main.vtra` with the launcher `vsa.sh`: create (a tar stream from the directory walk of `tar`), list, verify, repair, delete, append, extract (decodes each stream once in stream order, writes through `tar`, refuses link targets that are absolute or contain `..`). The default coder is context mixing with one stream.

Measured (system tools on this host, corpora from the repository itself):

| corpus | files | bytes | solid archive (context mixing, 1 stream) | tar and zstd -19 | tar and xz -9e |
| :-- | --: | --: | --: | --: | --: |
| docs/platform/vvm (Markdown) | 39 | 831913 | 205843 | 243552 | 238348 |
| vetra/platform/vvm/compression/base (source) | 89 | 633959 | 106458 | 123456 | 120200 |

The stock zstd coder of the router alone gave 329550 bytes on the first corpus with 4 streams (independent blocks of 65000 bytes: `zstd -19` over independent 64 KB blocks of the same tar is 301806; the match encoder of the engine over the whole tar is 275464 against 243423 of the system tool), so the stock coder cannot meet the gate; the context mixing route with continued state does. Speed: about 12 s per direction per 830 KB (native build of this host); the extraction of a file decodes its run from the start unless read sequentially.

## 6. Incremental BPE trainer and the shipped vocabulary

`wide_units/bpe/train_fast`: linked list of nodes, pair counts and position lists, an indexed heap by (count desc, pair asc); one merge costs the occurrences of the pair. The merge list equals the full recount trainer on 9 corpora (tests `cmp_bpe_fast`). 4000000 bytes of docs (every seventh Markdown file) trained to 32768 tokens in 49 s; the merge list (260096 bytes) is `wide_units/data/docs_text.merges`, regenerated by `tests/.../wide_units/train_vocabulary.sh`; held out docs give 4.43 bytes per token (`cmp_bpe_vocabulary.sh`).

## 7. Not built

See the GAPS files: nested archives, PDF predictors, filter chains, object streams and xref reconstruction (container_unpack); level 0 stays as documented (zlib stored block sizes depend on the caller's output chunks; the port equals zlib with one large output buffer: blocks of 65535 bytes); MinHash in the sort key, neural_blocks continued mode and neural_seek in the archive, container_unpack wiring, parallel stream decode, 64 MB macro streams, directory delete, redundant header copies and in place append (solid_archive); a real device backend (tier_binding); recurrent state images (neural_seek: no predictor with recurrent state exists).
