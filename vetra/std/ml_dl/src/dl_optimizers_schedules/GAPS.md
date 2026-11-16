# dl_optimizers_schedules: status of the document

Rigorous tests still to write: known answer tables against the reference libraries, edge and overflow cases, determinism across runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 torch.optim, lr_scheduler, swa | subset | schedules StepLR, MultiStepLR, ExponentialLR, linear warmup, PolynomialLR, OneCycle linear form, Adam bias correction in integers; optimizer updates over float tensors blocked (float gate); cosine schedules, ReduceLROnPlateau blocked, `opt_cosine_lr` stub |
| 2 keras optimizers, schedules, callbacks, metrics | blocked | closures, floats |
| 3 reference | informative | |
