# dcvbf_errors: status against docs/platform/dcvbf/12-dcvbf-error-enum.md

The document was consulted through the format contract (section 6.4) and the prototype oracle; it was not re-read line by line. A conformance pass is open.

| Part of the document | Status |
| :--- | :--- |
| the band E7680 to E7699 (20 codes) and their names | done |
| mapping of lower level errors (`ERR_INTERP_BYTECODE_VERIFY`, check `recovery`) | subset: a failed VBF read is reported as `ERR_DCV_MANIFEST_INVALID` with the `VbfDiag` filled by the caller; no cause chain |
| the registry cross check of the band (error registry file) | blocked: the registry rows are not read here |
