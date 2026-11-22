# block_router: interfaces

Code `vetra/platform/vvm/compression/block_router/` (sub-modules `frame`, `policy`, `coder`, `driver`); import `$vvm::compression::block_router`. Design: `docs/platform/vvm/41` section 2. Test: `cmp_router` (64 checks).

Layout: see the header comments of `frame/entry.vtra` and `frame/header.vtra` (header 64 bytes, entries 32 bytes, crc32c trailer, data area). Routes raw 0, neural 1, zstd 2; filters none 0, x86 branch 1, ARM branch 2, delta 3 (stride 1..255), plane split variable 4, fixed 5.

| Function | Purpose |
| :-- | :-- |
| `cmp_br_encode(&CmpTf, &CmpCtx, src, dst, scratch, opt, &CmpRes)` | opt = block_len (16..65000) or neural<<32 or zstd<<33 or stride<<40; bit 48 (BPE) is `ERR_CMP_NOT_IMPLEMENTED`; r.n bytes, r.aux blocks; `cmp_br_dst_need(n, bl)` = directory + n always suffices; scratch `cmp_br_scratch_need(bl)` |
| `cmp_br_decode(&CmpTf, &CmpCtx, f, out, scratch, &CmpRes)`, `cmp_br_decode_block(..., index, ...)` | scratch `cmp_br_decode_need(bl)` = bl + 20; `ERR_CMP_MODEL_MISMATCH` before any decode when a neural block meets another or no predictor |
| `cmp_br_block_encode`, `cmp_br_block_decode` | one block (the unit a host runs per lane) |
| `cmp_br_entropy_q16(b)`, `cmp_br_gate(b)` | order zero entropy in Q16 bits per byte and the 7.85 gate |
| `cmp_br_chain(class, arch, stride, &CmpBrChain)` | the class to filter table |
| `cmp_br_dir_open/size/begin/seal`, `cmp_br_entry_get/put` | layout |

Tests: entropy by hand (8 bits, 1 bit, 0), the class table, noise and a zstd magic block routed raw, text routed to a coder and equal to the independent size oracle, neural alone, stock alone and both (the combined choice is the minimum), executable and delta blocks pick the filter an independent oracle (base filter and codec functions) picks, mixed block set of three classes, per block decode, determinism, stock only sets decode without a predictor, model mismatch, every length 1..40 never expands, every byte flip and truncation rejected, forged entries with a valid trailer (route, filter, parameter, class, BPE flag, undeclared model, foreign frame codec), options.

## Gap closure round additions

`coder/bpe_route.vtra`: `cmp_br_scratch_need_bpe`, `cmp_br_block_encode_bpe(t, cx, tab, count, src, dst, scratch, opt, &e)` (option bit 48 tries the BPE route), `cmp_br_block_decode_bpe(t, cx, img, &WvView, &e, stored, out, scratch)`; route `CMP_BR_ROUTE_BPE` 3; filters 6..9 (`CMP_BR_F_PLANE_ARM/RISC/PDF/MARKUP`); the class table has classes 9, 10, 11 and architecture 4. Test `cmp_router_bpe` (20 checks), `cmp_router`.

## Second round

`driver/bpe_stream`: `cmp_br_encode_bpe`, `cmp_br_decode_bpe`, `cmp_br_decode_block_bpe`, `cmp_br_decode_need_bpe`. `coder/cm_route`: `cmp_br_block_encode_cm`, `cmp_br_block_decode_cm`, `cmp_br_scratch_need_cm`. Block option bit 34 and bits 35..38 (run length), header flags bit 1, entry bit `cont` (class_mode bit 5), route 4; `CmpBrDir.cm`, `CmpBrEntry.cont`.
