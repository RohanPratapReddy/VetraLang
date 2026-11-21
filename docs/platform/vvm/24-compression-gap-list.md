# VVM COMPRESSION ENGINE: GAP LIST (SPECIFICATION VERSUS WHAT EXISTS IN `vetra/`)

- **NOTE**: part of the set introduced in [`16-compression-engine-scope-and-layering.md`](16-compression-engine-scope-and-layering.md). Status words: `built` (exists and matches), `subset` (part exists), `different` (exists but differs from the contract), `missing`. Findings are from reading the built folders on 2026-11-20; nothing was run for this list.
- **NOTE (no path changes)**: another agent is rewriting path references (bootstrap and engine folders moving under `platform/vdk` and `platform/vvm`); this list names current folders and does not rename anything. A physical move is an action item here, done after that rewrite settles.

## 1. Gap Table

| # | Requirement (document and section) | What exists | Status | Action |
| :-: | :--- | :--- | :--- | :--- |
| 1 | module folder `platform/vvm/compression` with facade, `INTERFACES.md`, `GAPS.md` (16 §3) | `vetra/platform/vvm/memory/` has only `limits.vtra`; the compression engine is `vetra/engines/vmem_succinct_store/` | missing | create the folder; move the six built parts (23 §3); keep a forwarding facade in the old folder until imports are rewritten |
| 2 | frame: header, checksum, validation order (17 §1, §2) | none; the built store writes a seven-word image (magic `0x56534D53`) | missing | `codecs` frame part, importer for the legacy image |
| 3 | `crc32c` over frames | `std/core/compress/checksum.vtra` has `crc32c` | built (library) | move into `codecs`, re-export |
| 4 | `raw`, `zero`, `rle` (17 §4.1, §4.2) | none | missing | new |
| 5 | `rank_pack`, tight and aligned, units `1/2/4`, scan with shifted images (17 §4.3) | `pack.vtra`: ranked alphabet, nibble and any-width packing; ranking rule must be checked against count-descending, unit-ascending | subset | add the frame, the alphabet in params, fixed policy, units `2/4`, tight scan |
| 6 | `for_pack`, `delta_pack` (zigzag, sample table), `codebook` (17 §4.4 to §4.6) | `codec.vtra`: frame of reference, delta, codebook over `uint64` lanes | subset | widths `1/2/4/8`, signed, zigzag rule, sample table, `unit_bytes` up to `64` (needs generics or byte planes) |
| 7 | `bitvector` with directory, `sparse_bitmask` (17 §4.7, §4.8) | bool vectors; rank and select by scan, no directory | subset | directory, `sparse_bitmask` |
| 8 | `byte_shuffle`, `xor_stride`, `soa_split`, `chain` (17 §4.9, §4.10, §7) | none | missing | new |
| 9 | `token_rank`, `repair_grammar` (17 §4.11, §4.12) | stub `vms_grammar_compress` answers not implemented | missing | new |
| 10 | `rans` (17 §5.1) | `range_coder.vtra` is the LZMA binary range coder only | missing | new static rANS with the normalisation of §5.1 |
| 11 | `lz_four` block, `zstd` frames (17 §5.2, §5.3) | library: LZ4 block and frame, zstd decoder complete, zstd encoder emits raw and RLE blocks only | subset | zstd fast levels (match finder plus FSE/Huffman) ; move into `codecs` |
| 12 | `vlz` hosting, single implementation (17 §5.5; 20 §2) | `vlz_decoder`, `vlz_reference_encoder`, `vlz_dictionary` in `std/core/compress` | built (library) | move into `codecs`/`text_code`, library re-exports; vectors V10 and VBF 9.9 as engine tests |
| 13 | extension codecs via provider (17 §5.4) | library has deflate, snappy, lzma, bzip2 | built (library) | `codec_provider` hook in `registry` |
| 14 | `wavelet_matrix` with directories and select; `fm_index` with sampled suffix array and fast construction (17 §6.1, §6.2) | wavelet matrix access and rank without directories; FM count and locate over an unsampled suffix array built by insertion sort (quadratic); stubs `vms_wavelet_build`, `vms_fm_index_build` | subset | directories, select, sampling, prefix doubling construction, frame layout |
| 15 | `louds`, `csr_delta` (17 §6.3, §6.4) | LOUDS by scans, CSR with delta lists | subset | directory form, frame layout |
| 16 | store image and directory (18 §1) | seven-word image only | different | new image; importer |
| 17 | HybridStore API: translate, find with overlap across segments, count, decode_slice bounds, mount (18 §2) | `VmsStore` over integer lanes; `vms_view_check` windows; no text store, no mount (`vms_mmap_mount` stub) | subset | `hybrid_store` part; mount needs the `$vmem` map service |
| 18 | lane store operations including sums and ranges in place (18 §3) | build, get, decode_slice, count_eq | subset | add range, sum, min, max |
| 19 | columnar, record, tensor, map, graph stores (18 §4) | `codec.vtra` has columns; no record, tensor, map stores | subset | `columnar_store` |
| 20 | selection policy `cmp_select`, integer entropy table (18 §5; 22 §1) | none | missing | `registry` |
| 21 | selection rows for floats, `char16/32`, `str*`, complex, `$frac`, `$decimal`, wide ints, `any` (18 §6) | built subset is integer lanes only (`GAPS.md`: "floats, complex and strings need generics over codecs") | missing | byte-plane and `soa_split` forms avoid the generics rung for wide ints and complex; floats wait for the float rung |
| 22 | levels, directory, heat, thresholds, transitions (21 §1 to §3) | `std/core/mem/tiers.vtra`: tier names, `MemTier_cold`, spill targets, `CompressedStoreHook`, `MemCompress_register` (declaration only, answers unavailable); `platform/vvm/executor/tiers.vtra`: tier latency, bandwidth and `exec_migrate_check`; `engine_controls/vmem_startup.vtra`: tier table and policy keys, no compression keys | missing | `vmem_tiers`; add the `compress` key block once the dunder owner confirms spelling (PENDING) |
| 23 | pinning rules (21 §4) | `exec_migrate_check` refuses pinned and secret moves | subset | link the promote-on-pin rule |
| 24 | views, epoch re-check, parallel scan (21 §5, §6) | `vms_view_check` (bounds only) | subset | `views` |
| 25 | write overlay and merge (21 §7) | none | missing | `vmem_tiers`, `views` |
| 26 | async protocol and handles (21 §8) | none; async handles are a language rung | missing | step-function form first (23 §5) |
| 27 | safety: quotas, zeroization, tamper, scrub (21 §9) | none; compress library has `max_out` and ratio bounds per codec | subset | `safety` |
| 28 | error band `E8380..E8399` (22 §3) | local values `14400..14404`, `14499` that collide with the registered `Conc/Clib` band `E14400..E14439`; library band `E8860..E8869` is built | different | adopt the band, add the registry row (PENDING owner), remap with the table of 22 §3 |
| 29 | `quant_block`, outliers, `quant_codebook`, `micro_float_pack`, weight image, KV and activation codecs (19 §2 to §9) | `std/ml_dl/deep_learning/`: int8 and int4 codes, nibble packing, fp8, fp4, nf4 code books, symmetric row scale in integers, floats in `floats.vtra`; no group format, no weight image | subset | `llm_weights`; share formulas with the library part; float rung for scales |
| 30 | `neural_ac` (19 §10 to §14) | none; `std/ml_dl/deep_learning`, `airllm`, `model_format` exist as libraries | missing | `neural_codec`; needs the predictor kernels and a bit-exact tensor path |
| 31 | VLZ names column, front coding, tenant dictionary builder (20 §3, §5) | VLZ only | missing | `text_code` |
| 32 | hook `kind` table `1..9` to codec ids (23 §3) | `CompressedStoreHook.kind` `0 .. 9` declared | subset | table in `registry` |
| 33 | tests: vectors V1 to V11, groups of 22 §4 | `tests/engines/vmem_succinct_store/` smoke cases; `tests/stdlib/compress/` has round trips, known answers, sweeps, fuzz, bombs | subset | new folder `tests/platform/vvm/compression/`; the rigorous pass is last |
| 34 | documents of the repository updated (this specification) | add-only notes added to the memory note, memory-safety, the memory and compress libraries, VVM overview, platform overview, conventions and scaffolding | built | owners review the PENDING items below |

