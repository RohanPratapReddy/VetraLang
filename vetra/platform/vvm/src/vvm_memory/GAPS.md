# vvm_memory: open points against the library document

Status words: done, subset (works for the stated subset), open (not built, rigorous test needed), blocked (needs another library, service or hardware).

| Document section | Status |
| :--- | :--- |
| 6 arena, stack limits | subset: validation of arena, stack and frame limits |
| 6 `$vmem` tiers, heap, safety model | subset (budget counters done): blocked: needs the vmem engine; rigorous test: tier budgets and guard behaviour |
| runtime parts in `vvm_runtime` (tier budgets) | done: Result based pure logic |
