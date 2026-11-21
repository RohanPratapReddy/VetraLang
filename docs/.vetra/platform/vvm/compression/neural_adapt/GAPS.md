# neural_adapt: gaps

* The adaptation is a delta table on the tied output embedding logits (a rank one update of `D` from the summed logit gradient and hidden vector), not LoRA on `P_proj` of the source (the integer predictor has no such projection). The step constants (clamp 2^24, shift 32, step 8, apply shift 6, 8 octave cap) are fixed by the format and not tuned: no trained model exists in the repository, and on the tiny test predictor the gain is small (375 against 382 bytes on a run of one letter).
* Not wired into a frame or the directory (no mode flag, see neural_blocks gaps).
* Atomic staging of the update under asynchronous multi-core execution (ledger cs:285, cs:287) is a host matter: this package is single threaded and deterministic by construction (one state per stream).
* Only the logit side is adapted; no change to the predictor weights (which are borrowed and read only).
* Combination with `neural_mixing` in one stream is possible by calling both after `cmp_tf_predict` (both adjust `t.lg` and rebuild), but no combined stream function or test exists.
