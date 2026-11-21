# media_predict: status

| Item | Status | Notes |
| :-- | :-- | :-- |
| image predictors (left, up, average, paeth) | built | known answers by hand and from an independent PNG rule model; round trips over modes, geometries, pixel widths 1 to 8 |
| Hilbert scan with delta | built | curve checked by hand cells, contiguity over orders 1 to 5, permutation property, independent model answers |
| stereo (mid_side, left_side, side_right) | built | exhaustive over left values for edge right values |
| fixed and general linear prediction | built | independent model answers (python integers, floor shift); extreme coefficients and samples |
| frame delta, zigzag | built | zigzag bijection over all bytes and halves |
| residual zigzag plane split | built | units 1, 2, 4 |
| neural filter ids | not wired | the neural frame has a one byte filter argument; media filters need the 16 byte parameter record, so a frame field for it and the filter table entries are a hookup/format step (see `HOOKUP_PART_B.md`) |
| LPC coefficient estimation | not built | encoder side search; the caller supplies coefficients (`mp_audio_best_fixed` is the only deterministic chooser) |
| thin images with Hilbert | refused | walk cost; use a row predictor |
| lossy tokenizers (FSQ, RVQ), super-resolution tiers | not planned | build plan, ledger row 241 |
| in place restore | not built | two buffer form only |
