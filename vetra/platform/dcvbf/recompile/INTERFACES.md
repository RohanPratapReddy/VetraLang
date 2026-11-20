# dcvbf_recompile: interfaces

Import `$dcv::recompile` (needs `--root fe=<vetra>/platform/vdk/frontend`). `dcv_recompile_check(&[uint8] canon, &[uint8] plain) -> int64`: `cv_convert` lowers the text, header bytes 32 to 63 (core hash) of the produced module are compared with those of the plain module. 0, `ERR_DCV_CORE_MISMATCH`, `ERR_DCV_UNSUPPORTED_FEATURE` (the converter refused the text), `ERR_DCV_SOURCE_INVALID`.
