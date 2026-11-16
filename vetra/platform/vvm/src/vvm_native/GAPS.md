# vvm_native: open points against the library document

Status words: done, subset (works for the stated subset), open (not built, rigorous test needed), blocked (needs another library, service or hardware).

| Document section | Status |
| :--- | :--- |
| 8 native descriptors, class to capability | subset |
| 8 system call bridge, host table, `CALL_NATIVE` argument checks | blocked: engine machine and host services; rigorous test: per-native argument validation |
| runtime parts in `vvm_runtime` (argument checks) | done: Result based pure logic |
