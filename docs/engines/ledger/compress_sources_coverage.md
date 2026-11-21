# Compression sources: requirement ledger coverage

Ledger: `compress_sources.tsv` (columns: id, source, page, kind, requirement, status, covered_by, test, work_package, notes). Build plan for the open rows: [`../compress-sources-build-plan.md`](../compress-sources-build-plan.md). Sources: `mem compress.pdf` (13 pages), `llm-compress-decompress.pdf` (53), `-1.pdf` (21), `-2.pdf` (108), `-3.pdf` (126), the diagram PNG, `hybrid_store.c`, `main.c`.

Statuses: **built** (code and a test exist, or the row is a claim/defect already covered by documented code), **partial** (a limit or a different form is named in the notes), **not_built** (to be built, work package named), **out_of_scope_python** (Python/C/asm/OS/hardware material: the owner's training and model side lives outside the repository in the LLM side directory; assembly and ISA rows are waived by the owner rule that Vetra code is `.vtra`).

## Totals (320 rows)

| Status | Rows |
| :-- | --: |
| built | 107 |
| partial | 47 |
| not_built | 23 |
| design_done | 49 (the `MODEL` rows: the design is written, nothing is built) |
| out_of_scope_python | 94 (of which 24 are assembly/ISA/OS rows waived by owner rule, marked `waived` in notes) |

## By source

| Source | built | partial | not_built | design_done | out_of_scope_python | rows |
| :-- | --: | --: | --: | --: | --: | --: |
| mem compress.pdf | 49 | 5 | 0 | 0 | 6 | 60 |
| code/hybrid_store.c and main.c | 2 | 0 | 0 | 0 | 0 | 2 |
| llm-compress-decompress.pdf (+ -2 pages 1 to 52, same text) | 25 | 15 | 4 | 4 | 37 | 85 |
| llm-compress-decompress-1.pdf | 16 | 3 | 0 | 1 | 10 | 30 |
| llm-compress-decompress-2.pdf (pages 53 to 108, new text) | 14 | 11 | 18 | 18 | 15 | 76 |
| llm-compress-decompress-3.pdf | 1 | 13 | 1 | 21 | 26 | 62 |
| PNG (KDA diagram) | 0 | 0 | 0 | 5 | 0 | 5 |

## By work package (partial and not_built rows)

ARCHIVE 18, ROUTER 9, TIERING 8, PARALLEL 8, UNPACK 3, MIXING 1, ADAPT 1, CLASSIFY 1, SEEK 1 (open: partial or not_built); MODEL 49 (design_done); 20 rows have no package (deliberate substitutions: back-end SIMD, prototype bug fixes, assembly-only items; each named in its notes). Wave one part A (neural_blocks, neural_seek, neural_mixing, neural_adapt, content_classify) updated the 23 rows of PARALLEL, SEEK, MIXING, ADAPT and CLASSIFY: 11 built and 12 remain partial or not_built with the reason in the notes (lockstep batched matrix kernel, async pipeline stages, atomic staging under threads, PDF and EPUB tokenization, KDA checkpoint state, mode flags for mixed blocks); tests cmp_block_directory, cmp_seek, cmp_mixing, cmp_adapt, cmp_classify.

## What the existing engine already covers

The first PDF and the C prototype (frequency-ranked store, zero-decompression search, views, mapped images, parallel scan, succinct forms, layered text codecs) are built and tested (`cmp_vectors` V3 and V4, `cmp_succinct`, `cmp_views_succinct`, `cmp_parscan`, `cmp_store_image`, `cmp_text_soa`). The neural codec core of the LLM PDFs is built: integer-only transformer predictor (`neural/transformer.vtra`), 32-bit range coder with pending bits and total 2^24, CDF floor of one, exact-fit rules, independent blocks, BCJ and delta filters, entropy gate at 7.85 bits per byte, model identity by SHA-256 (`cmp_neural`, `cmp_neural_predictor`, `cmp_neural_filters`, `cmp_neural_loader`). Not covered: everything about a toolchain archive (solid multi-stream container, locality sort, directory tree), parallel block driver and block directory, per-block routing and raw fallback, content classification, container unpacking, Markov fusion, test-time adaptation, media predictors, seek checkpoints, tier binding, and the large model classes (KDA, MoE, multimodal) of the later PDF pages.

## Honest limits of this ledger

* `llm-compress-decompress-2.pdf` and `-3.pdf` are image-only prints (no text layer, no OCR on the host). They were read from rendered page images at low resolution. `-2` pages 1 to 7, 50 and 53 to 108 were viewed individually; pages 8 to 49 were taken as the same text as `llm-compress-decompress.pdf` pages 8 to 49 (identical chat, same page images at the checkpoints viewed) and are covered by those rows. `-3` pages 1 to 23, 25, 27, 29, 31, 33, 35, 37, 39, 42, 45, 50, 55, 60, 62, 66, 70, 74, 78, 82, 86, 90, 94, 98, 102, 106, 110, 114, 118, 122 and 126 were viewed; the other pages are continuations of code listings and tables of those same sections (PyTorch model, loss, trainer, assembly, tier sorter) and are grouped into page-range rows. A requirement visible only on an unviewed page of `-3` could be missing; every `-3` row says which pages it spans.
* Rows are grouped by requirement, not one per assembly listing; code listings that only repeat an earlier row (x86 and ARM variants, per-OS shims) are one row per listing family.
* `built` means the Vetra code exists and is covered by the named test; the test counts are those of the existing suites and were not re-run here (documentation-only task; no file under `vetra/` was touched).
* The LLM-side scripts were run and tested on a synthetic model (see the build directory README): 13 self tests, 12 passed and 1 skipped (no torch on the host); the known answer of `cmp_neural_predictor` is reproduced byte for byte.

## Wave one, part B (media_predict, wide_units, harness tests)

Rows of the packages WIDE (7), MEDIA (3) and HARNESS (8, of which 3 are claims) are closed: built 6 (003, 010, 021, 045, 050, 123), partial 8 with their limits named (083, 136, 206, 208, 060, 081, 093, 167), not_built 1 by decision (241, lossy tiers are not planned), out_of_scope_python 3 (claims 198, 199, 244, unchanged). Code: `vetra/platform/vvm/compression/{media_predict,wide_units}`, tests `vetra/tests/platform/vvm/compression/{media_predict,wide_units,harness}`, docs `docs/.vetra/platform/vvm/compression/{media_predict,wide_units,harness}`.

## Update 2026-11-21 (owner decision on `neural_model_class`, add-only)

The 49 `neural_model_class` rows (work package `MODEL`, status `not_built` or `partial`) are now `design_done`: the large model class (up to `10,000,000,000` parameters in BF16, codec id `39`) is designed in `docs/platform/vvm/40-neural-large-model-class.md` (Section 22 maps every row to its section; rows with a scope decision say `design decision (...)` in their notes). Nothing is built; the three rows `cs:210`, `cs:266`, `cs:288` stay `out_of_scope_python`. Totals of the whole ledger when this update was written: built 96, partial 41, not_built 40, design_done 49, out_of_scope_python 94 (320 rows; the older totals table above predates this and other updates).

## Wave two (container_unpack, block_router, tier_binding), add-only

Rows of the packages UNPACK (3), ROUTER (9) and TIERING (8, of which one is a claim row left `out_of_scope_python`) are closed: built 9 (cs:186, 191, 192, 202, 204, 304, 307, 313, 314), partial 11 with the limit named in each row (cs:023, 030, 184, 188, 200, 201, 215, 312, 315, 316, 317: BPE tokenizer missing, only streams the stock DEFLATE encoder reproduces are unpacked, no device or OS paging side, no async driver), not_built 0. Code `vetra/platform/vvm/compression/{container_unpack,block_router,tier_binding}`, tests `cmp_unpack` (52 checks), `cmp_router` (64), `cmp_tier_binding` (84), docs `docs/.vetra/platform/vvm/compression/<package>/` and `docs/platform/vvm/41`. Whole ledger totals at that point: built 116, partial 43, not_built 18, design_done 49, out_of_scope_python 94 (320 rows).


## Wave three (solid_archive), add-only

Rows of the package ARCHIVE (18) are closed: built 6 (cs:090, 249, 250, 251, 252, 254), partial 11 with the limit named in each row (cs:074, 075, 106, 214, 223, 237, 238, 253, 255, 303, 305), not_built 1 (cs:243: the chart stages beyond the archive belong to `neural_model_class`). Code `vetra/platform/vvm/compression/solid_archive` (sub-modules header, tree, locality, streams, lifecycle); design `docs/platform/vvm/42`; interfaces and gaps `docs/.vetra/platform/vvm/compression/solid_archive/`. Tests `cmp_archive` (155 checks) and `cmp_archive_cross.sh` (system tools: find, wc, od, tar, zstd). Open items named in GAPS: predictor state is not carried across blocks, `container_unpack` and `neural_seek` are not wired, no directory walk or command line extractor, MinHash, 64 MB macro streams, no in place append.
