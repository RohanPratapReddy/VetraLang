# virt_container: status of the document sections

Rigorous tests still to write: clone flag table, uid map corpus (overlap, overflow, 32 bit edges), mount path escapes (symlink, dot dot), lifecycle transition table, OCI config validation.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 structs | subset | namespace mask bits and flag word, uid map line and check; mount table, veth, hooks, ContainerConfig blocked |
| 3 state machine | done | `ct_next` |
| 4 classes | blocked | stubs answering 10858 (unshare, setns, overlay, pivot, create, start, stop) |
| 6 provisioning pipeline | blocked | needs OS |
| 7 errors | done | band constants, retryable predicate |