## 2. PENDING Items for the Owner

| # | Item | Where |
| :-: | :--- | :--- |
| P1 | registry row, enum owner and `VmemFailure` umbrella entry for `VmemCompressError` (`E8380..E8399`) | 22 §3 |
| P2 | spelling of the declaration that enables lossy quantization tiers (`$param` family, KV, activations) | 19 §1 |
| P3 | spelling of the `$vmem` controller block `compress.*` (the dunder control registry is closed) | 21 §10 |
| P4 | place that records `encoder_rule_version` in a reproducible build (VBF header or seal manifest) | 22 §1 rule 9 |
| P5 | chunk kind `vmem_compressed_frame` for checkpoints | 21 §11 |
| P6 | whether the engine registry ships named quantization tables (for example NF4) | 19 §4 |
| P7 | the physical move of `vmem_succinct_store` and of the core codec parts after the path rewrite | 23 §3 |

## 3. Cross-Links

[`16-compression-engine-scope-and-layering.md`](16-compression-engine-scope-and-layering.md) · [`22-compression-determinism-errors-performance-and-tests.md`](22-compression-determinism-errors-performance-and-tests.md) · [`23-compression-prototype-port-and-module-parts.md`](23-compression-prototype-port-and-module-parts.md) · [`13-conformance-and-testing.md`](13-conformance-and-testing.md)

