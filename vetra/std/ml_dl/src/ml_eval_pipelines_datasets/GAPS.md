# ml_eval_pipelines_datasets: status of the document

Rigorous tests still to write: known answer tables against the reference libraries, edge and overflow cases, determinism across runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 pipelines, composite transformers | blocked | classes and generics |
| 2 CV splitters, hyperparameter search | subset | unshuffled KFold bounds and train_test_split sizes; the other 14 splitters and searches blocked (closures, floats) |
| 3, 7 metrics | subset | binary confusion, accuracy, precision, recall, F1 in Q16; log loss, ROC, AUC, regression metrics blocked (float gate), `mev_log_loss` stub |
| 8 calibration, inspection | blocked | floats |
| 9 datasets | blocked | bundled data and floats |
