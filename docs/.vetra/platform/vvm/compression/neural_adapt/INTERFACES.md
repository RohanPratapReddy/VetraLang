# neural_adapt: interfaces

Code `vetra/platform/vvm/compression/neural_adapt/` (sub-modules `state`, `delta`, `stream`); import `$vvm::compression::neural_adapt`. Design: `docs/platform/vvm/25` section 4. Test: `cmp_adapt` (25 checks).

| Function | Purpose |
| :-- | :-- |
| `cmp_ad_init(&CmpAd, interval, dim)`, `cmp_ad_enable`, `cmp_ad_reset` | delta table D[256][dim] (within +-2047), accumulators, update interval K (1..65536; 512 in the source), snapshot reset |
| `cmp_ad_apply(&CmpAd, &CmpTf) -> uint64` | after `cmp_tf_predict`: logits += clamp((D . h) >> 6, +-8 octaves), CDF rebuilt; nothing changes while the table is zero |
| `cmp_ad_learn(&CmpAd, &CmpTf, tok)` | accumulate the cross entropy gradient (Q16) and the hidden vector; every K tokens apply the rank one step (factors clamped to 2^24, shift 32, step at most 8) |
| `cmp_ad_encode`, `cmp_ad_decode` | one block stream; the reset happens at the start of every block; per token: predict, apply, code, learn, predictor update |

Known answers (coder bytes of two inputs and the final delta table) come from an independent model written outside the repository. Tested: adaptation off or K longer than the block equals the plain bytes; encoder and decoder lockstep; reset per block gives the bytes of a fresh state; table and step saturation in both signs; saturated table keeps a valid distribution.

## Gap closure round additions

`lora/`: `CmpLora`, `cmp_lo_init(l, rank 1..8, interval 1..65536, dim 1..32)`, `cmp_lo_enable`, `cmp_lo_reset`, `cmp_lo_tune` (constants hook), `cmp_lo_apply`, `cmp_lo_learn`; stream `cmp_lo_encode(l, t, src, dst, &r)`, `cmp_lo_decode(l, t, coded, count, out)`. Constants `CMP_LO_SHA 2, CMP_LO_SHB 14, CMP_LO_SB 20, CMP_LO_SA 22, CMP_LO_STEP_B 16, CMP_LO_STEP_A 4, CMP_LO_BOUND 4095, CMP_LO_INIT 4`. Test `cmp_lora` (18 checks, about 1 minute).
