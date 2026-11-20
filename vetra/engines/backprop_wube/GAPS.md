# backprop_wube engine: status of the document sections

`done`, `subset`, `blocked` (needs a language feature, hardware or another module). Rigorous tests still to write: every error code, boundary and limit cases, comparison against reference implementations, property tests, the `$stmac` state tables; the smoke case in `tests/engines/backprop_wube/` is a few known answers only.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1.3 invariants E6001..E6007, 10.4 WubeError E6100..E6114 | done | constants plus local not-implemented 6129; E6003 has no named meaning in the doc extract (placeholder name) |
| 4 optimizer step | subset | Q16 SGD with momentum and weight decay; Adam, AdamW, Lion in float64 (level six); Shampoo, SOAP, Sophia stubs |
| 4.2 and 4A.4 clipping, accumulation, loss scaler | subset | integer forms (value clip, global norm clip, window, dynamic scale) |
| 4A.2 learning rate schedules | subset | constant, step, warmup, polynomial, one cycle through std/ml_dl; cosine through float64 (wube_cosine_lr) |
| 5.1 checkpoint segments | subset | sqrt(L) segment and boundary rule, memory percent model |
| 3A autodiff transforms, custom VJP, gradcheck, 5.2-5.4 DNI, feedback alignment, forward-forward, 7A quantized update, 7B shadow ring, 9 async, 8 `$stmac`, 4A.5 distributed update | blocked | stubs answer ERR_WUBE_NOT_IMPLEMENTED |