## 4. Progress Notes (add-only, 2026-11-21)

Rows of Section 1 changed by the build in `vetra/platform/vvm/compression` (status words as above):

| # | Now | Notes |
| :-: | :-: | :--- |
| 2, 3, 4 | built | frame, crc32c, raw, zero, rle |
| 5 | subset | rank_pack encode unit one byte; the shifted-image scan is not built (linear scan in `hybrid_store`) |
| 6 | subset | for_pack and delta_pack units 1, 2, 4, 8 with canonical rules; codebook units 1 to 64 (at most 1024 entries); the 256-element sample table of delta_pack is not built |
| 7 | built | bitvector with the sampled directory (frame, rank, select, directory checks), sparse_bitmask |
| 8 | subset | byte_shuffle, xor_stride, chain (two-step encode, one to three-step decode, shapes of 17 Section 7.1); soa_split not built |
| 9 | missing | token_rank, repair_grammar not built |
| 10 | built | rans, vector V8 reproduced |
| 11 | subset | lz_four built over the library block codec; zstd not built |
| 12 | built | vlz hosted (vector V10 reproduced, dictionary 0 and 1) |
| 24 | subset | `views.vtra`: clamped slice views, nested windows, epoch re-check, scan windows; parallel scan not built |
| 15 | subset | LOUDS/CSR directory forms not built (the bitvector directory they need is built) |
Rows 13 to 14, 16 to 23, 25 to 27, 29 to 31 are unchanged (see `docs/.vetra/platform/vvm/compression/base/GAPS.md` for the per-name checklist).

## Closed items (add-only, 2026-11-21)

| Row | Closed |
| :-: | :-- |
| 5, 6 | shifted image scan in `hybrid_store` (tight and aligned, all bit shifts); delta_pack 256 element sample table (`delta_index.vtra`); codebook up to 32768 entries (limited by the 65535 byte params) |
| 8 | soa_split (kinds 1 to 4, part selection, nested refusal) |
| 9 | token_rank and repair_grammar (independent oracle frames match) |
| 11 | zstd decode strict (python zstd module vectors), encoder writes raw and RLE blocks only (valid frames, no entropy coding) |
| 13 to 15 | extension codecs deflate, snappy, lzma, bzip_two with the closed provider table (`ext_codecs.vtra`); wavelet_matrix, fm_index, louds, csr_delta built with navigation |
| 16 to 23 | async_io, vmem_tiers, safety (+ compression_sealed), text_code built; llm_weights: quant_block |
| reentrancy | `CmpCtx` replaces module scratch; `cmp_encode_ctx`, `cmp_decode_ctx`, `_work` variants |

Still open: columnar_store, neural_codec, quant_outlier, quant_codebook, micro_float_pack codec frames, weight image and store image, tenant dictionaries, balanced parentheses, a compressing zstd encoder.

