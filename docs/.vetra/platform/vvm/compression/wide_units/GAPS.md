# wide_units: status

| Item | Status | Notes |
| :-- | :-- | :-- |
| rank_pack encode at units 2 and 4 | built | frames equal an independent model byte for byte; stock decoder reads them |
| alphabet limit | by format | params length is 16 bit: 32763 symbols (unit 2), 16381 (unit 4); more is `ERR_CMP_BAD_PARAMS`; raising it needs a frame format change |
| ratio rule | by format | the decoder refuses raw > 8 * payload; so 16 bit streams of 1 rank bit and 32 bit streams of 1 to 3 rank bits above 8 bytes are `ERR_CMP_OUTPUT_LIMIT` (choose another codec) |
| byte level vocabulary image, bijection check | built | image bytes equal an independent model; hostile image rules each attacked with a valid crc |
| tokenizer | longest match | merge priority BPE and a trained 151k vocabulary are not in the repository; callers pass a token list |
| work memory | 24 bytes per unit | census work slice; a streaming census for very large inputs is not built |
| unit choice | caller | the engine does not pick the unit from a vocabulary size |
