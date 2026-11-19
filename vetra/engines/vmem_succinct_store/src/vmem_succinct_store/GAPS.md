# vmem_succinct_store: status of the document sections

`done`, `subset`, `blocked`. Rigorous tests still to write: every error code, boundary and limit cases, comparison against reference implementations, property and fuzz tests; the smoke cases in the matching folder under `tests/` are small known answers only.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 ranked alphabet and packing | subset | frequency rank, nibble pack, width choice |
| 2 succinct search | subset | popcount, rank, select by scan; no directory, wavelet tree, FM index |
| 5 and 6 views | subset | bounds check of a zero copy view |
| backends, SIMD, GPU, mmap | blocked | stubs |
