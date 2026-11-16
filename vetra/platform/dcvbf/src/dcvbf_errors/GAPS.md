# dcvbf_errors: status against docs/platform/dcvbf/12-dcvbf-error-enum.md

| Part of the document | Status |
| :--- | :--- |
| the band E7680 to E7699 (20 codes) and their names | done |
| `Result` form: `dcv_from_status`, `dcv_in_band`, CLI exit status | done (`result`) |
| cause chain of lower level errors (`VbfDiag` filled by the caller) | subset: a failed VBF read is `ERR_DCV_MANIFEST_INVALID` with the diagnostic kept by the caller |
| the registry cross check of the band | blocked: the registry rows are not read here |
