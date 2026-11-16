# ml_eval_pipelines_datasets: status of the document

Rigorous tests still to write: known answer tables against the reference libraries, edge and overflow cases, determinism across runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 pipelines, composite transformers | blocked | classes and generics |
| 2 CV splitters, hyperparameter search | subset | unshuffled KFold bounds and train_test_split sizes; the other 14 splitters and searches blocked (closures, floats) |
| 3, 7 metrics | subset | binary confusion, Q16 accuracy, precision, recall, F1; float64 log loss, mse, mae, r2, roc auc (pairwise); multiclass, curves, calibration blocked |
| 8 calibration, inspection | blocked | floats |
| 9 datasets | blocked | bundled data and floats |
