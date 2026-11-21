# vc_scopes: open points against the library document

Status words: done, subset (works for the stated subset), open (not built, rigorous test needed), blocked (needs another library, service or hardware).

| Document section | Status |
| :--- | :--- |
| 13 section 1 scopes | done: eight bits, names |
| 13 section 3 matching | done: product, module (path prefix on `::`), publisher, hash, tier; `recovery_approvals` and `recovery_approver` are validated for shape only (counting is in vc_recovery_audit, not built) |
| 13 section 4 narrowing | subset: prefix and cover rules, tier, `k` of approvals, name permit; effective constraints are evaluated by matching every certificate of the chain (equivalent after narrowing), no merged block is built |
| 13 section 5 path length | done in vc_chain |
| 13 section 7 enc_key | done: valid X25519 value, zero and small order refused through `x25519_agree` |
| 13 sections 2, 9 policies (`vc.ca_may_use_scopes`, separation warning) | blocked: policy layer |
