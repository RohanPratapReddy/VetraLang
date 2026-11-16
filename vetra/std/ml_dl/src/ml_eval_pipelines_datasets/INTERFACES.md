# ml_eval_pipelines_datasets module: interfaces and conventions

Facade `../ml_eval_pipelines_datasets.vtra`, part `core`. Import `$import: $sm::ml_eval_pipelines_datasets;` (compile with `--root sm=<vetra>/std/ml_dl/src`). Status is an `int64` (0 success, else the band number 9660..9669). Reals are fixed point with 16 fraction bits (Q16) where the doc offers an integer form; floating point forms are stubs answering the not-implemented status.

mev_confusion, mev_accuracy/precision/recall/f1_q16, mev_kfold_bounds, mev_split_sizes, mev_log_loss (stub).
