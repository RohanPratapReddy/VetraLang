# vmem_succinct_store: status of the document sections

`done`, `subset`, `blocked`. Rigorous tests still to write: every error code, boundary and limit cases, comparison against reference implementations, property and fuzz tests; the smoke cases in the matching folder under `tests/` are small known answers only.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 ranked alphabet and packing | done | frequency rank, nibble, any width bit packing |
| 2 succinct search | subset | rank and select by scan (no directory), wavelet matrix access and rank (no select), FM index count and locate over an unsampled suffix array built by insertion sort |
| 5 Codec[T], SuccinctVmemStore[T] | subset | integer lanes only (uint64); frame of reference, delta, codebook LUT, bool vectors, columns; floats, complex and strings need generics over codecs |
| 5 and 6 views, decode_slice | done | checked windows |
| 6 LOUDS, CSR | done | LOUDS by scans; CSR with delta lists |
| save and load | done | little endian image, seven word header |
| libc style memory routines | covered by clib and memory_ops_casting | nothing added here |
| backends, SIMD, GPU, mmap, grammar | blocked | stubs |
