# wide_units: interfaces

Package `vetra/platform/vvm/compression/wide_units` (import `$vvm::compression::wide_units`, sub-modules `census`, `rank_wide`, `byte_vocab`, `pipeline`). Ledger rows: 003, 010, 021, 045, 083, 123, 136.

Errors are existing ones (`ERR_CMP_BAD_PARAMS`, `ERR_CMP_DST_TOO_SMALL`, `ERR_CMP_OUTPUT_LIMIT`, `ERR_CMP_BAD_FRAME`, `ERR_CMP_CHECKSUM_MISMATCH`, `ERR_CMP_OUT_OF_RANGE`); no new names.

## census and rank_wide
- `census/sort`: `wu_get`, `wu_put`, `wu_sort` (heap sort over 64 bit entries in a caller work slice).
- `census/alphabet`: `wu_work_need(raw_len, unit)` = 24 * units, `wu_census(src, unit, work, max_symbols, &CmpRes)` (r.n distinct, r.aux units), `wu_rank_sym`, `wu_rank_of`. Rank rule: count descending, ties smaller symbol first (the byte encoder's rule).
- `rank_wide/encode`: `wu_pack_limit(unit)` (256, 32763, 16381 for units 1, 2, 4), `wu_pack_bits(alphabet, mode)`, `wu_pack_size(src, unit, mode, work)` (0 when refused), `wu_pack_encode(src, unit, mode, work, dst, &CmpRes)`. Output is a codec 3 (rank_pack) frame: params unit, bits, mode, 0, alphabet u32, symbols in rank order, payload ranks LSB first, crc32c; the stock `cmp_decode` reads it; for unit 1 it equals the stock byte encoder frame. Mode 0 tight, 1 aligned (4, 8, 16 bits). A frame the decoder would refuse by the ratio rule (raw above 8 times the payload) is `ERR_CMP_OUTPUT_LIMIT`.

## byte_vocab
- `image`: `WvView`, `wv_build(list, count, dst, &CmpRes)` (list = per token one length byte 1..64 then bytes; id = position), `wv_open(img, &WvView)`, `wv_image_size`, `wv_tok_len`, `wv_tok_byte`, `wv_byte_id`, `wv_cmp_token`. Image: 24 byte header (magic 0x434F5642, version, id width 2 or 4, count, pool length, max length), 256 entry byte table, offsets, sorted order, pool, crc32c. `wv_open` checks every rule (closed, distinct, permutation, byte table bijection, lengths, crc).
- `tokenize`: `wv_encode`, `wv_decode`, `wv_find`, `wv_check_bijection` (greedy longest match; ids as little endian units of the image id width).
- `pipeline/tokens_frame`: `wv_tokens_pack`, `wv_tokens_restore` (vocabulary tokens through a wide rank_pack frame and back).

Tests: `tests/platform/vvm/compression/wide_units/{cmp_wide_units,cmp_byte_vocab}` (26 + 43 checks).

## Gap closure round additions

`bpe/`: `wu_bpe_work_need`, `wu_bpe_train(corpus, vocab, work, merges, &r)`, `wu_bpe_table_size`, `wu_bpe_open`, `wu_bpe_encode(tab, count, src, work, unit, dst, &r)`, `wu_bpe_unit(count)`, `wu_bpe_list(merges, count, offs, list, &r)` (list for `wv_build`); `pipeline/auto.vtra`: `wu_auto_choice`, `wu_auto_encode`, `wv_tokens_pack_auto`. Test `cmp_bpe` (30 checks, data from `cmp_bpe_data.vtra` made by `cmp_bpe_gen.sh`, an awk model).

## Second round

`bpe/train_fast`: `wu_bpf_work_need(corpus_len, vocab)`, `wu_bpf_train(corpus, vocab, work, merges, r)` (same contract as `wu_bpe_train`; no limit on skipped pairs). Data file `data/docs_text.merges`.
