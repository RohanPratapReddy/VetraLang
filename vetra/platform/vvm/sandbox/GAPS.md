# vvm_sandbox: open points against the library document

Status words: done, subset (works for the stated subset), open (not built, rigorous test needed), blocked (needs another library, service or hardware).

| Document section | Status |
| :--- | :--- |
| 10 section 5 capability classes and grammar | done for the three classes and the five kinds (parse, narrow, cover) |
| 10 section 5.4 enforcement at call time | blocked: engine natives; path canonicalisation and anchored glob match are open |
| 10 sections 6, 7 session limits, reduced trust | open: limits live in vvm_memory, no trust profile record |
| 10 section 9 image signatures | blocked: seal library, R6-VVM-06 |
| 10 sections 8, 10 threat model, side channels, isolation hardware | blocked (design text; OS facilities) |
| runtime parts in `vvm_runtime` (path canon and glob) | done: Result based pure logic |
