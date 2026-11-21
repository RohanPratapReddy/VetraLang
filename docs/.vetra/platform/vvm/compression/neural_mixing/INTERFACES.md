# neural_mixing: interfaces

Code `vetra/platform/vvm/compression/neural_mixing/` (sub-modules `counts`, `fusion`, `stream`); import `$vvm::compression::neural_mixing`. Design: `docs/platform/vvm/25` section 3. Test: `cmp_mixing` (30 checks).

| Function | Purpose |
| :-- | :-- |
| `cmp_mx_init(&CmpMix, bits)`, `cmp_mx_enable`, `cmp_mx_reset`, `cmp_mx_update(&CmpMix, tok)` | counter tables of orders 1, 2, 4, 8 (8 slots per bucket, hash = crc32c of the order byte and the last tokens, `bits` 8..16); `CmpMix` is about 7 MiB, declare it static |
| `cmp_mx_log2(x)`, `cmp_mx_weight(index)`, `cmp_mx_boost(index, total, count)` | the integer boost rule (confidence `N * 256 // (N + 4)`, weights 192 245 320 426, `log2(1 + count)` in Q16) |
| `cmp_mx_mix(&CmpMix, &CmpTf)` | after `cmp_tf_predict`: add the boosts (at most 16 candidates, at most 12 octaves) to `t.lg` and rebuild `t.freq` and `t.cdf` with the arithmetic of the predictor |
| `cmp_mx_encode(&CmpMix, &CmpTf, src, dst, &CmpRes)`, `cmp_mx_decode(&CmpMix, &CmpTf, coded, count, out)` | one block stream; per token: predict, mix, code, predictor update, counter update |

Guarantees: mixing disabled equals the plain token coder bytes (tested against the known answer of the predictor test); encoder and decoder use the identical fixed order; known answers come from an independent model written outside the repository (bytes of three inputs); repetitive input shrinks (194 against 599 bytes for 600 bytes of a repeated sentence with the small test predictor).
