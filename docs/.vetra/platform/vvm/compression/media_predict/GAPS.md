# media_predict: status

Built in the gap closure round (test `cmp_filter_open`): the media filter ids 64 + kind (65..71) dispatch from the neural frame through a frame extension that carries the 16 byte parameter record and the coefficient bytes (`base/neural/filter_ext.vtra`, `cmp_neural_encode_ext`, decode through the catalog), the LPC coefficient search `mp_audio_lpc_search` (autocorrelation, Levinson-Durbin in integers, 16 bit quantization at shifts 9..15, scored by residuals), and the in place restore `mp_restore_inplace` (kinds 1, 3, 4, 5, 6 restore in the buffer itself, the permutation kinds 2 and 7 need a scratch of the buffer length).

| Item | Status | Notes |
| :-- | :-- | :-- |
| image predictors, Hilbert scan, stereo, fixed and general linear prediction, frame delta, residual split | built | as before, tests `cmp_*` of the package |
| neural filter ids 65..71 | built | frame extension of 8 + 16 + coefficient bytes after the 44 params bytes; the catalog `cmp_encode_ctx` takes the plane ids 4..9 through `opt`, the media ids through `cmp_neural_encode_ext` (the record does not fit `opt`); decode through `cmp_decode` for every id |
| LPC coefficient search | built | a heuristic search (order 1..8, shift 9..15 by the residual sum over the first 4096 frames), not a global optimum; on a first order autoregressive test signal it beats the best fixed predictor and recovers the coefficient within 10 percent |
| in place restore | built | kinds 2 and 7 use a scratch slice |
| thin images with Hilbert | refused | walk cost; use a row predictor |
| lossy tokenizers (FSQ, RVQ), super-resolution tiers | not planned | build plan, ledger row 241 |
| gain on real media with the neural coder | not measured | the built-in model and the tiny formula predictor were the only coders available; no real audio or image corpus was run |
