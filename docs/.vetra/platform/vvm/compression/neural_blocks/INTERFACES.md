# neural_blocks: interfaces

Code `vetra/platform/vvm/compression/neural_blocks/` (sub-modules `directory`, `block`, `lanes`); import `$vvm::compression::neural_blocks`. Design: `docs/platform/vvm/25` section 1. Test: `cmp_block_directory` (46 checks).

Layout (little endian): header 64 bytes (magic `0x52444256`, version 1, flags 0, predictor 1, snap_bits, block_count, block_len, total_orig u64, data_len u64, model_id[32]); entry table of 32 bytes per block (offset u64, stored_len, token_count, orig_len, orig_crc, flags, filter_id, filter_param, mode, stored_crc); trailer crc32c over header and table; data area. Mode 0 = neural coded (stored bytes equal one block payload of `cmp_neural_encode`), mode 1 = stored raw.

| Function | Purpose |
| :-- | :-- |
| `cmp_nb_dir_size(count)`, `cmp_nb_dir_begin`, `cmp_nb_dir_seal`, `cmp_nb_dir_open(f, &CmpNbDir)` | write and fully validate a directory (`ERR_CMP_BAD_FRAME`, trailer `ERR_CMP_CHECKSUM_MISMATCH`) |
| `cmp_nb_entry_put/get(f, i, &CmpNbEntry)` | entry accessors |
| `cmp_nb_block_encode(&CmpTf, src, dst, allow_raw, &CmpNbEntry)` | one independent block with a caller supplied predictor context (the lane unit); `3 * len + 8` destination bytes always suffice |
| `cmp_nb_block_decode(&CmpTf, &CmpNbEntry, stored, out)` | stored crc, exact fit, token count, restored crc |
| `cmp_nb_encode(&CmpTf, src, dst, scratch, opt, &CmpRes)` | lane driver: opt = block_len (16..65536) or lanes<<32 (1..16) or order<<40 (0 ascending, 1 descending, 2 rotated) or allow_raw<<48; scratch = `cmp_nb_scratch_need(block_len, lanes)` |
| `cmp_nb_decode(&CmpTf, f, out, order, &CmpRes)`, `cmp_nb_decode_block(&CmpTf, f, index, out, &CmpRes)` | whole input, or one block by directory (`ERR_CMP_OUT_OF_RANGE` past the count) |

Guarantees: the bytes do not depend on lane count or on the order in which the lanes of a wave run (tested for 1..16 lanes and three orders); every truncation and every bit flip of a directory frame is rejected; model id or snap mismatch is `ERR_CMP_MODEL_MISMATCH` before any decode. No thread is started: a host that runs lanes concurrently calls the per block functions with one predictor context per lane and merges in block order.

## Gap closure round additions (design: docs/platform/vvm/43)

| Function | Purpose |
| :-- | :-- |
| `cmp_nb_mode_ok(mode, flags, fparam)` | entry mode rules (0 and 1 zero parameters; 2 mixer bits 8..16; 3 interval log 0..16; 4 both; 5 continued) |
| `cmp_nb_block_encode_mode`, `cmp_nb_block_decode_mode`, `cmp_nb_both_encode`, `cmp_nb_both_decode` | one block of mode 0 to 4 with the mixer and adaptation state (`block/modes.vtra`) |
| `cmp_nb_encode_modes`, `cmp_nb_decode_modes`, `cmp_nb_decode_block_modes` | whole directory of one mode, decode of any mix of modes 0 to 4 (`lanes/modes.vtra`) |
| `cmp_tf_prime`, `cmp_nb_block_encode_cont`, `cmp_nb_block_decode_cont` | continued block (mode 5) |
| `cmp_nb_encode_continued`, `cmp_nb_decode_continued`, `cmp_nb_decode_block_continued` | directory with predictor continuity |
| `CmpBatch`, `cmp_bt_reset/active/predict/update`, `cmp_bt_weight_reads` | batched lockstep predictor (`lockstep/batch.vtra`) |
| `cmp_nb_encode_lockstep`, `cmp_nb_decode_lockstep`, `cmp_bt_scratch_need` | lockstep directory encoder and decoder (bytes of `cmp_nb_encode`) |
| `CmpPipeLog`, `cmp_pp_encode`, `cmp_pp_scratch_need` | triple stage pipeline over the async queue with a cancel tick |

Tests: `cmp_block_modes` (21 checks), `cmp_lockstep` (10), `cmp_pipeline` (11), `cmp_continued` (16).
