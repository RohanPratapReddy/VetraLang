# dcvbf_authorize: status against docs/platform/dcvbf/10 and 11

STUB: authorization needs VC certificates and the seal manifest.

| Part of the document | Status |
| :--- | :--- |
| authorization rules (grants, shares, approvers, audit entry) | blocked |
| seal tag 0017 `source_recovery` (74 bytes: major 2, minor 0, required features copy, `dcvbf_extra_hash`, policy, authority) | subset: `dcv_extra_hash` computes the hash field; the tag layout and the binding check (`ERR_DCV_BIND_MISMATCH`) are not built |
| `ERR_DCV_RECOVERY_DENIED`, `ERR_DCV_AUDIT_FAILED`, `ERR_DCV_SHARE_INSUFFICIENT` | blocked |
