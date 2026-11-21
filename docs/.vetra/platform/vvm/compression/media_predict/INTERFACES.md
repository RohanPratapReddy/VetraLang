# media_predict: interfaces

Package `vetra/platform/vvm/compression/media_predict` (import `$vvm::compression::media_predict`, sub-modules `image`, `scan`, `audio`, `video`, `residual`, `select`). Plan row: `docs/engines/compress-sources-build-plan.md` (MEDIA); ledger rows 206, 208, 241.

Conventions: pure functions over caller buffers; every filter is a bijection that keeps the length; two buffer form (`dst` is separate from `src`, `dst.len >= src.len`, no overlap); errors are existing `ERR_CMP_BAD_PARAMS` (geometry, range or length refused) and `ERR_CMP_DST_TOO_SMALL`; no new error names.

| Module | Names | Rule |
| :-- | :-- | :-- |
| `image/predict` | `mp_image_valid`, `mp_image_apply`, `mp_image_restore` | mode 0 none, 1 left, 2 up, 3 average, 4 paeth (PNG rules, neighbours outside are zero, sums modulo 256); width, height 1..65535, pixel bytes 1..8, length exactly width * height * pixel bytes |
| `scan/hilbert` | `mp_hilbert_xy`, `mp_scan_valid`, `mp_scan_apply`, `mp_scan_restore` | pixels in Hilbert curve order (square of side 2^k, cells outside the raster skipped), delta 0 plain or 1 left delta along the curve; width, height 1..4096; the walk costs 4^k steps so a geometry whose square exceeds 16 * pixels + 64 is refused (thin images use `image`) |
| `audio/stereo` | `mp_stereo_valid/apply/restore` | interleaved 16 bit little endian pairs; mode 0 none, 1 mid_side, 2 left_side, 3 side_right; modulo 65536 |
| `audio/linear` | `mp_audio_valid`, `mp_audio_fixed_apply/restore`, `mp_audio_linear_apply/restore`, `mp_audio_best_fixed` | per channel (1..8); fixed polynomial order 0..4; general predictor order 1..8, shift 0..15, coefficients (int16 little endian) passed by the caller; history before the start counts as zero; `mp_audio_best_fixed` picks the order with the smallest sum of absolute residuals (ties: lower) |
| `video/frame_delta` | `mp_video_valid/apply/restore`, `mp_video_fold/unfold` | frame delta of equal raw frames, first frame verbatim, optional zigzag byte map |
| `residual/split` | `mp_residual_valid/split/join`, `mp_zigzag_wide`, `mp_unzigzag_wide` | zigzag then plane split for units of 1, 2, 4 bytes |
| `select/dispatch` | `MpSpec`, `MP_FILTER_BASE` (64), `MP_KIND_*` (1..7), `mp_spec_valid`, `mp_apply`, `mp_restore`, `mp_spec_pack`, `mp_spec_unpack` | one entry point; unused spec fields must be zero; 16 byte parameter record (byte 0 kind, 1 mode, 2 order, 3 shift, 4 channels, 5..7 zero, 8..11 width, 12..15 height) |

Filter id block: `MP_FILTER_BASE + kind` (65..71), block 64..95 reserved for media filters. Tests: `tests/platform/vvm/compression/media_predict/{cmp_media_known,cmp_media_round}` (33 + 37 checks).

## Gap closure round additions

`mp_audio_lpc_search(channels, max_order, src, coefs, &MpLpc out)` (order, shift, cost, fixed baseline cost), `mp_restore_inplace(&MpSpec, coefs, buf, work)`; the filter ids 65..71 of codec 56 through `cmp_neural_encode_ext` (see `base/neural/filter_ext.vtra`). Test `cmp_filter_open`.
