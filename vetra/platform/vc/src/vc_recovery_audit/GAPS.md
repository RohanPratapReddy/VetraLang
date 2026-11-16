# vc_recovery_audit: open points against the library document

Status words: done, subset (works for the stated subset), open (not built, rigorous test needed), blocked (needs another library, service or hardware).

| Document section | Status |
| :--- | :--- |
| 18 section 5 approval object | done: encode, sign, verify with time window, match; reproduced byte for byte (20 section 9) |
| 18 k of n counting, distinct approver rule, approver VC check | open: not built (`ERR_VC_APPROVAL_REQUIRED` is never produced yet) |
| 18 recovery authorization workflow, signed audit log, retention | blocked: needs persistence and the DCVBF recovery path; only the hash chain step exists |
