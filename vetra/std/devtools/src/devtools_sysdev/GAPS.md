# devtools_sysdev: status of the document sections

`done`, `subset`, `blocked`. Rigorous tests still to write: every error code, edge corpora, comparison with reference tools, property tests.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 7 SysdevError | done | codes 10560 .. 10579 |
| 3.2 lockdep | subset | order cycle check, 32 locks |
| 3.1 page table auditor | subset | W^X rule on one entry, index split |
| 2 daemon tools, 3.1 qemu runner and uki packer, 4 engine tools, 5 drivers | blocked | needs OS, sockets, images; stubs |
