# dcvbf_logic: interfaces

Package `$import: $dcv::dcvbf_logic;`, language level eight. Parts: `manifest_rules` (DcvmHead, dcv_manifest_check), `cipher` (trait DcvCipher, dcv_seal_all, dcv_nonce, dcv_segments, dcv_commit_check), `checks` (dcv_downgrade_check, dcv_projection_check, dcv_fidelity_check, dcv_recompile_check). Errors are the `ERR_DCV_*` codes in `Result[uint64, int64]`; signatures are in the head comment of each part.
