# dl_data_amp_distributions: status of the document

Rigorous tests still to write: known answer tables against the reference libraries, edge and overflow cases, determinism across runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 data utilities | subset | covered by dataloader_tensordata; tf.data closures blocked |
| 2 amp loss scaling and autocast | subset | integer scale logic plus float autocast round trip, inf check (dist.vtra); the checkpoint recompute needs a closure per segment and is not built |
| 2 activation checkpointing | subset | segment bounds only; recompute needs closures |
| 2 distributions | subset | normal, bernoulli, uniform, exponential, categorical: sample, log_prob, entropy, KL of normals (dist.vtra); no multivariate, beta, gamma, dirichlet |
| 3 errors and extended surface | subset | band constants only |
