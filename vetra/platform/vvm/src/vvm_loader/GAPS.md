# vvm_loader: open points against the library document

Status words: done, subset (works for the stated subset), open (not built, rigorous test needed), blocked (needs another library, service or hardware).

| Document section | Status |
| :--- | :--- |
| 4 section 1 phases | subset: order and step names |
| 4 section 2 loading, trust boundaries | subset: header gate and signed-flag policy; reading the file and arena setup are the engine's `run` |
| 4 section 7 linking, host table agreement | blocked: single-module integer profile; module path (R6-VVM-04) undefined |
| 4 section 8 initialization | blocked: globals are initialised by the engine at load; no separate hook |
| signature verification (`--require-signed`) | blocked: R6-VVM-06 signature convention and seal library |
| runtime parts in `vvm_runtime` (init hook) | done: Result based pure logic |
