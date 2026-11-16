# dl_data_amp_distributions: status of the document

Rigorous tests still to write: known answer tables against the reference libraries, edge and overflow cases, determinism across runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 data utilities | subset | covered by dataloader_tensordata; tf.data closures blocked |
| 2 amp loss scaling | subset | scale update and unscale in integers; autocast and fp16 and bf16 casts blocked (float gate), `amp_autocast_f16` stub |
| 2 activation checkpointing | subset | segment bounds only; recompute needs closures |
| 2 distributions | subset | probability table validation; sampling, log_prob, entropy blocked (float gate) |
| 3 errors and extended surface | subset | band constants only |
