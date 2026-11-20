# dl_optimizers_schedules: status of the document

Rigorous tests still to write: known answer tables against the reference libraries, edge and overflow cases, determinism across runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 torch.optim, lr_scheduler, swa | subset | integer schedules; float64 cosine annealing, SGD momentum with weight decay, Adam and AdamW steps over slices; ReduceLROnPlateau, Lion, swa blocked |
| 2 keras optimizers, schedules, callbacks, metrics | blocked | closures, floats |
| 3 reference | informative | |
