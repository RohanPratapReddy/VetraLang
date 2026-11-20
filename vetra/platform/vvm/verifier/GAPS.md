# vvm_verifier: open points against the library document

Status words: done, subset (works for the stated subset), open (not built, rigorous test needed), blocked (needs another library, service or hardware).

| Document section | Status |
| :--- | :--- |
| 4 section 3 the 13 checks, order | subset: names and order; execution is the engine verifier via `vmtool verify` (one rejected image tested) |
| 4 sections 4, 5 check details, kind lattice | blocked: engine (`verify_*` parts); rigorous test: the engine's 149 reject cases through this status mapping |
| 4 section 6 payload format and mapping | subset: check index and status; structured payload fields (fn, pc, argument) open |
| 4 `--caps` and the native check | subset: `vvm_check_depends_on_caps`; the caps list is passed to the tool by `vvm_exec` |
| runtime parts in `vvm_runtime` (payload record) | done: Result based pure logic |
