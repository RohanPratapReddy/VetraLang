# Compression engine: requirement to test table

| Requirement (doc, section) | Case | Check name prefix |
| :-- | :-- | :-- |
| 17 s1, s2 frame, validation order, V1 to V3, V5 to V7, V11 | cmp_vectors | raw_, zero_, rank_pack_, rle_, for_pack_, bad_magic, output_limit |
| 17 s4.5 delta_pack, V6 | cmp_pack_more | delta_pack_ |
| 17 s4.6 codebook (canonical bits, distinct, used entries) | cmp_pack_more | codebook_ |
| 17 s4.7 bitvector, directory as decode rule, V7 | cmp_pack_more, cmp_views_succinct | bitvector_, bv_ |
| 17 s4.8 to s4.10 sparse_bitmask, byte_shuffle, xor_stride | cmp_pack_more | sparse_bitmask_, byte_shuffle_, xor_stride_ |
| 17 s5.1 rans, V8 (oracle: independent rANS of the spec) | cmp_entropy | rans_ |
| 17 s5.2 lz_four (oracle: independent LZ4 block decoder), bombs, ratio | cmp_entropy | lz_four_ |
| 17 s5.5 vlz, V10, dictionary flag rules | cmp_entropy | vlz_ |
| 17 s7.1 chain shapes, flag, step table | cmp_entropy | chain_ |
| 21 s5 views, epoch, scan windows | cmp_views_succinct | view_ |
| 22 s4 header fuzz, bit flip sweep, truncation, byte mutation with checksum recomputed | every codec (hostile checks) | *_hostile |
| 22 s1 rule 7 same status for the same input, 22 s4 round trip over 8 generated kinds | every codec | *_kinds |
| note 11.1 rule 7 ratio cap and work bound | cmp_entropy, cmp_pack_more | *_ratio_cap, lz_four_bomb_rejected, lz_four_declared_ratio |
| mutation proof (wrong expectation and flipped equalities fail) | mutation.sh | all cases |

Known answers: V1 to V3, V5 to V8, V10 from document 22; the other hex lines were computed by a private scratch oracle (Python struct, independent encoders for rans, bitvector directory, sparse, shuffle, xor, and an LZ4 block decoder) outside the repository and compared byte for byte with the engine output.

| Round 2026-11-21 | Case | Prefix |
| :-- | :-- | :-- |
| limits, reentrancy, codebook 32768 | cmp_limits | codebook_, vlz_, chain_, two_contexts |
| extension codecs, provider | cmp_extension | deflate_, zstd_, snappy_, lzma_, bzip_two_, provider_ |
| token_rank, repair_grammar, soa_split | cmp_text_soa | token_rank_, repair_, soa_ |
| wavelet, fm, louds, csr, delta samples, shifted scan | cmp_succinct | wavelet_, fm_, louds_, csr_, delta_sample_, hybrid_ |
| async_io, vmem_tiers, safety, text_code | cmp_services | aq_, dir_, policy_, seg_, page_, auth_, cap_, msx_, entropy_ |
| soft float, quant_block | cmp_soft_float, cmp_quant | arithmetic hashes, quant_tier_ |

| Round 2026-11-21 (second) | Case | Prefix |
| :-- | :-- | :-- |
| 19 s10 to 14 neural_ac | cmp_neural | neural_ |
| 18 s4 column store | cmp_columnar | build, open, scan_, zone_map_, header_ |
| 19 s4, s5, s8, s9 | cmp_weights | outlier_, codebook_, micro_float_, kv_, activation_ |
| 21 s6 parallel scan | cmp_parscan | merge_, plan_ |
| catalog | cmp_services | catalog_every_id_built_or_reserved |

| Round 2026-11-21 (third) | Case | Prefix |
| :-- | :-- | :-- |
| 17 s5.3 zstd compressing encoder (also `cmp_match_cross.sh` with the system tool) | cmp_match_encoder | round_trip_, dictionary_, known_frame_, frame_bit_flips_, frame_truncations_, engine_codec_ |
| 20 s5 and 17 s8 tenant dictionaries, VLZ dictionary two | cmp_dictionary | dict_, zstd_, train_, vlz_two_ |
| 18 s1 store image, 19 s7 weight image, hybrid save, mount, import_legacy | cmp_store_image | header_, mount_, forge_, hybrid_, find_, legacy_, weight_image_, tensor_, table_lies_, extension_lies_, writer_ |
| 17 s6.3, note s10 balanced parentheses | cmp_balanced_parens | bp_ |
| level six float path against soft_float (19 s3, 23 constraints) | cmp_float_level | special_, signed_zero, hand_values, overflow_edge, rne_ties, arith_, half_, single_to_half_, integer_, quant_rules_, group_ |
| 13 filters 1 to 3 (19 s13) | cmp_neural_filters | branch_x86_, branch_arm_, delta_, inverse_, codec_ |
| 19 s10 to s14 external predictor plug-in (independent model known answers) | cmp_neural_predictor | register_, digest_, known_answer_, uniform_, copy_model_, padding_, hostile_, resealed_ |
| 19 s8 residual window and sink tokens | cmp_kv_window | policy_, groups_, layer_tiers_, open_, append_, values_, lie_, hostile_ |
| mutation proof | mutation.sh (now lists all the new cases) | all |
