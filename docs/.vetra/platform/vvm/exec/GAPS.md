# vvm_exec: open points against the library documents

Status words: done, subset (works for the stated subset), open (not built, rigorous test needed), blocked (needs another library, service or hardware).

| Document section | Status |
| :--- | :--- |
| 1 architecture | subset: layering only (launcher, loader, verifier, engine link) |
| 5 interpreter (tier one) | subset: link by argument line; machine reused from the engine |
| 5 tiered JIT, OSR, deoptimization, code cache | blocked: JIT not built (stub: effective tier is one, `vvm_exec_degraded` reports the request) |
| 13 conformance harness descriptors | open: no descriptor table; rigorous test: the conformance suite of doc 13 sections 2 to 5 |
| 13 differential tests against native | blocked: engine's differential layer already exists in tests/platform/vvm/interpreter, not rebound here |
| runtime parts in `vvm_runtime` (conformance runner) | done: Result based pure logic |