## Closed items, second round (add-only, 2026-11-21)

columnar_store (`compression/columnar`), neural_codec (`compression/neural`, built-in integer model class), quant_outlier, quant_codebook, micro_float_pack (`compression/weights`), KV and activation encoders (`compression/kvcache`), parallel scan (`compression/parscan`); quant_block encoder verifies its bound; every cataloged codec id is built.
Still open: weight image and store image save and mount, import_legacy, compressing zstd encoder, tenant dictionaries and VLZ dictionary 2, balanced parentheses, level six float sub-module.

## Closed items, third round (add-only, 2026-11-21)

| Row | Closed |
| :-: | :-- |
| 11 | compressing zstd encoder (`compression/match_encoder`): hash chains, repeat offsets, lazy matching, Huffman literals, FSE sequences, levels 1 to 22 with a bounded candidate budget, dictionary history; verified with the system zstd tool; supersedes "zstd not built / raw and RLE only" above |
| 16, 17 | store image and mount, `cmp_hybrid_save/mount/import_legacy`, weight image with tensor table (`compression/store_image`); not closed: writers for kinds 3 to 6 beyond the generic one, `$vmem` paging of a mount |
| 31 | tenant dictionaries (registry, trainer, zstd and VLZ dictionary two frames) in `compression/dictionary`; the stock `cmp_decode` does not take dictionary frames |
| 15 | balanced parentheses forms (`compression/balanced_parens`) with rank, select, find_close, find_open, enclose, depth and tree helpers |
| 29 | level six float sub-module `platform/vvm/compression/float`, differential tests against the soft float path (round to nearest even only); the engine path stays integer |
| 30 | `neural_ac`: transformer predictor plug-in (integer only, weight blob identified by SHA-256) and filters 1 to 3; no trained model shipped |
| 29 | KV residual windows and sink tokens (`compression/kvcache/window`) |

Still open after the third round: the lane, record, tensor and map store builders, directed float rounding modes, a measured cross-device run of the predictor, zstd entropy format dictionaries and stock-decoder acceptance of dictionary frames.

## Closed items, fourth round (add-only, 2026-11-21)

| Row | Closed |
| :-: | :-- |
| 11, 31 | zstd treeless literals and repeated FSE tables across blocks; entropy format dictionaries (encoder, library decoder, registry kind 2, system tool cross check); `cmp_decode_tenant` accepts dictionary bound zstd and VLZ dictionary two frames against a caller owned registry |
| 15 | balanced parentheses catalog id (`24` hex), wired into `cmp_encode` and `cmp_decode`; `degree` in `O(log n)` |
| 16, 17, 19 | lane, record, tensor tile and map store builders, `*_save` wrappers for image kinds 3 to 6, a pager over a mount (caller slabs; no real `$vmem` map service) |
| 29 | directed float rounding modes (`compression_float`, `soft_float`); codec 17 hook workspace in the context; `quant_block` level six sibling encoder (the level-one engine encoder stays integer) |
| 30 | predictor loader with digest check (weights not shipped) |

Still open: trained predictor weights and a cross-device measurement, a real `$vmem` map service, entropy dictionary training, dictionary frames nested in `chain` or `soa_split`.

## Closed items, fifth round, wave one part A (add-only, 2026-11-21)

Design: `25-compression-neural-blocks-seek-mixing-adaptation-and-classify.md`. Packages directly under `vetra/platform/vvm/compression/` (facade `compression/vpi.vtra`): `neural_blocks` (block directory, per block coding, lane driver), `neural_seek` (checkpoints and range fetch), `neural_mixing` (log domain fusion with hashed context counts), `neural_adapt` (deterministic online adaptation), `content_classify` (classifier and instruction stream plane split). Tests `cmp_block_directory`, `cmp_seek`, `cmp_mixing`, `cmp_adapt`, `cmp_classify`. Still open from these packages: batched lockstep matrix kernel across lanes, asynchronous pipeline stages, a mode flag for mixed or adapted blocks in the directory, plane filters as codec 56 filter ids, PDF and EPUB tokenization, large model class checkpoint state.
