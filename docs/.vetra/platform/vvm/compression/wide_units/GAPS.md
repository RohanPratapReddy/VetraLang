# wide_units: status

Built in the gap closure round (tests `cmp_bpe`, `cmp_router_bpe`): the merge priority BPE trainer (`bpe/train.vtra`), the pair table and the merge priority tokenizer (`bpe/tokenize.vtra`), the token list for the vocabulary image, vocabularies up to 1048576 tokens (unit 2 up to 65536 ids, else unit 4), and the automatic unit and mode choice (`pipeline/auto.vtra`).

| Item | Status | Notes |
| :-- | :-- | :-- |
| rank_pack encode at units 2 and 4 | built | frames equal an independent model byte for byte; stock decoder reads them |
| alphabet limit | by format | params length is 16 bit: 32763 symbols (unit 2), 16381 (unit 4); more is `ERR_CMP_BAD_PARAMS`; raising it needs a frame format change |
| ratio rule | by format | the decoder refuses raw > 8 * payload; those frames are `ERR_CMP_OUTPUT_LIMIT` (the automatic choice skips them) |
| byte level vocabulary image, bijection check | built | image bytes equal an independent model |
| merge priority BPE trainer | built | equals an independent awk implementation on a 4000 byte corpus (162 merges), hand derived merges of a small text; bans pairs that make a token over 64 bytes or a duplicate string; cost O(corpus * merges), so a 151 thousand merge vocabulary needs a corpus and time in proportion (the trainer was run to 456 tokens, the 151000 token vocabulary of the test is synthetic: all byte pairs and some triples) |
| tokenizer | built | merge priority, equals the awk model on a held out text; round trip through the vocabulary image |
| trained vocabulary of 151 thousand tokens | not shipped | no trained 151k vocabulary exists in the repository; the format, the table, the image and the tokenizer were tested at 151000 tokens with a synthetic merge list (unit four, bijection, exact round trip) |
| work memory | 24 bytes per unit | census work slice; a streaming census for very large inputs is not built |
| unit choice | built | `wu_auto_choice` takes the smallest exact frame over units 1, 2, 4 and both widths; for a vocabulary the unit is the vocabulary's and `wv_tokens_pack_auto` picks the width |
