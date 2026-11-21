# autograd_engine engine: status of the document sections (Part II, sections 12-26, of autograd-engine.md)

`done`, `subset`, `blocked` (needs a language feature, hardware or another module). Rigorous tests still to write: every error code, boundary and limit cases, comparison against reference implementations, property tests, the `$stmac` state tables; the smoke case in `tests/engines/autograd_engine/` is a few known answers only.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 12.3 invariants E6001..E6007, 26.4 AutogradError E6100..E6114 | done | constants plus local not-implemented 6129; E6003 has no named meaning in the doc extract (placeholder name) |
| 16 optimizer step | subset | Q16 SGD with momentum and weight decay; Adam, AdamW, Lion in float64 (level six); Shampoo, SOAP, Sophia stubs |
| 16.2 and 17.4 clipping, accumulation, loss scaler | subset | integer forms (value clip, global norm clip, window, dynamic scale) |
| 17.2 learning rate schedules | subset | constant, step, warmup, polynomial, one cycle through std/ml_dl; cosine through float64 (autograd_cosine_lr) |
| 18.1 checkpoint segments | subset | sqrt(L) segment and boundary rule, memory percent model |
| 15 autodiff transforms, custom VJP, gradcheck, 18.2-18.4 DNI, feedback alignment, forward-forward, 21 quantized update, 22 shadow ring, 25 async, 24 `$stmac`, 17.5 distributed update | blocked | stubs answer ERR_AUTOGRAD_NOT_IMPLEMENTED |
