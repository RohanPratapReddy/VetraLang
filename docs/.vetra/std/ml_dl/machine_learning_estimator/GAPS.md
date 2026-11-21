# machine_learning_estimator: gaps

## estimator base (parts `estimator`)

Rigorous tests still to write: known answer tables against the reference libraries (the smoke cases check an independent host oracle of the same algorithm), edge and overflow cases, determinism across runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 manifest, registration | blocked | `$pkg` directive |
| 2 base traits, mixins, tags, config | subset | input checks (integer and float64), label counting, fit state, mean and variance; traits and mixins need generic classes |
| 2.3 metadata routing, 2.5 caching and parallel | blocked | threads, escaping closures |
| 2.6, 2.7 exceptions and bands | subset | band constants for not fitted, invalid data, feature mismatch |
| 3 lifecycle state machine, parallel CV engine | subset | fit state record; `mlc_cross_val_fn` runs a closure over unshuffled folds; `$stmac` and `$pl` blocked; no argument `mlc_cross_val` stays a registered stub |
