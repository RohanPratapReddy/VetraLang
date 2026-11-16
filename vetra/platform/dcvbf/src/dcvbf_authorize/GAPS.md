# dcvbf_authorize: status against docs/platform/dcvbf/10 and 11

| Part of the document | Status |
| :--- | :--- |
| authorization decision (opened wrap, subject key, chain, scope, revocation, authority, constraint states, tier limit, dual control, audit closure) | done as pure logic over caller supplied outcomes (`dcv_authorize`) |
| seal tag `0017` (74 bytes) encode, decode, binding check (`ERR_DCV_BIND_MISMATCH`) | done |
| `ERR_DCV_RECOVERY_DENIED`, `ERR_DCV_AUDIT_FAILED`, `ERR_DCV_SHARE_INSUFFICIENT` | done |
| VC chain validation, revocation lookup, constraint matching against hashes and publishers, key unwrapping, writing the audit entry | blocked: needs the VC library and the seal manifest (inputs of `DcvRequest`) |
| rigorous tests | open |
