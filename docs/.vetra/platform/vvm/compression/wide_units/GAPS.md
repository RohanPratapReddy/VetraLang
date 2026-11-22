# wide_units: status

Built (tests `cmp_bpe`, `cmp_bpe_fast`, `cmp_router_bpe`, `cmp_bpe_vocabulary.sh`): the merge priority BPE trainer (`bpe/train.vtra`, full recount) and the incremental trainer (`bpe/train_fast.vtra`: linked list, pair counts, position lists and an indexed heap; byte equal merge lists on 9 corpora; no limit on skipped pairs), the pair table and tokenizer, the vocabulary image, vocabularies up to 1048576 tokens, the automatic unit and mode choice. A real vocabulary of 32768 tokens is shipped: `data/docs_text.merges` (32512 merges, 260096 bytes) trained on 4000000 bytes of repository docs in 49 s; held out docs give 4.43 bytes per token with 3004 distinct tokens on 40000 bytes. Regenerate with `tests/platform/vvm/compression/wide_units/train_vocabulary.sh [OUT] [VOCAB]`.

| Item | Status | Notes |
| :-- | :-- | :-- |
| rank_pack encode at units 2 and 4 | built | frames equal an independent model byte for byte; stock decoder reads them |
| alphabet limit | by format | params length is 16 bit: 32763 symbols (unit 2), 16381 (unit 4); raising it needs a frame format change |
| ratio rule | by format | the decoder refuses raw > 8 * payload (`ERR_CMP_OUTPUT_LIMIT`) |
| incremental trainer | built | work about 64 bytes per corpus byte plus 24 bytes per pair slot (2^23 slots at 32768 tokens): a 4 MB corpus needs about 360 MB of work; the pair table is sized from the corpus and vocabulary and refuses (`ERR_CMP_DST_TOO_SMALL`) when it would fill beyond 7/8; the tool unit reads at most 6 MB |
| trained vocabulary | built at 32768 tokens | a 151 thousand token vocabulary was not trained (it needs a larger corpus than the repository docs give in a useful way); the format is tested at 151000 tokens with a synthetic list |
| tokenizer speed | limit | the merge priority tokenizer rescans the sequence once per merge rank: long texts are slow (the vocabulary check tokenizes 40000 bytes in seconds, megabytes take hours); a queue based tokenizer is not built |
| work memory | 24 bytes per unit | census work slice; a streaming census for very large inputs is not built |
