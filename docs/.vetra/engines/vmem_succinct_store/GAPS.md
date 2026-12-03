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

## Kernel build in `vetra/vdk/tools/vetrac/kernels/vmem/store.vtra` (2026-12-02)

All rows of `docs/engines/ledger/vmem_store.tsv` are `built` (108). Codecs: raw, zero, run length, lz four, rank pack, for, delta, codebook, bit vector, sparse mask, byte shuffle, xor stride, soa split, token rank, repair, rans, chain, zstd container (raw and run length blocks; compressed blocks answer `E8390`, the provider of the full codec), vlz, wavelet matrix, fm index, level order tree, balanced parentheses, graph rows, quant block, quant outlier, quant codebook, micro floats, context mixing coder. Tests: `store_basic`, `store_more`, `store_succinct`, `store_lossy`, `store_scan`, `store_fuzz` (every byte of every frame mutated, every truncation, one trailing byte).
