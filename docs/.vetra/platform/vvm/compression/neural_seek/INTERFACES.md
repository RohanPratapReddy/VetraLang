# neural_seek: interfaces

Code `vetra/platform/vvm/compression/neural_seek/` (sub-modules `table`, `fetch`); import `$vvm::compression::neural_seek`. Design: `docs/platform/vvm/25` section 2. Test: `cmp_seek` (38 checks).

Seek table: header 32 bytes (magic `0x4B454553`, version, interval, count, token_count, stored_len, stored_crc, header crc) and one 80 byte record per interval (token index, original offset, coder low, high, value, bit position, shifts, pending, predictor window, record crc). The records are produced by decoding the finished block once, because the decoder value register is not part of the encoder state.

| Function | Purpose |
| :-- | :-- |
| `cmp_sk_build(&CmpTf, stored, token_count, interval, dst, &CmpRes)` | table of one stored block (interval 16..65536); the block must decode with the exact fit rule |
| `cmp_sk_open(tab, &CmpSkTab)` | complete validation (crcs, field rules, exact length) |
| `cmp_sk_fetch(&CmpTf, stored, tab, start, count, out)` | restore the checkpoint `start // interval`, decode forward, drop tokens before `start`; checks the exact fit when the range ends at the last token; checks the stored crc and the record against the model window |
| `cmp_sk_build_block(&CmpTf, f, block, interval, dst, &CmpRes)`, `cmp_sk_fetch_block(...)` | the same through a `neural_blocks` directory frame (raw blocks are fetched directly) |

Tested: decode from every checkpoint equals the tail of the full decode; random ranges equal slices; every truncation and bit flip of the table is rejected; resealed field attacks are rejected; corrupt stored bytes are rejected by the stored crc.

## Gap closure round additions (table version 2)

`cmp_sk_build_ids(t, stored, token_count, interval, file_id, stream_id, state_len, states, dst, &r)`, `cmp_sk_fetch_ids(t, stored, tab, file_id, stream_id, start, count, out)` (`ERR_CMP_NOT_FOUND` for other ids), `cmp_sk_state_copy(tab, k, dst)`, `cmp_sk_size_state(count, state_len)`; the header is 48 bytes, the record 80 bytes plus the state image. `cmp_sk_fetch` verifies the interval crc and the next checkpoint (registers, bit position, window) of every interval it decodes. Directory blocks of modes 2 to 5: `ERR_CMP_NOT_SCAN_CAPABLE`. Test `cmp_seek` (50 checks).
