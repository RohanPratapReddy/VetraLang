# dl_data_amp_distributions module: interfaces and conventions

Facade `../dl_data_amp_distributions.vtra`, parts `core` and `dist`. Import `$import: $sm::dl_data_amp_distributions;` (compile with `--root sm=<vetra>/std/ml_dl/src`). Status is an `int64` (0 success, else the band number 6370..6399). Reals are fixed point with 16 fraction bits (Q16) where the doc offers an integer form; floating point forms are stubs answering the not-implemented status.

amp_scaler_init, amp_scale_update, amp_unscale_q16, amp_ckpt_segments, amp_dist_valid_probs, amp_autocast_f16 replaced by real functions (level six, float64).

Float part `dist` (language level 6): autocast round trips, inf checks, splitmix64 sampling, log_prob and entropy of normal, bernoulli, uniform, exponential, categorical (imports dl_core and dl_layers_functional, so importers compile at level six).
