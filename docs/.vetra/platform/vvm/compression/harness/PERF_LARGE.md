# harness: multi megabyte performance report (this host)

Tool: `tests/platform/vvm/compression/harness/perf_large.sh` (no thresholds). Host: Intel Xeon Gold 6230R at 2.1 GHz, one core used, a KVM guest; programs are native code of the bootstrap compiler. Inputs are generated in the program: kind 0 text like (about 7 distinct letters with drift), kind 1 pseudo random bytes, kind 2 structured binary (a slow ramp with a short pattern). Sizes: 4 MiB for the byte oriented coders, 256 KiB for the neural coders, 1 MiB for BPE. Rates are MB per second of the input (MiB basis); the encode rate includes generating the input (a few percent); 0.0 means below 0.05 MB/s or below the timer resolution; refused(code) is a refusal of the codec, not a failure (8383 output limit: incompressible or above the entropy gate, 8384: the output would not fit). Every round trip that ran was exact (the script exits 1 otherwise). Run on 2026-11-21.

Configurations: 0 zstd frame (the stock compressing writer, level 3), 1 deflate frame (level 6, the stock encoder), 2 block router with the zstd route (65000 byte blocks), 3 neural_ac with the built-in model, 4 neural_blocks with the integer formula predictor of the engine tests (dim 16), 5 rank_pack with the automatic unit, 6 merge priority BPE (trained on the first 64 KiB, 456 tokens) with rank_pack (encode only).

| cfg | kind | input bytes | output bytes | ratio | encode MB/s | decode MB/s | round trip |
| :-- | :-- | :-- | :-- | :-- | :-- | :-- | :-- |
| 0 | 0 | 4194304 | 1985408 | 0.4734 | 1.8 | 16.4 | exact |
| 0 | 1 | 4194304 | 4194438 | 1.0000 | 6.0 | 48.8 | exact |
| 0 | 2 | 4194304 | 7132 | 0.0017 | 6.0 | 71.4 | exact |
| 1 | 0 | 4194304 | 1968412 | 0.4693 | 1.2 | 222.2 | exact |
| 1 | 1 | 4194304 | 4195613 | 1.0003 | 0.5 | 0.0 | exact |
| 1 | 2 | 4194304 | 32137 | 0.0077 | 13.8 | 29.2 | exact |
| 2 | 0 | 4194304 | 2010174 | 0.4793 | 1.8 | 6.0 | exact |
| 2 | 1 | 4194304 | 4196452 | 1.0005 | 14.7 | 29.0 | exact |
| 2 | 2 | 4194304 | 4196452 | 1.0005 | 12.2 | 27.2 | exact |
| 3 | 0 | 262144 | 110747 | 0.4225 | 0.5 | 0.6 | exact |
| 3 | 1 | 262144 | 0 | 0.0000 | 22.7 | 0.0 | refused(8383) |
| 3 | 2 | 262144 | 0 | 0.0000 | 16.7 | 0.0 | refused(8383) |
| 4 | 0 | 262144 | 262724 | 1.0022 | 0.0 | 0.4 | exact |
| 4 | 1 | 262144 | 262724 | 1.0022 | 0.0 | 0.4 | exact |
| 4 | 2 | 262144 | 262724 | 1.0022 | 0.0 | 0.0 | exact |
| 5 | 0 | 4194304 | 0 | 0.0000 | 11.5 | 0.0 | refused(8383) |
| 5 | 1 | 4194304 | 0 | 0.0000 | 27.6 | 70.2 | refused(8383) |
| 5 | 2 | 4194304 | 0 | 0.0000 | 16.4 | 0.0 | refused(8383) |
| 6 | 0 | 1048576 | 521760 | 0.4976 | 0.0 | 0.0 | exact |
| 6 | 1 | 1048576 | 2089186 | 1.9924 | 0.0 | 0.0 | refused(8384) |
| 6 | 2 | 1048576 | 1408602 | 1.3433 | 0.0 | 0.0 | refused(8384) |

Reading: the stock zstd and deflate writers run at 1 to 6 MB/s on this VM and decode at 16 to 220 MB/s; the router adds the entropy gate and classification (text: 1.8 MB/s). The built-in context mixing model is bit level and slow (0.5 MB/s). The tiny formula predictor of the tests does not compress (ratio 1.002: raw fallback in every block) and costs about 2.5 s for 256 KiB. rank_pack with the automatic unit refuses all three inputs at 4 MiB (the alphabets or the ratio rule); BPE with 456 tokens halves the text (0.50) and refuses to fit the random and the structured input in the 5 MiB output buffer (ids at unit 2 double the size: ratio above 1). No GPU, no second machine and no trained large predictor were available, so no large model throughput is reported.
