# vvm_threads: open points against the library document

Status words: done, subset (works for the stated subset), open (not built, rigorous test needed), blocked (needs another library, service or hardware).

| Document section | Status |
| :--- | :--- |
| 7 threads, async, pipelines, scheduling | blocked: no fibers in the integer machine; stub only; rigorous test: scheduler fairness and trap isolation per fiber |
| runtime parts in `vvm_runtime` (fiber trait and poll loops; real fibers blocked) | done: Result based pure logic |
