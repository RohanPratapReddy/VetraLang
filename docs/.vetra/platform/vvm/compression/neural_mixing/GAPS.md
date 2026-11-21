# neural_mixing: gaps

* Wired into the directory of `neural_blocks` as entry modes 2 (mixed) and 4 (mixed and adapted) with the mixer bits in the entry (`cmp_nb_encode_modes`, test `cmp_block_modes`); the router and the archive do not use them.
* The weights are the integers nearest to `256 * (0.25 + 0.5 * sqrt(order))` and the confidence bias is 4; the source gives `alpha = n / (n + c0)` without a value for `c0`, which is a parameter fixed here by the format, not tuned on a trained model (none exists in the repository).
* The boost uses the first 8 slots per bucket: orders with more than 8 distinct followers keep the 8 most recent or most frequent by the replace-lowest rule; the source keeps a history of 16 and does not fix the slot count.
* No collision detection: buckets are shared by hash only; `bits` below 16 trades memory for collisions.
* Counters are per block (reset at every block); a cross-block or per-stream table of the solid archive is not built.
* rANS in place of the bitwise coder (ledger cs:172) stays unbuilt: the owner has not asked for it.
