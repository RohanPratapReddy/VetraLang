# vc_errors: open points against the library document

Status words: done, subset (works for the stated subset), open (not built, rigorous test needed), blocked (needs another library, service or hardware).

| Document section | Status |
| :--- | :--- |
| 19 error enum | done: all 20 variants as `int64` constants with their absolute discriminants, `vc_error_name` |
| 19 section 3 mapping to SealError | blocked: needs `platform/seal` (`SealError`) |
| 19 section 4 `vetra explain E7660` | blocked: needs the CLI and registry tables (R10-DCV-12 pending) |
