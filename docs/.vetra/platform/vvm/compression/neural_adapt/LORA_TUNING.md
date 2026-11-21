# neural_adapt: LoRA on the output projection, constants and measured gain

Code: `vetra/platform/vvm/compression/neural_adapt/lora/` (state, apply, learn), stream `stream/lora_block.vtra`. The adapted weight is the output projection Wo of the predictor (the P projection: `h = x + (att Wo >> sho)`), borrowed and never written: the effective projection is `Wo + A B` with A (dim x rank) and B (rank x dim) low rank factors in integers. After `cmp_tf_predict`: `z = (A^T att) >> SHA`, `dh = (B^T z) >> SHB`, `dl[i] = (dh . E[i]) >> shl` added to the logits (clamped to +-(8 << snap)), CDF rebuilt. After the token: `g[i] = (onehot << 16) - (freq[i] >> 8)`, `gh = sum g[i] E[i]`, per token `cb += gh z`, `ca += att (B gh)`; every `interval` tokens `B += clamp(cb >> SB, +-STEP_B)`, `A += clamp(ca >> SA, +-STEP_A)`, both held within +-BOUND. B starts at zero (the first step changes nothing), A at a fixed integer pattern in -INIT..INIT (LCG seed 0x4C6F5241).

## Model

A real small trained predictor: dim 32, window 32, snap 6, shifts 8 8 7 7 7 5, weight blob of 13328 bytes (sha256 bb369f34a156a5671703e276a8496bebacc207d0dd4137b47cd9c4e5f3ed33b6), trained with the torch backend of the Python side (`.build/train.py --backend torch`, straight through int8 weights, Adam lr 0.5, 1400 steps of 16 chunks of 128 bytes, about 11 minutes on this host's CPU) over 2.0 MB of the platform and engine design texts; loss 3.9 to 4.1 bits per byte at the end (an under trained model: it is the real trainer's output at a small budget, not a tuned compressor). Held out text: 8192 bytes of a different set of documents (the conventions texts), kept as a fixture in `tests/platform/vvm/compression/cmp_lora_data.vtra` (made by `cmp_lora_gen.sh`).

## Tuning method

Tool `tests/platform/vvm/compression/cmp_lora_tune.vtra` (not a gate case): loads the model and the held out sample, codes the first 3072 bytes with the plain predictor, the delta table adaptation and the LoRA adaptation, and runs a coordinate descent sweep: every constant in turn over a short list of values with the others at their current best (`cmp_lo_tune` is the hook that overrides the constants of one state; the best values are carried by editing the `BEST_*` constants of the tool and running again). Metric: coded bytes of the window (smaller is better). Four passes were made: (1) the first guess (shifts 10, 14, 34, 34) did nothing: the gradient products were far below the shifts (1566 bytes, the plain size); (2) the accumulator shifts came down to 14..22 and SHA to 4..8; (3) too aggressive settings hurt badly (shift SHB 6: 3201 bytes, interval 4: 2830, STEP_B 256: 3179), the optimum sits in a flat band (1541 to 1557 bytes); (4) the final pass fixed SHA 2, SHB 14, SB 20, SA 22, STEP_B 16, STEP_A 4, BOUND 4095, INIT 4, rank 4, interval 32. The sweep results are noisy within a few bytes; no setting was chosen by looking at the windows below.

## Measured gain (windows never used by the tuning, bytes for 3072 tokens, test `cmp_lora`)

| Window | plain predictor | delta table (interval 512) | LoRA (rank 4, interval 32) |
| :-- | :-- | :-- | :-- |
| bytes 3072..6144 of the held out text | 1662 | 1665 | 1645 (minus 1.0 percent) |
| bytes 5120..8192 | 1620 | 1611 | 1586 (minus 2.1 percent) |
| bytes 0..3072 (the tuning window) | 1566 | 1584 | 1541 (minus 1.6 percent) |

The plain size 1662 equals the size the independent bit exact integer model of the Python side gives (frame 1742 bytes = 80 + 1662). Reading: the adaptation is a small gain on this weak model and short windows (3072 tokens, 96 steps), better than the logit delta table; it is not a large effect and the sweep landscape is flat, so these constants are a documented working point, not an optimum. Not measured: a bigger or better trained predictor, long blocks (the gain should grow with the number of steps), other data than documentation text.
