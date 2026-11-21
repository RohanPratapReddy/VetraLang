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
