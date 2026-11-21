# neural_adapt: gaps

Built in the gap closure round (test `cmp_lora`): low rank adaptation of the output projection Wo (`lora/`, stream `cmp_lo_encode`, `cmp_lo_decode`), constants tuned on a real small trained predictor, measured gain (`LORA_TUNING.md`): minus 1.0 and 2.1 percent on two unseen windows (the delta table adaptation: plus 0.2 and minus 0.6 percent). The delta table adaptation of the earlier round stays (its constants are fixed by the format and were not tuned).

* LoRA adapts the output projection only (the one `P` projection of this model class that the logits depend on through the hidden vector); the predictor weights are borrowed and read only. The factors A and B are integers bounded by +-4095; both train (A with its own accumulator and step), B from zero.
* The LoRA and the delta table adaptation are separate streams: no combined stream, no directory mode for LoRA (directory modes 3 and 4 use the delta table), the router and the archive do not use either.
* The tuning is one coordinate descent over a 3072 byte window of one text set with an under trained model; the gain is small and the landscape flat; a larger, better trained model and long blocks were not run.
* Atomic staging of the update under asynchronous multi-core execution (ledger cs:285, cs:287) is a host matter: this package is single threaded and deterministic by construction (one state per stream).
* Combination with `neural_mixing` in one stream is possible by calling both after `cmp_tf_predict`, but no combined stream function exists for LoRA (the delta table and the mixer are combined as directory mode 4).
